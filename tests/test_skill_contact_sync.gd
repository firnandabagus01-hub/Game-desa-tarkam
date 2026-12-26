extends SceneTree

const SKILL_CONTROLLER = preload("res://scripts/tarkam/gameplay/skill_controller.gd")
const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("SKILL CONTACT TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var actor := CharacterBody3D.new()
    var ball := RigidBody3D.new()
    var driver = ANIMATION_DRIVER.new()
    var skills = SKILL_CONTROLLER.new()
    actor.add_child(driver)
    root.add_child(actor)
    ball.position = Vector3(0.0, 0.0, -1.0)
    root.add_child(ball)
    root.add_child(skills)
    skills.configure(actor, ball, driver)
    ball.sleeping = true

    if not _expect(skills.request_skill("power_shot"), "A valid power shot must start."):
        return
    var duration := float(skills.SKILLS["power_shot"]["duration"])
    var contact_time := duration * 0.42
    driver._process(contact_time)
    if not _expect(skills.ball_action_contact_fired, "Skill animation must emit its contact marker."):
        return
    skills._process(contact_time)
    if not _expect(skills.ball_action_ready and not skills.ball_action_applied, "Skill contact must queue before physics applies it."):
        return
    if not _expect(ball.linear_velocity.length_squared() < 0.001, "Ball must not receive the skill impulse in render/update processing."):
        return
    skills._physics_process(0.016)
    if not _expect(skills.ball_action_applied and not skills.ball_action_ready, "Skill impulse must resolve once on the physics tick."):
        return
    await physics_frame
    if not _expect(ball.linear_velocity.length_squared() > 0.001 and not ball.sleeping, "Physics tick must apply and wake the ball."):
        return

    skills.reset_state()
    skills.free()
    actor.free()
    ball.free()
    print("SKILL CONTACT MARKER PHYSICS SYNC PASS")
    quit(0)
