extends SceneTree

const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")

func _initialize() -> void:
    call_deferred("_run_test")

func _fail(message: String) -> void:
    push_error("TEST FAILED: " + message)
    quit(1)

func _run_test() -> void:
    create_timer(20.0).timeout.connect(func() -> void:
        _fail("virtual joystick input test timed out")
    )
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
    root.push_input(touch, true)
    if not (latest_axis[0].y < -0.99 and absf(latest_axis[0].x) < 0.01):
        _fail("viewport touch above joystick center did not produce upward input; got %s" % latest_axis[0])
        return

    var directions := [
        Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
        Vector2(-1, -1).normalized(), Vector2(1, -1).normalized(),
        Vector2(-1, 1).normalized(), Vector2(1, 1).normalized()
    ]
    for direction in directions:
        var drag := InputEventScreenDrag.new()
        drag.index = 7
        drag.position = global_center + direction * joystick.radius
        root.push_input(drag, true)
        if latest_axis[0].dot(direction) <= 0.99:
            _fail("joystick direction mismatch: expected %s got %s" % [direction, latest_axis[0]])
            return

    # A second finger must not steal joystick ownership or release the first.
    var second_touch := InputEventScreenTouch.new()
    second_touch.index = 8
    second_touch.pressed = true
    second_touch.position = global_center + Vector2(0, joystick.radius)
    root.push_input(second_touch, true)
    if not (latest_axis[0].x > 0.70 and latest_axis[0].y > 0.70):
        _fail("second finger hijacked active joystick pointer")
        return
    var second_release := InputEventScreenTouch.new()
    second_release.index = 8
    second_release.pressed = false
    second_release.position = second_touch.position
    root.push_input(second_release, true)
    if not (latest_axis[0].x > 0.70 and latest_axis[0].y > 0.70):
        _fail("releasing non-owner finger reset joystick")
        return

    var release := InputEventScreenTouch.new()
    release.index = 7
    release.pressed = false
    release.position = global_center + Vector2(joystick.radius, 0)
    root.push_input(release, true)
    if latest_axis[0] != Vector2.ZERO:
        _fail("releasing active finger did not reset joystick")
        return

    joystick.size = Vector2(150, 150)
    await process_frame
    if not is_equal_approx(joystick.radius, 60.0):
        _fail("joystick radius did not update after resize: %s" % joystick.radius)
        return

    center = joystick.size * 0.5
    global_center = joystick.global_position + center
    touch.position = global_center + Vector2(0, -joystick.radius)
    root.push_input(touch, true)
    if latest_axis[0].y >= -0.99:
        _fail("joystick did not accept a new owner after release and resize")
        return
    joystick.cancel_touch()
    if joystick.finger_id != -1 or latest_axis[0] != Vector2.ZERO:
        _fail("focus cancellation did not release pointer ownership and reset movement")
        return

    print("PASS: virtual joystick converts viewport touch coordinates; preserves 8-way direction, resize, multi-touch ownership, release and focus cancellation.")
    quit()
