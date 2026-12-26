extends SceneTree

const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var joystick: Control = JOYSTICK_SCRIPT.new()
    joystick.position = Vector2(25, 500)
    joystick.size = Vector2(180, 180)
    root.add_child(joystick)
    await process_frame

    var latest_axis := [Vector2.ZERO]
    joystick.moved.connect(func(value: Vector2) -> void:
        latest_axis[0] = value
    )

    var center := joystick.position + joystick.size * 0.5
    var touch := InputEventScreenTouch.new()
    touch.index = 7
    touch.pressed = true
    touch.position = center + Vector2(0, -joystick.radius)
    joystick._gui_input(touch)
    assert(latest_axis[0].y < -0.99, "Touch above the joystick center must produce upward input.")

    var drag := InputEventScreenDrag.new()
    drag.index = 7
    drag.position = center + Vector2(joystick.radius, 0)
    joystick._gui_input(drag)
    assert(latest_axis[0].x > 0.99, "Dragging right must produce rightward input.")
    assert(absf(latest_axis[0].y) < 0.01, "Horizontal drag must not retain vertical input.")

    # A second finger must not steal joystick ownership or release the first finger.
    var second_touch := InputEventScreenTouch.new()
    second_touch.index = 8
    second_touch.pressed = true
    second_touch.position = center + Vector2(0, joystick.radius)
    joystick._gui_input(second_touch)
    assert(latest_axis[0].x > 0.99, "A second finger must not hijack the active joystick pointer.")
    var second_release := InputEventScreenTouch.new()
    second_release.index = 8
    second_release.pressed = false
    second_release.position = second_touch.position
    joystick._gui_input(second_release)
    assert(latest_axis[0].x > 0.99, "Releasing a non-owner finger must not reset the joystick.")

    var release := InputEventScreenTouch.new()
    release.index = 7
    release.pressed = false
    release.position = center + Vector2(joystick.radius, 0)
    joystick._gui_input(release)
    assert(latest_axis[0] == Vector2.ZERO, "Releasing the active finger must reset the joystick.")

    joystick._gui_input(touch)
    assert(latest_axis[0].y < -0.99, "Joystick should accept a new owner after release.")
    joystick.cancel_touch()
    assert(joystick.finger_id == -1 and latest_axis[0] == Vector2.ZERO,
        "Focus loss/pause cancellation must release pointer ownership and reset movement.")

    print("PASS: virtual joystick converts viewport touch coordinates, handles multi-touch ownership, release and focus cancellation.")
    quit()
