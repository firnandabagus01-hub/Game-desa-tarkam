extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KINEMIQ IDLE TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var visual: TarkamPlayerVisual = VISUAL_SCRIPT.new()
    visual.set_appearance(1, Color("#1650dc"), Color("#263445"), 1, 0, 0, 0)
    root.add_child(visual)
    await process_frame
    await process_frame
    await process_frame
    if not _expect(visual.rigged_model_active and visual.rigged_skeleton != null and visual.rigged_animation_player != null, "Quaternius target rig and KinemIQ source player must be ready."):
        return

    visual.set_locomotion(0.0, "idle")
    await process_frame
    if not _expect(visual.rigged_animation_player.is_playing() and visual.rigged_animation_name.to_lower().contains("idle"), "Idle state must play the retargeted KinemIQ Idle clip."):
        return
    if not _expect(absf(visual.rigged_locomotion_speed_target - 0.52) < 0.001 and visual.rigged_locomotion_speed_blending, "Skeletal idle must request a deliberate reduced playback speed through the smoothing transition."):
        return
    # Allow the exponential playback-speed blend to settle before checking
    # the final idle rate; it must not snap to 0.52 on the first frame.
    for _frame in range(90):
        await process_frame
    if not _expect(absf(visual.rigged_animation_player.speed_scale - 0.52) < 0.001, "Skeletal idle playback speed must settle at the deliberate reduced rate."):
        return

    var idle_bones := ["Spine", "Chest", "Head", "LeftUpperArm"]
    var before: Dictionary = {}
    for bone_name in idle_bones:
        var bone_index := visual.rigged_skeleton.find_bone(bone_name)
        if not _expect(bone_index >= 0, "Idle target bone must exist: " + bone_name):
            return
        before[bone_name] = visual.rigged_skeleton.get_bone_global_pose(bone_index)

    visual.rigged_animation_player.advance(0.45)
    await physics_frame
    await process_frame
    var pose_delta := 0.0
    for bone_name in idle_bones:
        var bone_index := visual.rigged_skeleton.find_bone(bone_name)
        var before_pose: Transform3D = before[bone_name]
        var after_pose := visual.rigged_skeleton.get_bone_global_pose(bone_index)
        pose_delta += before_pose.origin.distance_to(after_pose.origin)
        pose_delta += before_pose.basis.get_rotation_quaternion().angle_to(after_pose.basis.get_rotation_quaternion())
    if not _expect(pose_delta > 0.0001, "KinemIQ idle must move target skeletal bones rather than freeze a static frame."):
        return

    visual.queue_free()
    await process_frame
    print("KINEMIQ SKELETAL IDLE POSE PASS")
    quit(0)
