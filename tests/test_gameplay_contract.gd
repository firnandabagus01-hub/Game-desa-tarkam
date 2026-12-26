extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const VILLAGE_SCRIPT := preload("res://scripts/tarkam/world/village_environment.gd")

func _initialize() -> void:
    call_deferred("_run_contract_checks")

func _run_contract_checks() -> void:
    var game: Variant = MAIN_SCENE.instantiate()
    root.add_child(game)
    await process_frame
    await physics_frame

    if not is_instance_valid(game.player) or not is_instance_valid(game.ball) or not is_instance_valid(game.camera):
        push_error("TEST FAILED: match scene did not create player, ball and camera")
        quit(1)
        return

    if int(ProjectSettings.get_setting("display/window/handheld/orientation", -1)) != 0:
        push_error("TEST FAILED: Android orientation must be landscape")
        quit(1)
        return

    if not game.camera.current:
        push_error("TEST FAILED: gameplay camera is not current")
        quit(1)
        return

    if (game.ball.collision_mask & 2) == 0:
        push_error("TEST FAILED: ball collision mask does not include footballer bodies")
        quit(1)
        return

    var ball_shape := game.ball.get_node("CollisionShape3D").shape as SphereShape3D
    if ball_shape == null or absf(ball_shape.radius - 0.12) > 0.001:
        push_error("TEST FAILED: football collision radius is not 0.12m")
        quit(1)
        return

    if game.home_team.size() != 5 or game.away_team.size() != 5:
        push_error("TEST FAILED: match must create two five-player teams")
        quit(1)
        return

    var positions: Array[Vector3] = []
    for roster in [game.home_team, game.away_team]:
        for entry in roster:
            var actor: CharacterBody3D = entry["node"]
            if not is_instance_valid(actor) or actor.global_position.y < -0.01:
                push_error("TEST FAILED: a starting player is invalid or below the pitch")
                quit(1)
                return
            for previous in positions:
                if actor.global_position.distance_to(previous) < 1.0:
                    push_error("TEST FAILED: two starting players overlap")
                    quit(1)
                    return
            positions.append(actor.global_position)

    var has_village_environment := false
    for child in game.get_children():
        if child.get_script() == VILLAGE_SCRIPT:
            has_village_environment = true
            break
    if not has_village_environment:
        push_error("TEST FAILED: village pitch environment is missing")
        quit(1)
        return

    game.queue_free()
    await process_frame
    print("PASS: landscape, gameplay camera, ball/player collision, pitch scale, 5v5 formation and village environment.")
    quit(0)
