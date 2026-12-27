extends RefCounted

const BALL_RADIUS := 0.11
const AIRBORNE_HEIGHT_THRESHOLD := 0.08
const VERTICAL_SPEED_THRESHOLD := 0.45
const DEFAULT_GRAVITY := 9.8
const DEFAULT_DRAG := 0.5
const MAX_PREDICTION_TIME := 1.35


static func predict_landing_position(
        ball_position: Vector3,
        ball_velocity: Vector3,
        gravity: float = DEFAULT_GRAVITY,
        drag: float = DEFAULT_DRAG,
        max_time: float = MAX_PREDICTION_TIME
    ) -> Dictionary:
    var result_position := Vector3(ball_position.x, BALL_RADIUS, ball_position.z)
    var airborne := ball_position.y > BALL_RADIUS + AIRBORNE_HEIGHT_THRESHOLD or absf(ball_velocity.y) > VERTICAL_SPEED_THRESHOLD
    if not airborne or gravity <= 0.0 or max_time <= 0.0:
        return {"position": result_position, "time": 0.0, "airborne": false}

    var height := maxf(0.0, ball_position.y - BALL_RADIUS)
    var discriminant := ball_velocity.y * ball_velocity.y + 2.0 * gravity * height
    var landing_time := (ball_velocity.y + sqrt(discriminant)) / gravity
    landing_time = clampf(landing_time, 0.0, max_time)

    var horizontal_factor := landing_time
    if drag > 0.0001:
        horizontal_factor = (1.0 - exp(-drag * landing_time)) / drag
    result_position.x += ball_velocity.x * horizontal_factor
    result_position.z += ball_velocity.z * horizontal_factor
    return {
        "position": result_position,
        "time": landing_time,
        "airborne": landing_time > 0.0
    }
