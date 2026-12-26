extends SceneTree

const ROOT := "res://assets/animations/kinemiq_cc0/"
const CLIPS := [
    "Idle_relaxed.glb",
    "Walk_forwards.glb",
    "Run_jog_forwards.glb",
    "Run_sprint.glb",
    "Death_fall_backwards.glb",
    "Move_get_up_from_the_ground.glb"
]

var failures := 0
var mannequin_bone_names: Dictionary = {}

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    print("=== KINEMIQ GLB IMPORT REGRESSION ===")
    _check_gltf("KinemIQ_Mannequin.glb", true)
    for clip in CLIPS:
        _check_gltf(clip, false)

    if failures == 0:
        print("PASS: KinemIQ mannequin, six clips, and bone-track topology imported.")
        quit(0)
    else:
        push_error("FAIL: %d KinemIQ import check(s) failed." % failures)
        quit(1)

func _check_gltf(filename: String, require_skeleton: bool) -> void:
    var path := ROOT + filename
    print("--- ", filename, " ---")

    # Load GLB through Godot's glTF API. ResourceLoader.load(.glb) is not
    # guaranteed to expose a PackedScene in a --script-only invocation.
    var document := GLTFDocument.new()
    var state := GLTFState.new()
    var parse_error := document.append_from_file(path, state)
    if parse_error != OK:
        _fail("%s: GLTFDocument.append_from_file gagal (error %d)" % [
            filename, parse_error
        ])
        return

    var instance := document.generate_scene(state)
    if instance == null:
        _fail(filename + ": GLTFDocument.generate_scene menghasilkan null")
        return

    var players: Array[AnimationPlayer] = []
    var skeletons: Array[Skeleton3D] = []
    _collect(instance, players, skeletons)

    print("AnimationPlayer: ", players.size())
    print("Skeleton3D: ", skeletons.size())

    var total_animations := 0
    var total_tracks := 0
    var matched_bone_tracks: Dictionary = {}
    for player in players:
        for animation_name in player.get_animation_list():
            var animation := player.get_animation(animation_name)
            if animation == null:
                continue
            total_animations += 1
            total_tracks += animation.get_track_count()
            if not require_skeleton:
                _check_source_rig_conversion(animation, filename)
            for track_index in range(animation.get_track_count()):
                var track_path: NodePath = animation.track_get_path(track_index)
                if track_path.get_name_count() <= 0:
                    continue
                var target_name := _normalize_bone_name(
                    str(track_path.get_name(track_path.get_name_count() - 1))
                )
                if mannequin_bone_names.has(target_name):
                    matched_bone_tracks[target_name] = true
            print("  CLIP ", animation_name,
                " tracks=", animation.get_track_count(),
                " duration=", animation.length)

    print("Total clips: ", total_animations)
    print("Total tracks: ", total_tracks)

    if players.is_empty():
        _fail(filename + ": AnimationPlayer tidak ditemukan")
    if total_animations == 0:
        _fail(filename + ": tidak ada klip animasi")
    if total_tracks == 0:
        _fail(filename + ": seluruh track animasi kosong")

    if require_skeleton:
        _dump_skeleton_topology(skeletons)
        _dump_scene_hierarchy(instance, "MANNEQUIN", 8)
        _dump_animation_track_samples(players)
        var max_bones := 0
        for skeleton in skeletons:
            max_bones = maxi(max_bones, skeleton.get_bone_count())
        print("Maximum skeleton bones: ", max_bones)
        if max_bones < 60:
            _fail(filename + ": skeleton mannequin kurang dari 60 tulang")
        else:
            for skeleton in skeletons:
                for bone_index in range(skeleton.get_bone_count()):
                    mannequin_bone_names[_normalize_bone_name(
                        skeleton.get_bone_name(bone_index)
                    )] = true
            print("Registered mannequin bone names: ", mannequin_bone_names.size())
    else:
        if filename == CLIPS[0]:
            _dump_scene_hierarchy(instance, "IDLE CLIP", 3)
            _dump_animation_track_samples(players)
        print("Animation target names matching mannequin bones: ",
            matched_bone_tracks.size())
        var minimum_matches := maxi(18, int(ceil(float(total_tracks) * 0.65)))
        if matched_bone_tracks.size() < minimum_matches:
            _fail("%s: target track yang cocok kurang dari ambang %d (ditemukan %d dari %d track)" % [
                filename, minimum_matches, matched_bone_tracks.size(), total_tracks
            ])

    instance.free()


