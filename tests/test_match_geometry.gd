extends SceneTree

const GEOMETRY = preload("res://scripts/tarkam/gameplay/match_geometry.gd")

func _initialize() -> void:
    var before_goal_line := Vector3(0.0, 0.20, 21.11)
    var after_goal_line := Vector3(0.0, 0.20, 21.13)
    if GEOMETRY.has_fully_crossed_goal_line(before_goal_line) or not GEOMETRY.has_fully_crossed_goal_line(after_goal_line):
        push_error("TEST FAILED: goal line must require the whole ball to cross")
        quit(1)
        return
    if not GEOMETRY.has_fully_crossed_goal_line(Vector3(0.0, 0.20, -21.13)):
        push_error("TEST FAILED: opposite goal line crossing was not detected")
        quit(1)
        return
    if not GEOMETRY.is_inside_goal_frame(Vector3(3.27, 0.20, 21.2)):
        push_error("TEST FAILED: valid ball center inside goal frame was rejected")
        quit(1)
        return
    if GEOMETRY.is_inside_goal_frame(Vector3(3.28, 0.20, 21.2)) or GEOMETRY.is_inside_goal_frame(Vector3(0.0, 2.18, 21.2)) or GEOMETRY.is_inside_goal_frame(Vector3(0.0, 0.17, 21.2)):
        push_error("TEST FAILED: ball outside post/crossbar/ground clearance was counted as goal")
        quit(1)
        return
    if GEOMETRY.has_fully_crossed_touchline(Vector3(12.11, 0.20, 0.0)) or not GEOMETRY.has_fully_crossed_touchline(Vector3(12.13, 0.20, 0.0)):
        push_error("TEST FAILED: throw-in must require the whole ball to cross touchline")
        quit(1)
        return
    print("PASS: whole-ball goal, post/crossbar clearance and touchline geometry.")
    quit(0)
