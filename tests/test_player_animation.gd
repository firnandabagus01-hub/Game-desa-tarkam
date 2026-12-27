extends SceneTree

const PLAYER_VISUAL = preload("res://scripts/tarkam/actors/player_visual.gd")
const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")
const SKILL_CONTROLLER = preload("res://scripts/tarkam/gameplay/skill_controller.gd")

class AuthoredActionProbe:
    extends Node3D
    var started_actions: Array[String] = []
    var pose_actions: Array[int] = []
    var accept_actions := true
    var locomotion_calls := 0
    var skill_pose_calls := 0

    func play_authored_action(action_name: String, _duration: float) -> bool:
        started_actions.append(action_name)
        return accept_actions

    func set_action_pose(action_id: int, _progress: float) -> void:
        pose_actions.append(action_id)

    func set_locomotion(_speed: float, _state: String = "") -> void:
        locomotion_calls += 1

    func set_skill_pose(_variant: int, _progress: float) -> void:
        skill_pose_calls += 1

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var visual = PLAYER_VISUAL.new()
    var skeleton := Skeleton3D.new()
    skeleton.add_bone("LeftUpLeg")
    skeleton.add_bone("Spine")
    var base_pose := Quaternion(Vector3.UP, 0.17)
    var spine_base_pose := Quaternion(Vector3.UP, -0.11)
    skeleton.set_bone_pose_rotation(0, base_pose)
    skeleton.set_bone_pose_rotation(1, spine_base_pose)
    visual.rigged_skeleton = skeleton
    visual.rigged_bone_indices = {"LeftUpLeg": 0, "Spine": 1}

    visual.set_action_pose(5, 0.5)
    visual._set_rigged_bone_pose("leftupleg", Vector3.RIGHT, 0.7)
    visual._set_rigged_bone_pose("spine", Vector3.BACK, -0.085)
    var animated_pose := skeleton.get_bone_pose_rotation(0)
    var animated_spine_pose := skeleton.get_bone_pose_rotation(1)
    if absf(absf(animated_pose.dot(base_pose)) - 1.0) < 0.0001:
        push_error("TEST FAILED: action pose did not rotate the leg")
        quit(1)
        return
    if absf(absf(animated_spine_pose.dot(spine_base_pose)) - 1.0) < 0.0001:
        push_error("TEST FAILED: balance roll did not rotate the spine")
        quit(1)
        return

    visual.set_action_pose(-1, 0.0)
    var restored_pose := skeleton.get_bone_pose_rotation(0)
    var restored_spine_pose := skeleton.get_bone_pose_rotation(1)
    if absf(absf(restored_pose.dot(base_pose)) - 1.0) > 0.0001:
        push_error("TEST FAILED: action completion did not restore the base bone pose")
    if absf(absf(restored_spine_pose.dot(spine_base_pose)) - 1.0) > 0.0001:
        push_error("TEST FAILED: action completion did not restore the spine balance pose")
        quit(1)
        return

    var early := visual._phase_pulse(0.0, 0.0, 0.5)
    var middle := visual._phase_pulse(0.25, 0.0, 0.5)
    var late := visual._phase_pulse(0.5, 0.0, 0.5)
    var pass_contact := visual._phase_pulse_at(0.43, 0.16, 0.43, 0.82)
    var shot_contact := visual._phase_pulse_at(0.40, 0.16, 0.40, 0.82)
    var contact_before := visual._phase_pulse_at(0.30, 0.16, 0.43, 0.82)
    if absf(early) > 0.0001 or absf(middle - 1.0) > 0.0001 or absf(late) > 0.0001:
        push_error("TEST FAILED: phased kick curve has incorrect endpoints or peak")
        quit(1)
        return
    if absf(pass_contact - 1.0) > 0.0001 or absf(shot_contact - 1.0) > 0.0001 or contact_before >= pass_contact:
        push_error("TEST FAILED: kick contact peak does not align with ball impulse timing")
        quit(1)
        return

    # The source GLB has a complete leg chain. Verify a shot articulates the
    # striking thigh, knee, ankle and toe, then restores every captured pose.
    var kick_visual: Variant = PLAYER_VISUAL.new()
    var kick_skeleton := Skeleton3D.new()
    for bone_name in ["RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "LeftLeg", "LeftFoot"]:
        kick_skeleton.add_bone(bone_name)
    kick_visual.rigged_skeleton = kick_skeleton
    # Imported GLB rigs can expose mixed/uppercase names. Action lookup
    # must normalize names rather than depend on the dictionary's original case.
    kick_visual.rigged_bone_indices = {
        "RIGHTUPLEG": 0, "RightLeg": 1, "RIGHTFOOT": 2,
        "RightToeBase": 3, "LEFTLEG": 4, "LeftFoot": 5
    }
    kick_visual.set_action_pose(6, 0.40)
    kick_visual._process_rigged_pose()
    for bone_index in [0, 1, 2, 3]:
        var articulated := kick_skeleton.get_bone_pose_rotation(bone_index)
        if absf(absf(articulated.dot(Quaternion.IDENTITY)) - 1.0) < 0.0001:
            push_error("TEST FAILED: shot did not articulate the full striking-leg chain at contact")
            quit(1)
            return
    kick_visual.set_action_pose(-1, 0.0)
    for bone_index in range(kick_skeleton.get_bone_count()):
        var restored := kick_skeleton.get_bone_pose_rotation(bone_index)
        if absf(absf(restored.dot(Quaternion.IDENTITY)) - 1.0) > 0.0001:
            push_error("TEST FAILED: kick completion did not restore the full leg chain")
            quit(1)
            return
    kick_visual.free()
    kick_skeleton.free()

    var driver: Variant = ANIMATION_DRIVER.new()
    driver.motion = ANIMATION_DRIVER.Motion.IDLE
    if driver._locomotion_state_name() != "idle":
        push_error("TEST FAILED: idle gameplay state did not resolve to idle clip intent")
        quit(1)
        return
    driver.motion = ANIMATION_DRIVER.Motion.WALK
    if driver._locomotion_state_name() != "walk":
        push_error("TEST FAILED: walk gameplay state did not resolve to walk clip intent")
        quit(1)
        return
    driver.motion = ANIMATION_DRIVER.Motion.RUN
    if driver._locomotion_state_name() != "run":
        push_error("TEST FAILED: run gameplay state did not resolve to run clip intent")
        quit(1)
        return
    driver.motion = ANIMATION_DRIVER.Motion.SPRINT
    if driver._locomotion_state_name() != "sprint":
        push_error("TEST FAILED: sprint gameplay state did not resolve to sprint clip intent")
        quit(1)
        return
    driver.motion = ANIMATION_DRIVER.Motion.DRIBBLE
    if driver._locomotion_state_name() != "dribble":
        push_error("TEST FAILED: dribble gameplay state did not resolve to dribble clip intent")
        quit(1)
        return
    # Authored fall/get-up clips must start once per state, not restart on
    # every process frame while the gameplay recovery timer is still active.
    var authored_probe := AuthoredActionProbe.new()
    driver.visual = authored_probe
    driver.motion = ANIMATION_DRIVER.Motion.FALL
    driver.action_time = 0.0
    driver.action_duration = 1.0
    driver._process(0.1)
    driver._process(0.1)
    if authored_probe.started_actions != ["Fall"]:
        push_error("TEST FAILED: authored fall clip restarted while the fall state remained active")
        quit(1)
        return
    driver.action_time = 0.9
    driver._process(0.2)
    if authored_probe.started_actions != ["Fall", "GetUp"]:
        push_error("TEST FAILED: authored get-up clip did not start exactly once after fall recovery")
        quit(1)
        return
    driver._process(0.1)
    if authored_probe.started_actions != ["Fall", "GetUp"]:
        push_error("TEST FAILED: authored get-up clip restarted during the recovery window")
        quit(1)
        return

    # Soccer Mocap Pack 05 action clips must start once on state entry.
    # The probe represents a rig whose imported AnimationPlayer contains these clips.
    for action_case in [
        [ANIMATION_DRIVER.Motion.PASS, "Side_Foot_Kick"],
        [ANIMATION_DRIVER.Motion.SHOOT, "Power_Kick"],
        [ANIMATION_DRIVER.Motion.TACKLE, "Defending_01"],
        [ANIMATION_DRIVER.Motion.KEEPER_CATCH, "Goalkeeper_Save_01"],
        [ANIMATION_DRIVER.Motion.KEEPER_DIVE, "Goalkeeper_Save_01"],
        [ANIMATION_DRIVER.Motion.THROW_IN, "Keeper_Overhand_Throw"]
    ]:
        driver.motion = action_case[0]
        driver.action_time = 0.0
        driver.action_duration = 1.0
        driver._process(0.05)
        driver._process(0.05)
        var expected_actions: Array[String] = [
            "Fall", "GetUp", "Side_Foot_Kick", "Power_Kick",
            "Defending_01", "Goalkeeper_Save_01", "Goalkeeper_Save_01",
            "Keeper_Overhand_Throw"
        ]
        if authored_probe.started_actions != expected_actions.slice(0, authored_probe.started_actions.size()):
            push_error("TEST FAILED: soccer mocap action clip did not start exactly once: " + str(action_case[1]))
            quit(1)
            return

    # Throw-ins must advance the same action timer and release their lock.
    driver.motion = ANIMATION_DRIVER.Motion.THROW_IN
    driver.action_time = 0.09
    driver.action_duration = 0.10
    driver._process(0.02)
    if driver.motion != ANIMATION_DRIVER.Motion.IDLE:
        push_error("TEST FAILED: throw-in action did not release after its authored animation window")
        quit(1)
        return

    # Completed actions release their one-shot latch so the same clip can replay.
    var replay_probe := AuthoredActionProbe.new()
    driver.visual = replay_probe
    driver.motion = ANIMATION_DRIVER.Motion.PASS
    driver.action_time = 0.0
    driver.action_duration = 0.2
    driver._process(0.05)
    driver._process(0.16)
    driver.motion = ANIMATION_DRIVER.Motion.IDLE
    driver._process(0.05)
    driver.motion = ANIMATION_DRIVER.Motion.PASS
    driver.action_time = 0.0
    driver.action_duration = 1.0
    driver._process(0.05)
    if replay_probe.started_actions != ["Side_Foot_Kick", "Side_Foot_Kick"]:
        push_error("TEST FAILED: authored pass clip could not replay after a completed action")
        quit(1)
        return
    replay_probe.free()

    # Enter a fresh state before testing the unavailable-clip path; the one-shot
    # latch intentionally remains set until the previous action state exits.
    driver.motion = ANIMATION_DRIVER.Motion.IDLE
    driver._process(0.05)

    # If an authored soccer clip is absent on the active rig, never fake the
    # football action with procedural posing; preserve natural locomotion instead.
    var fallback_probe := AuthoredActionProbe.new()
    fallback_probe.accept_actions = false
    driver.visual = fallback_probe
    driver.motion = ANIMATION_DRIVER.Motion.PASS
    driver.action_time = 0.0
    driver.action_duration = 1.0
    driver._process(0.05)
    driver._process(0.05)
    if fallback_probe.started_actions != ["Side_Foot_Kick"]:
        push_error("TEST FAILED: missing authored pass clip was retried every frame")
        quit(1)
        return
    if fallback_probe.pose_actions.size() < 2 or fallback_probe.pose_actions[0] != -1:
        push_error("TEST FAILED: missing authored pass clip applied a procedural action pose")
        quit(1)
        return
    if fallback_probe.locomotion_calls < 2:
        push_error("TEST FAILED: missing authored pass clip did not preserve natural locomotion")
        quit(1)
        return
    fallback_probe.free()

    # The nine mapped football skills intentionally use their dedicated,
    # distinct visual pose variants; they are not unsupported actions.
    var skill_probe := AuthoredActionProbe.new()
    driver.visual = skill_probe
    driver.motion = ANIMATION_DRIVER.Motion.SKILL
    driver.skill_variant = 3
    driver.action_time = 0.0
    driver.action_duration = 1.0
    driver._process(0.05)
    driver._process(0.05)
    if skill_probe.skill_pose_calls != 2:
        push_error("TEST FAILED: supported football skill did not dispatch its selected visual pose")
        quit(1)
        return
    if skill_probe.pose_actions.any(func(action_id: int) -> bool: return action_id >= 0):
        push_error("TEST FAILED: supported football skill also applied a conflicting generic action pose")
        quit(1)
        return
    skill_probe.free()

    # Headers and somersaults remain unsupported until authored clips exist.
    # Do not synthesize those football actions with procedural bone poses.
    var unsupported_probe := AuthoredActionProbe.new()
    driver.visual = unsupported_probe
    for unsupported_motion in [
        ANIMATION_DRIVER.Motion.HEADER,
        ANIMATION_DRIVER.Motion.SOMERSAULT
    ]:
        driver.motion = unsupported_motion
        driver.action_time = 0.0
        driver.action_duration = 1.0
        driver._process(0.05)
        driver._process(0.05)
    if unsupported_probe.skill_pose_calls != 0:
        push_error("TEST FAILED: unsupported football action used a skill pose")
        quit(1)
        return
    for pose_action in unsupported_probe.pose_actions:
        if pose_action >= 0:
            push_error("TEST FAILED: unsupported football action used a procedural pose")
            quit(1)
            return
    if unsupported_probe.locomotion_calls < 4:
        push_error("TEST FAILED: unsupported football actions did not preserve locomotion")
        quit(1)
        return
    unsupported_probe.free()

    driver.motion = ANIMATION_DRIVER.Motion.SHOOT
    driver.action_time = 0.4
    driver.movement_speed = 5.0
    driver.visual = visual
    visual.set_action_pose(8, 0.5)
    driver.reset_motion()
    authored_probe.free()
    if driver.motion != ANIMATION_DRIVER.Motion.IDLE or driver.action_time != 0.0 or driver.movement_speed != 0.0:
        push_error("TEST FAILED: match reset did not clear animation action state")
        quit(1)
        return
    if visual.action_pose_id != -1 or visual.action_blend != 0.0:
        push_error("TEST FAILED: match reset left a visual skill pose active")
        quit(1)
        return
    driver.free()

    var skill_controller: Variant = SKILL_CONTROLLER.new()
    skill_controller.active_skill = "roulette"
    skill_controller.remaining_time = 0.6
    skill_controller.elapsed_time = 0.3
    skill_controller.cooldown_time = 1.2
    skill_controller.ball_action_applied = true
    skill_controller.reset_state()
    if not skill_controller.active_skill.is_empty() or skill_controller.remaining_time != 0.0 or skill_controller.elapsed_time != 0.0 or skill_controller.cooldown_time != 0.0 or skill_controller.ball_action_applied:
        push_error("TEST FAILED: match reset did not clear skill controller state")
        quit(1)
        return
    skill_controller.free()

    visual.free()
    skeleton.free()
    print("PASS: action poses restore base bones; kick curves and full leg-chain articulation are valid; animation and skill states reset.")
    quit(0)
