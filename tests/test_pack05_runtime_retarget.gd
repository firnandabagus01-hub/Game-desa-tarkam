extends SceneTree

const PLAYER_VISUAL = preload("res://scripts/tarkam/actors/player_visual.gd")
const ACTIONS := [
    "Dribble_01",
    "Dribble_02",
    "Side_Foot_Kick",
    "Power_Kick",
    "Goalkeeper_Save_01",
    "Defending_01",
    "Defending_02"
]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var visual := PLAYER_VISUAL.new()
    root.add_child(visual)
    for _frame in range(4):
        await process_frame
    if not visual.rigged_model_active or not is_instance_valid(visual.rigged_skeleton):
        push_error("PACK05 RUNTIME FAILED: licensed player body did not initialize")
        quit(1)
        return
    if not is_instance_valid(visual.kinemiq_retarget_modifier):
        push_error("PACK05 RUNTIME FAILED: base KinemIQ retarget source is unavailable")
        quit(1)
        return

    var target := visual.rigged_skeleton
    var original_parent := target.get_parent()
    for action_name in ACTIONS:
        target.force_update_all_bone_transforms()
        var before: Dictionary = {}
        for bone_name in ["Hips", "Spine", "Chest", "LeftUpperLeg", "RightUpperLeg", "LeftFoot", "RightFoot"]:
            var bone_index := target.find_bone(bone_name)
            if bone_index >= 0:
                before[bone_name] = target.get_bone_pose_rotation(bone_index)

        if not visual.play_authored_action(action_name, 1.6):
            push_error("PACK05 RUNTIME FAILED: could not start " + action_name)
            quit(1)
            return
        if not is_instance_valid(visual.pack05_retarget_modifier) or target.get_parent() != visual.pack05_retarget_modifier:
            push_error("PACK05 RUNTIME FAILED: target skeleton was not switched to Pack05 for " + action_name)
            quit(1)
            return

        for _frame in range(45):
            await process_frame
        target.force_update_all_bone_transforms()
        var changed := 0
        for bone_name in before:
            var bone_index := target.find_bone(bone_name)
            if bone_index >= 0:
                var after := target.get_bone_pose_rotation(bone_index)
                if before[bone_name].angle_to(after) > 0.015:
                    changed += 1
        if changed < 5:
            push_error("PACK05 RUNTIME FAILED: " + action_name + " changed only " + str(changed) + " target bones")
            quit(1)
            return

        await create_timer(1.8).timeout
        if target.get_parent() != original_parent:
            push_error("PACK05 RUNTIME FAILED: original KinemIQ source was not restored after " + action_name)
            quit(1)
            return
        if is_instance_valid(visual.pack05_source_scene):
            push_error("PACK05 RUNTIME FAILED: temporary Pack05 rig was not released after " + action_name)
            quit(1)
            return

    # Verify the captured dribble clip is used as a real looping gameplay
    # locomotion state, not as a timed one-shot or a procedural substitute.
    visual.set_locomotion(3.8, "dribble")
    if not visual.pack05_loop_action_active or not is_instance_valid(visual.pack05_source_player):
        push_error("PACK05 RUNTIME FAILED: dribble locomotion did not start its authored loop")
        quit(1)
        return
    if target.get_parent() != visual.pack05_retarget_modifier:
        push_error("PACK05 RUNTIME FAILED: dribble loop did not bind the player skeleton")
        quit(1)
        return
    for _frame in range(390):
        await process_frame
    if not visual.pack05_loop_action_active or not visual.pack05_source_player.is_playing():
        push_error("PACK05 RUNTIME FAILED: Dribble_01 did not continue looping beyond its source duration")
        quit(1)
        return
    visual.set_locomotion(0.0, "idle")
    if target.get_parent() != original_parent or is_instance_valid(visual.pack05_source_scene):
        push_error("PACK05 RUNTIME FAILED: KinemIQ locomotion was not restored after dribble ended")
        quit(1)
        return

    print("PACK05 RUNTIME PASS: all seven clips retargeted onto man-slim and restored the KinemIQ locomotion source")
    visual.queue_free()
    quit(0)
