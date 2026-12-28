import bpy
import bmesh
import json
import os
from collections import Counter, deque
from mathutils import Vector

MODEL_DIR = os.environ.get("MODEL_DIR", "assets/_ci_grab3d_children")
OUTPUT_DIR = os.environ.get("OUTPUT_DIR", "head-extraction-candidates")
REPORT_PATH = os.environ.get("REPORT_PATH", "head-extraction-candidates.json")
FILES = [
    "teen-character-rigged.glb",
    "teen-girl-rigged.glb",
    "hoodie-teen-rigged.glb",
    "child-rigged.glb",
    "kid-in-snowsuit-rigged.glb",
]
THRESHOLDS = (0.15, 0.35, 0.55)
HEAD_GROUP_NAMES = {"head", "headfront", "head_end", "neck"}


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def component_count(vertices, edges):
    adjacency = {v: set() for v in vertices}
    for edge in edges:
        a, b = edge.verts
        adjacency[a].add(b)
        adjacency[b].add(a)
    remaining = set(vertices)
    count = 0
    while remaining:
        count += 1
        queue = [remaining.pop()]
        while queue:
            current = queue.pop()
            for neighbor in adjacency[current]:
                if neighbor in remaining:
                    remaining.remove(neighbor)
                    queue.append(neighbor)
    return count


def boundary_component_count(boundary_edges):
    adjacency = {}
    for edge in boundary_edges:
        a, b = edge.verts
        adjacency.setdefault(a, set()).add(b)
        adjacency.setdefault(b, set()).add(a)
    remaining = set(adjacency)
    count = 0
    while remaining:
        count += 1
        queue = [remaining.pop()]
        while queue:
            current = queue.pop()
            for neighbor in adjacency.get(current, ()):
                if neighbor in remaining:
                    remaining.remove(neighbor)
                    queue.append(neighbor)
    return count


def export_candidate(source_obj, armature, filename, threshold):
    candidate = source_obj.copy()
    candidate.data = source_obj.data.copy()
    candidate.name = "HeadCandidate_" + filename.replace(".glb", "") + "_" + str(int(threshold * 100))
    bpy.context.collection.objects.link(candidate)

    head_indices = {
        group.index for group in source_obj.vertex_groups
        if group.name.lower() in HEAD_GROUP_NAMES
    }
    if not head_indices:
        bpy.data.objects.remove(candidate, do_unlink=True)
        return {"status": "skipped", "reason": "no head-related vertex groups"}

    bm = bmesh.new()
    bm.from_mesh(candidate.data)
    deform = bm.verts.layers.deform.active
    if deform is None:
        bm.free()
        bpy.data.objects.remove(candidate, do_unlink=True)
        return {"status": "skipped", "reason": "mesh has no deform weights"}

    kept_faces = []
    removed_faces = []
    for face in bm.faces:
        weights = []
        for vertex in face.verts:
            weights.append(sum(vertex[deform].get(index, 0.0) for index in head_indices))
        if weights and min(weights) >= threshold:
            kept_faces.append(face)
        else:
            removed_faces.append(face)

    source_face_count = len(bm.faces)
    bmesh.ops.delete(bm, geom=removed_faces, context="FACES")
    loose_edges = [edge for edge in bm.edges if not edge.link_faces]
    if loose_edges:
        bmesh.ops.delete(bm, geom=loose_edges, context="EDGES")
    loose_vertices = [vertex for vertex in bm.verts if not vertex.link_faces]
    if loose_vertices:
        bmesh.ops.delete(bm, geom=loose_vertices, context="VERTS")

    vertex_count = len(bm.verts)
    face_count = len(bm.faces)
    edge_count = len(bm.edges)
    boundary_edges = [edge for edge in bm.edges if edge.is_boundary]
    components = component_count(list(bm.verts), list(bm.edges)) if bm.verts else 0
    boundary_components = boundary_component_count(boundary_edges)
    material_counts = Counter(face.material_index for face in bm.faces)
    coords = [vertex.co.copy() for vertex in bm.verts]
    bounds = None
    if coords:
        minimum = Vector((min(v.x for v in coords), min(v.y for v in coords), min(v.z for v in coords)))
        maximum = Vector((max(v.x for v in coords), max(v.y for v in coords), max(v.z for v in coords)))
        bounds = {"min": list(minimum), "max": list(maximum), "size": list(maximum - minimum)}

    bm.to_mesh(candidate.data)
    candidate.data.update()
    bm.free()

    result = {
        "status": "candidate" if face_count > 0 else "empty",
        "file": filename,
        "threshold": threshold,
        "source_faces": source_face_count,
        "retained_faces": face_count,
        "retained_vertices": vertex_count,
        "retained_edges": edge_count,
        "connected_components": components,
        "boundary_edges": len(boundary_edges),
        "boundary_components": boundary_components,
        "material_face_counts": {str(k): v for k, v in material_counts.items()},
        "bounds": bounds,
        "armature": armature.name if armature else None,
    }

    if face_count > 0 and armature is not None:
        os.makedirs(OUTPUT_DIR, exist_ok=True)
        output_path = os.path.join(
            OUTPUT_DIR,
            filename.replace(".glb", "") + "_head_" + str(int(threshold * 100)) + ".glb",
        )
        bpy.ops.object.select_all(action="DESELECT")
        candidate.select_set(True)
        armature.select_set(True)
        bpy.context.view_layer.objects.active = candidate
        bpy.ops.export_scene.gltf(
            filepath=output_path,
            export_format="GLB",
            use_selection=True,
            export_animations=False,
        )
        result["output"] = output_path
        result["output_bytes"] = os.path.getsize(output_path)

    candidate_mesh = candidate.data
    bpy.data.objects.remove(candidate, do_unlink=True)
    if candidate_mesh.users == 0:
        bpy.data.meshes.remove(candidate_mesh)
    return result


def inspect_file(filename):
    clear_scene()
    path = os.path.join(MODEL_DIR, filename)
    bpy.ops.import_scene.gltf(filepath=path)
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not armatures:
        return {"file": filename, "status": "failed", "reason": "no armature imported"}

    armature = armatures[0]
    results = []
    for mesh in meshes:
        group_names = [group.name for group in mesh.vertex_groups]
        if not any(name.lower() in HEAD_GROUP_NAMES for name in group_names):
            continue
        for threshold in THRESHOLDS:
            results.append(export_candidate(mesh, armature, filename, threshold))
    return {
        "file": filename,
        "status": "inspected",
        "armature": armature.name,
        "bone_count": len(armature.data.bones),
        "mesh_candidates": results,
    }


os.makedirs(OUTPUT_DIR, exist_ok=True)
results = [inspect_file(filename) for filename in FILES]
summary = {
    "status": "candidate_extraction_complete",
    "policy": "Source meshes are never modified; each threshold exports a separate experimental head candidate.",
    "thresholds": list(THRESHOLDS),
    "models": results,
}
with open(REPORT_PATH, "w", encoding="utf-8") as report:
    json.dump(summary, report, indent=2)
print("GRAB3D HEAD CANDIDATE EXTRACTION COMPLETE")
for model in results:
    for candidate in model.get("mesh_candidates", []):
        print(
            model["file"],
            "threshold", candidate.get("threshold"),
            "faces", candidate.get("retained_faces"),
            "components", candidate.get("connected_components"),
            "boundary_components", candidate.get("boundary_components"),
            "status", candidate.get("status"),
        )
