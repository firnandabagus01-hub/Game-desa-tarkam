extends SceneTree

const SKILL_CONTROLLER = preload("res://scripts/tarkam/gameplay/skill_controller.gd")
const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")
const SKILL_IDS := [
    "step_over", "body_feint", "roulette", "elastico", "rainbow_flick",
    "heel_flick", "nutmeg", "bicycle_kick", "power_shot"
]

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("SKILL CONTACT TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    for skill_id in SKILL_IDS:
        var actor := CharacterBody3D.new()
        var ball := RigidBody3D.new()
        var driver = ANIMATION_DRIVER.new()
        var skills = SKILL_CONTROLLER.new()
        actor.add_child(driver)
        root.add_child(actor)
        root.add_child(ball)
        root.add_child(skills)
        skills.configure(actor, ball, driver)

        ball.position = Vector3(0.0, 0.0, -1.0)
        # Match the production match ball mass from scripts/main.gd.
        ball.mass = 0.43
        ball.gravity_scale = 0.0
        if skill_id == "bicycle_kick":
            ball.position.y = 0.8
        ball.sleeping = true

        var opponent: CharacterBody3D
        if skill_id == "nutmeg":
            opponent = CharacterBody3D.new()
            opponent.position = Vector3(0.0, 0.0, -1.6)
            root.add_child(opponent)
            var nearby_opponents: Array[Node3D] = [opponent]
            skills.set_opponents(nearby_opponents)

        if not _expect(skills.request_skill(skill_id), "Skill %s must start with valid ball/opponent conditions." % skill_id):
            return

        var duration := float(skills.SKILLS[skill_id]["duration"])
        var contact_time := duration * 0.42
        driver._process(contact_time)
        if not _expect(skills.ball_action_contact_fired,
                "Skill %s must emit its animation contact marker." % skill_id):
            return
        skills._process(contact_time)
        if not _expect(skills.ball_action_ready and not skills.ball_action_applied,
                "Skill %s must queue contact before physics applies it." % skill_id):
            return
        if not _expect(ball.linear_velocity.length_squared() < 0.001,
                "Skill %s must not apply its ball impulse during render/update processing." % skill_id):
            return

        skills._physics_process(0.016)
        if not _expect(skills.ball_action_applied and not skills.ball_action_ready
                and skills.pending_ball_skill_id.is_empty(),
                "Skill %s must resolve and consume its queued action on the physics tick." % skill_id):
            return
        await physics_frame
        if not _expect(ball.linear_velocity.length_squared() > 0.001 and not ball.sleeping,
                "Skill %s must apply a non-zero impulse and wake the ball." % skill_id):
            return
        var forward_speed := ball.linear_velocity.dot(Vector3(0.0, 0.0, -1.0))
        if not _expect(forward_speed > 0.5,
                "Skill %s must move the ball into the player's forward lane." % skill_id):
            return
        if skill_id in ["rainbow_flick", "heel_flick", "bicycle_kick"]:
            if not _expect(ball.linear_velocity.y > 1.0,
                    "Aerial skill %s must lift the ball." % skill_id):
                return
        elif skill_id == "power_shot":
            if not _expect(ball.linear_velocity.y > 1.0 and ball.linear_velocity.y < 1.8,
                    "Power Shot vertical speed %.3f m/s is outside the measured controlled low-lift range (1.0–1.8 m/s)." % ball.linear_velocity.y):
                return
        elif skill_id != "nutmeg":
            if not _expect(ball.linear_velocity.y < 1.0,
                    "Ground skill %s must not accidentally launch the ball." % skill_id):
                return
        if skill_id == "power_shot":
            if not _expect(forward_speed > 8.0,
                    "Power Shot must retain its stronger forward impulse."):
                return
        if skill_id == "nutmeg":
            if not _expect(is_instance_valid(opponent)
                    and opponent.get_meta("fall_time", 0.0) > 0.0
                    and opponent.velocity.z < -0.1,
                    "Nutmeg must interact with the defender in the forward lane."):
                return

        # A subsequent physics tick must leave the consumed action untouched.
        # Velocity is deliberately not compared: normal rigid-body damping and
        # solver integration may change it even when no second impulse occurs.
        skills._physics_process(0.016)
        if not _expect(skills.ball_action_applied and not skills.ball_action_ready
                and skills.pending_ball_skill_id.is_empty(),
                "Skill %s must not queue or apply its ball action a second time." % skill_id):
            return

        skills.reset_state()
        if is_instance_valid(opponent):
            opponent.free()
        skills.free()
        actor.free()
        ball.free()

    # A ball that leaves contact range during the wind-up must not receive a
    # remote impulse when the queued physics event resolves.
    var missed_actor := CharacterBody3D.new()
    var missed_ball := RigidBody3D.new()
    var missed_driver = ANIMATION_DRIVER.new()
    var missed_skills = SKILL_CONTROLLER.new()
    missed_actor.add_child(missed_driver)
    root.add_child(missed_actor)
    root.add_child(missed_ball)
    root.add_child(missed_skills)
    missed_skills.configure(missed_actor, missed_ball, missed_driver)
    missed_ball.position = Vector3(0.0, 0.0, -1.0)
    missed_ball.mass = 0.43
    missed_ball.gravity_scale = 0.0
    missed_ball.sleeping = true
    if not _expect(missed_skills.request_skill("step_over"),
            "A nearby ball must allow the skill to begin before a missed contact scenario."):
        return
    var missed_contact_time := float(missed_skills.SKILLS["step_over"]["duration"]) * 0.42
    missed_driver._process(missed_contact_time)
    missed_skills._process(missed_contact_time)
    missed_ball.position = Vector3(0.0, 0.0, -2.5)
    missed_skills._physics_process(0.016)
    await physics_frame
    if not _expect(missed_skills.ball_action_applied
            and missed_ball.linear_velocity.length_squared() < 0.001,
            "A ball outside the 2.0 m contact radius must not receive a remote skill impulse."):
        return
    missed_skills.free()
    missed_actor.free()
    missed_ball.free()

    print("SKILL CONTACT MARKER PHYSICS SYNC PASS")
    print("ALL NINE SKILL CONTACT MARKERS AND PHYSICS IMPULSES PASS")
    quit(0)
