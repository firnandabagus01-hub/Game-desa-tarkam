extends RefCounted

# Role policy is intentionally data-light: the current roster exposes broad
# position families, while the coordinator keeps each family tactically distinct.
static func attack_depth_scale(role: String) -> float:
    match role:
        "DF":
            return 0.68
        "FW":
            return 1.28
        _:
            return 1.0

static func attack_lane_scale(role: String) -> float:
    match role:
        "DF":
            return 0.22
        "FW":
            return 0.48
        _:
            return 0.36

static func defensive_cover_distance(role: String) -> float:
    match role:
        "DF":
            return 2.55
        "FW":
            return 1.45
        _:
            return 2.0

static func defensive_shift_scale(role: String) -> float:
    match role:
        "DF":
            return 0.20
        "FW":
            return 0.42
        _:
            return 0.30
