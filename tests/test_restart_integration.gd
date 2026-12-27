extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const BALL_PREDICTION = preload("res://scripts/tarkam/gameplay/ball_intercept_prediction.gd")
const AI_INTERCEPT = preload("res://scripts/tarkam/gameplay/ai_intercept_selection.gd")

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
    var surface_adjusted_expected := expected_position
    if surface_adjusted_expected.y <= 0.30:
        surface_adjusted_expected.y = main.village_environment.get_pitch_surface_height(surface_adjusted_expected.x, surface_adjusted_expected.z) + 0.12
    if not main.ball.global_position.is_equal_approx(surface_adjusted_expected):
        push_error("TEST FAILED: %s ball placement was %s; expected surface-resting position %s" % [label, main.ball.global_position, surface_adjusted_expected])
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
    var attack_sign := float(main.home_attack_sign) if awarded_home else -float(main.home_attack_sign)
    var expected_facing := Vector3(0.0, 0.0, attack_sign)
    if kind == "LEMPARAN KE DALAM":
        expected_facing = Vector3(-signf(expected_position.x) * 0.55, 0.0, attack_sign * 0.83)
    elif kind == "TENDANGAN SUDUT":
        expected_facing = Vector3(-signf(expected_position.x) * 0.62, 0.0, attack_sign * 0.78)
    expected_facing = expected_facing.normalized()
    var actual_facing: Vector3 = -main.restart_taker.global_transform.basis.z
    actual_facing.y = 0.0
    actual_facing = actual_facing.normalized()
    if actual_facing.dot(expected_facing) < 0.98:
        push_error("TEST FAILED: %s taker facing %s should aim toward %s" % [label, actual_facing, expected_facing])
        return false
    return true

