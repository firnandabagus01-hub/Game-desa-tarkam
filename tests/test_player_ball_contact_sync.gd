extends SceneTree

const MAIN_SCRIPT = preload("res://scripts/main.gd")
const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")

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
    assert(controller._queue_ball_contact(impulse, 0.18, "TEST PASS", ANIMATION_DRIVER.Motion.PASS), "A valid close-range contact must queue.")
    driver.play_action(ANIMATION_DRIVER.Motion.PASS, 0.42, 0.18)
    driver._process(0.18)

    assert(controller.pending_ball_contact_marker_fired, "Animation timeline must mark the contact before physics applies it.")
    assert(controller.pending_ball_contact_time > 0.0, "The pending impulse must wait for the physics tick.")
    controller._resolve_ball_contact(0.016)
    assert(controller.pending_ball_contact_time == 0.0, "Physics tick must resolve the pending ball impulse.")
    assert(controller.ball_last_touch_home, "Resolved player contact must update last-touch ownership.")
    assert(controller.game_message == "TEST PASS", "Resolved player contact must publish its gameplay label.")
    assert(not ball.sleeping, "Resolved ball contact must wake the ball.")

    driver._process(0.05)
    assert(controller.pending_ball_contact_time == 0.0, "A later animation frame must not apply the same pending contact twice.")

    var ai_actor := CharacterBody3D.new()
    root.add_child(ai_actor)
    var ai_driver = ANIMATION_DRIVER.new()
    ai_driver.name = "AnimationDriver"
    ai_actor.add_child(ai_driver)
    controller._connect_action_contact(ai_driver, ai_actor)

    ball.sleeping = true
    assert(controller._queue_ai_contact(ai_actor, Vector3(-5.0, 0.6, 0.0), ANIMATION_DRIVER.Motion.SHOOT, 0.62, 0.24, false), "AI shot contact must queue.")
    ai_driver._process(0.24)
    assert(bool(controller.pending_ai_contacts[ai_actor.get_instance_id()].get("marker_fired", false)), "AI action marker must be received.")
    controller._resolve_pending_ai_contacts(0.016)
    assert(controller.pending_ai_contacts.is_empty(), "AI shot contact must resolve on the physics tick.")
    assert(not controller.ball_last_touch_home, "AI shot contact must update last-touch team.")

    ball.sleeping = true
    assert(controller._queue_ai_contact(ai_actor, Vector3(2.0, 0.3, 0.0), ANIMATION_DRIVER.Motion.TACKLE, 0.42, 0.16, true), "AI tackle contact must queue.")
    ai_driver._process(0.16)
    controller._resolve_pending_ai_contacts(0.016)
    assert(controller.pending_ai_contacts.is_empty() and controller.ball_last_touch_home, "AI tackle contact must resolve once with the correct team.")

    controller.free()
    actor.free()
    ai_actor.free()
    ball.free()
    print("PLAYER AND AI BALL CONTACT SYNC PASS")
    quit(0)
