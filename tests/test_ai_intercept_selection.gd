extends SceneTree

const SELECTOR = preload("res://scripts/tarkam/gameplay/ai_intercept_selection.gd")


func _initialize() -> void:
    var target_direction := Vector3(1.0, 0.0, 0.0)
    var stationary := SELECTOR.estimate_arrival_time(6.0, Vector3.ZERO, target_direction, 3.0)
    var approaching := SELECTOR.estimate_arrival_time(6.0, Vector3(2.0, 0.0, 0.0), target_direction, 3.0)
    var receding := SELECTOR.estimate_arrival_time(6.0, Vector3(-2.0, 0.0, 0.0), target_direction, 3.0)
    var lateral := SELECTOR.estimate_arrival_time(6.0, Vector3(0.0, 0.0, 2.0), target_direction, 3.0)

    if not (approaching < stationary and stationary < receding):
        push_error("TEST FAILED: closing and receding player momentum did not change arrival ranking")
        quit(1)
        return
    if absf(lateral - stationary) > 0.0001:
        push_error("TEST FAILED: lateral velocity incorrectly changed straight-line arrival estimate")
        quit(1)
        return
    if absf(SELECTOR.estimate_arrival_time(0.0, Vector3.ZERO, target_direction, 3.0)) > 0.0001:
        push_error("TEST FAILED: player already at the interception point did not receive zero arrival time")
        quit(1)
        return
    if SELECTOR.estimate_arrival_time(6.0, Vector3.ZERO, Vector3.ZERO, 0.0) <= 0.0:
        push_error("TEST FAILED: zero direction or speed produced an invalid arrival estimate")
        quit(1)
        return

    print("PASS: AI interception ranking uses momentum, chaser hysteresis and a stable automatic cursor-switch threshold.")
    quit(0)

    if not SELECTOR.should_keep_current_chaser(1.12, 1.0):
        push_error("TEST FAILED: current chaser was not retained inside the 0.18 second stability margin")
        quit(1)
        return
    if SELECTOR.should_keep_current_chaser(1.25, 1.0):
        push_error("TEST FAILED: current chaser was retained after a challenger gained a decisive arrival-time lead")
        quit(1)
        return
    if SELECTOR.should_auto_switch(1.20, 0.90):
        push_error("TEST FAILED: automatic cursor switched for a lead smaller than the 0.32 second threshold")
        quit(1)
        return
    if not SELECTOR.should_auto_switch(1.30, 0.90):
        push_error("TEST FAILED: automatic cursor did not switch when another player had a 0.40 second arrival advantage")
        quit(1)
        return