func _prepare_next_restart(main: Node) -> void:
    main.restart_countdown = 0.0
    main.ball.freeze = false
    main.ball.linear_velocity = Vector3.ZERO
    main.ball.angular_velocity = Vector3.ZERO
    main.restart_type = ""
    main.restart_taker = null
    main.pending_ai_contacts.clear()
    main.pending_ball_contact_time = 0.0
    main.pending_ball_impulse = Vector3.ZERO
    main.pending_ball_contact_label = ""
    main.pending_ball_contact_actor_id = 0
    main.pending_ball_contact_action = TarkamAnimationDriver.Motion.PASS
    main.pending_ball_contact_marker_fired = false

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

    var corner_taker: CharacterBody3D = main.restart_taker
    main._finish_restart()
    var corner_pending: Dictionary = main.pending_ai_contacts.get(corner_taker.get_instance_id(), {})
    if corner_pending.is_empty() or int(corner_pending.get("action", -1)) != TarkamAnimationDriver.Motion.PASS or not bool(corner_pending.get("restart_delivery", false)) or not main.ball.freeze or main.match_flow.clock_running:
        push_error("TEST FAILED: away corner must queue a foot-kick action and hold the ball/clock until contact")
        main.queue_free()
        quit(1)
        return
    main._on_animation_action_contact(TarkamAnimationDriver.Motion.PASS, corner_taker)
    main._resolve_pending_ai_contacts(0.016)
    await physics_frame
    if main.ball.freeze or main.ball.linear_velocity.length() < 1.0 or not main.match_flow.clock_running:
        push_error("TEST FAILED: away corner contact must release the ball and resume the clock")
        main.queue_free()
        quit(1)
        return

    # Corner delivery can produce a low rebound. The receiving team must predict
    # its landing point and nominate the teammate with the shortest arrival time.
    main.ball.global_position = Vector3(0.6, 0.52, 1.8)
    main.ball.linear_velocity = Vector3(0.85, 0.72, 0.55)
    main.ball_last_touch_home = false
    var rebound_prediction: Dictionary = BALL_PREDICTION.predict_landing_position(
        main.ball.global_position, main.ball.linear_velocity
    )
    if not bool(rebound_prediction.get("airborne", false)):
        push_error("TEST FAILED: low corner rebound was not classified as an aerial second-ball")
        main.queue_free()
        quit(1)
        return
    var landing_focus: Vector3 = rebound_prediction["position"]
    var expected_chaser: CharacterBody3D
    var expected_arrival := INF
    for entry in main.away_team:
        var candidate: CharacterBody3D = entry["node"]
        if candidate.get_meta("keeper", false) or float(candidate.get_meta("fall_time", 0.0)) > 0.25:
            continue
        var to_landing := landing_focus - candidate.global_position
        to_landing.y = 0.0
        var arrival := AI_INTERCEPT.estimate_arrival_time(
            to_landing.length(), candidate.velocity, to_landing, 2.8
        )
        if arrival < expected_arrival:
            expected_arrival = arrival
            expected_chaser = candidate
    main.ai_chaser_ids.erase(0)
    main.move_ai(main.away_team, false, 0.016)
    if expected_chaser == null or int(main.ai_chaser_ids.get(0, 0)) != expected_chaser.get_instance_id():
        push_error("TEST FAILED: corner rebound did not assign the fastest eligible away teammate to the second ball")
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
    var goal_kick_taker: CharacterBody3D = main.restart_taker
    main._finish_restart()
    var goal_kick_pending: Dictionary = main.pending_ai_contacts.get(goal_kick_taker.get_instance_id(), {})
    if goal_kick_pending.is_empty() or int(goal_kick_pending.get("action", -1)) != TarkamAnimationDriver.Motion.SHOOT or not bool(goal_kick_pending.get("restart_delivery", false)) or not main.ball.freeze or main.match_flow.clock_running:
        push_error("TEST FAILED: away goal kick must queue a shot action and hold the ball/clock until contact")
        main.queue_free()
        quit(1)
        return
    main._on_animation_action_contact(TarkamAnimationDriver.Motion.SHOOT, goal_kick_taker)
    main._resolve_pending_ai_contacts(0.016)
    await physics_frame
    if main.ball.freeze or main.ball.linear_velocity.length() < 1.0 or not main.match_flow.clock_running:
        push_error("TEST FAILED: away goal-kick contact must release the ball and resume the clock")
        main.queue_free()
        quit(1)
        return

    _prepare_next_restart(main)
    # Touchline exit awards the throw-in to the team that did not touch last.
    main.ball.global_position = Vector3(13.0, 0.20, 5.0)
    main.ball_last_touch_home = true
    main.check_goal()
    if not _expect_integrated_restart(main, "LEMPARAN KE DALAM", false, Vector3(11.35, 0.65, 5.0), "away throw-in"):
        main.queue_free()
        quit(1)
        return
    var away_taker: CharacterBody3D = main.restart_taker
    main._finish_restart()
    var away_pending: Dictionary = main.pending_ai_contacts.get(away_taker.get_instance_id(), {})
    if away_pending.is_empty() or int(away_pending.get("action", -1)) != TarkamAnimationDriver.Motion.THROW_IN:
        push_error("TEST FAILED: away throw-in must queue an authored throw action for its AI taker")
        main.queue_free()
        quit(1)
        return
    var away_impulse: Vector3 = away_pending.get("impulse", Vector3.ZERO)
    if away_impulse.length() < 1.0 or not main.ball.freeze or main.match_flow.clock_running:
        push_error("TEST FAILED: away throw-in must hold the ball and pause the match clock until its authored release marker")
        main.queue_free()
        quit(1)
        return
    main._on_animation_action_contact(TarkamAnimationDriver.Motion.THROW_IN, away_taker)
    var marked_away_throw: Dictionary = main.pending_ai_contacts.get(away_taker.get_instance_id(), {})
    if not bool(marked_away_throw.get("marker_fired", false)):
        push_error("TEST FAILED: away throw-in action contact signal must mark the pending release")
        main.queue_free()
        quit(1)
        return
    main._resolve_pending_ai_contacts(0.016)
    await physics_frame
    if main.ball.freeze or main.ball.linear_velocity.length() < 1.0 or not main.match_flow.clock_running:
        push_error("TEST FAILED: away throw-in marker release state freeze=%s speed=%.3f clock=%s phase=%s pending=%d" % [main.ball.freeze, main.ball.linear_velocity.length(), main.match_flow.clock_running, main.match_flow.phase, main.pending_ai_contacts.size()])
        main.queue_free()
        quit(1)
        return

    _prepare_next_restart(main)
    # A home-awarded throw-in must use the player's authored action marker to release the ball.
    main.ball.global_position = Vector3(-13.0, 0.20, 7.0)
    main.ball_last_touch_home = false
    main.check_goal()
    if not _expect_integrated_restart(main, "LEMPARAN KE DALAM", true, Vector3(-11.35, 0.65, 7.0), "home throw-in"):
        main.queue_free()
        quit(1)
        return
    var home_taker: CharacterBody3D = main.restart_taker
    main._finish_restart()
    if int(main.pending_ball_contact_action) != TarkamAnimationDriver.Motion.THROW_IN or main.pending_ball_contact_time <= 0.0 or not main.ball.freeze or main.match_flow.clock_running:
        push_error("TEST FAILED: home throw-in must hold the ball and pause the match clock until the authored animation contact marker")
        main.queue_free()
        quit(1)
        return
    main._on_animation_action_contact(TarkamAnimationDriver.Motion.THROW_IN, home_taker)
    main._resolve_ball_contact(0.016)
    await physics_frame
    if main.ball.freeze or main.ball.linear_velocity.length() < 1.0 or not main.match_flow.clock_running:
        push_error("TEST FAILED: home throw-in marker must release the ball and resume the match clock")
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
    var home_corner_taker: CharacterBody3D = main.restart_taker
    main._finish_restart()
    if int(main.pending_ball_contact_action) != TarkamAnimationDriver.Motion.PASS or main.pending_ball_contact_time <= 0.0 or not main.ball.freeze or main.match_flow.clock_running:
        push_error("TEST FAILED: home corner must hold the ball and clock until the foot-kick contact marker")
        main.queue_free()
        quit(1)
        return
    main._on_animation_action_contact(TarkamAnimationDriver.Motion.PASS, home_corner_taker)
    main._resolve_ball_contact(0.016)
    await physics_frame
    if main.ball.freeze or main.ball.linear_velocity.length() < 1.0 or not main.match_flow.clock_running:
        push_error("TEST FAILED: home corner contact must release the ball and resume the clock")
        main.queue_free()
        quit(1)
        return

    _prepare_next_restart(main)
    # Second-half home-end miss after an away touch: home goal kick.
    main.ball.global_position = Vector3(4.0, 0.20, -22.0)
    main.ball_last_touch_home = false
    main.check_goal()
    if not _expect_integrated_restart(main, "TENDANGAN GAWANG", true, Vector3(0.0, 0.20, -16.0), "home goal kick"):
        main.queue_free()
        quit(1)
        return
    var home_goal_taker: CharacterBody3D = main.restart_taker
    main._finish_restart()
    if int(main.pending_ball_contact_action) != TarkamAnimationDriver.Motion.SHOOT or main.pending_ball_contact_time <= 0.0 or not main.ball.freeze or main.match_flow.clock_running:
        push_error("TEST FAILED: home goal kick must hold the ball and clock until the shot contact marker")
        main.queue_free()
        quit(1)
        return
    main._on_animation_action_contact(TarkamAnimationDriver.Motion.SHOOT, home_goal_taker)
    main._resolve_ball_contact(0.016)
    await physics_frame
    if main.ball.freeze or main.ball.linear_velocity.length() < 1.0 or not main.match_flow.clock_running:
        push_error("TEST FAILED: home goal-kick contact must release the ball and resume the clock")
        main.queue_free()
        quit(1)
        return

    main.queue_free()
    print("PASS: corners and goal kicks for both teams hold the ball and match clock until authored foot-kick contact; throw-ins retain marker-synchronized releases.")
    quit(0)
