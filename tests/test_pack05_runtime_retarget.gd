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
    visual.set_jersey_number(10)
    await process_frame
    if not is_instance_valid(visual.jersey_number_front) or not is_instance_valid(visual.jersey_number_back):
        push_error("PLAYER VISUAL FAILED: authored body has no front/back jersey number labels")
        quit(1)
        return
    if visual.jersey_number_front.text != "10" or visual.jersey_number_back.text != "10":
        push_error("PLAYER VISUAL FAILED: jersey number labels did not receive the requested number")
        quit(1)
        return

    # Every face/head variant must be a real skinned Quaternius mesh,
    # bound to the current player's skeleton with matching rest transforms.
    var procedural_tokens := [
        "SphereMesh.new()", "CapsuleMesh.new()", "BoxMesh.new()",
        "ArrayMesh.new()", "SurfaceTool.new()", "_build_character()",
        "_ensure_rigged_hair_style()"
    ]
    var visual_source := FileAccess.get_file_as_string("res://scripts/tarkam/actors/player_visual.gd")
    for token in procedural_tokens:
        if visual_source.contains(token):
            push_error("AUTHORED HEAD FAILED: procedural geometry token remains: " + token)
            quit(1)
            return

    var male_variants := [
        "casual_character.glb", "hoodie_character.glb", "punk.glb",
        "business_man.glb", "adventurer.glb", "beach_character.glb"
    ]
    for male_face_index in range(male_variants.size()):
        visual.set_appearance(1, Color("#174a9a"), Color("#25354a"), 1, male_face_index % 3, 0, male_face_index)
        await process_frame
        var male_head := visual._find_head_mesh(visual.rigged_skeleton)
        if male_head == null or male_head.mesh == null or male_head.skin == null:
            push_error("AUTHORED HEAD FAILED: male face mesh did not load: " + male_variants[male_face_index])
            quit(1)
            return
        if not visual.current_head_variant_path.ends_with(male_variants[male_face_index]):
            push_error("AUTHORED HEAD FAILED: wrong male head selected: " + visual.current_head_variant_path)
            quit(1)
            return
        if male_head.get_node_or_null(male_head.skeleton) != visual.rigged_skeleton:
            push_error("AUTHORED HEAD FAILED: male head Skin is not bound to the live player skeleton")
            quit(1)
            return
        for bind_index in range(male_head.skin.get_bind_count()):
            var male_bind_name := str(male_head.skin.get_bind_name(bind_index))
            if visual.rigged_skeleton.find_bone(male_bind_name) < 0:
                push_error("AUTHORED HEAD FAILED: unresolved male head Skin bind: " + male_bind_name)
                quit(1)
                return

    var female_variants := [
        "animated_woman_alt.glb", "suit.glb", "soldier.glb", "animated_woman.glb"
    ]
    for female_face_index in range(female_variants.size()):
        visual.set_appearance(1, Color("#8b2d45"), Color("#25354a"), 2, female_face_index % 3, 1, female_face_index)
        for _frame in range(4):
            await process_frame
        var female_head := visual._find_head_mesh(visual.rigged_skeleton)
        if female_head == null or female_head.mesh == null or female_head.skin == null:
            push_error("AUTHORED HEAD FAILED: female face mesh did not load: " + female_variants[female_face_index])
            quit(1)
            return
        if not visual.current_head_variant_path.ends_with(female_variants[female_face_index]):
            push_error("AUTHORED HEAD FAILED: wrong female head selected: " + visual.current_head_variant_path)
            quit(1)
            return
        if female_head.get_node_or_null(female_head.skeleton) != visual.rigged_skeleton:
            push_error("AUTHORED HEAD FAILED: female head Skin is not bound to the live player skeleton")
            quit(1)
            return
        for bind_index in range(female_head.skin.get_bind_count()):
            var female_bind_name := str(female_head.skin.get_bind_name(bind_index))
            if visual.rigged_skeleton.find_bone(female_bind_name) < 0:
                push_error("AUTHORED HEAD FAILED: unresolved female head Skin bind: " + female_bind_name)
                quit(1)
                return

    # Return to the male body group before testing the full football animation set.
    visual.set_appearance(1, Color("#174a9a"), Color("#25354a"), 1, 0, 0, 0)
    for _frame in range(4):
        await process_frame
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

    print("PACK05 RUNTIME PASS: all seven clips and looping dribble retargeted onto Quaternius players; 10 authored face meshes passed Skin binding.")
    visual.queue_free()
    quit(0)
