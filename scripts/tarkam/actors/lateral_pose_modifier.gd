extends SkeletonModifier3D
class_name TarkamLateralPoseModifier

var target_skeleton: Skeleton3D
var lateral_amount := 0.0
var locomotion_weight := 0.0
var target_bones: Dictionary = {}

func configure(target: Skeleton3D) -> void:
    target_skeleton = target
    target_bones.clear()
    if target_skeleton == null:
        return
    for bone_name in ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperArm", "RightUpperArm", "Spine"]:
        target_bones[bone_name] = target_skeleton.find_bone(bone_name)

func set_motion_context(lateral: float, weight: float) -> void:
    lateral_amount = clampf(lateral, -1.0, 1.0)
    locomotion_weight = clampf(weight, 0.0, 1.0)

func _process_modification() -> void:
    if target_skeleton == null or locomotion_weight <= 0.02:
        return
    var lateral_pose := lateral_amount * locomotion_weight
    _apply_bone_offset("LeftUpperLeg", Vector3.BACK, -lateral_pose * 0.12)
    _apply_bone_offset("RightUpperLeg", Vector3.BACK, lateral_pose * 0.12)
    _apply_bone_offset("LeftLowerLeg", Vector3.RIGHT, absf(lateral_pose) * 0.05)
    _apply_bone_offset("RightLowerLeg", Vector3.RIGHT, absf(lateral_pose) * 0.05)
    _apply_bone_offset("LeftUpperArm", Vector3.BACK, lateral_pose * 0.06)
    _apply_bone_offset("RightUpperArm", Vector3.BACK, -lateral_pose * 0.06)
    _apply_bone_offset("Spine", Vector3.UP, lateral_pose * 0.055)

func _apply_bone_offset(bone_name: String, axis: Vector3, angle: float) -> void:
    var bone_index := int(target_bones.get(bone_name, -1))
    if bone_index < 0:
        return
    var base_pose := target_skeleton.get_bone_pose_rotation(bone_index)
    target_skeleton.set_bone_pose_rotation(
        bone_index,
        base_pose * Quaternion(axis.normalized(), angle)
    )
