extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const BODY_VARIANTS := [2, 3, 4, 5, 6]
const REQUIRED_HUMANOID_BONES := [
    "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
    "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg",
    "LeftFoot", "RightFoot"
]

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("GRAB3D VISUAL TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_variants")

func _run_variants() -> void:
    for body_variant in BODY_VARIANTS:
        var visual: TarkamPlayerVisual = VISUAL_SCRIPT.new()
        visual.set_appearance(1, Color("#1650dc"), Color("#263445"), 1, 0, body_variant, body_variant)
        root.add_child(visual)
        await process_frame
        await process_frame
        await process_frame

        if not _expect(visual.rigged_model_active, "Body variant %d must load as a rigged model." % body_variant):
            return
        if not _expect(visual.rigged_grab3d_body, "Body variant %d must use the Grab3D 24-bone path." % body_variant):
            return
        if not _expect(visual.rigged_skeleton != null and visual.rigged_skeleton.get_bone_count() == 24, "Body variant %d must retain its 24-bone source rig." % body_variant):
            return
        if visual.kinemiq_retarget_modifier == null:
            for bone_index in range(visual.rigged_skeleton.get_bone_count()):
                print("GRAB3D ORIGINAL BONE ", bone_index, ": ", visual.rigged_skeleton.get_bone_name(bone_index))
        if not _expect(visual.kinemiq_retarget_modifier != null, "Body variant %d must create the KinemIQ humanoid retarget modifier." % body_variant):
            return
        for bone_name in REQUIRED_HUMANOID_BONES:
            if not _expect(visual.rigged_skeleton.find_bone(bone_name) >= 0, "Body variant %d is missing humanoid bone %s." % [body_variant, bone_name]):
                return

        var mesh_instance_count := 0
        for mesh_node in visual.rigged_body.find_children("*", "", true, false):
            if mesh_node is MeshInstance3D:
                var mesh_instance := mesh_node as MeshInstance3D
                if mesh_instance.mesh != null:
                    mesh_instance_count += 1
                    print("GRAB3D MESH ", body_variant, " / ", mesh_instance.name, " / skin=", mesh_instance.skin, " / skeleton=", mesh_instance.skeleton)
        if not _expect(mesh_instance_count > 0, "Body variant %d must retain its original visible body/face geometry." % body_variant):
            return
        if not _expect(visual.current_head_variant_path.is_empty(), "Grab3D original face/hair must not be replaced by a Quaternius head."):
            return

        visual.set_locomotion(4.2, "run")
        await process_frame
        if not _expect(visual.rigged_animation_player != null and visual.rigged_animation_player.is_playing() and not visual.rigged_animation_name.is_empty(), "Body variant %d must play KinemIQ locomotion after retarget." % body_variant):
            return
        print("GRAB3D BODY VARIANT PASS: ", body_variant, " / ", visual.rigged_body.get_meta("source_path"))
        visual.queue_free()
        await process_frame

    print("GRAB3D YOUTH VISUAL RETARGET PASS")
    quit(0)
