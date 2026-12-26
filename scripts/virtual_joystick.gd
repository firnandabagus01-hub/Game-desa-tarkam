extends Control

signal moved(value: Vector2)

var finger_id := -1
var axis := Vector2.ZERO
var knob := Vector2.ZERO
var radius := 68.0
var deadzone := 0.12

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    focus_mode = Control.FOCUS_NONE
    _sync_geometry()

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED:
        _sync_geometry()

func _sync_geometry() -> void:
    # The HUD changes joystick size between portrait and landscape layouts.
    # Keep the active radius in sync instead of retaining the _ready() value.
    radius = maxf(1.0, minf(size.x, size.y) * 0.40)
    if knob.length() > radius:
        knob = knob.normalized() * radius
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    # Control._gui_input supplies pointer positions in this Control's local
    # coordinate space. make_input_local() here would transform them twice.
    if event is InputEventScreenTouch:
        if event.pressed and finger_id == -1:
            finger_id = event.index
            update_axis(event.position)
            accept_event()
        elif not event.pressed and event.index == finger_id:
            finger_id = -1
            reset_axis()
            accept_event()
    elif event is InputEventScreenDrag and event.index == finger_id:
        update_axis(event.position)
        accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and finger_id == -1:
            finger_id = 0
            update_axis(event.position)
            accept_event()
        elif not event.pressed and finger_id == 0:
            finger_id = -1
            reset_axis()
            accept_event()
    elif event is InputEventMouseMotion and finger_id == 0:
        update_axis(event.position)
        accept_event()

func handle_viewport_touch(event: InputEventScreenTouch) -> void:
    var local_position := get_global_transform_with_canvas().affine_inverse() * event.position
    if event.pressed and finger_id == -1:
        finger_id = event.index
        update_axis(local_position)
    elif not event.pressed and event.index == finger_id:
        finger_id = -1
        reset_axis()

func handle_viewport_drag(event: InputEventScreenDrag) -> void:
    if event.index != finger_id:
        return
    var local_position := get_global_transform_with_canvas().affine_inverse() * event.position
    update_axis(local_position)

func update_axis(pos: Vector2) -> void:
    var center := size * 0.5
    var offset := pos - center
    if offset.length() > radius:
        offset = offset.normalized() * radius
    knob = offset
    var normalized_offset: Vector2 = offset / maxf(radius, 1.0)
    var magnitude := normalized_offset.length()
    if magnitude <= deadzone:
        axis = Vector2.ZERO
    else:
        var remapped_strength := (magnitude - deadzone) / (1.0 - deadzone)
        axis = normalized_offset.normalized() * clampf(remapped_strength, 0.0, 1.0)
    moved.emit(axis)
    queue_redraw()

func reset_axis() -> void:
    axis = Vector2.ZERO
    knob = Vector2.ZERO
    moved.emit(axis)
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, radius + 8.0, Color(0.05, 0.05, 0.05, 0.35))
    draw_circle(center, radius, Color(0.8, 0.85, 0.8, 0.22))
    draw_circle(center + knob, 34.0, Color(0.95, 0.95, 0.95, 0.75))
    draw_arc(center, radius, 0.0, TAU, 48, Color.WHITE, 2.0)

func cancel_touch() -> void:
    # Android may not deliver a matching release after pause/focus loss.
    finger_id = -1
    reset_axis()
