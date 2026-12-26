extends SceneTree

const ROOT_PATH := "res://assets/_ci_modular_characters"
var report: Array[Dictionary] = []
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var root_dir := DirAccess.open(ROOT_PATH)
    if root_dir == null:
        push_error("MODULAR CHARACTER INSPECTION FAILED: source folder missing")
        quit(1)
        return
    _scan(root_dir, ROOT_PATH)
    if report.is_empty():
        push_error("MODULAR CHARACTER INSPECTION FAILED: no supported 3D files imported")
        quit(1)
        return
    var output := FileAccess.open("res://tests/modular_character_report.json", FileAccess.WRITE)
    if output == null:
        push_error("MODULAR CHARACTER INSPECTION FAILED: cannot write report")
        quit(1)
        return
    output.store_string(JSON.stringify({"models": report, "failures": failures}, "\t"))
    output.close()
    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return
    print("MODULAR CHARACTER INSPECTION PASS: imported Quaternius modular character parts in Godot 4.4.1.")
    quit(0)

func _scan(directory: DirAccess, path: String) -> void:
    directory.list_dir_begin()
    var entry := directory.get_next()
    while not entry.is_empty():
        if entry.begins_with("."):
            entry = directory.get_next()
            continue
        var full_path := path.path_join(entry)
        if directory.current_is_dir():
            var child := DirAccess.open(full_path)
            if child != null:
                _scan(child, full_path)
        elif entry.get_extension().to_lower() in ["gltf", "glb", "fbx"]:
            _inspect_model(full_path)
        entry = directory.get_next()
    directory.list_dir_end()

func _inspect_model(path: String) -> void:
    var packed := ResourceLoader.load(path) as PackedScene
    if packed == null:
        failures.append("Cannot import model: " + path)
        return
    var instance := packed.instantiate()
    var meshes: Array[MeshInstance3D] = []
    var skeletons: Array[Skeleton3D] = []
    var players: Array[AnimationPlayer] = []
    _collect(instance, meshes, skeletons, players)
    var triangles := 0
    var surfaces := 0
    var mesh_data: Array[Dictionary] = []
    for mesh_instance in meshes:
        var materials: Array[String] = []
        if mesh_instance.mesh != null:
            surfaces += mesh_instance.mesh.get_surface_count()
            triangles += mesh_instance.mesh.get_faces().size() / 3
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var material := mesh_instance.mesh.surface_get_material(surface_index)
                materials.append(material.resource_name if material != null else "none")
        var used_skin_bones: Array[String] = []
        if mesh_instance.skin != null and mesh_instance.mesh != null:
            var used_bind_indices: Dictionary = {}
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var arrays := mesh_instance.mesh.surface_get_arrays(surface_index)
                if arrays.size() <= Mesh.ARRAY_WEIGHTS:
                    continue
                var bone_indices := arrays[Mesh.ARRAY_BONES] as PackedInt32Array
                var bone_weights := arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
                var sample_count := mini(bone_indices.size(), bone_weights.size())
                for weight_index in range(sample_count):
                    if bone_weights[weight_index] > 0.001:
                        used_bind_indices[int(bone_indices[weight_index])] = true
            for bind_index in used_bind_indices:
                used_skin_bones.append(str(mesh_instance.skin.get_bind_name(int(bind_index))))
            used_skin_bones.sort()
        var mesh_resource_name: String = mesh_instance.mesh.resource_name if mesh_instance.mesh != null else "none"
        mesh_data.append({
            "node": str(mesh_instance.get_path()),
            "mesh": mesh_resource_name,
            "is_head_mesh": mesh_resource_name.to_lower().contains("_head"),
            "skinned": mesh_instance.skin != null,
            "skeleton_path": str(mesh_instance.skeleton),
            "used_skin_bones": used_skin_bones,
            "local_position": [mesh_instance.position.x, mesh_instance.position.y, mesh_instance.position.z],
            "local_rotation_degrees": [mesh_instance.rotation_degrees.x, mesh_instance.rotation_degrees.y, mesh_instance.rotation_degrees.z],
            "local_scale": [mesh_instance.scale.x, mesh_instance.scale.y, mesh_instance.scale.z],
            "materials": materials
        })
    var skeleton_data: Array[Dictionary] = []
    for skeleton in skeletons:
        var bones: Array[String] = []
        var signature_rows: Array[Dictionary] = []
        var selected_rest: Dictionary = {}
        for bone_index in range(skeleton.get_bone_count()):
            var bone_name: String = str(skeleton.get_bone_name(bone_index))
            bones.append(bone_name)
            if bone_index < 79:
                var rest: Transform3D = skeleton.get_bone_rest(bone_index)
                signature_rows.append({
                    "name": bone_name,
                    "parent": skeleton.get_bone_parent(bone_index),
                    "position": [rest.origin.x, rest.origin.y, rest.origin.z],
                    "rotation": [rest.basis.get_rotation_quaternion().x, rest.basis.get_rotation_quaternion().y, rest.basis.get_rotation_quaternion().z, rest.basis.get_rotation_quaternion().w],
                    "scale": [rest.basis.get_scale().x, rest.basis.get_scale().y, rest.basis.get_scale().z]
                })
            if bone_name in ["Hips", "Abdomen", "Torso", "Chest", "Neck", "Head"]:
                var global_rest: Transform3D = skeleton.get_bone_global_rest(bone_index)
                selected_rest[bone_name] = {
                    "position": [global_rest.origin.x, global_rest.origin.y, global_rest.origin.z],
                    "rotation": [global_rest.basis.get_rotation_quaternion().x, global_rest.basis.get_rotation_quaternion().y, global_rest.basis.get_rotation_quaternion().z, global_rest.basis.get_rotation_quaternion().w]
                }
        var signature_context := HashingContext.new()
        signature_context.start(HashingContext.HASH_SHA256)
        signature_context.update(JSON.stringify(signature_rows).to_utf8_buffer())
        skeleton_data.append({
            "node": str(skeleton.get_path()),
            "bone_count": bones.size(),
            "bones": bones,
            "first_79_rest_signature": signature_context.finish().hex_encode(),
            "selected_global_rest": selected_rest
        })
    var clips: Array[String] = []
    for player in players:
        for clip in player.get_animation_list():
            clips.append(str(clip))
    report.append({
        "path": path,
        "mesh_count": meshes.size(),
        "triangles": triangles,
        "surface_count": surfaces,
        "mesh_nodes": mesh_data,
        "skeletons": skeleton_data,
        "animations": clips
    })
    instance.free()

func _collect(node: Node, meshes: Array[MeshInstance3D], skeletons: Array[Skeleton3D], players: Array[AnimationPlayer]) -> void:
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    if node is Skeleton3D:
        skeletons.append(node as Skeleton3D)
    if node is AnimationPlayer:
        players.append(node as AnimationPlayer)
    for child in node.get_children():
        _collect(child, meshes, skeletons, players)
