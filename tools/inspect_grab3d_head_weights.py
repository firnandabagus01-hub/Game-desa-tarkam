import bpy, json, os
from collections import Counter

ROOT = os.environ.get("MODEL_DIR", "assets/_ci_grab3d_children")
FILES = [
    "teen-character-rigged.glb",
    "teen-girl-rigged.glb",
    "hoodie-teen-rigged.glb",
    "child-rigged.glb",
    "kid-in-snowsuit-rigged.glb",
]
REPORT = os.environ.get("REPORT_PATH", "grab3d-head-weight-report.json")

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

def inspect_file(filename):
    clear_scene()
    path = os.path.join(ROOT, filename)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = []
    armatures = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        groups = {g.name: g.index for g in obj.vertex_groups}
        head_names = [n for n in groups if n.lower() in ("head", "headfront", "head_end", "neck")]
        head_indices = {groups[n] for n in head_names}
        counts = Counter()
        weighted_vertices = 0
        face_hits = Counter()
        total_faces = len(obj.data.polygons)
        for v in obj.data.vertices:
            weights = [g.weight for g in v.groups if g.group in head_indices]
            if weights:
                weighted_vertices += 1
                for g in v.groups:
                    if g.group in head_indices:
                        counts[obj.vertex_groups[g.group].name] += 1
        for poly in obj.data.polygons:
            hit = sum(1 for vi in poly.vertices if any(g.group in head_indices and g.weight >= 0.15 for g in obj.data.vertices[vi].groups))
            if hit == len(poly.vertices):
                face_hits["all_vertices_head_weighted"] += 1
            if hit:
                face_hits["any_vertex_head_weighted"] += 1
        meshes.append({
            "object": obj.name,
            "vertices": len(obj.data.vertices),
            "triangles": sum(max(0, len(p.vertices)-2) for p in obj.data.polygons),
            "vertex_groups": list(groups.keys()),
            "head_related_groups": head_names,
            "weighted_vertex_counts_by_group": dict(counts),
            "vertices_with_head_related_weight": weighted_vertices,
            "faces_with_all_vertices_head_weighted": face_hits["all_vertices_head_weighted"],
            "faces_with_any_vertex_head_weighted": face_hits["any_vertex_head_weighted"],
            "armature_modifiers": [m.object.name if m.object else None for m in obj.modifiers if m.type == "ARMATURE"],
        })
    return {"file": filename, "meshes": meshes, "armatures": [{"name": a.name, "bones": [b.name for b in a.data.bones]} for a in armatures]}

results = [inspect_file(name) for name in FILES]
with open(REPORT, "w", encoding="utf-8") as f:
    json.dump({"status":"inspected","models":results}, f, indent=2)
print("GRAB3D HEAD WEIGHT INSPECTION COMPLETE")
for model in results:
    for mesh in model["meshes"]:
        print(model["file"], "vertices", mesh["vertices"], "head_groups", mesh["head_related_groups"], "weighted", mesh["vertices_with_head_related_weight"], "head_faces", mesh["faces_with_all_vertices_head_weighted"], "armature", mesh["armature_modifiers"])
