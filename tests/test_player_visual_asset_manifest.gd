extends SceneTree

const PLAYER_VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var visual_probe = PLAYER_VISUAL_SCRIPT.new()
    var constants: Dictionary = visual_probe.get_script().get_script_constant_map()
    var model_paths: Array = constants.get("RIGGED_BODY_FILES", [])
    if model_paths.size() < 2:
        failures.append("Roster must retain at least two authored full-body variants.")
    for variant in range(12):
        visual_probe.set_appearance(2, Color.WHITE, Color.BLACK, 1, 0, variant, variant)
        if model_paths.is_empty() or visual_probe.body_variant_index != posmod(variant, model_paths.size()):
            failures.append("Player body variant did not resolve to a shipped model: " + str(variant))

    var fallback_path := str(constants.get("FALLBACK_BODY_FILE", ""))
    if fallback_path.is_empty() or (not ResourceLoader.exists(fallback_path) and not FileAccess.file_exists(fallback_path)):
        failures.append("Verified full-body fallback asset is missing from the Android export or ResourceLoader.")
    else:
        var fallback_document := GLTFDocument.new()
        var fallback_state := GLTFState.new()
        if fallback_document.append_from_file(fallback_path, fallback_state) != OK:
            failures.append("Full-body fallback GLB cannot be imported.")
        else:
            var fallback_scene := fallback_document.generate_scene(fallback_state)
            if fallback_scene == null:
                failures.append("Full-body fallback GLB generated a null scene.")
            else:
                var fallback_skeletons: Array[Skeleton3D] = []
                var fallback_meshes: Array[MeshInstance3D] = []
                _collect(fallback_scene, fallback_skeletons, fallback_meshes)
                visual_probe.rigged_grab3d_body = true
                var fallback_mapping: Dictionary = visual_probe._kinemiq_target_mapping()
                if fallback_skeletons.is_empty():
                    failures.append("Full-body fallback has no target skeleton.")
                else:
                    for profile_name in fallback_mapping:
                        var target_name := str(fallback_mapping[profile_name])
                        if fallback_skeletons[0].find_bone(target_name) < 0:
                            failures.append("Full-body fallback is missing KinemIQ target bone: " + target_name)
                var fallback_skinned := 0
                for mesh in fallback_meshes:
                    if mesh.skin != null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
                        fallback_skinned += 1
                if fallback_skinned == 0:
                    failures.append("Full-body fallback has no renderable skinned mesh.")
                print("FALLBACK BODY: ", fallback_path, " bones=",
                    fallback_skeletons[0].get_bone_count() if not fallback_skeletons.is_empty() else 0,
                    " skinned_meshes=", fallback_skinned)
                fallback_scene.free()
    visual_probe.free()

    # Import every configured source GLB through Godot's GLTF pipeline. A file
    # existing on disk is not enough: it must generate a skinned humanoid scene.
    for model_path_value in model_paths:
        var model_path := str(model_path_value)
        if not ResourceLoader.exists(model_path) and not FileAccess.file_exists(model_path):
            failures.append("Configured player model is missing from Android export/ResourceLoader: " + model_path)
            continue
        var document := GLTFDocument.new()
        var state := GLTFState.new()
        if document.append_from_file(model_path, state) != OK:
            failures.append("Configured player model cannot be imported by GLTFDocument: " + model_path)
            continue
        var instance := document.generate_scene(state)
        if instance == null:
            failures.append("Configured player model generated a null scene: " + model_path)
            continue
        var skeletons: Array[Skeleton3D] = []
        var meshes: Array[MeshInstance3D] = []
        _collect(instance, skeletons, meshes)
        var skinned_mesh_count := 0
        for mesh in meshes:
            if mesh.skin != null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
                skinned_mesh_count += 1
        if skeletons.is_empty() or skeletons[0].get_bone_count() < 20 or skinned_mesh_count == 0:
            failures.append("Configured player model is not a skinned humanoid: " + model_path)
        print("PLAYER MODEL SOURCE: ", model_path, " bones=",
            skeletons[0].get_bone_count() if not skeletons.is_empty() else 0,
            " skinned_meshes=", skinned_mesh_count)
        instance.free()

    # Exercise the actual production player scene for every roster body model.
    # This catches failures hidden by isolated GLB import or skeleton-only tests.
    for variant in range(model_paths.size()):
        var visual = PLAYER_VISUAL_SCRIPT.new()
        visual.set_appearance(2, Color("#285b9a"), Color("#e7e8ec"), 1, 0, variant, 0)
        root.add_child(visual)
        await process_frame
        await process_frame
        await process_frame

        visual.set_jersey_number(variant + 1)
        var world_labels: Array[Label3D] = []
        _collect_label3d(visual, world_labels)
        if not world_labels.is_empty():
            failures.append("Player created floating world-space jersey labels for variant " + str(variant))

        var expected_path := str(model_paths[variant])
        if not visual.rigged_model_active:
            failures.append("Runtime player body failed to activate for variant " + str(variant))
        if not is_instance_valid(visual.rigged_body):
            failures.append("Runtime player body node is missing for variant " + str(variant))
        elif str(visual.rigged_body.get_meta("source_path", "")) != expected_path:
            failures.append("Runtime player loaded the wrong body asset for variant " + str(variant))

        if not is_instance_valid(visual.rigged_skeleton):
            failures.append("Runtime player skeleton is missing for variant " + str(variant))
        elif visual.rigged_skeleton.get_bone_count() < 20:
            failures.append("Runtime player skeleton has fewer than 20 bones for variant " + str(variant))

        var runtime_meshes: Array[MeshInstance3D] = []
        # Production retarget reparents the target Skeleton3D (and its skinned
        # meshes) beneath RetargetModifier3D. Inspect that live subtree rather
        # than the now-skeleton-less original body root.
        if is_instance_valid(visual.kinemiq_retarget_modifier):
            _collect_meshes(visual.kinemiq_retarget_modifier, runtime_meshes)
        var visible_skinned_meshes := 0
        var correctly_bound_meshes := 0
        for mesh in runtime_meshes:
            if mesh.skin == null:
                continue
            if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
                failures.append("Runtime skinned mesh has no renderable surface: " + mesh.name)
                continue
            if mesh.visible and mesh.is_visible_in_tree():
                visible_skinned_meshes += 1
            if is_instance_valid(visual.rigged_skeleton) and mesh.get_node_or_null(mesh.skeleton) == visual.rigged_skeleton:
                correctly_bound_meshes += 1
            else:
                failures.append("Runtime skinned mesh is detached from the active player skeleton: " + mesh.name)

        if visible_skinned_meshes == 0:
            failures.append("Runtime player has no visible skinned body mesh for variant " + str(variant))
        if correctly_bound_meshes == 0:
            failures.append("Runtime player has no skinned mesh bound to its active skeleton for variant " + str(variant))

        if not is_instance_valid(visual.kinemiq_retarget_modifier) or not visual.kinemiq_retarget_modifier.active:
            failures.append("Runtime KinemIQ retarget modifier is inactive for variant " + str(variant))
        if not is_instance_valid(visual.rigged_animation_player):
            failures.append("Runtime KinemIQ animation player is missing for variant " + str(variant))

        var head_visible := false
        if not visual.rigged_grab3d_body:
            var head = visual._find_head_mesh(visual.rigged_skeleton) if is_instance_valid(visual.rigged_skeleton) else null
            head_visible = head != null and head.mesh != null and head.skin != null and head.visible
            if not head_visible:
                failures.append("Runtime Quaternius player head mesh is missing, unskinned or hidden for variant " + str(variant))
        else:
            # Youth and man-slim models retain their authored, integrated head;
            # they intentionally do not use Quaternius modular head swaps.
            head_visible = visible_skinned_meshes > 0
            if not head_visible:
                failures.append("Runtime authored youth/full-body model has no visible skinned head/body geometry for variant " + str(variant))

        print("PLAYER RUNTIME VARIANT ", variant,
            ": visible_skinned_meshes=", visible_skinned_meshes,
            " bound_meshes=", correctly_bound_meshes,
            " skeleton_bones=", visual.rigged_skeleton.get_bone_count() if is_instance_valid(visual.rigged_skeleton) else 0,
            " head_or_full_body_visible=", head_visible)

        visual.queue_free()
        await process_frame

    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return

    print("PASS: every roster body variant imports and renders a complete skinned player with a visible head, bound body meshes and active KinemIQ retarget.")
    quit(0)

func _collect(node: Node, skeletons: Array[Skeleton3D], meshes: Array[MeshInstance3D]) -> void:
    if node is Skeleton3D:
        skeletons.append(node as Skeleton3D)
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect(child, skeletons, meshes)

func _collect_label3d(node: Node, labels: Array[Label3D]) -> void:
    if node is Label3D:
        labels.append(node as Label3D)
    for child in node.get_children():
        _collect_label3d(child, labels)

func _collect_meshes(node: Node, meshes: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect_meshes(child, meshes)
