extends SceneTree

const MAIN_SCRIPT = preload("res://scripts/main.gd")

func _initialize() -> void:
    var controller = MAIN_SCRIPT.new()

    var normal := controller._accelerate_horizontal(
        Vector3.ZERO, Vector3(5.0, 0.0, 0.0), 0.1,
        15.0, 11.5, 21.0, 19.0, false
    )
    assert(is_equal_approx(normal.x, 1.5), "Normal acceleration must ramp by the configured rate.")

    var sprint := controller._accelerate_horizontal(
        Vector3.ZERO, Vector3(8.0, 0.0, 0.0), 0.1,
        15.0, 11.5, 21.0, 19.0, true
    )
    assert(is_equal_approx(sprint.x, 1.15), "Sprint acceleration must use its smoother configured ramp.")

    var braking := controller._accelerate_horizontal(
        Vector3(8.0, 0.0, 0.0), Vector3.ZERO, 0.1,
        15.0, 11.5, 21.0, 19.0, false
    )
    assert(is_equal_approx(braking.x, 5.9), "No-input movement must use the stronger braking rate.")

    var reversing := controller._accelerate_horizontal(
        Vector3(5.0, 0.0, 0.0), Vector3(-5.0, 0.0, 0.0), 0.1,
        15.0, 11.5, 21.0, 19.0, false
    )
    assert(is_equal_approx(reversing.x, 3.1), "A full direction reversal must use the reversal response.")

    var turning := controller._accelerate_horizontal(
        Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, -5.0), 0.1,
        15.0, 11.5, 21.0, 19.0, false
    )
    assert(is_equal_approx(Vector3(5.0, 0.0, 0.0).distance_to(turning), 1.5), "Diagonal direction changes must preserve the acceleration magnitude.")
    assert(is_zero_approx(turning.y), "Horizontal locomotion solver must not inject vertical velocity.")

    controller.free()
    print("PLAYER ACCELERATION SOLVER PASS")
    quit(0)
