extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
    call_deferred("_run_tests")

func _expect_integrated_restart(main: Node, kind: String, awarded_home: bool, expected_position: Vector3, label: String) -> bool:
    if str(main.restart_type) != kind:
        push_error("TEST FAILED: %s restart type was %s" % [label, main.restart_type])
        return false
    if bool(main.restart_team_home) != awarded_home:
        push_error("TEST FAILED: %s awarded team was %s" % [label, main.restart_team_home])
        return false
    if not main.ball.freeze:
        push_error("TEST FAILED: %s must freeze the ball during restart countdown" % label)
        return false
    if not main.ball.global_position.is_equal_approx(expected_position):
        push_error("TEST FAILED: %s ball placement was %s" % [label, main.ball.global_position])
        return false
    if not is_equal_approx(float(main.restart_countdown), 2.6):
        push_error("TEST FAILED: %s restart countdown did not start at 2.6 seconds" % label)
        return false
    if main.match_flow.clock_running:
        push_error("TEST FAILED: %s must pause the match clock" % label)
        return false
    if not is_instance_valid(main.restart_taker):
        push_error("TEST FAILED: %s must select a restart taker" % label)
        return false
    return true

func _prepare_next_restart(main: Node) -> void:
    main.restart_countdown = 0.0
    main.ball.freeze = false
    main.restart_type = ""
    main.restart_taker = null

func _run_tests() -> void:
    var main: Node = MAIN_SCENE.instantiate()
    root.add_child(main)
    await process_frame
    main.match_flow.start_match()

    # First-half home-end miss: the away team receives a corner.
    main.home_attack_sign = -1.0
    main.ball_last_touch_home = true
    main.ball.global_position = Vector3(4.0, 0.20, 22.0)
    main.check_goal()
    if not _expect_integrated_restart(main, "TENDANGAN SUDUT", false, Vector3(10.8, 0.20, 19.0), "first-half corner"):
        main.queue_free()
        quit(1)
        return

    # Repeated boundary checks must not restart or extend the active countdown.
    main.restart_countdown = 1.4
    main.check_goal()
    if not is_equal_approx(float(main.restart_countdown), 1.4):
        push_error("TEST FAILED: active restart countdown was unexpectedly reset")
        main.queue_free()
        quit(1)
        return

    _prepare_next_restart(main)
    # First-half away-end miss after a home touch: away goal kick.
    main.ball.global_position = Vector3(4.0, 0.20, -22.0)
    main.ball_last_touch_home = true
    main.check_goal()
    if not _expect_integrated_restart(main, "TENDANGAN GAWANG", false, Vector3(0.0, 0.20, -16.0), "first-half goal kick"):
        main.queue_free()
        quit(1)
        return

    _prepare_next_restart(main)
    # Touchline exit awards the throw-in to the team that did not touch last.
    main.ball.global_position = Vector3(13.0, 0.20, 25.0)
    main.ball_last_touch_home = true
    main.check_goal()
    if not _expect_integrated_restart(main, "LEMPARAN KE DALAM", false, Vector3(11.35, 0.65, 19.5), "throw-in"):
        main.queue_free()
        quit(1)
        return

    _prepare_next_restart(main)
    # Second-half direction switch mirrors the corner award and placement.
    main.home_attack_sign = 1.0
    main.ball.global_position = Vector3(-4.0, 0.20, 22.0)
    main.ball_last_touch_home = false
    main.check_goal()
    if not _expect_integrated_restart(main, "TENDANGAN SUDUT", true, Vector3(-10.8, 0.20, 19.0), "second-half corner"):
        main.queue_free()
        quit(1)
        return

    main.queue_free()
    print("PASS: match scene routes goal-line and touchline exits into frozen, clock-paused restarts with a selected taker.")
    quit(0)
