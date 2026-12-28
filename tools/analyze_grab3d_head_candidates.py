import bpy
import bmesh
import json
import os
from collections import Counter
from mathutils import Vector

INPUT_DIR = os.environ.get("CANDIDATE_DIR", "candidate-artifact/head-extraction-candidates")
OUTPUT_DIR = os.environ.get("PREVIEW_DIR", "head-candidate-previews")
REPORT_PATH = os.environ.get("REPORT_PATH", "head-candidate-analysis.json")
RENDER_THRESHOLDS = {"55"}


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def analyze_mesh(mesh_obj):
    bm = bmesh.new()
    bm.from_mesh(mesh_obj.data)
    adjacency = {vertex: set() for vertex in bm.verts}
    for edge in bm.edges:
        a, b = edge.verts
        adjacency[a].add(b)
        adjacency[b].add(a)

    remaining = set(bm.verts)
    component_ids = {}
    component_faces = []
    while remaining:
        component_id = len(component_faces)
        queue = [remaining.pop()]
        component_ids[queue[0]] = component_id
        while queue:
            current = queue.pop()
            for neighbor in adjacency[current]:
                if neighbor in remaining:
                    remaining.remove(neighbor)
                    component_ids[neighbor] = component_id
                    queue.append(neighbor)
        component_faces.append(0)
    for face in bm.faces:
        component_faces[component_ids[face.verts[0]]] += 1

    boundary_edges = [edge for edge in bm.edges if edge.is_boundary]
    boundary_adjacency = {}
    for edge in boundary_edges:
        a, b = edge.verts
        boundary_adjacency.setdefault(a, set()).add(b)
        boundary_adjacency.setdefault(b, set()).add(a)
    boundary_remaining = set(boundary_adjacency)
    boundary_components = 0
    while boundary_remaining:
        boundary_components += 1
        queue = [boundary_remaining.pop()]
        while queue:
            current = queue.pop()
            for neighbor in boundary_adjacency.get(current, ()):
                if neighbor in boundary_remaining:
                    boundary_remaining.remove(neighbor)
                    queue.append(neighbor)

    coords = [vertex.co.copy() for vertex in bm.verts]
    if coords:
        minimum = Vector((min(v.x for v in coords), min(v.y for v in coords), min(v.z for v in coords)))
        maximum = Vector((max(v.x for v in coords), max(v.y for v in coords), max(v.z for v in coords)))
        bounds = {"min": list(minimum), "max": list(maximum), "size": list(maximum - minimum)}
    else:
        bounds = None

    face_total = len(bm.faces)
    bm.free()
    component_faces.sort(reverse=True)
    return {
        "vertices": len(mesh_obj.data.vertices),
        "faces": face_total,
        "connected_components": len(component_faces),
        "largest_component_faces": component_faces[:12],
        "largest_component_share": (component_faces[0] / face_total) if component_faces and face_total else 0.0,
        "boundary_edges": len(boundary_edges),
        "boundary_components": boundary_components,
        "material_slots": [slot.material.name if slot.material else None for slot in mesh_obj.material_slots],
        "bounds": bounds,
    }


def render_candidate(mesh_obj, armature, output_path, view_sign):
    scene = bpy.context.scene
    for obj in list(scene.objects):
        if obj.type in {"CAMERA", "LIGHT"}:
            bpy.data.objects.remove(obj, do_unlink=True)

    world_corners = [mesh_obj.matrix_world @ Vector(corner) for corner in mesh_obj.bound_box]
    minimum = Vector((
        min(point.x for point in world_corners),
        min(point.y for point in world_corners),
        min(point.z for point in world_corners),
    ))
    maximum = Vector((
        max(point.x for point in world_corners),
        max(point.y for point in world_corners),
        max(point.z for point in world_corners),
    ))
    center = (minimum + maximum) * 0.5
    size = max((maximum - minimum).x, (maximum - minimum).y, (maximum - minimum).z, 1.0)
    camera_data = bpy.data.cameras.new("CandidatePreviewCamera")
    camera = bpy.data.objects.new("CandidatePreviewCamera", camera_data)
    scene.collection.objects.link(camera)
    camera.location = center + Vector((0.0, float(view_sign) * size * 2.8, size * 0.12))
    camera_data.type = "ORTHO"
    camera_data.clip_start = 0.01
    camera_data.clip_end = size * 12.0
    camera_data.ortho_scale = size * 1.55
    direction = center - camera.location
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera

    light_data = bpy.data.lights.new("CandidatePreviewLight", "AREA")
    light = bpy.data.objects.new("CandidatePreviewLight", light_data)
    scene.collection.objects.link(light)
    light.location = center + Vector((size * 1.2, -size * 1.8, size * 1.6))
    light_data.energy = 1700
    light_data.size = size * 1.6
    light.rotation_euler = (center - light.location).to_track_quat("-Z", "Y").to_euler()

    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_shadows = True
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 384
    scene.render.resolution_y = 384
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.world.color = (0.045, 0.045, 0.045)
    scene.render.filepath = output_path
    bpy.ops.render.render(write_still=True)


def inspect_file(path):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    if not meshes:
        return {"file": os.path.basename(path), "status": "failed", "reason": "no mesh"}
    mesh_obj = max(meshes, key=lambda obj: len(obj.data.polygons))
    armature = armatures[0] if armatures else None
    stats = analyze_mesh(mesh_obj)
    result = {
        "file": os.path.basename(path),
        "status": "analyzed",
        "armature": armature.name if armature else None,
        "bone_count": len(armature.data.bones) if armature else 0,
        **stats,
    }
    if armature is not None:
        stem = os.path.basename(path).replace(".glb", "")
        for sign, view_name in [(-1, "front_minus_y"), (1, "front_plus_y")]:
            output = os.path.join(OUTPUT_DIR, stem + "_" + view_name + ".png")
            render_candidate(mesh_obj, armature, output, sign)
            result.setdefault("previews", []).append(output)
    return result


os.makedirs(OUTPUT_DIR, exist_ok=True)
files = sorted(
    os.path.join(INPUT_DIR, name)
    for name in os.listdir(INPUT_DIR)
    if name.endswith(".glb") and any("_head_" + threshold + ".glb" in name for threshold in RENDER_THRESHOLDS)
)
results = [inspect_file(path) for path in files]
with open(REPORT_PATH, "w", encoding="utf-8") as report:
    json.dump({"status": "candidate_visual_analysis_complete", "candidates": results}, report, indent=2)
print("GRAB3D HEAD CANDIDATE ANALYSIS COMPLETE")
for item in results:
    print(item["file"], "faces", item.get("faces"), "components", item.get("connected_components"), "largest_share", round(item.get("largest_component_share", 0.0), 4), "boundary_components", item.get("boundary_components"))
