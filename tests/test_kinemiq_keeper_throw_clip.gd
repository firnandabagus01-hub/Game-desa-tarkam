extends SceneTree

const CONVERTER = preload("res://scripts/tarkam/actors/kinemiq_animation_converter.gd")
const CLIP_PATH := "res://assets/animations/kinemiq_cc0/action_overhand_throw.glb"
const REQUIRED_SOURCE_BONES := [
    "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head",
    "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l",
    "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r",
    "thigh_l", "calf_l", "foot_l", "ball_l",
    "thigh_r", "calf_r", "foot_r", "ball_r"
]

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KINEMIQ KEEPER THROW CLIP TEST FAILED: " + message)
    quit(1)
    return false

func _find_node_of_type(node: Node, type_name: String) -> Node:
    if node.get_class() == type_name:
        return node
    for child in node.get_children():
        var found := _find_node_of_type(child, type_name)
        if found != null:
            return found
    return null

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    if not _expect(FileAccess.file_exists(CLIP_PATH), "CC0 keeper throw GLB must be present in the repository."):
        return
    var document := GLTFDocument.new()
    var state := GLTFState.new()
    if not _expect(document.append_from_file(CLIP_PATH, state) == OK, "Godot must parse the keeper throw GLB."):
        return
    var scene := document.generate_scene(state)
    if not _expect(scene != null, "Godot must generate a scene from the keeper throw GLB."):
        return
    root.add_child(scene)
    var skeleton := _find_node_of_type(scene, "Skeleton3D") as Skeleton3D
    var player := _find_node_of_type(scene, "AnimationPlayer") as AnimationPlayer
    if not _expect(skeleton != null, "Keeper throw GLB must include its humanoid skeleton."):
        return
    if not _expect(player != null, "Keeper throw GLB must include an AnimationPlayer."):
        return
    for bone_name in REQUIRED_SOURCE_BONES:
        if not _expect(skeleton.find_bone(bone_name) >= 0, "Missing source bone: " + bone_name):
            return
    var animations := player.get_animation_list()
    if not _expect(not animations.is_empty(), "Keeper throw GLB must contain an animation clip."):
        return
    var animation := player.get_animation(animations[0])
    if not _expect(animation != null and animation.length >= 1.0 and animation.length <= 2.0,
            "Authored throw animation must retain its expected 1–2 second duration."):
        return
    if not _expect(animation.get_track_count() >= 50, "Authored throw clip must retain full-body transform tracks."):
        return
    print("KEEPER THROW RAW TRACK COUNT: ", animation.get_track_count())
    for track_index in range(animation.get_track_count()):
        print("KEEPER THROW SOURCE TRACK ", track_index, ": ", animation.track_get_path(track_index))
    var valid_bones: Dictionary = {}
    for bone_name in REQUIRED_SOURCE_BONES:
        valid_bones[CONVERTER._normalize_bone_name(bone_name)] = true
    var skeleton_path := player.get_path_to(skeleton)
    var converted: Animation = CONVERTER.to_skeleton_tracks(animation, skeleton_path, valid_bones)
    print("KEEPER THROW LEGACY CONVERTER TRACK COUNT: ", converted.get_track_count() if converted != null else -1)
    print("KINEMIQ CC0 KEEPER THROW GLB SOURCE SKELETON AND ANIMATION PASS")
    quit(0)
