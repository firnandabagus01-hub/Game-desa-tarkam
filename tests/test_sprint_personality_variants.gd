extends SceneTree

const MODIFIER_SCRIPT = preload("res://scripts/tarkam/actors/lateral_pose_modifier.gd")
const BONE_NAMES := [
    "LeftUpperLeg", "RightUpperLeg", "LeftUpperArm", "RightUpperArm",
    "LeftLowerArm", "RightLowerArm", "Spine", "UpperChest", "Head", "Neck"
]

func _initialize() -> void:
    var skeleton := Skeleton3D.new()
    for bone_name in BONE_NAMES:
        skeleton.add_bone(bone_name)

    var modifier = MODIFIER_SCRIPT.new()
    modifier.configure(skeleton)
    var poses: Array[Dictionary] = []

    for style_index in range(6):
        for bone_index in range(skeleton.get_bone_count()):
            skeleton.set_bone_pose_rotation(bone_index, Quaternion.IDENTITY)
        modifier.set_motion_context(0.0, 1.0, 0.23, true, style_index, false, 0.0)
        modifier.call("_process_modification")
        var pose: Dictionary = {}
        for bone_name in BONE_NAMES:
            var bone_index := skeleton.find_bone(bone_name)
            pose[bone_name] = skeleton.get_bone_pose_rotation(bone_index)
        poses.append(pose)

    for first_style in range(6):
        for second_style in range(first_style + 1, 6):
            var difference := 0.0
            for bone_name in BONE_NAMES:
                var first_rotation: Quaternion = poses[first_style][bone_name]
                var second_rotation: Quaternion = poses[second_style][bone_name]
                difference += first_rotation.angle_to(second_rotation)
            assert(difference > 0.01, "Every roster sprint personality must produce a distinct skeletal pose.")
    assert(modifier.run_style == 5, "Roster sprint style index must cover all six personalities.")
    skeleton.free()
    modifier.free()
    print("SIX DISTINCT ROSTER SPRINT PERSONALITIES PASS")
    quit(0)
