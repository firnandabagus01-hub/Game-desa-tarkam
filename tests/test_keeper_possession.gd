extends SceneTree

const MAIN_SCRIPT = preload("res://scripts/main.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KEEPER POSSESSION TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var game := Node3D.new()
    game.set_script(MAIN_SCRIPT)
    var ball := RigidBody3D.new()
    var keeper := CharacterBody3D.new()
    root.add_child(ball)
    root.add_child(keeper)
    ball.global_position = keeper.global_position + Vector3.UP * 0.8
    ball.linear_velocity = Vector3(2.0, 0.0, 0.0)
    keeper.velocity = Vector3(3.0, 0.0, -2.0)
    game.set("ball", ball)
    game.set("home_team", [{"node": keeper}])
    game.set("away_team", [])

    game.call("_begin_keeper_possession", keeper, true)
    if not _expect(game.get("keeper_ball_carrier") == keeper, "A valid low-speed catch must assign the keeper as ball owner."):
        return
    if not _expect(is_zero_approx(keeper.velocity.x) and is_zero_approx(keeper.velocity.z), "Securing the ball must cancel horizontal approach momentum so the keeper does not drift during the hold."):
        return
    if not _expect(ball.freeze, "A secured ball must leave free rigid-body simulation."):
        return
    if not _expect(ball.linear_velocity.is_zero_approx(), "A secured ball must stop its incoming velocity."):
        return

    keeper.global_position.x += 1.0
    game.call("_position_ball_at_keeper_hands")
    if not _expect(ball.global_position.distance_to(keeper.global_position) < 1.5, "The held ball must follow the keeper's hand anchor."):
        return

    game.call("_release_keeper_ball")
    await physics_frame
    if not _expect(game.get("keeper_ball_carrier") == null, "Release must clear keeper ownership."):
        return
    if not _expect(not ball.freeze, "Release must restore free ball simulation."):
        return
    if not _expect(ball.linear_velocity.length() > 0.1, "Release must distribute the ball with an impulse."):
        return
    if not _expect(game.get("ball_last_touch_home") == true, "Release must preserve the correct last-touch team."):
        return

    game.call("_begin_keeper_possession", keeper, true)
    game.call("_clear_keeper_possession")
    if not _expect(game.get("keeper_ball_carrier") == null and not ball.freeze, "Restart cleanup must release held-ball state."):
        return

    game.free()
    ball.queue_free()
    keeper.queue_free()
    print("KEEPER CATCH HOLD RELEASE AND RESET PASS")
    quit(0)
