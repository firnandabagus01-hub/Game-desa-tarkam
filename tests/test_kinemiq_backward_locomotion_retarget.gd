extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("BACKWARD LOCOMOTION RETARGET TEST FAILED: " + message)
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
    if not _expect(
            is_instance_valid(visual.kinemiq_retarget_modifier) and is_instance_valid(visual.rigged_skeleton),
            "Base KinemIQ Humanoid target rig must be ready."):
        return

    if not _expect(visual._backward_locomotion_state("walk") == "walk_backwards",
            "Straight reverse walking must use the straight backward walk state."):
        return
    if not _expect(visual._backward_locomotion_state("run") == "run_backwards",
            "Reverse running must retain run cadence until a dedicated run clip is available."):
        return
    if not _expect(visual._backward_locomotion_state("sprint") == "run_backwards",
            "Reverse sprinting must not be downgraded to a diagonal backward walk."):
        return
    if not _expect(visual._locomotion_candidates_for_state("run_backwards")[0] == "Run_Backwards",
            "Dedicated straight backward run must remain first-choice when its GLB is installed.") :
        return

    var original_parent := visual.rigged_skeleton.get_parent()
    var original_animation_name := visual.rigged_animation_name
    var cases := [
        {
            "name": "Walk_Backwards",
            "velocity": Vector3(0.0, 0.0, 3.5),
            "target_bone": "LeftUpperLeg"
        },
        {
            "name": "Walk_Backwards_Left",
            "velocity": Vector3(-2.4, 0.0, 3.0),
            "target_bone": "LeftUpperLeg"
        },
        {
            "name": "Walk_Backwards_Right",
            "velocity": Vector3(2.4, 0.0, 3.0),
            "target_bone": "RightUpperLeg"
        }
    ]

    for entry in cases:
        var velocity: Vector3 = entry["velocity"]
        visual.set_movement_context(velocity, Vector3(0.0, 0.0, -1.0), false, false)
        if not _expect(visual.movement_backward, "Reverse velocity must be identified as backward movement."):
            return
        if entry["name"] != "Walk_Backwards" and not _expect(
                visual._backward_diagonal_action_name() == entry["name"],
                "Lateral direction must select the matching authored backward clip."):
            return
        if entry["name"] == "Walk_Backwards" and not _expect(
                visual._backward_diagonal_action_name().is_empty(),
                "Straight reverse movement must not be classified as a diagonal clip."):
            return

        visual.set_locomotion(velocity.length(), "walk")
        if not _expect(visual.pack05_current_action_name == entry["name"],
                "Selected backward GLB must become the active locomotion loop."):
            return
        if not _expect(
                is_instance_valid(visual.pack05_source_player) and visual.pack05_source_player.is_playing(),
                "Native GLB AnimationPlayer must play the selected backward cycle."):
            return
        if not _expect(visual.rigged_skeleton.get_parent() == visual.pack05_retarget_modifier,
                "Target player skeleton must be driven by the temporary Humanoid retarget modifier."):
            return

        var source_bone_name := "RightUpperLeg" if entry["name"] == "Walk_Backwards_Right" else "LeftUpperLeg"
        if not _expect(visual.pack05_source_skeleton.find_bone(source_bone_name) >= 0,
                "Native GLB source leg must be renamed to its Humanoid profile bone."):
            return
        var target_index := visual.rigged_skeleton.find_bone(entry["target_bone"])
        if not _expect(target_index >= 0, "Target player rig must expose " + str(entry["target_bone"]) + "."):
            return
        var before := visual.rigged_skeleton.get_bone_global_pose(target_index)
        await create_timer(0.24).timeout
        visual.pack05_source_skeleton.force_update_all_bone_transforms()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        if not _expect(
                not before.is_equal_approx(visual.rigged_skeleton.get_bone_global_pose(target_index)),
                "Authored backward leg motion must reach the visible player skeleton."):
            return

    # The dedicated backward RUN asset must be loaded and retargeted, not merely listed.
    visual.set_movement_context(Vector3(0.0, 0.0, 4.5), Vector3(0.0, 0.0, -1.0), true, false)
    visual.set_locomotion(4.5, "run")
    if not _expect(visual.pack05_current_action_name == "Run_Backwards",
            "Installed backward-run GLB must become the active run loop.") :
        return
    if not _expect(
            is_instance_valid(visual.pack05_source_player) and visual.pack05_source_player.is_playing(),
            "Dedicated backward-run GLB AnimationPlayer must be playing.") :
        return
    var run_leg := visual.rigged_skeleton.find_bone("LeftUpperLeg")
    if not _expect(run_leg >= 0, "Target rig must expose LeftUpperLeg for backward running.") :
        return
    # Authored reverse-run speed must ease instead of snapping when movement speed changes.
    visual.pack05_source_player.speed_scale = 1.68
    visual.set_locomotion(2.0, "run")
    if not _expect(is_equal_approx(visual.pack05_locomotion_speed_target, 0.68),
            "Backward run speed target must respect the minimum locomotion playback rate."):
        return
    if not _expect(visual.pack05_locomotion_speed_blending,
            "Backward run speed change must enter the easing state."):
        return
    visual._update_pack05_locomotion_animation_speed(0.1)
    if not _expect(visual.pack05_source_player.speed_scale < 1.68 and visual.pack05_source_player.speed_scale > 0.68,
            "Backward run playback speed must ease between its previous and target rates."):
        return
    visual._update_pack05_locomotion_animation_speed(2.0)
    if not _expect(is_equal_approx(visual.pack05_source_player.speed_scale, 0.68)
            and not visual.pack05_locomotion_speed_blending,
            "Backward run playback speed must settle exactly at its target."):
        return

    # Verify the same eased playback-rate behavior for straight and diagonal reverse walking.
    var backward_walk_cases := [
        {"name": "Walk_Backwards", "velocity": Vector3(0.0, 0.0, 1.0), "speed": 1.0, "target": 0.68},
        {"name": "Walk_Backwards_Left", "velocity": Vector3(-1.2, 0.0, 1.0), "speed": Vector3(-1.2, 0.0, 1.0).length(), "target": clampf(Vector3(-1.2, 0.0, 1.0).length() / 2.0, 0.68, 1.68)}
    ]
    for walk_case in backward_walk_cases:
        visual.set_movement_context(walk_case["velocity"], Vector3(0.0, 0.0, -1.0), false, false)
        visual.set_locomotion(walk_case["speed"], "walk")
        if not _expect(visual.pack05_current_action_name == walk_case["name"],
                "Expected authored reverse-walk clip: " + str(walk_case["name"])):
            return
        if not _expect(is_instance_valid(visual.pack05_source_player) and visual.pack05_source_player.is_playing(),
                "Reverse-walk source AnimationPlayer must remain active."):
            return
        visual.pack05_source_player.speed_scale = 1.68
        visual.set_locomotion(walk_case["speed"], "walk")
        if not _expect(is_equal_approx(visual.pack05_locomotion_speed_target, walk_case["target"]),
                "Reverse-walk playback target must match world movement speed."):
            return
        if not _expect(visual.pack05_locomotion_speed_blending,
                "Reverse-walk playback-rate changes must enter easing state."):
            return
        visual._update_pack05_locomotion_animation_speed(0.1)
        if not _expect(visual.pack05_source_player.speed_scale < 1.68
                and visual.pack05_source_player.speed_scale > walk_case["target"],
                "Reverse-walk playback speed must ease instead of snapping."):
            return
        visual._update_pack05_locomotion_animation_speed(2.0)
        if not _expect(is_equal_approx(visual.pack05_source_player.speed_scale, walk_case["target"])
                and not visual.pack05_locomotion_speed_blending,
                "Reverse-walk playback speed must settle at its target."):
            return

    var run_pose_before := visual.rigged_skeleton.get_bone_global_pose(run_leg)
    await create_timer(0.24).timeout
    visual.pack05_source_skeleton.force_update_all_bone_transforms()
    visual.rigged_skeleton.force_update_all_bone_transforms()
    if not _expect(
            not run_pose_before.is_equal_approx(visual.rigged_skeleton.get_bone_global_pose(run_leg)),
            "Dedicated backward-run skeletal motion must reach the visible player.") :
        return

    visual.stop_authored_loop_action()
    await process_frame
    if not _expect(visual.rigged_skeleton.get_parent() == original_parent,
            "Player skeleton must return to the original KinemIQ parent after backward locomotion ends."):
        return
    if not _expect(visual.rigged_animation_name == original_animation_name,
            "The previous player locomotion animation name must be restored after the authored loop."):
        return
    if not _expect(visual.pack05_source_scene == null,
            "Temporary backward GLB source rig must be disposed after locomotion ends."):
        return

    visual.queue_free()
    print("KINEMIQ CC0 STRAIGHT AND DIAGONAL BACKWARD HUMANOID RETARGET PASS")
    quit(0)
