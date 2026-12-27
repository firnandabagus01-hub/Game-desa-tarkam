extends RefCounted
class_name TarkamRestartRules

const TOUCHLINE_X := 11.35
const TOUCHLINE_Z_LIMIT := 19.5
const GOAL_KICK_Z := 16.0
const CORNER_X := 10.8
const CORNER_Z := 19.0

static func resolve_goal_restart(ball_position: Vector3, home_attack_sign: float, last_touch_home: bool) -> Dictionary:
    var crossed_away_end := ball_position.z * home_attack_sign > 0.0
    var awarded_home: bool
    var kind: String
    var restart_position: Vector3
    if crossed_away_end:
        if last_touch_home:
            kind = "TENDANGAN GAWANG"
            awarded_home = false
            restart_position = Vector3(0.0, 0.20, home_attack_sign * GOAL_KICK_Z)
        else:
            kind = "TENDANGAN SUDUT"
            awarded_home = true
            restart_position = Vector3(signf(ball_position.x) * CORNER_X, 0.20, home_attack_sign * CORNER_Z)
    else:
        if not last_touch_home:
            kind = "TENDANGAN GAWANG"
            awarded_home = true
            restart_position = Vector3(0.0, 0.20, -home_attack_sign * GOAL_KICK_Z)
        else:
            kind = "TENDANGAN SUDUT"
            awarded_home = false
            restart_position = Vector3(signf(ball_position.x) * CORNER_X, 0.20, -home_attack_sign * CORNER_Z)
    return {"kind": kind, "awarded_home": awarded_home, "position": restart_position}

static func resolve_throw_in(ball_position: Vector3, last_touch_home: bool) -> Dictionary:
    var restart_z := clampf(ball_position.z, -TOUCHLINE_Z_LIMIT, TOUCHLINE_Z_LIMIT)
    var restart_x := signf(ball_position.x) * TOUCHLINE_X
    return {
        "kind": "LEMPARAN KE DALAM",
        "awarded_home": not last_touch_home,
        "position": Vector3(restart_x, 0.65, restart_z)
    }
