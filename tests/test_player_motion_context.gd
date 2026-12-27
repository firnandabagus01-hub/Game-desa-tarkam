extends SceneTree

const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")
const PLAYER_VISUAL = preload("res://scripts/tarkam/actors/player_visual.gd")

class MotionProbe:
    extends Node3D
    var locomotion_speed := -1.0
    var locomotion_state := ""
    var context_velocity := Vector3.ZERO
    var context_facing := Vector3.ZERO
    var context_sprinting := false
    var context_has_ball := false
    var intensity := 0.0

    func set_locomotion(speed: float, state: String = "") -> void:
        locomotion_speed = speed
        locomotion_state = state

    func set_movement_context(velocity: Vector3, facing: Vector3, sprinting: bool, has_ball: bool) -> void:
        context_velocity = velocity
        context_facing = facing
        context_sprinting = sprinting
        context_has_ball = has_ball

    func set_motion_intensity(value: float) -> void:
        intensity = value

    func set_action_pose(_action_id: int, _progress: float) -> void:
        pass


func _initialize() -> void:
    var actor := CharacterBody3D.new()
    root.add_child(actor)
    actor.velocity = Vector3(3.5, 0.0, 0.0)

    var probe := MotionProbe.new()
    root.add_child(probe)
    var driver = ANIMATION_DRIVER.new()
    actor.add_child(driver)
    driver.set_visual(probe)

    driver.set_motion_from_speed(3.5, true, true)
    assert(driver.motion == ANIMATION_DRIVER.Motion.DRIBBLE, "Ball-carry movement must select dribble even when sprint is held.")
    assert(driver.movement_sprinting and driver.movement_has_ball, "Movement intent must preserve sprint and possession context.")

    driver._process(0.016)
    assert(probe.locomotion_state == "dribble", "Authored dribble loop must receive the selected movement state.")
    assert(is_equal_approx(probe.locomotion_speed, 3.5), "Animation driver must pass measured speed to the visual.")
    assert(probe.context_sprinting and probe.context_has_ball, "Visual must receive sprint and ball-carry context.")
    assert(probe.context_velocity.x > 3.4, "Visual must receive actual horizontal velocity.")

    # Exercise pure movement-context logic without entering the scene tree.
    # Adding PlayerVisual invokes _ready(), which loads every large GLB and
    # retargets the full rig; that belongs in asset/runtime integration tests.
    var visual = PLAYER_VISUAL.new()
    visual.set_movement_context(Vector3(3.5, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), true, true)
    assert(absf(visual.movement_turn) > 0.9, "Lateral movement must generate a counter-balance response.")
    assert(visual.movement_lateral > 0.9, "Rightward movement must select a right-footwork pose.")
    visual.set_movement_context(Vector3(-3.5, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), true, true)
    assert(visual.movement_lateral < -0.9, "Leftward movement must select the mirrored left-footwork pose.")
    assert(visual.movement_sprinting and visual.movement_has_ball, "Visual must retain sprint-dribble state.")
    visual.set_movement_context(Vector3(0.0, 0.0, 3.5), Vector3(0.0, 0.0, -1.0), false, false)
    assert(visual.movement_backward, "Movement opposite the facing direction must be identified as backward locomotion.")
    var backward_walk_candidates := visual._locomotion_candidates_for_state("walk_backwards")
    assert(backward_walk_candidates[0] == "Walk_Backwards" and backward_walk_candidates[backward_walk_candidates.size() - 1] == "Walk", "Backward walking must prefer a dedicated authored clip and only then fall back to the existing walk clip.")
    var backward_run_candidates := visual._locomotion_candidates_for_state("run_backwards")
    assert(backward_run_candidates[0] == "Run_Backwards" and backward_run_candidates[backward_run_candidates.size() - 1] == "Run", "Backward running must prefer a dedicated authored clip and only then fall back to the existing run clip.")

    driver.motion = ANIMATION_DRIVER.Motion.IDLE
    driver.set_motion_from_speed(1.95, false, false)
    assert(driver.motion == ANIMATION_DRIVER.Motion.WALK, "Low-speed movement must enter walk.")
    driver.set_motion_from_speed(2.1, false, false)
    assert(driver.motion == ANIMATION_DRIVER.Motion.WALK, "Walk must persist inside the transition deadband.")
    driver.set_motion_from_speed(2.3, false, false)
    assert(driver.motion == ANIMATION_DRIVER.Motion.RUN, "Run must begin above the walk hysteresis threshold.")
    driver.set_motion_from_speed(1.9, false, false)
    assert(driver.motion == ANIMATION_DRIVER.Motion.RUN, "Run must persist inside the transition deadband.")
    driver.set_motion_from_speed(1.7, false, false)
    assert(driver.motion == ANIMATION_DRIVER.Motion.WALK, "Walk must resume below the run hysteresis threshold.")
    driver.set_motion_from_speed(0.1, false, false)
    visual.set_movement_context(Vector3(-2.4, 0.0, 3.0), Vector3(0.0, 0.0, -1.0), false, false)
    assert(visual._backward_diagonal_action_name() == "Walk_Backwards_Left", "Backward-left diagonal movement must select the authored left cycle.")
    visual.set_movement_context(Vector3(2.4, 0.0, 3.0), Vector3(0.0, 0.0, -1.0), false, false)
    assert(visual._backward_diagonal_action_name() == "Walk_Backwards_Right", "Backward-right diagonal movement must select the authored right cycle.")
    visual.set_movement_context(Vector3(0.0, 0.0, 3.5), Vector3(0.0, 0.0, -1.0), false, false)
    assert(visual._backward_diagonal_action_name().is_empty(), "Straight backward movement must not be misclassified as a diagonal clip.")
    assert(visual.PACK05_ACTIONS.has("Walk_Backwards") and visual.PACK05_ACTIONS.has("Walk_Backwards_Left") and visual.PACK05_ACTIONS.has("Walk_Backwards_Right"), "Straight, left, and right authored backward GLB sources must be registered for runtime retarget.")

    assert(driver.motion == ANIMATION_DRIVER.Motion.IDLE, "Near-zero movement must return to idle.")
    driver.set_motion_from_speed(3.5, true, true)
    assert(driver.motion == ANIMATION_DRIVER.Motion.DRIBBLE, "Possession must retain the dribble loop while sprint is held.")

    var contact_events: Array[int] = []
    driver.action_contact.connect(func(action: int) -> void:
        contact_events.append(action)
    )
    driver.play_action(ANIMATION_DRIVER.Motion.SHOOT, 0.08, 0.04)
    driver.set_motion_from_speed(4.0, false, false)
    assert(driver.motion == ANIMATION_DRIVER.Motion.SHOOT, "Locomotion updates must not interrupt a football action.")
    driver._process(0.05)
    assert(contact_events.size() == 1 and contact_events[0] == ANIMATION_DRIVER.Motion.SHOOT, "Shot contact marker must emit once at the configured action time.")
    driver._process(0.04)
    assert(contact_events.size() == 1, "Shot contact marker must never emit twice.")
    assert(driver.motion == ANIMATION_DRIVER.Motion.IDLE, "Completed football action must release its animation lock.")

    # This is a headless SceneTree script. Free the temporary test nodes
    # synchronously so the test cannot wait indefinitely for a frame signal.
    visual.free()
    probe.free()
    actor.free()
    print("PLAYER MOTION CONTEXT PASS")
    quit(0)
