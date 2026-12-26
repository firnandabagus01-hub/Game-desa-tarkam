extends Control

signal moved(value: Vector2)

var finger_id := -1
var axis := Vector2.ZERO
var knob := Vector2.ZERO
var radius := 68.0
var deadzone := 0.12

func _ready():
    custom_minimum_size = Vector2(180, 180)
    radius = minf(size.x, size.y) * 0.40
    mouse_filter = Control.MOUSE_FILTER_STOP
    focus_mode = Control.FOCUS_NONE
    queue_redraw()

func _gui_input(event):
    # Touch/mouse event positions are viewport-relative; convert them to this
    # joystick Control's local space before measuring from its center.
    var local_event: InputEvent = make_input_local(event)
    if local_event is InputEventScreenTouch:
        if local_event.pressed and finger_id == -1:
            finger_id = local_event.index
            update_axis(local_event.position)
        elif not local_event.pressed and local_event.index == finger_id:
            finger_id = -1
            reset_axis()
    elif local_event is InputEventScreenDrag and local_event.index == finger_id:
        update_axis(local_event.position)
    elif local_event is InputEventMouseButton and local_event.button_index == MOUSE_BUTTON_LEFT:
        if local_event.pressed:
            finger_id = 0
            update_axis(local_event.position)
        else:
            finger_id = -1
            reset_axis()
    elif local_event is InputEventMouseMotion and finger_id == 0:
        update_axis(local_event.position)

func update_axis(pos: Vector2):
    var center = size * 0.5
    var offset = pos - center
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

func reset_axis():
    axis = Vector2.ZERO
    knob = Vector2.ZERO
    moved.emit(axis)
    queue_redraw()

func _draw():
    var center = size * 0.5
    draw_circle(center, radius + 8, Color(0.05, 0.05, 0.05, 0.35))
    draw_circle(center, radius, Color(0.8, 0.85, 0.8, 0.22))
    draw_circle(center + knob, 34, Color(0.95, 0.95, 0.95, 0.75))
    draw_arc(center, radius, 0, TAU, 48, Color.WHITE, 2.0)

func cancel_touch() -> void:
    # Called on pause/focus loss when Android may not deliver a matching release.
    finger_id = -1
    reset_axis()
