extends RefCounted

static func _role(role: String) -> String:
    return role.strip_edges().to_upper()

static func attack_depth_scale(role: String) -> float:
    match _role(role):
        "CB":
            return 0.58
        "FB", "LB", "RB", "LWB", "RWB":
            return 0.78
        "CDM", "DM":
            return 0.82
        "CAM", "AM":
            return 1.14
        "LW", "RW":
            return 1.22
        "ST", "CF", "SS":
            return 1.42
        "DF":
            return 0.68
        "FW":
            return 1.28
        _:
            return 1.0

static func attack_lane_scale(role: String) -> float:
    match _role(role):
        "CB":
            return 0.18
        "FB", "LB", "RB", "LWB", "RWB":
            return 0.55
        "CDM", "DM":
            return 0.25
        "CAM", "AM":
            return 0.48
        "LW", "RW":
            return 0.70
        "ST", "CF", "SS":
            return 0.18
        "DF":
            return 0.22
        "FW":
            return 0.48
        _:
            return 0.36

static func defensive_cover_distance(role: String) -> float:
    match _role(role):
        "CB":
            return 2.8
        "FB", "LB", "RB", "LWB", "RWB":
            return 2.55
        "CDM", "DM":
            return 2.25
        "CAM", "AM":
            return 1.75
        "LW", "RW":
            return 1.55
        "ST", "CF", "SS":
            return 1.35
        "DF":
            return 2.55
        "FW":
            return 1.45
        _:
            return 2.0

static func defensive_shift_scale(role: String) -> float:
    match _role(role):
        "CB":
            return 0.15
        "FB", "LB", "RB", "LWB", "RWB":
            return 0.58
        "CDM", "DM":
            return 0.25
        "CAM", "AM":
            return 0.42
        "LW", "RW":
            return 0.55
        "ST", "CF", "SS":
            return 0.25
        "DF":
            return 0.20
        "FW":
            return 0.42
        _:
            return 0.30

static func striker_run_progress(ball_progress: float, last_defender_progress: float) -> float:
    # Offer a run behind the defensive line while keeping it a short, readable
    # distance ahead of the ball carrier for a playable through pass.
    return clampf(last_defender_progress + 0.8, ball_progress + 1.2, ball_progress + 3.5)

static func choose_open_channel(
        ball_x: float,
        target_progress: float,
        attack_sign: float,
        opponent_positions: Array[Vector3],
        channel_width: float = 2.0
    ) -> float:
    var target_z := target_progress * attack_sign
    var left_probe := Vector3(ball_x - channel_width, 0.08, target_z)
    var right_probe := Vector3(ball_x + channel_width, 0.08, target_z)
    var left_clearance := INF
    var right_clearance := INF
    for opponent_position in opponent_positions:
        left_clearance = minf(left_clearance, left_probe.distance_to(opponent_position))
        right_clearance = minf(right_clearance, right_probe.distance_to(opponent_position))
    if is_equal_approx(left_clearance, right_clearance):
        return -channel_width if ball_x >= 0.0 else channel_width
    return -channel_width if left_clearance > right_clearance else channel_width
