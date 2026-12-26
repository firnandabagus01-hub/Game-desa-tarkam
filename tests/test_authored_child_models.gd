extends SceneTree

const SOURCES := [
    "asian-boy.glb",
    "black-boy-character.glb",
    "indian-boy-character.glb",
    "young-boy-character.glb",
    "teenage-boy-character.glb",
    "teenage-girl-character.glb"
]

var report: Array[Dictionary] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for filename in SOURCES:
        var path: String = "res://assets/_ci_child_models/" + filename
        if not FileAccess.file_exists(path):
            push_error("AUTHORED HEAD SOURCE FAILED: missing " + filename)
            quit(1)
            return
        var packed := ResourceLoader.load(path) as PackedScene
        if packed == null:
            push_error("AUTHORED HEAD SOURCE FAILED: Godot could not import " + filename)
            quit(1)
            return
        var instance := packed.instantiate()
        var meshes: Array[MeshInstance3D] = []
        var skeletons: Array[Skeleton3D] = []
        var players: Array[AnimationPlayer] = []
        _collect(instance, meshes, skeletons, players)
        if meshes.is_empty():
            push_error("AUTHORED HEAD SOURCE FAILED: no mesh in " + filename)
            instance.free()
            quit(1)
            return
        var triangle_count := 0
        var surface_count := 0
        var bounds := AABB()
        var has_bounds := false
        for mesh_instance in meshes:
            if mesh_instance.mesh == null:
                continue
            surface_count += mesh_instance.mesh.get_surface_count()
            triangle_count += mesh_instance.mesh.get_faces().size() / 3
            var mesh_bounds := mesh_instance.transform * mesh_instance.mesh.get_aabb()
            bounds = mesh_bounds if not has_bounds else bounds.merge(mesh_bounds)
            has_bounds = true
        var clips: Array[String] = []
        for player in players:
            for clip in player.get_animation_list():
                clips.append(str(clip))
        report.append({
            "file": filename,
            "mesh_count": meshes.size(),
            "surface_count": surface_count,
            "triangles": triangle_count,
            "skeleton_count": skeletons.size(),
            "bone_counts": skeletons.map(func(s: Skeleton3D) -> int: return s.get_bone_count()),
            "animation_clips": clips,
            "bounds": {
                "position": [bounds.position.x, bounds.position.y, bounds.position.z],
                "size": [bounds.size.x, bounds.size.y, bounds.size.z]
            } if has_bounds else {}
        })
        instance.free()

    var output := FileAccess.open("res://tests/authored_child_models_report.json", FileAccess.WRITE)
    if output == null:
        push_error("AUTHORED HEAD SOURCE FAILED: could not write report")
        quit(1)
        return
    output.store_string(JSON.stringify({"status":"pass","models":report}, "\t"))
    output.close()
    print("AUTHORED CHILD MODEL PASS: all six CC0 face-and-hair source GLBs imported into Godot 4.4.1.")
    quit(0)

func _collect(node: Node, meshes: Array[MeshInstance3D], skeletons: Array[Skeleton3D], players: Array[AnimationPlayer]) -> void:
    if node is MeshInstance3D:
        meshes.append(node)
    if node is Skeleton3D:
        skeletons.append(node)
    if node is AnimationPlayer:
        players.append(node)
    for child in node.get_children():
        _collect(child, meshes, skeletons, players)
