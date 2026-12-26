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

    controller.free()
    actor.free()
    ball.free()
    print("PLAYER BALL CONTACT SYNC PASS")
    quit(0)
