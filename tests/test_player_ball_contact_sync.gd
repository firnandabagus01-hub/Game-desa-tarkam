extends SceneTree

const MAIN_SCRIPT = preload("res://scripts/main.gd")
const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("PLAYER CONTACT TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    var controller = MAIN_SCRIPT.new()
    var actor := CharacterBody3D.new()
    var ball := RigidBody3D.new()
    root.add_child(actor)
    root.add_child(ball)

    var driver = ANIMATION_DRIVER.new()
    actor.add_child(driver)
    ball.sleeping = true
    controller.player = actor
    controller.ball = ball
    controller.player_animation = driver
    controller._connect_action_contact(driver, actor)

    var impulse := Vector3(6.0, 0.8, 0.0)
    if not _expect(controller._queue_ball_contact(impulse, 0.18, "TEST PASS", ANIMATION_DRIVER.Motion.PASS), "A valid close-range contact must queue."):
        return
    driver.play_action(ANIMATION_DRIVER.Motion.PASS, 0.42, 0.18)
    driver._process(0.18)

    if not _expect(controller.pending_ball_contact_marker_fired, "Animation timeline must mark the contact before physics applies it."):
        return
    if not _expect(controller.pending_ball_contact_time > 0.0, "The pending impulse must wait for the physics tick."):
        return
    controller._resolve_ball_contact(0.016)
    if not _expect(controller.pending_ball_contact_time == 0.0, "Physics tick must resolve the pending ball impulse."):
        return
    if not _expect(controller.game_message == "TEST PASS", "Resolved player contact must publish its gameplay label."):
        return
    if not _expect(not ball.sleeping, "Resolved player contact must wake the ball."):
        return

    driver._process(0.05)
    if not _expect(controller.pending_ball_contact_time == 0.0, "A later animation frame must not apply the same pending contact twice."):
        return

    var ai_actor := CharacterBody3D.new()
    root.add_child(ai_actor)
    var ai_driver = ANIMATION_DRIVER.new()
    ai_driver.name = "AnimationDriver"
    ai_actor.add_child(ai_driver)
    controller._connect_action_contact(ai_driver, ai_actor)

    ball.sleeping = true
    if not _expect(controller._queue_ai_contact(ai_actor, ai_driver, Vector3(-5.0, 0.6, 0.0), ANIMATION_DRIVER.Motion.SHOOT, 0.62, 0.24, false), "AI shot contact must queue."):
        return
    if not _expect(ai_driver.motion == ANIMATION_DRIVER.Motion.SHOOT and is_equal_approx(ai_driver.action_contact_time, 0.24), "AI shot action timeline must be configured."):
        return
    var ai_callback := Callable(controller, "_on_animation_action_contact").bind(ai_actor)
    if not _expect(ai_driver.action_contact.is_connected(ai_callback), "AI animation contact signal must be connected."):
        return
    if not _expect(not controller._queue_ball_contact(Vector3(1.0, 0.0, 0.0), 0.18, "BLOCKED", ANIMATION_DRIVER.Motion.PASS), "Player and AI contacts must not overlap."):
        return
    ai_driver._process(0.24)
    if not _expect(bool(controller.pending_ai_contacts[ai_actor.get_instance_id()].get("marker_fired", false)), "AI action marker must be received."):
        return
    controller._resolve_pending_ai_contacts(0.016)
    if not _expect(controller.pending_ai_contacts.is_empty(), "AI shot contact must resolve on the physics tick."):
        return
    if not _expect(not controller.ball_last_touch_home, "AI shot contact must update last-touch team."):
        return

    ball.sleeping = true
    if not _expect(controller._queue_ai_contact(ai_actor, ai_driver, Vector3(2.0, 0.3, 0.0), ANIMATION_DRIVER.Motion.TACKLE, 0.42, 0.16, true), "AI tackle contact must queue."):
        return
    ai_driver._process(0.16)
    controller._resolve_pending_ai_contacts(0.016)
    if not _expect(controller.pending_ai_contacts.is_empty() and controller.ball_last_touch_home, "AI tackle contact must resolve once with the correct team."):
        return

    controller.free()
    actor.free()
    ai_actor.free()
    ball.free()
    print("PLAYER AND AI BALL CONTACT SYNC PASS")
    quit(0)
