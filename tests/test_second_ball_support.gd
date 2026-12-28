extends SceneTree

const SUPPORT = preload("res://scripts/tarkam/gameplay/second_ball_support.gd")


func _initialize() -> void:
    var three_left := SUPPORT.get_lane_offset(0, 3)
    var three_center := SUPPORT.get_lane_offset(1, 3)
    var three_right := SUPPORT.get_lane_offset(2, 3)
    if not (three_left < three_center and three_center < three_right):
        push_error("TEST FAILED: three support runners did not receive distinct ordered lanes")
        quit(1)
        return
    if absf(three_left + three_right) > 0.0001 or absf(three_center) > 0.0001:
        push_error("TEST FAILED: support lanes were not centered around the landing zone")
        quit(1)
        return

    var four_left := SUPPORT.get_lane_offset(0, 4)
    var four_inner_left := SUPPORT.get_lane_offset(1, 4)
    var four_inner_right := SUPPORT.get_lane_offset(2, 4)
    var four_right := SUPPORT.get_lane_offset(3, 4)
    if not (four_left < four_inner_left and four_inner_left < four_inner_right and four_inner_right < four_right):
        push_error("TEST FAILED: four support runners collapsed into overlapping lanes")
        quit(1)
        return
    if absf(SUPPORT.get_lane_offset(0, 1)) > 0.0001:
        push_error("TEST FAILED: a single support runner was pushed away from the best central lane")
        quit(1)
        return
    if absf(SUPPORT.get_lane_offset(0, 0)) > 0.0001:
        push_error("TEST FAILED: empty support group produced a non-zero lane offset")
        quit(1)
        return

    print("PASS: second-ball support runners receive balanced, distinct lanes around the predicted landing zone.")
    quit(0)
