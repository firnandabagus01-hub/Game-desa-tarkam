extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("LATERAL FOOTWORK TEST FAILED: " + message)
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
    if not _expect(visual.rigged_model_active and visual.rigged_skeleton != null, "Quaternius target rig must be ready."):
        return

    visual.set_locomotion(4.2, "run")
    await process_frame
    if not _expect(visual.rigged_animation_player != null and visual.rigged_animation_player.is_playing(), "Run clip must be active before lateral footwork is applied."):
        return
    visual.rigged_animation_player.pause()

    var left_index := visual.rigged_skeleton.find_bone("LeftUpperLeg")
    var right_index := visual.rigged_skeleton.find_bone("RightUpperLeg")
    if not _expect(left_index >= 0 and right_index >= 0, "Both upper-leg profile bones must exist on the target rig."):
        return
    var left_base_pose := visual.rigged_skeleton.get_bone_pose_rotation(left_index)
    var right_base_pose := visual.rigged_skeleton.get_bone_pose_rotation(right_index)
    visual.set_movement_context(Vector3(4.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), false, false)
    await process_frame
    await process_frame
    var rightward_left_pose := visual.rigged_skeleton.get_bone_pose_rotation(left_index)
    var rightward_right_pose := visual.rigged_skeleton.get_bone_pose_rotation(right_index)
    print("LATERAL RIGHT STATE ", visual.movement_lateral, " / walk=", visual.walk_amount, " / action=", visual.action_pose_id)
    print("LATERAL RIGHT POSE ", rightward_left_pose.get_euler(), " / ", rightward_right_pose.get_euler())

    visual.rigged_skeleton.set_bone_pose_rotation(left_index, left_base_pose)
    visual.rigged_skeleton.set_bone_pose_rotation(right_index, right_base_pose)
    visual.set_movement_context(Vector3(-4.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), false, false)
    await process_frame
    await process_frame
    var leftward_left_pose := visual.rigged_skeleton.get_bone_pose_rotation(left_index)
    var leftward_right_pose := visual.rigged_skeleton.get_bone_pose_rotation(right_index)
    print("LATERAL LEFT STATE ", visual.movement_lateral, " / walk=", visual.walk_amount, " / action=", visual.action_pose_id)
    print("LATERAL LEFT POSE ", leftward_left_pose.get_euler(), " / ", leftward_right_pose.get_euler())

    if not _expect(rightward_left_pose.angle_to(leftward_left_pose) > 0.01, "Left upper-leg pose must mirror between right and left movement."):
        return
    if not _expect(rightward_right_pose.angle_to(leftward_right_pose) > 0.01, "Right upper-leg pose must mirror between right and left movement."):
        return

    visual.queue_free()
    await process_frame
    print("LATERAL FOOTWORK POSE PASS")
    quit(0)
