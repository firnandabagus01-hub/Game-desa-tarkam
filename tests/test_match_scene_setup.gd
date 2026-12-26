extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")
const MATCH_CONFIG = preload("res://scripts/tarkam/data/match_config.gd")
const TEAM_DATA = preload("res://scripts/tarkam/data/team_data.gd")
const PLAYER_PROFILE = preload("res://scripts/tarkam/data/player_profile.gd")

func _initialize() -> void:
    call_deferred("_run_contract")

func _run_contract() -> void:
    var game: Variant = MAIN_SCENE.instantiate()
    root.add_child(game)
    var menu_manager: Variant = game.get_node_or_null("MenuLayer/MenuManager")
    if menu_manager == null:
        push_error("TEST FAILED: main menu manager is missing")
        game.free()
        quit(1)
        return
    # Use an isolated deterministic roster; the save-manager test may leave
    # an intentionally partial active team in the test user's data directory.
    var team: Variant = TEAM_DATA.new()
    team.team_name = "Audit Test FC"
    for i in range(5):
        var profile: Variant = PLAYER_PROFILE.new()
        profile.player_name = "Test Player %d" % (i + 1)
        profile.jersey_number = i + 1
        profile.position_name = "DF"
        team.players.append(profile)
    team.players[4].position_name = "GK"
    menu_manager.team = team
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

    if not game.ball.contact_monitor or game.ball.max_contacts_reported < 1:
        push_error("TEST FAILED: ball contact monitoring is not enabled")
        game.free()
        quit(1)
        return
    game.ball_last_touch_home = false
    game._on_ball_body_entered(game.home_team[0]["node"])
    if not game.ball_last_touch_home:
        push_error("TEST FAILED: physical home-player contact did not update last touch")
        game.free()
        quit(1)
        return
    game._on_ball_body_entered(game.away_team[0]["node"])
    if game.ball_last_touch_home:
        push_error("TEST FAILED: physical away-player contact did not update last touch")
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
    print("PASS: roster roles, formation spawn, physical last touch and halftime side swap.")
    quit(0)
