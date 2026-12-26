extends SceneTree

const SOURCE_FILES := [
    "teen-character-rigged.glb",
    "teen-girl-rigged.glb",
    "hoodie-teen-rigged.glb",
    "child-rigged.glb",
    "kid-in-snowsuit-rigged.glb"
]

var model_reports: Array[Dictionary] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for filename in SOURCE_FILES:
        var path: String = "res://assets/_ci_grab3d_children/" + filename
        if not FileAccess.file_exists(path):
            push_error("GRAB3D CHILD INSPECTION FAILED: missing " + filename)
            quit(1)
            return
        var packed: PackedScene = ResourceLoader.load(path) as PackedScene
        if packed == null:
            push_error("GRAB3D CHILD INSPECTION FAILED: Godot could not import " + filename)
            quit(1)
            return
        var instance: Node = packed.instantiate()
        var meshes: Array[MeshInstance3D] = []
        var skeletons: Array[Skeleton3D] = []
        var players: Array[AnimationPlayer] = []
        _collect(instance, meshes, skeletons, players)

        var mesh_reports: Array[Dictionary] = []
        var total_triangles := 0
        for mesh_instance in meshes:
            if mesh_instance.mesh == null:
                continue
            var triangle_count: int = int(mesh_instance.mesh.get_faces().size() / 3)
            total_triangles += triangle_count
            var materials: Array[String] = []
            var material_hints_head := false
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var material: Material = mesh_instance.mesh.surface_get_material(surface_index)
                var material_name: String = str(material.resource_name) if material != null else "none"
                materials.append(material_name)
                var lower_name: String = material_name.to_lower()
                if lower_name.contains("hair") or lower_name.contains("eye") or lower_name.contains("eyebrow") or lower_name.contains("skin") or lower_name.contains("face"):
                    material_hints_head = true
            var mesh_name: String = mesh_instance.mesh.resource_name
            var node_path: String = str(instance.get_path_to(mesh_instance))
            var skin_names: Array[String] = []
            if mesh_instance.skin != null:
                for bind_index in range(mesh_instance.skin.get_bind_count()):
                    skin_names.append(str(mesh_instance.skin.get_bind_name(bind_index)))
            mesh_reports.append({
                "node_path": node_path,
                "mesh_name": mesh_name,
                "triangle_count": triangle_count,
                "surface_count": mesh_instance.mesh.get_surface_count(),
                "materials": materials,
                "skin_bind_count": skin_names.size(),
                "skin_bind_names": skin_names,
                "name_hints_head": mesh_name.to_lower().contains("head") or mesh_name.to_lower().contains("hair") or node_path.to_lower().contains("head") or node_path.to_lower().contains("hair"),
                "material_hints_head": material_hints_head
            })

        var skeleton_reports: Array[Dictionary] = []
        for skeleton in skeletons:
            var bone_names: Array[String] = []
            for bone_index in range(skeleton.get_bone_count()):
                bone_names.append(skeleton.get_bone_name(bone_index))
            skeleton_reports.append({
                "name": skeleton.name,
                "bone_count": skeleton.get_bone_count(),
                "bone_names": bone_names
            })

        var clips: Array[Dictionary] = []
        for player in players:
            for clip_name in player.get_animation_list():
                var animation: Animation = player.get_animation(clip_name)
                clips.append({
                    "player": str(player.get_path()),
                    "name": str(clip_name),
                    "duration": animation.length if animation != null else 0.0,
                    "track_count": animation.get_track_count() if animation != null else 0
                })

        model_reports.append({
            "file": filename,
            "mesh_count": mesh_reports.size(),
            "total_triangles": total_triangles,
            "meshes": mesh_reports,
            "skeletons": skeleton_reports,
            "animation_clips": clips
        })
        instance.free()

    var output_path := "res://tests/grab3d_children_import_report.json"
    var output := FileAccess.open(output_path, FileAccess.WRITE)
    if output == null:
        push_error("GRAB3D CHILD INSPECTION FAILED: report could not be written")
        quit(1)
        return
    output.store_string(JSON.stringify({"status":"pass","models":model_reports}, "\t"))
    output.close()
    print("GRAB3D CHILD SOURCE INSPECTION PASS: all five CC0 AI-assisted rigged models imported into Godot 4.4.1.")
    quit(0)

func _collect(node: Node, meshes: Array[MeshInstance3D], skeletons: Array[Skeleton3D], players: Array[AnimationPlayer]) -> void:
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    if node is Skeleton3D:
        skeletons.append(node as Skeleton3D)
    if node is AnimationPlayer:
        players.append(node as AnimationPlayer)
    for child in node.get_children():
        _collect(child, meshes, skeletons, players)
