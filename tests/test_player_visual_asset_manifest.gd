extends SceneTree

const PLAYER_VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var constants: Dictionary = PLAYER_VISUAL_SCRIPT.get_script_constant_map()
    var model_paths: Array = constants.get("RIGGED_BODY_FILES", [])
    if model_paths.is_empty():
        failures.append("Player visual has no shipped humanoid model paths.")
    var visual = PLAYER_VISUAL_SCRIPT.new()
    for variant in range(12):
        visual.set_appearance(2, Color.WHITE, Color.BLACK, 1, 0, variant, variant)
        if visual.body_variant_index != posmod(variant, model_paths.size()):
            failures.append("Player body variant did not resolve to a shipped model: " + str(variant))
    visual.free()
    for model_path_value in model_paths:
        var model_path := str(model_path_value)
        if not FileAccess.file_exists(model_path):
            failures.append("Configured player model is missing from export: " + model_path)
            continue
        var packed := ResourceLoader.load(model_path) as PackedScene
        if packed == null:
            failures.append("Configured player model cannot be imported: " + model_path)
            continue
        var instance := packed.instantiate()
        var has_skeleton := _has_skeleton(instance)
        var has_skinned_mesh := _has_skinned_mesh(instance)
        if not has_skeleton or not has_skinned_mesh:
            failures.append("Configured player model is not a complete skinned humanoid: " + model_path)
        instance.free()
    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return
    print("PASS: every configured Android player model exists, imports and contains a skinned humanoid.")
    quit(0)

func _has_skeleton(node: Node) -> bool:
    if node is Skeleton3D:
        return true
    for child in node.get_children():
        if _has_skeleton(child):
            return true
    return false

func _has_skinned_mesh(node: Node) -> bool:
    if node is MeshInstance3D and (node as MeshInstance3D).skin != null:
        return true
    for child in node.get_children():
        if _has_skinned_mesh(child):
            return true
    return false
