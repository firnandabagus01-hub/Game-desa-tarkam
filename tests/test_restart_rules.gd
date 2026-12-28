extends SceneTree

const RULES = preload("res://scripts/tarkam/gameplay/restart_rules.gd")

func _initialize() -> void:
    _run_tests()

func _expect_restart(result: Dictionary, kind: String, awarded_home: bool, expected_position: Vector3, label: String) -> bool:
    if result.get("kind") != kind:
        push_error("TEST FAILED: %s restart kind: %s" % [label, result.get("kind")])
        return false
    if bool(result.get("awarded_home")) != awarded_home:
        push_error("TEST FAILED: %s restart award: %s" % [label, result.get("awarded_home")])
        return false
    var actual_position: Vector3 = result.get("position", Vector3.ZERO)
    if not actual_position.is_equal_approx(expected_position):
        push_error("TEST FAILED: %s restart position: %s" % [label, actual_position])
        return false
    return true

func _run_tests() -> void:
    # Home attacks toward +Z: away-end and home-end outcomes.
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(5.0, 0.20, 22.0), 1.0, true), "TENDANGAN GAWANG", false, Vector3(0.0, 0.20, 16.0), "home last touch at away end"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(-5.0, 0.20, 22.0), 1.0, false), "TENDANGAN SUDUT", true, Vector3(-10.8, 0.20, 19.0), "away last touch at away end"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(5.0, 0.20, -22.0), 1.0, false), "TENDANGAN GAWANG", true, Vector3(0.0, 0.20, -16.0), "away last touch at home end"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(-5.0, 0.20, -22.0), 1.0, true), "TENDANGAN SUDUT", false, Vector3(-10.8, 0.20, -19.0), "home last touch at home end"):
        quit(1)
        return

    # After switching ends, all awards and restart positions must mirror.
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(5.0, 0.20, -22.0), -1.0, true), "TENDANGAN GAWANG", false, Vector3(0.0, 0.20, -16.0), "second-half home last touch at away end"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(-5.0, 0.20, -22.0), -1.0, false), "TENDANGAN SUDUT", true, Vector3(-10.8, 0.20, -19.0), "second-half away last touch at away end"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(5.0, 0.20, 22.0), -1.0, false), "TENDANGAN GAWANG", true, Vector3(0.0, 0.20, 16.0), "second-half away last touch at home end"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_goal_restart(Vector3(-5.0, 0.20, 22.0), -1.0, true), "TENDANGAN SUDUT", false, Vector3(-10.8, 0.20, 19.0), "second-half home last touch at home end"):
        quit(1)
        return

    # Throw-in award must reverse with the last touch; placement clamps to pitch.
    if not _expect_restart(RULES.resolve_throw_in(Vector3(13.0, 0.20, 25.0), true), "LEMPARAN KE DALAM", false, Vector3(11.35, 0.65, 19.5), "home last touch throw-in"):
        quit(1)
        return
    if not _expect_restart(RULES.resolve_throw_in(Vector3(-13.0, 0.20, -25.0), false), "LEMPARAN KE DALAM", true, Vector3(-11.35, 0.65, -19.5), "away last touch throw-in"):
        quit(1)
        return

    print("PASS: goal-kick, corner and throw-in awards and placements are mirrored across both halves.")
    quit(0)
