extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KEEPER THROW RETARGET TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var visual: TarkamPlayerVisual = VISUAL_SCRIPT.new()
    root.add_child(visual)
    await process_frame
    if not _expect(visual.rigged_model_active, "Representative Quaternius target body must load."):
        return
    if not _expect(is_instance_valid(visual.kinemiq_retarget_modifier) and is_instance_valid(visual.rigged_skeleton),
            "Existing KinemIQ target retarget rig must be ready before keeper throw."):
        return
    var original_parent := visual.rigged_skeleton.get_parent()
    if not _expect(visual.play_authored_action("Keeper_Overhand_Throw", 1.30),
            "Native CC0 keeper throw GLB must load and retarget onto the player skeleton."):
        return
    if not _expect(visual.pack05_current_action_name == "Keeper_Overhand_Throw",
            "Dedicated keeper throw must be the active authored action."):
        return
    if not _expect(is_instance_valid(visual.pack05_source_player) and visual.pack05_source_player.is_playing(),
            "Imported GLB AnimationPlayer must be playing the authored throw clip."):
        return
    if not _expect(visual.rigged_skeleton.get_parent() == visual.pack05_retarget_modifier,
            "Target player skeleton must be driven by the keeper throw Humanoid retarget modifier."):
        return
    if not _expect(visual.pack05_source_skeleton.find_bone("RightHand") >= 0,
            "Source hand bone must be renamed to the Humanoid RightHand profile."):
        return
    var selected := str(visual.pack05_source_player.get_animation_list()[0])
    var animation := visual.pack05_source_player.get_animation(selected)
    var found_right_hand_track := false
    for track_index in range(animation.get_track_count()):
        var path: NodePath = animation.track_get_path(track_index)
        if path.get_subname_count() == 1 and str(path.get_subname(0)) == "RightHand":
            found_right_hand_track = true
            break
    if not _expect(found_right_hand_track,
            "Authored right-hand animation track must follow the renamed Humanoid bone."):
        return
    var target_arm_index := visual.rigged_skeleton.find_bone("RightUpperArm")
    if not _expect(target_arm_index >= 0, "Target rig must expose the Humanoid RightUpperArm bone."):
        return
    var target_arm_before := visual.rigged_skeleton.get_bone_global_pose(target_arm_index)
    await create_timer(0.24).timeout
    visual.pack05_source_skeleton.force_update_all_bone_transforms()
    visual.rigged_skeleton.force_update_all_bone_transforms()
    if not _expect(
            not target_arm_before.is_equal_approx(visual.rigged_skeleton.get_bone_global_pose(target_arm_index)),
            "Retargeted right arm pose must change while the authored throw animation plays."):
        return
    await create_timer(1.15).timeout
    if not _expect(visual.rigged_skeleton.get_parent() == original_parent,
            "Player skeleton must return to its original KinemIQ retarget parent after the throw clip completes."):
        return
    if not _expect(visual.pack05_source_scene == null,
            "Temporary keeper throw source rig must be disposed after the authored clip ends."):
        return
    visual.queue_free()
    print("KINEMIQ KEEPER THROW NATIVE GLB HUMANOID RETARGET PASS")
    quit(0)
