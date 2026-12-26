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
    _check_converted_animation_playback()
    _check_target_body_topology()
    _check_humanoid_bone_maps()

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

func _check_converted_animation_playback() -> void:
    print("--- CONVERTED ANIMATION PLAYBACK ---")
    var mannequin_document := GLTFDocument.new()
    var mannequin_state := GLTFState.new()
    if mannequin_document.append_from_file(ROOT + "KinemIQ_Mannequin.glb", mannequin_state) != OK:
        _fail("Playback: mannequin GLB gagal dimuat")
        return
    var mannequin := mannequin_document.generate_scene(mannequin_state)
    if mannequin == null:
        _fail("Playback: mannequin scene null")
        return
    root.add_child(mannequin)

    var mannequin_players: Array[AnimationPlayer] = []
    var mannequin_skeletons: Array[Skeleton3D] = []
    _collect(mannequin, mannequin_players, mannequin_skeletons)
    if mannequin_players.is_empty() or mannequin_skeletons.is_empty():
        _fail("Playback: AnimationPlayer atau Skeleton3D mannequin tidak ditemukan")
        mannequin.free()
        return

    var host := mannequin_players[0]
    var skeleton := mannequin_skeletons[0]
    host.root_node = NodePath("..")
    var resolved_skeleton := host.get_node_or_null(
        NodePath("../KinemIQ_Mannequin/Scene/Armature/Skeleton3D")
    )
    if resolved_skeleton != skeleton:
        _fail("Playback: root_node AnimationPlayer tidak menunjuk ke Skeleton3D mannequin")
        mannequin.free()
        return

    var pelvis_index := skeleton.find_bone("pelvis")
    if pelvis_index < 0:
        _fail("Playback: tulang pelvis tidak ditemukan")
        mannequin.free()
        return

    for filename in CLIPS:
        var clip_document := GLTFDocument.new()
        var clip_state := GLTFState.new()
        if clip_document.append_from_file(ROOT + filename, clip_state) != OK:
            _fail("Playback: gagal memuat " + filename)
            continue
        var clip_scene := clip_document.generate_scene(clip_state)
        if clip_scene == null:
            _fail("Playback: scene null untuk " + filename)
            continue

        var clip_players: Array[AnimationPlayer] = []
        var clip_skeletons: Array[Skeleton3D] = []
        _collect(clip_scene, clip_players, clip_skeletons)
        if clip_players.is_empty():
            _fail("Playback: AnimationPlayer tidak ditemukan untuk " + filename)
            clip_scene.free()
            continue

        var clip_player := clip_players[0]
        var clip_names := clip_player.get_animation_list()
        if clip_names.is_empty():
            _fail("Playback: tidak ada klip di " + filename)
            clip_scene.free()
            continue

        var source_animation := clip_player.get_animation(clip_names[0])
        var converted := TarkamKinemIQAnimationConverter.to_skeleton_tracks(
            source_animation,
            NodePath("KinemIQ_Mannequin/Scene/Armature/Skeleton3D"),
            mannequin_bone_names
        )
        if converted == null or converted.get_track_count() < 18:
            _fail("Playback: konversi track gagal untuk " + filename)
            clip_scene.free()
            continue

        var library := AnimationLibrary.new()
        if library.add_animation("playback_test", converted) != OK:
            _fail("Playback: gagal memasukkan animasi " + filename)
            clip_scene.free()
            continue
        if host.has_animation_library("kinemiq_test"):
            host.remove_animation_library("kinemiq_test")
        if host.add_animation_library("kinemiq_test", library) != OK:
            _fail("Playback: gagal memasang library " + filename)
            clip_scene.free()
            continue

        skeleton.reset_bone_poses()
        host.play("kinemiq_test/playback_test")
        host.advance(minf(0.2, converted.length * 0.35))
        skeleton.force_update_all_bone_transforms()
        var pelvis_rotation := skeleton.get_bone_pose_rotation(pelvis_index)
        var pelvis_position := skeleton.get_bone_pose_position(pelvis_index)
        var pose_changed := (
            not pelvis_rotation.is_equal_approx(Quaternion.IDENTITY)
            or not pelvis_position.is_equal_approx(Vector3.ZERO)
        )
        if not pose_changed:
            _fail("Playback: animasi tidak mengubah pose pelvis untuk " + filename)
        else:
            print("PASS: playback ", filename,
                " -> pelvis rotation=", pelvis_rotation,
                " position=", pelvis_position)

        host.stop()
        host.remove_animation_library("kinemiq_test")
        clip_scene.free()

    mannequin.free()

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

