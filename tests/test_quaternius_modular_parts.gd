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
        mesh_data.append({
            "node": str(mesh_instance.get_path()),
            "mesh": mesh_instance.mesh.resource_name if mesh_instance.mesh != null else "none",
            "skinned": mesh_instance.skin != null,
            "skeleton_path": str(mesh_instance.skeleton),
            "materials": materials
        })
    var skeleton_data: Array[Dictionary] = []
    for skeleton in skeletons:
        var bones: Array[String] = []
        for bone_index in range(skeleton.get_bone_count()):
            bones.append(skeleton.get_bone_name(bone_index))
        skeleton_data.append({"node": str(skeleton.get_path()), "bone_count": bones.size(), "bones": bones})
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
