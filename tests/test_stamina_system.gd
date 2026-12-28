extends SceneTree

const STAMINA = preload("res://scripts/tarkam/gameplay/stamina_system.gd")

func _initialize() -> void:
    assert(STAMINA.can_sprint(100.0), "A fresh player must be able to sprint.")
    assert(STAMINA.can_sprint(15.0), "Sprint must remain available at the configured threshold.")
    assert(not STAMINA.can_sprint(14.9), "Sprint must be blocked below the stamina threshold.")

    var normal_sprint := STAMINA.advance(100.0, 2.0, true, true, false)
    assert(is_equal_approx(normal_sprint, 70.0), "Normal sprint must drain stamina at the expected rate.")

    var ball_sprint := STAMINA.advance(100.0, 2.0, true, true, true)
    assert(is_equal_approx(ball_sprint, 60.0), "Sprint while carrying the ball must cost more stamina.")

    var moving_recovery := STAMINA.advance(50.0, 2.0, false, true, false)
    assert(is_equal_approx(moving_recovery, 58.0), "Moving without sprint must recover stamina gradually.")

    var idle_recovery := STAMINA.advance(50.0, 2.0, false, false, false)
    assert(is_equal_approx(idle_recovery, 66.0), "Standing still must recover stamina faster than moving.")

    var exhausted := STAMINA.advance(100.0, 10.0, true, true, false)
    assert(is_equal_approx(exhausted, 0.0), "A long sprint must not drive stamina below zero.")

    var recovery_from_exhaustion := STAMINA.advance(0.0, 2.0, false, false, false)
    assert(is_equal_approx(recovery_from_exhaustion, 16.0), "An exhausted player must recover when resting.")

    var negative_delta := STAMINA.advance(45.0, -1.0, true, true, false)
    assert(is_equal_approx(negative_delta, 45.0), "Invalid negative frame time must not change stamina.")

    print("PASS: sprint drains stamina, ball-carry sprint costs more, and rest/movement recover at distinct rates.")
    quit(0)
