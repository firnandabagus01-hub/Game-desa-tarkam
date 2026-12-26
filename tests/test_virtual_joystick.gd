extends SceneTree

const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var joystick: Control = JOYSTICK_SCRIPT.new()
    joystick.position = Vector2(25, 120)
    joystick.size = Vector2(180, 180)
    root.add_child(joystick)
    await process_frame

    var latest_axis := [Vector2.ZERO]
    joystick.moved.connect(func(value: Vector2) -> void:
        latest_axis[0] = value
    )

    # Feed viewport-global events through the real GUI dispatcher. Godot must
    # convert them to Control-local coordinates exactly once before _gui_input.
    var center := joystick.size * 0.5
    var global_center := joystick.global_position + center
    var touch := InputEventScreenTouch.new()
    touch.index = 7
    touch.pressed = true
    touch.position = global_center + Vector2(0, -joystick.radius)
    root.push_input(touch)
    assert(latest_axis[0].y < -0.99 and absf(latest_axis[0].x) < 0.01,
        "Touch above the joystick center must produce upward input.")

    var directions := [
        Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
        Vector2(-1, -1).normalized(), Vector2(1, -1).normalized(),
        Vector2(-1, 1).normalized(), Vector2(1, 1).normalized()
    ]
    for direction in directions:
        var drag := InputEventScreenDrag.new()
        drag.index = 7
        drag.position = global_center + direction * joystick.radius
        root.push_input(drag)
        assert(latest_axis[0].dot(direction) > 0.99,
            "Joystick must preserve each cardinal and diagonal direction: %s got %s" % [direction, latest_axis[0]])

    # A second finger must not steal joystick ownership or release the first.
    var second_touch := InputEventScreenTouch.new()
    second_touch.index = 8
    second_touch.pressed = true
    second_touch.position = global_center + Vector2(0, joystick.radius)
    root.push_input(second_touch)
    assert(latest_axis[0].x > 0.70 and latest_axis[0].y > 0.70,
        "A second finger must not hijack the active joystick pointer.")
    var second_release := InputEventScreenTouch.new()
    second_release.index = 8
    second_release.pressed = false
    second_release.position = second_touch.position
    root.push_input(second_release)
    assert(latest_axis[0].x > 0.70 and latest_axis[0].y > 0.70,
        "Releasing a non-owner finger must not reset the joystick.")

    var release := InputEventScreenTouch.new()
    release.index = 7
    release.pressed = false
    release.position = global_center + Vector2(joystick.radius, 0)
    root.push_input(release)
    assert(latest_axis[0] == Vector2.ZERO, "Releasing the active finger must reset the joystick.")

    joystick.size = Vector2(150, 150)
    await process_frame
    assert(is_equal_approx(joystick.radius, 60.0),
        "Joystick movement radius must update when the HUD resizes the control.")

    center = joystick.size * 0.5
    global_center = joystick.global_position + center
    touch.position = global_center + Vector2(0, -joystick.radius)
    root.push_input(touch)
    assert(latest_axis[0].y < -0.99, "Joystick should accept a new owner after release and resize.")
    joystick.cancel_touch()
    assert(joystick.finger_id == -1 and latest_axis[0] == Vector2.ZERO,
        "Focus loss/pause cancellation must release pointer ownership and reset movement.")

    print("PASS: virtual joystick preserves 8-way local touch direction, resize, multi-touch ownership, release and focus cancellation.")
    quit()
