extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const BONE_NAMES := [
    "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg",
    "LeftFoot", "RightFoot", "LeftUpperArm", "RightUpperArm", "Spine", "Chest"
]

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("SKILL POSE TEST FAILED: " + message)
    quit(1)
    return false

func _signature(visual: TarkamPlayerVisual) -> PackedFloat32Array:
    var result := PackedFloat32Array()
    for bone_name in BONE_NAMES:
        var bone_index := visual.rigged_skeleton.find_bone(bone_name)
        if bone_index < 0:
            continue
        var rotation := visual.rigged_skeleton.get_bone_pose_rotation(bone_index).get_euler()
        result.append(rotation.x)
        result.append(rotation.y)
        result.append(rotation.z)
    return result

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var visual: TarkamPlayerVisual = VISUAL_SCRIPT.new()
    visual.set_appearance(2, Color("#1650dc"), Color("#263445"), 1, 0, 0, 0)
    root.add_child(visual)
    await process_frame
    await process_frame
    await process_frame
    if not _expect(visual.rigged_model_active and visual.rigged_skeleton != null, "Quaternius target visual must be ready."):
        return

    var signatures: Array[PackedFloat32Array] = []
    for variant in range(9):
        visual.set_action_pose(-1, 0.0)
        await process_frame
        visual.set_skill_pose(variant, 0.5)
        await process_frame
        var signature := _signature(visual)
        if not _expect(signature.size() == BONE_NAMES.size() * 3, "All humanoid pose bones must be available."):
            return
        for previous in signatures:
            var squared_distance := 0.0
            for index in range(signature.size()):
                squared_distance += pow(signature[index] - previous[index], 2.0)
            if not _expect(squared_distance > 0.0025, "Skill variant %d must have a distinct body pose." % variant):
                return
        signatures.append(signature)

    visual.queue_free()
    await process_frame
    print("NINE FOOTBALL SKILL POSES PASS")
    quit(0)
