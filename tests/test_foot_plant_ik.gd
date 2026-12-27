extends SceneTree

const MODIFIER_SCRIPT = preload("res://scripts/tarkam/actors/lateral_pose_modifier.gd")

func _initialize() -> void:
    var hip := Vector3(0.0, 1.0, 0.0)
    var knee := Vector3(0.35, 0.5, 0.0)
    var ankle_target := Vector3(0.2, 0.05, 0.35)
    var upper_length := hip.distance_to(knee)
    var lower_length := 0.58
    var solved_knee: Vector3 = MODIFIER_SCRIPT.solve_two_bone_knee(hip, knee, ankle_target, upper_length, lower_length)
    assert(is_equal_approx(solved_knee.distance_to(hip), upper_length), "IK must preserve upper-leg length.")
    assert(is_equal_approx(solved_knee.distance_to(ankle_target), lower_length), "IK must preserve lower-leg length.")
    var unreachable := Vector3(0.0, -4.0, 0.0)
    var clamped_target: Vector3 = MODIFIER_SCRIPT.clamp_two_bone_target(hip, unreachable, upper_length, lower_length)
    var clamped_knee: Vector3 = MODIFIER_SCRIPT.solve_two_bone_knee(hip, knee, clamped_target, upper_length, lower_length)
    assert(is_equal_approx(clamped_knee.distance_to(hip), upper_length), "Unreachable targets must preserve upper-leg length.")
    assert(is_equal_approx(clamped_knee.distance_to(clamped_target), lower_length), "Unreachable targets must clamp the ankle target before solving.")
    print("TWO BONE FOOT IK GEOMETRY PASS")
    quit(0)
