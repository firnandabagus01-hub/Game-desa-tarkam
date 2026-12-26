extends SceneTree

const SAVE_MANAGER = preload("res://scripts/tarkam/core/save_manager.gd")
const TEAM_DATA = preload("res://scripts/tarkam/data/team_data.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var team_a = TEAM_DATA.new()
    team_a.team_name = "Audit Team A"
    team_a.primary_color = Color.RED

    var team_b = TEAM_DATA.new()
    team_b.team_name = "Audit Team B"
    team_b.primary_color = Color.BLUE

    if not SAVE_MANAGER.save_team(team_a):
        push_error("TEST FAILED: saving team A")
        quit(1)
        return
    if not SAVE_MANAGER.save_team(team_b):
        push_error("TEST FAILED: saving team B")
        quit(1)
        return

    var loaded_a = SAVE_MANAGER.load_team("Audit Team A")
    if loaded_a == null or loaded_a.team_name != "Audit Team A" or loaded_a.primary_color != Color.RED:
        push_error("TEST FAILED: named lookup returned wrong team A")
        quit(1)
        return

    var loaded_b = SAVE_MANAGER.load_team("Audit Team B")
    if loaded_b == null or loaded_b.team_name != "Audit Team B" or loaded_b.primary_color != Color.BLUE:
        push_error("TEST FAILED: named lookup returned wrong team B")
        quit(1)
        return

    var active = SAVE_MANAGER.load_active_team()
    if active == null or active.team_name != "Audit Team B":
        push_error("TEST FAILED: active lookup did not return latest active team")
        quit(1)
        return

    print("PASS: named team saves are isolated; active team lookup is explicit.")
    quit(0)
