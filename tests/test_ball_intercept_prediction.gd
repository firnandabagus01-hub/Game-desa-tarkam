extends SceneTree

const BALL_INTERCEPT = preload("res://scripts/tarkam/gameplay/ball_intercept_prediction.gd")

func _initialize() -> void:
    var ground_result: Dictionary = BALL_INTERCEPT.predict_landing_position(
        Vector3(1.0, 0.11, 2.0),
        Vector3(4.0, 0.0, -3.0)
    )
    var ground_position: Vector3 = ground_result["position"]
    if bool(ground_result["airborne"]) or float(ground_result["time"]) != 0.0:
        push_error("TEST FAILED: grounded ball was incorrectly treated as an aerial delivery")
        quit(1)
        return
    if ground_position.distance_to(Vector3(1.0, 0.11, 2.0)) > 0.0001:
        push_error("TEST FAILED: ground-ball focus changed its current position")
        quit(1)
        return

    var aerial_result: Dictionary = BALL_INTERCEPT.predict_landing_position(
        Vector3(0.0, 3.0, 0.0),
        Vector3(2.0, 3.0, 5.0)
    )
    var aerial_position: Vector3 = aerial_result["position"]
    var aerial_time := float(aerial_result["time"])
    if not bool(aerial_result["airborne"]) or aerial_time < 0.8 or aerial_time > 1.3:
        push_error("TEST FAILED: aerial landing time did not solve the gravity arc")
        quit(1)
        return
    if absf(aerial_position.y - 0.11) > 0.001 or aerial_position.x <= 1.0 or aerial_position.z <= 2.0:
        push_error("TEST FAILED: aerial landing estimate omitted horizontal travel or ground height")
        quit(1)
        return

    var descending_result: Dictionary = BALL_INTERCEPT.predict_landing_position(
        Vector3(-2.0, 1.0, 4.0),
        Vector3(-1.5, -2.0, 2.0)
    )
    var descending_position: Vector3 = descending_result["position"]
    if not bool(descending_result["airborne"]) or float(descending_result["time"]) <= 0.0:
        push_error("TEST FAILED: descending ball did not produce a near-term landing estimate")
        quit(1)
        return
    if descending_position.x >= -2.0 or descending_position.z <= 4.0:
        push_error("TEST FAILED: descending landing estimate lost horizontal velocity direction")
        quit(1)
        return

    var low_rebound_result: Dictionary = BALL_INTERCEPT.predict_landing_position(
        Vector3(2.0, 0.24, -1.0),
        Vector3(1.2, 0.72, -0.8)
    )
    var low_rebound_position: Vector3 = low_rebound_result["position"]
    if not bool(low_rebound_result["airborne"]) or float(low_rebound_result["time"]) <= 0.05:
        push_error("TEST FAILED: low rebound hop was not recognized as an aerial second-ball contest")
        quit(1)
        return
    if low_rebound_position.x <= 2.0 or low_rebound_position.z >= -1.0:
        push_error("TEST FAILED: low rebound landing prediction lost horizontal travel")
        quit(1)
        return

    var low_descending_result: Dictionary = BALL_INTERCEPT.predict_landing_position(
        Vector3(-1.0, 0.28, 2.0),
        Vector3(-0.7, -0.55, 1.1)
    )
    if not bool(low_descending_result["airborne"]) or float(low_descending_result["time"]) <= 0.0:
        push_error("TEST FAILED: low descending rebound was not predicted before ground contact")
        quit(1)
        return

    var capped_result: Dictionary = BALL_INTERCEPT.predict_landing_position(
        Vector3(0.0, 12.0, 0.0),
        Vector3(1.0, 8.0, 0.0),
        9.8,
        0.5,
        0.75
    )
    if absf(float(capped_result["time"]) - 0.75) > 0.0001:
        push_error("TEST FAILED: aerial prediction exceeded its bounded chase horizon")
        quit(1)
        return

    print("PASS: ground-ball pursuit stays unchanged; rising, descending, and low rebound balls predict bounded landing zones with horizontal drag.")
    quit(0)
