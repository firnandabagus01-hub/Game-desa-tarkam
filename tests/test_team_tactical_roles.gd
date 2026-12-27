extends SceneTree

const ROLES = preload("res://scripts/tarkam/gameplay/team_tactical_roles.gd")

func _initialize() -> void:
    if not (ROLES.attack_depth_scale("DF") < ROLES.attack_depth_scale("MF") and ROLES.attack_depth_scale("MF") < ROLES.attack_depth_scale("FW")):
        push_error("TEST FAILED: defensive, midfield and forward roles do not preserve distinct attack depths")
        quit(1)
        return
    if not (ROLES.defensive_cover_distance("DF") > ROLES.defensive_cover_distance("MF") and ROLES.defensive_cover_distance("MF") > ROLES.defensive_cover_distance("FW")):
        push_error("TEST FAILED: defenders are not assigned deeper goal-side cover than midfielders and forwards")
        quit(1)
        return
    if not (ROLES.attack_lane_scale("DF") < ROLES.attack_lane_scale("MF") and ROLES.attack_lane_scale("MF") < ROLES.attack_lane_scale("FW")):
        push_error("TEST FAILED: role-specific attacking width does not progress from compact defense to wider forward lanes")
        quit(1)
        return
    if ROLES.attack_depth_scale("UNKNOWN") != 1.0 or ROLES.defensive_cover_distance("UNKNOWN") != 2.0:
        push_error("TEST FAILED: unknown roles do not safely fall back to balanced midfield behavior")
        quit(1)
        return
    print("PASS: team tactical roles preserve defensive depth, midfield balance, forward support and distinct lane widths.")
    quit(0)