func _check_source_rig_conversion(source: Animation, filename: String) -> void:
    var converted := TarkamKinemIQAnimationConverter.to_skeleton_tracks(
        source,
        NodePath("KinemIQ_Mannequin/Scene/Armature/Skeleton3D"),
        mannequin_bone_names
    )
    if converted == null:
        _fail(filename + ": konversi track menghasilkan null")
        return

    var source_bone_tracks := 0
    for track_index in range(converted.get_track_count()):
        var target_path := converted.track_get_path(track_index)
        if target_path.get_subname_count() != 1:
            _fail(filename + ": jalur track skeleton tidak memiliki satu nama tulang")
            continue
        source_bone_tracks += 1

    print("Converted source Skeleton3D tracks: ", source_bone_tracks,
        " / ", source.get_track_count())
    if source_bone_tracks < 18:
        _fail("%s: track hasil konversi kurang dari 18 (%d)" % [
            filename, source_bone_tracks
        ])
    # Animation is RefCounted; let reference counting release this resource.

func _dump_skeleton_topology(skeletons: Array[Skeleton3D]) -> void:
    for skeleton in skeletons:
        print("SKELETON NODE: ", skeleton.name, " parent=", skeleton.get_parent().name if skeleton.get_parent() != null else "<none>")
        for bone_index in range(skeleton.get_bone_count()):
            var parent_index := skeleton.get_bone_parent(bone_index)
            var rest := skeleton.get_bone_rest(bone_index)
            print("BONE ", bone_index, " name=", skeleton.get_bone_name(bone_index),
                " parent=", parent_index,
                " parent_name=", skeleton.get_bone_name(parent_index) if parent_index >= 0 else "<root>",
                " rest_origin=", rest.origin,
                " rest_basis=", rest.basis.get_euler())

func _dump_scene_hierarchy(node: Node, label: String, max_depth: int,
        depth: int = 0) -> void:
    if depth > max_depth:
        return
    var prefix := "  ".repeat(depth)
    var detail := ""
    if node is Node3D:
        var spatial := node as Node3D
        detail = " pos=%s rot=%s scale=%s" % [
            str(spatial.position), str(spatial.rotation), str(spatial.scale)
        ]
    print(label, " NODE ", prefix, node.name, " type=", node.get_class(), detail)
    for child in node.get_children():
        _dump_scene_hierarchy(child, label, max_depth, depth + 1)

func _dump_animation_track_samples(players: Array[AnimationPlayer]) -> void:
    for player in players:
        for animation_name in player.get_animation_list():
            var animation := player.get_animation(animation_name)
            if animation == null:
                continue
            for track_index in range(mini(animation.get_track_count(), 12)):
                print("TRACK ", track_index,
                    " type=", animation.track_get_type(track_index),
                    " path=", animation.track_get_path(track_index),
                    " key0=", animation.track_get_key_value(track_index, 0))

func _normalize_bone_name(value: String) -> String:
    return value.to_lower().replace(" ", "").replace("_", "").replace("-", "")

func _collect(node: Node, players: Array[AnimationPlayer],
        skeletons: Array[Skeleton3D]) -> void:
    if node is AnimationPlayer:
        players.append(node as AnimationPlayer)
    if node is Skeleton3D:
        skeletons.append(node as Skeleton3D)
    for child in node.get_children():
        _collect(child, players, skeletons)

func _fail(message: String) -> void:
    failures += 1
    push_error(message)
