extends SceneTree

const ROOT_PATH := "res://assets/_ci_quaternius/Base Characters/Godot - UE"
var report: Array[Dictionary] = []
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var root_dir := DirAccess.open(ROOT_PATH)
    if root_dir == null:
        push_error("QUATERNIUS IMPORT FAILED: expected Godot - UE folder missing")
        quit(1)
        return
    _scan(root_dir, ROOT_PATH)
    if report.is_empty():
        push_error("QUATERNIUS IMPORT FAILED: no GLTF/GLB files found")
        quit(1)
        return
    var output := FileAccess.open("res://tests/quaternius_character_report.json", FileAccess.WRITE)
    if output == null:
        push_error("QUATERNIUS IMPORT FAILED: cannot write report")
        quit(1)
        return
    output.store_string(JSON.stringify({"models": report, "failures": failures}, "\t"))
    output.close()
    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return
    print("QUATERNIUS CHARACTER PASS: all selected authored GLTF character and hair assets imported in Godot 4.4.1.")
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
        elif entry.get_extension().to_lower() in ["gltf", "glb"]:
            _inspect_model(full_path)
        entry = directory.get_next()
    directory.list_dir_end()

func _inspect_model(path: String) -> void:
    var packed := ResourceLoader.load(path) as PackedScene
    if packed == null:
        failures.append("QUATERNIUS IMPORT FAILED: cannot load " + path)
        return
    var instance := packed.instantiate()
    var meshes: Array[MeshInstance3D] = []
    var skeletons: Array[Skeleton3D] = []
    var players: Array[AnimationPlayer] = []
    _collect(instance, meshes, skeletons, players)
    var triangle_count := 0
    var surface_count := 0
    var skinned_mesh_count := 0
    var materials: Array[String] = []
    for mesh_instance in meshes:
        if mesh_instance.skin != null:
            skinned_mesh_count += 1
        if mesh_instance.mesh == null:
            continue
        surface_count += mesh_instance.mesh.get_surface_count()
        triangle_count += mesh_instance.mesh.get_faces().size() / 3
        for surface_index in range(mesh_instance.mesh.get_surface_count()):
            var material := mesh_instance.mesh.surface_get_material(surface_index)
            var material_name := material.resource_name if material != null else "none"
            if not materials.has(material_name):
                materials.append(material_name)
    var skeleton_data: Array[Dictionary] = []
    for skeleton in skeletons:
        var bones: Array[String] = []
        for bone_index in range(skeleton.get_bone_count()):
            bones.append(skeleton.get_bone_name(bone_index))
        skeleton_data.append({"name": skeleton.name, "bone_count": bones.size(), "bones": bones})
    var animations: Array[String] = []
    for player in players:
        for clip_name in player.get_animation_list():
            animations.append(str(clip_name))
    report.append({
        "path": path,
        "mesh_count": meshes.size(),
        "skinned_mesh_count": skinned_mesh_count,
        "surface_count": surface_count,
        "triangles": triangle_count,
        "skeletons": skeleton_data,
        "animations": animations,
        "materials": materials
    })
    if path.get_file().to_lower().contains("fullbody") and (skeletons.is_empty() or skinned_mesh_count == 0):
        failures.append("QUATERNIUS IMPORT FAILED: full-body model is not skinned: " + path)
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