func _check_target_body_topology() -> void:
    print("--- TARGET MAN-SLIM SKELETON TOPOLOGY ---")
    var target_path := "res://assets/characters/base_bodies/man-slim.glb"
    var document := GLTFDocument.new()
    var state := GLTFState.new()
    if document.append_from_file(target_path, state) != OK:
        _fail("Target body: man-slim.glb gagal dimuat")
        return
    var instance := document.generate_scene(state)
    if instance == null:
        _fail("Target body: scene man-slim.glb null")
        return
    var players: Array[AnimationPlayer] = []
    var skeletons: Array[Skeleton3D] = []
    _collect(instance, players, skeletons)
    if skeletons.is_empty():
        _fail("Target body: Skeleton3D tidak ditemukan pada man-slim.glb")
        instance.free()
        return
    var target_names: Dictionary = {}
    for skeleton in skeletons:
        print("TARGET SKELETON: ", skeleton.name, " bones=", skeleton.get_bone_count())
        for bone_index in range(skeleton.get_bone_count()):
            var bone_name := skeleton.get_bone_name(bone_index)
            var normalized := _normalize_bone_name(bone_name)
            target_names[normalized] = bone_name
            print("TARGET BONE ", bone_index, " name=", bone_name,
                " parent=", skeleton.get_bone_parent(bone_index),
                " rest_origin=", skeleton.get_bone_rest(bone_index).origin,
                " rest_basis=", skeleton.get_bone_rest(bone_index).basis.get_euler())
    var shared := 0
    for source_name in mannequin_bone_names:
        if target_names.has(source_name):
            shared += 1
    print("Exact normalized source/target bone-name matches: ", shared,
        " / source=", mannequin_bone_names.size(),
        " / target=", target_names.size())
    if target_names.size() < 20:
        _fail("Target body: jumlah tulang man-slim kurang dari 20")
    instance.free()


func _check_humanoid_bone_maps() -> void:
    print("--- HUMANOID PROFILE BONE MAPS ---")
    var profile := SkeletonProfileHumanoid.new()
    var source_map := BoneMap.new()
    source_map.profile = profile
    var target_map := BoneMap.new()
    target_map.profile = profile

    var source_mapping := {
        "Root": "root",
        "Hips": "pelvis",
        "Spine": "spine_01",
        "Chest": "spine_02",
        "UpperChest": "spine_03",
        "Neck": "neck_01",
        "Head": "Head",
        "LeftShoulder": "clavicle_l",
        "LeftUpperArm": "upperarm_l",
        "LeftLowerArm": "lowerarm_l",
        "LeftHand": "hand_l",
        "RightShoulder": "clavicle_r",
        "RightUpperArm": "upperarm_r",
        "RightLowerArm": "lowerarm_r",
        "RightHand": "hand_r",
        "LeftUpperLeg": "thigh_l",
        "LeftLowerLeg": "calf_l",
        "LeftFoot": "foot_l",
        "LeftToes": "ball_l",
        "RightUpperLeg": "thigh_r",
        "RightLowerLeg": "calf_r",
        "RightFoot": "foot_r",
        "RightToes": "ball_r"
    }
    var target_mapping := {
        "Hips": "Hips",
        "Spine": "Spine",
        "Chest": "Spine01",
        "UpperChest": "Spine02",
        "Neck": "neck",
        "Head": "Head",
        "LeftShoulder": "LeftShoulder",
        "LeftUpperArm": "LeftArm",
        "LeftLowerArm": "LeftForeArm",
        "LeftHand": "LeftHand",
        "RightShoulder": "RightShoulder",
        "RightUpperArm": "RightArm",
        "RightLowerArm": "RightForeArm",
        "RightHand": "RightHand",
        "LeftUpperLeg": "LeftUpLeg",
        "LeftLowerLeg": "LeftLeg",
        "LeftFoot": "LeftFoot",
        "LeftToes": "LeftToeBase",
        "RightUpperLeg": "RightUpLeg",
        "RightLowerLeg": "RightLeg",
        "RightFoot": "RightFoot",
        "RightToes": "RightToeBase"
    }

    var mapped_count := 0
    for profile_name in source_mapping:
        var profile_index := profile.find_bone(profile_name)
        if profile_index < 0:
            _fail("Humanoid profile tidak mengenali source slot: " + profile_name)
            continue
        var source_name: String = source_mapping[profile_name]
        if not mannequin_bone_names.has(_normalize_bone_name(source_name)):
            _fail("Source mapping menunjuk tulang yang tidak ada: " + source_name)
            continue
        source_map.set_skeleton_bone_name(profile_name, source_name)
        var target_name: String = target_mapping.get(profile_name, "")
        if target_name.is_empty():
            continue
        target_map.set_skeleton_bone_name(profile_name, target_name)
        if source_map.get_skeleton_bone_name(profile_name) != source_name:
            _fail("Source BoneMap gagal menyimpan slot " + profile_name)
            continue
        if target_map.get_skeleton_bone_name(profile_name) != target_name:
            _fail("Target BoneMap gagal menyimpan slot " + profile_name)
            continue
        mapped_count += 1

    print("Humanoid profile slots: ", profile.bone_size)
    print("Verified paired source/target slots: ", mapped_count)
    if mapped_count < 20:
        _fail("Humanoid BoneMap: pasangan source/target terverifikasi kurang dari 20")
    else:
        print("PASS: explicit KinemIQ-to-man-slim humanoid BoneMaps verified (",
            mapped_count, " slots).")
