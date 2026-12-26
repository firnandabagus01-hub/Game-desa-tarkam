extends RefCounted
class_name TarkamMatchGeometry

const BALL_RADIUS := 0.11
const PITCH_HALF_WIDTH := 12.0
const GOAL_LINE_Z := 21.0
const GOAL_POST_CENTER_X := 3.5
const GOAL_POST_RADIUS := 0.105
const GOAL_CROSSBAR_CENTER_Y := 2.4
const GOAL_CROSSBAR_RADIUS := 0.105
const GOAL_CENTER_X_LIMIT := 3.28
const GOAL_CENTER_Y_MIN := 0.18
const GOAL_CENTER_Y_MAX := 2.18

static func has_fully_crossed_goal_line(ball_position: Vector3) -> bool:
    return absf(ball_position.z) > GOAL_LINE_Z + BALL_RADIUS

static func is_inside_goal_frame(ball_position: Vector3) -> bool:
    return absf(ball_position.x) <= GOAL_CENTER_X_LIMIT \
        and ball_position.y >= GOAL_CENTER_Y_MIN \
        and ball_position.y <= GOAL_CENTER_Y_MAX

static func has_fully_crossed_touchline(ball_position: Vector3) -> bool:
    return absf(ball_position.x) > PITCH_HALF_WIDTH + BALL_RADIUS
