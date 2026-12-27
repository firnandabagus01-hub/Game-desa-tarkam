extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const BODY_VARIANTS := [2, 3, 4, 5]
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
    # Exercise the Quaternius head-swap path on both compatible source-body
    # groups. The youth/Grab3D body path below intentionally keeps its own head.
    for body_variant in [0, 1]:
        var head_visual: TarkamPlayerVisual = VISUAL_SCRIPT.new()
        head_visual.set_appearance(1, Color("#1650dc"), Color("#263445"), 1, 0, body_variant, 0)
        root.add_child(head_visual)
        await process_frame
        await process_frame
        await process_frame

        if not _expect(head_visual.rigged_model_active and not head_visual.rigged_grab3d_body,
                "Quaternius source body %d must load before testing authored head variants." % body_variant):
            return
        var first_head_path := head_visual.current_head_variant_path
        var first_head := head_visual._find_head_mesh(head_visual.rigged_skeleton)
        if not _expect(not first_head_path.is_empty() and first_head != null and first_head.mesh != null and first_head.skin != null,
                "Quaternius source body %d must receive a genuine skinned authored head mesh." % body_variant):
            return
        for bind_index in range(first_head.skin.get_bind_count()):
            var bind_name := first_head.skin.get_bind_name(bind_index)
            if not _expect(head_visual.rigged_skeleton.find_bone(bind_name) >= 0,
                    "Quaternius source body %d head Skin bind %s must resolve on the live skeleton." % [body_variant, bind_name]):
                return

        head_visual.set_appearance(1, Color("#1650dc"), Color("#263445"), 1, 1, body_variant, 1)
        await process_frame
        var second_head_path := head_visual.current_head_variant_path
        var second_head := head_visual._find_head_mesh(head_visual.rigged_skeleton)
        if not _expect(not second_head_path.is_empty() and second_head_path != first_head_path,
                "Quaternius source body %d must switch to a distinct authored head variant." % body_variant):
            return
        if not _expect(second_head != null and second_head.mesh != null and second_head.skin != null,
                "Quaternius source body %d switched head must retain skinned mesh geometry." % body_variant):
            return
        if not _expect(second_head.skeleton == second_head.get_path_to(head_visual.rigged_skeleton),
                "Quaternius source body %d switched head must remain attached to the live skeleton." % body_variant):
            return

        # Changing roster skin/hair colors must refresh the existing head mesh
        # even when the selected authored head path stays exactly the same.
        head_visual.set_appearance(1, Color("#1650dc"), Color("#263445"), 3, 2, body_variant, 1)
        await process_frame
        var recolored_head := head_visual._find_head_mesh(head_visual.rigged_skeleton)
        if not _expect(recolored_head != null and head_visual.current_head_variant_path == second_head_path,
                "Quaternius source body %d appearance recolor must preserve the selected head mesh." % body_variant):
            return
        var found_skin_material := false
        var found_hair_material := false
        for surface in range(recolored_head.mesh.get_surface_count()):
            var source_material := recolored_head.mesh.surface_get_material(surface) as StandardMaterial3D
            if source_material == null:
                continue
            var material_name := str(source_material.resource_name).to_lower()
            var override_material := recolored_head.get_surface_override_material(surface) as StandardMaterial3D
            if material_name.contains("skin"):
                found_skin_material = true
                if not _expect(override_material != null and override_material.albedo_color.is_equal_approx(Color("#704832")),
                        "Quaternius source body %d existing head skin material must refresh to the selected skin tone." % body_variant):
                    return
            elif material_name.contains("hair") or material_name.contains("eyebrow"):
                found_hair_material = true
                if not _expect(override_material != null and override_material.albedo_color.is_equal_approx(Color("#302018")),
                        "Quaternius source body %d existing head hair material must refresh to the selected hair style." % body_variant):
                    return
        if not _expect(found_skin_material and found_hair_material,
                "Quaternius source body %d authored head must expose skin and hair materials for recolor coverage." % body_variant):
            return
        print("QUATERNIUS AUTHORED HEAD PASS ", body_variant, ": ", first_head_path, " -> ", second_head_path, " / roster recolor")
        head_visual.queue_free()
        await process_frame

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

        var imported_meshes: Array[MeshInstance3D] = []
        visual._collect_rigged_meshes(visual.rigged_skeleton, imported_meshes)
        var skinned_mesh_count := 0
        print("GRAB3D MESH COUNT ", body_variant, ": ", imported_meshes.size())
        for mesh_instance in imported_meshes:
            print("GRAB3D MESH STATE ", body_variant, " / ", mesh_instance.name, " / mesh=", mesh_instance.mesh != null, " / skin=", mesh_instance.skin != null, " / skeleton=", mesh_instance.skeleton)
            if mesh_instance.mesh != null and mesh_instance.skin != null:
                skinned_mesh_count += 1
        if not _expect(skinned_mesh_count > 0, "Body variant %d must retain its original skinned body/face geometry." % body_variant):
            return
        if not _expect(is_instance_valid(visual.team_badge_front) and is_instance_valid(visual.team_badge_back), "Grab3D model must receive front/back team-color badges."):
            return
        if not _expect(visual.team_badge_material != null and absf(visual.team_badge_material.albedo_color.r - visual.shirt_color.r) < 0.001 and absf(visual.team_badge_material.albedo_color.b - visual.shirt_color.b) < 0.001, "Team badges must use the selected team's primary color."):
            return
        if not _expect(visual.current_head_variant_path.is_empty(), "Grab3D original face/hair must not be replaced by a Quaternius head."):
            return

        # Roster-indexed sprint styles and close-control overlays must produce
        # distinct upper-body poses on every imported youth rig.
        var left_upper_arm := visual.rigged_skeleton.find_bone("LeftUpperArm")
        var right_upper_arm := visual.rigged_skeleton.find_bone("RightUpperArm")
        var spine_index := visual.rigged_skeleton.find_bone("Spine")
        var base_left_arm := visual.rigged_skeleton.get_bone_pose_rotation(left_upper_arm)
        var base_right_arm := visual.rigged_skeleton.get_bone_pose_rotation(right_upper_arm)
        var base_spine := visual.rigged_skeleton.get_bone_pose_rotation(spine_index)

        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25, true, 3)
        visual.lateral_pose_modifier._process_modification()
        var ninja_left_arm := visual.rigged_skeleton.get_bone_pose_rotation(left_upper_arm)
        var ninja_right_arm := visual.rigged_skeleton.get_bone_pose_rotation(right_upper_arm)
        if not _expect(base_left_arm.angle_to(ninja_left_arm) > 0.12 and base_left_arm.angle_to(ninja_left_arm) < 0.60,
                "Body variant %d sprint arm swing must remain natural and within a safe rotation range." % body_variant):
            return
        if not _expect(base_right_arm.angle_to(ninja_right_arm) > 0.12 and base_right_arm.angle_to(ninja_right_arm) < 0.60,
                "Body variant %d opposite arm swing must remain natural and within a safe rotation range." % body_variant):
            return

        visual.rigged_skeleton.set_bone_pose_rotation(left_upper_arm, base_left_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(right_upper_arm, base_right_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(spine_index, base_spine)
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25, true, 4)
        visual.lateral_pose_modifier._process_modification()
        var long_stride_left := visual.rigged_skeleton.get_bone_pose_rotation(left_upper_arm)
        if not _expect(ninja_left_arm.angle_to(long_stride_left) > 0.08,
                "Body variant %d long-stride sprint must differ from the ninja arm pose." % body_variant):
            return

        visual.rigged_skeleton.set_bone_pose_rotation(left_upper_arm, base_left_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(right_upper_arm, base_right_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(spine_index, base_spine)
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25, true, 5)
        visual.lateral_pose_modifier._process_modification()
        var high_knee_left := visual.rigged_skeleton.get_bone_pose_rotation(left_upper_arm)
        if not _expect(long_stride_left.angle_to(high_knee_left) > 0.08,
                "Body variant %d high-knee sprint must differ from the long-stride arm pose." % body_variant):
            return

        visual.rigged_skeleton.set_bone_pose_rotation(left_upper_arm, base_left_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(right_upper_arm, base_right_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(spine_index, base_spine)
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25, true, 0, true)
        visual.lateral_pose_modifier._process_modification()
        var carrying_ball_left := visual.rigged_skeleton.get_bone_pose_rotation(left_upper_arm)
        if not _expect(high_knee_left.angle_to(carrying_ball_left) > 0.08,
                "Body variant %d sprinting with the ball must use a distinct close-control arm pose." % body_variant):
            return

        visual.rigged_skeleton.set_bone_pose_rotation(left_upper_arm, base_left_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(right_upper_arm, base_right_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(spine_index, base_spine)
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25, false, 0, true)
        visual.lateral_pose_modifier._process_modification()
        var dribbling_spine := visual.rigged_skeleton.get_bone_pose_rotation(spine_index)
        if not _expect(not base_spine.is_equal_approx(dribbling_spine),
                "Body variant %d close-control movement must lean into the ball." % body_variant):
            return
        visual.rigged_skeleton.set_bone_pose_rotation(left_upper_arm, base_left_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(right_upper_arm, base_right_arm)
        visual.rigged_skeleton.set_bone_pose_rotation(spine_index, base_spine)
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25, false, 0, false, 0.85)
        visual.lateral_pose_modifier._process_modification()
        var turning_spine := visual.rigged_skeleton.get_bone_pose_rotation(spine_index)
        var turning_left_arm := visual.rigged_skeleton.get_bone_pose_rotation(left_upper_arm)
        if not _expect(not base_spine.is_equal_approx(turning_spine),
                "Body variant %d directional turning must counter-lean the torso." % body_variant):
            return
        if not _expect(not base_left_arm.is_equal_approx(turning_left_arm),
                "Body variant %d directional turning must counter-swing the arms." % body_variant):
            return
        visual.lateral_pose_modifier.set_motion_context(0.0, 0.0, 0.0, false, 0, false, 0.0)

        var left_leg_index := visual.rigged_skeleton.find_bone("LeftUpperLeg")
        var pose_before := visual.rigged_skeleton.get_bone_global_pose(left_leg_index)
        visual.set_locomotion(4.2, "run")
        await process_frame
        if not _expect(visual.rigged_animation_player != null and visual.rigged_animation_player.is_playing() and not visual.rigged_animation_name.is_empty(), "Body variant %d must play KinemIQ locomotion after retarget." % body_variant):
            return
        visual.rigged_animation_player.advance(0.35)
        await physics_frame
        await process_frame
        var pose_after := visual.rigged_skeleton.get_bone_global_pose(left_leg_index)
        var pose_delta := pose_before.origin.distance_to(pose_after.origin) + pose_before.basis.get_rotation_quaternion().angle_to(pose_after.basis.get_rotation_quaternion())
        if not _expect(pose_delta > 0.005, "Body variant %d target skeleton must visibly respond to the retargeted run clip." % body_variant):
            return

        # A valid retargeted run must preserve humanoid up/down anatomy:
        # head above hips and both feet below hips. A moving but inverted rig
        # is not a successful animation.
        visual.rigged_animation_player.advance(0.18)
        await physics_frame
        await process_frame
        visual.rigged_skeleton.force_update_all_bone_transforms()
        var hips_y := visual.rigged_skeleton.get_bone_global_pose(visual.rigged_skeleton.find_bone("Hips")).origin.y
        var head_y := visual.rigged_skeleton.get_bone_global_pose(visual.rigged_skeleton.find_bone("Head")).origin.y
        var left_foot_y := visual.rigged_skeleton.get_bone_global_pose(visual.rigged_skeleton.find_bone("LeftFoot")).origin.y
        var right_foot_y := visual.rigged_skeleton.get_bone_global_pose(visual.rigged_skeleton.find_bone("RightFoot")).origin.y
        print("YOUTH RUN ANATOMY ", body_variant, ": head=", head_y, " hips=", hips_y, " feet=", left_foot_y, "/", right_foot_y)
        if not _expect(head_y > hips_y + 0.20 and left_foot_y < hips_y and right_foot_y < hips_y,
                "Body variant %d retargeted run must keep head upright above hips and feet below hips." % body_variant):
            return

        # Exercise the real SkeletonModifier3D foot-lock path on every imported
        # youth rig, not only the standalone two-bone geometry helpers.
        if not _expect(is_instance_valid(visual.lateral_pose_modifier),
                "Body variant %d must install the post-retarget footwork modifier." % body_variant):
            return
        var left_foot_index := visual.rigged_skeleton.find_bone("LeftFoot")
        if not _expect(left_foot_index >= 0 and visual.rigged_skeleton.find_bone("LeftLowerLeg") >= 0,
                "Body variant %d must expose the left leg chain required by foot planting." % body_variant):
            return
        visual.rigged_skeleton.force_update_all_bone_transforms()
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        if not _expect(visual.lateral_pose_modifier.left_foot_locked,
                "Body variant %d left stance foot must establish a world-space anchor." % body_variant):
            return
        var planted_anchor: Vector3 = visual.lateral_pose_modifier.left_foot_anchor_world
        visual.rigged_animation_player.advance(0.12)
        visual.rigged_skeleton.force_update_all_bone_transforms()
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        var planted_foot_world := visual.rigged_skeleton.global_transform * visual.rigged_skeleton.get_bone_global_pose(left_foot_index).origin
        if not _expect(planted_foot_world.distance_to(planted_anchor) < 0.045,
                "Body variant %d left foot must remain near its stance anchor while the run pose advances." % body_variant):
            return
        # A stance anchor must follow its own character root. Keeping a fixed
        # world-space anchor while the actor moves causes severe leg stretching.
        var root_motion := Vector3(0.75, 0.0, -0.35)
        visual.global_position += root_motion
        visual.force_update_transform()
        visual.rigged_skeleton.force_update_transform()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.25)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        var moved_anchor: Vector3 = visual.lateral_pose_modifier.left_foot_anchor_world
        var moved_foot_world := visual.rigged_skeleton.global_transform * visual.rigged_skeleton.get_bone_global_pose(left_foot_index).origin
        if not _expect(moved_anchor.distance_to(planted_anchor + root_motion) < 0.045 and moved_foot_world.distance_to(moved_anchor) < 0.045,
                "Body variant %d stance anchor must follow root translation without stretching the leg." % body_variant):
            return
        visual.global_position -= root_motion
        visual.force_update_transform()
        visual.rigged_skeleton.force_update_transform()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        # Verify the alternating right-foot stance as well as the left.
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.75)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        if not _expect(visual.lateral_pose_modifier.right_foot_locked and not visual.lateral_pose_modifier.left_foot_locked,
                "Body variant %d right stance must replace the left stance lock in the second gait half." % body_variant):
            return
        var right_planted_anchor: Vector3 = visual.lateral_pose_modifier.right_foot_anchor_world
        visual.rigged_animation_player.advance(0.12)
        visual.rigged_skeleton.force_update_all_bone_transforms()
        visual.lateral_pose_modifier.set_motion_context(0.0, 1.0, 0.75)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        var right_foot_index := visual.rigged_skeleton.find_bone("RightFoot")
        var right_planted_world := visual.rigged_skeleton.global_transform * visual.rigged_skeleton.get_bone_global_pose(right_foot_index).origin
        if not _expect(right_planted_world.distance_to(right_planted_anchor) < 0.045,
                "Body variant %d right foot must remain near its stance anchor while the run pose advances." % body_variant):
            return

        # Validate the stance lock under the strongest combined lateral-turn overlay.
        visual.lateral_pose_modifier.set_motion_context(0.85, 1.0, 0.25, true, 0, false, 0.8)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        if not _expect(not visual.lateral_pose_modifier.left_foot_locked and not visual.lateral_pose_modifier.right_foot_locked,
                "Body variant %d sprint must release stance IK so the authored run legs cannot be pulled into a curved pose." % body_variant):
            return
        visual.lateral_pose_modifier.set_motion_context(0.85, 1.0, 0.25, false, 0, false, 0.8)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        if not _expect(visual.lateral_pose_modifier.left_foot_locked,
                "Body variant %d walking turn/strafe overlay must retain the left stance lock." % body_variant):
            return
        var turn_stance_anchor: Vector3 = visual.lateral_pose_modifier.left_foot_anchor_world
        visual.rigged_animation_player.advance(0.12)
        visual.rigged_skeleton.force_update_all_bone_transforms()
        visual.lateral_pose_modifier.set_motion_context(0.85, 1.0, 0.25, false, 0, false, 0.8)
        visual.lateral_pose_modifier._process_modification()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        var turn_stance_world := visual.rigged_skeleton.global_transform * visual.rigged_skeleton.get_bone_global_pose(left_foot_index).origin
        if not _expect(turn_stance_world.distance_to(turn_stance_anchor) < 0.045,
                "Body variant %d planted foot must remain within 4.5 cm during combined sprint, lateral, and turn pose overlays." % body_variant):
            return

        visual.lateral_pose_modifier.set_motion_context(0.0, 0.0, 0.75)
        if not _expect(not visual.lateral_pose_modifier.left_foot_locked and not visual.lateral_pose_modifier.right_foot_locked,
                "Body variant %d both foot locks must release when locomotion stops." % body_variant):
            return

        visual.set_locomotion(0.0, "idle")
        await process_frame
        if not _expect(visual.rigged_animation_player != null and visual.rigged_animation_player.is_playing() and visual.rigged_animation_name.to_lower().contains("idle"), "Body variant %d must play the retargeted skeletal idle clip." % body_variant):
            return
        var idle_bone_names := ["Spine", "Chest", "Head", "LeftUpperArm"]
        var idle_before: Dictionary = {}
        for bone_name in idle_bone_names:
            var idle_index := visual.rigged_skeleton.find_bone(bone_name)
            idle_before[bone_name] = visual.rigged_skeleton.get_bone_global_pose(idle_index)
        visual.rigged_animation_player.advance(0.45)
        await physics_frame
        await process_frame
        var idle_pose_delta := 0.0
        for bone_name in idle_bone_names:
            var idle_index := visual.rigged_skeleton.find_bone(bone_name)
            var before_pose: Transform3D = idle_before[bone_name]
            var after_pose := visual.rigged_skeleton.get_bone_global_pose(idle_index)
            idle_pose_delta += before_pose.origin.distance_to(after_pose.origin)
            idle_pose_delta += before_pose.basis.get_rotation_quaternion().angle_to(after_pose.basis.get_rotation_quaternion())
        if not _expect(idle_pose_delta > 0.0001, "Body variant %d skeletal idle must animate the target spine/arms, not freeze a walk frame." % body_variant):
            return
        var original_skeleton_parent := visual.rigged_skeleton.get_parent()
        var right_arm_index := visual.rigged_skeleton.find_bone("RightUpperArm")
        var throw_pose_before := visual.rigged_skeleton.get_bone_global_pose(right_arm_index)
        if not _expect(visual.play_authored_action("Keeper_Overhand_Throw", 1.30),
                "Body variant %d must accept the native KinemIQ keeper throw retarget." % body_variant):
            return
        if not _expect(visual.rigged_skeleton.get_parent() == visual.pack05_retarget_modifier,
                "Body variant %d target skeleton must switch to the keeper throw Humanoid modifier." % body_variant):
            return
        await create_timer(0.24).timeout
        visual.pack05_source_skeleton.force_update_all_bone_transforms()
        visual.rigged_skeleton.force_update_all_bone_transforms()
        var throw_pose_after := visual.rigged_skeleton.get_bone_global_pose(right_arm_index)
        if not _expect(not throw_pose_before.is_equal_approx(throw_pose_after),
                "Body variant %d right arm must animate during the authored keeper throw." % body_variant):
            return
        await create_timer(1.15).timeout
        if not _expect(visual.rigged_skeleton.get_parent() == original_skeleton_parent and visual.pack05_source_scene == null,
                "Body variant %d must restore and dispose the temporary throw source rig." % body_variant):
            return

        var parry_cases := [
            {"name": "Keeper_Parry_Left", "bone": "LeftHand"},
            {"name": "Keeper_Parry_Right", "bone": "RightHand"}
        ]
        for parry_case in parry_cases:
            var parry_bone_index := visual.rigged_skeleton.find_bone(parry_case["bone"])
            var parry_pose_before := visual.rigged_skeleton.get_bone_global_pose(parry_bone_index)
            if not _expect(visual.play_authored_action(parry_case["name"], 0.78),
                    "Body variant %d must load %s from the native KinemIQ GLB." % [body_variant, parry_case["name"]]):
                return
            if not _expect(visual.rigged_skeleton.get_parent() == visual.pack05_retarget_modifier,
                    "Body variant %d %s must use the Humanoid retarget modifier." % [body_variant, parry_case["name"]]):
                return
            await create_timer(0.24).timeout
            visual.pack05_source_skeleton.force_update_all_bone_transforms()
            visual.rigged_skeleton.force_update_all_bone_transforms()
            var parry_pose_after := visual.rigged_skeleton.get_bone_global_pose(parry_bone_index)
            var parry_pose_delta := parry_pose_before.origin.distance_to(parry_pose_after.origin) + parry_pose_before.basis.get_rotation_quaternion().angle_to(parry_pose_after.basis.get_rotation_quaternion())
            if not _expect(parry_pose_delta > 0.005,
                    "Body variant %d must receive visible %s hand motion." % [body_variant, parry_case["name"]]):
                return
            await create_timer(0.62).timeout
            if not _expect(visual.rigged_skeleton.get_parent() == original_skeleton_parent and visual.pack05_source_scene == null,
                    "Body variant %d must restore its target rig after %s." % [body_variant, parry_case["name"]]):
                return

        var backward_cases := [
            {"name": "Walk_Backwards", "velocity": Vector3(0.0, 0.0, 3.5), "bone": "LeftUpperLeg"},
            {"name": "Walk_Backwards_Left", "velocity": Vector3(-2.4, 0.0, 3.0), "bone": "LeftUpperLeg"},
            {"name": "Walk_Backwards_Right", "velocity": Vector3(2.4, 0.0, 3.0), "bone": "RightUpperLeg"}
        ]
        for backward_case in backward_cases:
            var backward_velocity: Vector3 = backward_case["velocity"]
            visual.set_movement_context(backward_velocity, Vector3(0.0, 0.0, -1.0), false, false)
            visual.set_locomotion(backward_velocity.length(), "walk")
            if not _expect(visual.pack05_current_action_name == backward_case["name"],
                    "Body variant %d must select authored %s locomotion." % [body_variant, backward_case["name"]]):
                return
            if not _expect(visual.rigged_skeleton.get_parent() == visual.pack05_retarget_modifier,
                    "Body variant %d backward locomotion must use the Humanoid retarget modifier." % body_variant):
                return
            var backward_bone_index := visual.rigged_skeleton.find_bone(backward_case["bone"])
            var backward_pose_before := visual.rigged_skeleton.get_bone_global_pose(backward_bone_index)
            await create_timer(0.24).timeout
            visual.pack05_source_skeleton.force_update_all_bone_transforms()
            visual.rigged_skeleton.force_update_all_bone_transforms()
            var backward_pose_after := visual.rigged_skeleton.get_bone_global_pose(backward_bone_index)
            if not _expect(not backward_pose_before.is_equal_approx(backward_pose_after),
                    "Body variant %d must receive visible %s leg motion." % [body_variant, backward_case["name"]]):
                return
            visual.stop_authored_loop_action()
            await process_frame
            if not _expect(visual.rigged_skeleton.get_parent() == original_skeleton_parent and visual.pack05_source_scene == null,
                    "Body variant %d must clean up after %s locomotion." % [body_variant, backward_case["name"]]):
                return

        print("GRAB3D BODY VARIANT PASS: ", body_variant, " / ", visual.rigged_body.get_meta("source_path"))
        visual.queue_free()
        await process_frame

    print("GRAB3D YOUTH VISUAL RETARGET PASS")
    quit(0)
