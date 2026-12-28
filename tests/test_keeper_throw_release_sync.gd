extends SceneTree

const MAIN_SCRIPT = preload("res://scripts/main.gd")
const DRIVER_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")

class VisualStub extends Node3D:
    var authored_clips: Array[String] = []

    func play_authored_action(clip_name: String, _duration: float) -> bool:
        authored_clips.append(clip_name)
        return true

    func set_action_pose(_action_id: int, _progress: float) -> void:
        pass

    func set_locomotion(_speed: float, _state: String = "") -> void:
        pass

    func set_motion_intensity(_amount: float) -> void:
        pass

    func set_movement_context(_velocity: Vector3, _facing: Vector3, _sprinting: bool, _has_ball: bool) -> void:
        pass

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KEEPER THROW RELEASE SYNC TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var game := Node3D.new()
    game.set_script(MAIN_SCRIPT)
    var ball := RigidBody3D.new()
    var keeper := CharacterBody3D.new()
    var driver: TarkamAnimationDriver = DRIVER_SCRIPT.new()
    driver.name = "AnimationDriver"
    var visual := VisualStub.new()
    root.add_child(ball)
    root.add_child(keeper)
    keeper.add_child(driver)
    keeper.add_child(visual)
    driver.set_visual(visual)
    ball.global_position = keeper.global_position + Vector3.UP * 0.8
    ball.linear_velocity = Vector3.ZERO
    game.set("ball", ball)
    game.set("home_team", [{"node": keeper}])
    game.set("away_team", [])
    game.call("_connect_action_contact", driver, keeper)

    game.call("_begin_keeper_possession", keeper, true)
    if not _expect(game.get("keeper_ball_carrier") == keeper and ball.freeze,
            "Keeper must securely hold the ball before starting distribution."):
        return

    game.call("_release_keeper_ball")
    await create_timer(0.05).timeout
    if not _expect(not game.get("pending_keeper_throw").is_empty(),
            "Throw request must wait for the authored animation release marker."):
        return
    if not _expect(game.get("keeper_ball_carrier") == keeper and ball.freeze,
            "Ball must remain attached to keeper hands during throw wind-up."):
        return
    print("KEEPER THROW DRIVER STATE: ", driver.motion, " processing=", driver.is_processing(), " in_tree=", driver.is_inside_tree())
    print("KEEPER THROW VISUAL CLIPS: ", visual.authored_clips)
    if not _expect(visual.authored_clips.has("Keeper_Overhand_Throw"),
            "Dedicated KinemIQ overhand throw clip must start on distribution."):
        return

    await create_timer(0.40).timeout
    if not _expect(ball.freeze and game.get("keeper_ball_carrier") == keeper,
            "Ball must remain held before the animation's release marker."):
        return
    await create_timer(0.32).timeout
    if not _expect(game.get("keeper_ball_carrier") == null and not ball.freeze,
            "Ball must be released exactly when the throw contact marker fires."):
        return
    if not _expect(ball.linear_velocity.length() > 0.1,
            "The synchronized release marker must apply the distribution impulse."):
        return

    game.free()
    ball.queue_free()
    keeper.queue_free()
    print("KEEPER THROW BALL HOLD AND ANIMATION-SYNCHRONIZED RELEASE PASS")
    quit(0)
