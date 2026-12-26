extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")
const MATCH_CONFIG = preload("res://scripts/tarkam/data/match_config.gd")

func _initialize() -> void:
    call_deferred("_run_contract")

func _run_contract() -> void:
    var game: Variant = MAIN_SCENE.instantiate()
    root.add_child(game)
    var menu_manager: Variant = game.get_node_or_null("MenuLayer/MenuManager")
    if menu_manager == null or menu_manager.team == null or menu_manager.team.players.size() != 5:
        push_error("TEST FAILED: main menu did not provide a five-player team")
        game.free()
        quit(1)
        return

    # Move the goalkeeper to roster slot five to verify that role, not array order,
    # determines the goalkeeper formation position.
    for profile in menu_manager.team.players:
        profile.position_name = "DF"
    menu_manager.team.players[4].position_name = "GK"
    var config: Variant = MATCH_CONFIG.new()
    game._on_match_requested(config)

    var goalkeeper_index := -1
    var goalkeeper_count := 0
    for i in range(game.home_team.size()):
        var actor: CharacterBody3D = game.home_team[i]["node"]
        if actor.get_meta("keeper", false):
            goalkeeper_index = i
            goalkeeper_count += 1
    if goalkeeper_count != 1 or goalkeeper_index != 4:
        push_error("TEST FAILED: saved goalkeeper role was not applied to the correct actor")
        game.free()
        quit(1)
        return

    var goalkeeper_entry: Dictionary = game.home_team[goalkeeper_index]
    var goalkeeper: CharacterBody3D = goalkeeper_entry["node"]
    if absf(goalkeeper.global_position.z - 16.0) > 0.01 or goalkeeper.global_position.distance_to(goalkeeper_entry["home"]) > 0.01:
        push_error("TEST FAILED: goalkeeper did not occupy the keeper formation slot")
        game.free()
        quit(1)
        return

    var first_half_home_z: float = goalkeeper_entry["home"].z
    game._switch_ends_for_second_half()
    if game.home_attack_sign != 1.0 or absf(goalkeeper_entry["home"].z + first_half_home_z) > 0.01:
        push_error("TEST FAILED: second half did not switch attacking ends and formation")
        game.free()
        quit(1)
        return

    game._restore_first_half_ends()
    if game.home_attack_sign != -1.0 or absf(goalkeeper_entry["home"].z - first_half_home_z) > 0.01:
        push_error("TEST FAILED: restoring first-half sides did not restore formation")
        game.free()
        quit(1)
        return

    game.free()
    print("PASS: saved goalkeeper role, formation slot, match start spawn and halftime side swap.")
    quit(0)
