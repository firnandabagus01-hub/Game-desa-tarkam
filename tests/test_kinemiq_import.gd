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
var retarget_pose_snapshot: Dictionary = {}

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
    await _check_runtime_humanoid_retarget()
    await _check_production_player_visual_retarget()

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

func _check_runtime_humanoid_retarget() -> void:
    print("--- RUNTIME HUMANOID RETARGET ---")
    var profile := SkeletonProfileHumanoid.new()
    var source_mapping := {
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

    var source_document := GLTFDocument.new()
    var source_state := GLTFState.new()
    if source_document.append_from_file(ROOT + "KinemIQ_Mannequin.glb", source_state) != OK:
        _fail("Retarget: mannequin source gagal dimuat")
        return
    var source_scene := source_document.generate_scene(source_state)
    if source_scene == null:
        _fail("Retarget: mannequin source scene null")
        return
    # This test exercises skeleton retargeting only. Production separately
    # verifies the two retained face meshes and their remapped Skin binds.
    _remove_source_meshes(source_scene)
    root.add_child(source_scene)

    var source_players: Array[AnimationPlayer] = []
    var source_skeletons: Array[Skeleton3D] = []
    _collect(source_scene, source_players, source_skeletons)
    if source_players.is_empty() or source_skeletons.is_empty():
        _fail("Retarget: source AnimationPlayer/Skeleton3D tidak ditemukan")
        source_scene.free()
        return
    var source_player := source_players[0]
    var source_skeleton := source_skeletons[0]
    source_player.root_node = NodePath("..")

    var source_indices := {}
    for profile_name in source_mapping:
        var source_index := source_skeleton.find_bone(source_mapping[profile_name])
        if source_index < 0:
            _fail("Retarget: source bone hilang: " + str(source_mapping[profile_name]))
            continue
        source_indices[profile_name] = source_index
        source_skeleton.set_bone_name(source_index, profile_name)

    var target_document := GLTFDocument.new()
    var target_state := GLTFState.new()
    if target_document.append_from_file("res://assets/characters/base_bodies/man-slim.glb", target_state) != OK:
        _fail("Retarget: man-slim target gagal dimuat")
        source_scene.free()
        return
    var target_scene := target_document.generate_scene(target_state)
    if target_scene == null:
        _fail("Retarget: target scene null")
        source_scene.free()
        return
    root.add_child(target_scene)
    var target_players: Array[AnimationPlayer] = []
    var target_skeletons: Array[Skeleton3D] = []
    var target_meshes: Array[MeshInstance3D] = []
    _collect_target_meshes(target_scene, target_meshes)
    _collect(target_scene, target_players, target_skeletons)
    if target_skeletons.is_empty():
        _fail("Retarget: target Skeleton3D tidak ditemukan")
        target_scene.free()
        source_scene.free()
        return
    var target_skeleton := target_skeletons[0]
    var target_indices := {}
    for profile_name in target_mapping:
        var target_index := target_skeleton.find_bone(target_mapping[profile_name])
        if target_index < 0:
            _fail("Retarget: target bone hilang: " + str(target_mapping[profile_name]))
            continue
        target_indices[profile_name] = target_index
        target_skeleton.set_bone_name(target_index, profile_name)

    var modifier := RetargetModifier3D.new()
    modifier.name = "KinemIQToManSlimRetarget"
    modifier.profile = profile
    # Keep root translation and scaling out of skeletal retargeting.
    # Gameplay physics remains the sole owner of player/world movement.
    modifier.set_position_enabled(false)
    modifier.set_rotation_enabled(true)
    modifier.set_scale_enabled(false)
    source_skeleton.add_child(modifier)
    modifier.modification_processed.connect(
        _capture_retarget_pose.bind(target_skeleton, target_indices, target_mapping)
    )
    var target_skeleton_parent := target_skeleton.get_parent()
    if target_skeleton_parent == null:
        _fail("Retarget: target Skeleton3D tidak memiliki parent untuk dilepas")
        target_scene.free()
        source_scene.free()
        return
    target_skeleton_parent.remove_child(target_skeleton)
    target_skeleton.owner = null
    modifier.add_child(target_skeleton)
    var rebound_skin_meshes := 0
    for skin_mesh in target_meshes:
        if skin_mesh.skin == null:
            continue
        skin_mesh.skeleton = skin_mesh.get_path_to(target_skeleton)
        if skin_mesh.get_node_or_null(skin_mesh.skeleton) == target_skeleton:
            rebound_skin_meshes += 1
        else:
            _fail("Retarget: jalur Skeleton3D tidak tersambung kembali pada " + str(skin_mesh.get_path()))
    if rebound_skin_meshes == 0:
        _fail("Retarget: tidak ada skinned MeshInstance3D yang berhasil dihubungkan kembali")
    else:
        print("PASS: ", rebound_skin_meshes, " skinned MeshInstance3D tetap terhubung setelah skeleton dipasang di bawah RetargetModifier3D.")
    # Let Skeleton3D discover the newly attached modifier and complete its
    # deferred modifier-list update before sampling the first animation.
    await process_frame

    var retargeted_clips := ["Walk_forwards.glb", "Run_sprint.glb"]
    for filename in retargeted_clips:
        var clip_document := GLTFDocument.new()
        var clip_state := GLTFState.new()
        if clip_document.append_from_file(ROOT + filename, clip_state) != OK:
            _fail("Retarget: gagal memuat clip " + filename)
            continue
        var clip_scene := clip_document.generate_scene(clip_state)
        if clip_scene == null:
            _fail("Retarget: clip scene null " + filename)
            continue
        var clip_players: Array[AnimationPlayer] = []
        var clip_skeletons: Array[Skeleton3D] = []
        _collect(clip_scene, clip_players, clip_skeletons)
        if clip_players.is_empty() or clip_players[0].get_animation_list().is_empty():
            _fail("Retarget: clip AnimationPlayer/animation kosong " + filename)
            clip_scene.free()
            continue

        var source_animation := clip_players[0].get_animation(
            clip_players[0].get_animation_list()[0]
        )
        var converted := TarkamKinemIQAnimationConverter.to_skeleton_tracks(
            source_animation,
            NodePath("KinemIQ_Mannequin/Scene/Armature/Skeleton3D"),
            mannequin_bone_names
        )
        if converted == null:
            _fail("Retarget: konversi gagal " + filename)
            clip_scene.free()
            continue
        for track_index in range(converted.get_track_count()):
            var old_path: NodePath = converted.track_get_path(track_index)
            if old_path.get_subname_count() != 1:
                continue
            var old_bone := str(old_path.get_subname(0))
            var profile_name := ""
            for candidate in source_mapping:
                if source_mapping[candidate] == old_bone:
                    profile_name = candidate
                    break
            if not profile_name.is_empty():
                converted.track_set_path(
                    track_index,
                    NodePath("%s:%s" % [
                        str(old_path.get_concatenated_names()), profile_name
                    ])
                )

        var library := AnimationLibrary.new()
        if library.add_animation("retarget_test", converted) != OK:
            _fail("Retarget: gagal membuat animation library " + filename)
            clip_scene.free()
            continue
        if source_player.has_animation_library("retarget_runtime_test"):
            source_player.remove_animation_library("retarget_runtime_test")
        if source_player.add_animation_library("retarget_runtime_test", library) != OK:
            _fail("Retarget: gagal memasang animation library " + filename)
            clip_scene.free()
            continue

        source_skeleton.reset_bone_poses()
        target_skeleton.reset_bone_poses()
        retarget_pose_snapshot.clear()
        source_player.play("retarget_runtime_test/retarget_test")
        source_player.advance(minf(0.24, converted.length * 0.35))
        await process_frame
        source_skeleton.force_update_all_bone_transforms()
        target_skeleton.force_update_all_bone_transforms()

        var changed_bones := 0
        var changed_limbs := 0
        for profile_name in target_mapping:
            if not target_indices.has(profile_name):
                continue
            var target_index: int = target_indices[profile_name]
            var source_index: int = source_indices.get(profile_name, -1)
            var source_rotation := source_skeleton.get_bone_pose_rotation(source_index) if source_index >= 0 else Quaternion.IDENTITY
            var source_rest := source_skeleton.get_bone_rest(source_index).basis.get_rotation_quaternion() if source_index >= 0 else Quaternion.IDENTITY
            var rest_delta: float = retarget_pose_snapshot.get(profile_name, 0.0)
            var source_delta := source_rotation.angle_to(source_rest)
            print("RETARGET POSE ", filename, " ", profile_name,
                " source_delta=", source_delta,
                " target_delta=", rest_delta)
            if rest_delta > 0.015:
                changed_bones += 1
                if profile_name in ["LeftUpperLeg", "RightUpperLeg", "LeftUpperArm", "RightUpperArm",
                        "LeftLowerLeg", "RightLowerLeg", "LeftLowerArm", "RightLowerArm"]:
                    changed_limbs += 1
        if changed_bones < 3 or changed_limbs < 2:
            _fail("Retarget: pose target tidak berubah cukup pada tulang humanoid untuk " + filename)
        else:
            print("PASS: runtime RetargetModifier3D ", filename,
                " -> ", changed_bones, " mapped bones and ", changed_limbs, " limb bones changed.")
        if retarget_pose_snapshot.is_empty():
            _fail("Retarget: modifier_processed tidak menghasilkan snapshot untuk " + filename)
        source_player.stop()
        source_player.remove_animation_library("retarget_runtime_test")
        clip_scene.free()

    target_scene.free()
    source_scene.free()


func _check_production_player_visual_retarget() -> void:
    print("--- PRODUCTION PLAYER VISUAL KINEMIQ RETARGET ---")
    var visual := TarkamPlayerVisual.new()
    root.add_child(visual)
    await process_frame
    await process_frame

    if not visual.rigged_model_active:
        _fail("Production visual: Quaternius authored player body tidak aktif")
        visual.queue_free()
        return
    if not visual.rigged_ground_aligned:
        _fail("Production visual: kaki model belum disejajarkan dengan bidang tanah")
    elif not is_finite(visual.rigged_ground_offset) or absf(visual.rigged_ground_offset) > 1.0:
        _fail("Production visual: offset grounding model tidak valid: %s" % str(visual.rigged_ground_offset))
    else:
        print("PASS: production humanoid ground alignment offset=", visual.rigged_ground_offset)
    if not is_instance_valid(visual.kinemiq_retarget_modifier):
        _fail("Production visual: KinemIQ RetargetModifier3D tidak aktif")
        visual.queue_free()
        return
    if not is_instance_valid(visual.rigged_skeleton):
        _fail("Production visual: target Skeleton3D tidak ditemukan")
        visual.queue_free()
        return
    if visual.rigged_skeleton.get_parent() != visual.kinemiq_retarget_modifier:
        _fail("Production visual: target skeleton bukan child langsung modifier")
    if not visual.kinemiq_source_scene.visible:
        _fail("Production visual: source scene harus terlihat agar mesh wajah authored dapat dirender")
    var source_meshes: Array[MeshInstance3D] = []
    _collect_target_meshes_except(
        visual.kinemiq_source_scene, visual.kinemiq_retarget_modifier, source_meshes
    )
    var retained_face_parts: Dictionary = {}
    for face_mesh in source_meshes:
        retained_face_parts[face_mesh.name] = true
        if face_mesh.skin == null or face_mesh.mesh == null or not face_mesh.visible:
            _fail("Production visual: mesh wajah authored tidak lengkap/terlihat: " + face_mesh.name)
            continue
        for bind_index in range(face_mesh.skin.get_bind_count()):
            var source_bone_index := face_mesh.skin.get_bind_bone(bind_index)
            if source_bone_index < 0 or source_bone_index >= visual.kinemiq_source_skeleton.get_bone_count():
                _fail("Production visual: face Skin bind index di luar source skeleton: " + face_mesh.name)
            if face_mesh.skin.get_bind_name(bind_index) != visual.kinemiq_source_skeleton.get_bone_name(source_bone_index):
                _fail("Production visual: face Skin bind name tidak cocok dengan source skeleton: " + face_mesh.name)
    if source_meshes.size() != 2 or not retained_face_parts.has("Eyes") or not retained_face_parts.has("Eyebrows"):
        _fail("Production visual: hanya mesh wajah authored Eyes dan Eyebrows yang boleh dipertahankan; ditemukan %s" % str(retained_face_parts.keys()))
    if visual.rigged_skeleton.find_child("FaceDetailAttachment", true, false) != null:
        _fail("Production visual: procedural face attachment masih terpasang")
    var target_meshes: Array[MeshInstance3D] = []
    _collect_target_meshes(visual.kinemiq_retarget_modifier, target_meshes)
    var bound_meshes := 0
    var recolored_meshes := 0
    for mesh in target_meshes:
        if mesh.get_node_or_null(mesh.skeleton) == visual.rigged_skeleton:
            bound_meshes += 1
        if mesh.skin != null:
            for bind_index in range(mesh.skin.get_bind_count()):
                var target_bone_index := mesh.skin.get_bind_bone(bind_index)
                if target_bone_index < 0 or target_bone_index >= visual.rigged_skeleton.get_bone_count():
                    _fail("Production visual: target Skin bind index di luar skeleton: " + mesh.name)
                if target_bone_index >= 0 and target_bone_index < visual.rigged_skeleton.get_bone_count():
                    if mesh.skin.get_bind_name(bind_index) != visual.rigged_skeleton.get_bone_name(target_bone_index):
                        _fail("Production visual: target Skin bind name tidak cocok dengan target skeleton: " + mesh.name)
        if mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
            for surface_index in range(mesh.mesh.get_surface_count()):
                var surface_override := mesh.get_surface_override_material(surface_index)
                if surface_override is ShaderMaterial and surface_override.get_meta("tarkam_atlas_recolor", false):
                    recolored_meshes += 1
                    break
                elif surface_override is StandardMaterial3D and surface_override.get_meta("tarkam_team_recolor", false):
                    var team_role := str(surface_override.get_meta("tarkam_team_role", ""))
                    if team_role == "shirt" or team_role == "shorts":
                        recolored_meshes += 1
                        break
    if bound_meshes == 0:
        _fail("Production visual: mesh pemain tidak terikat ke target skeleton retarget")
    if recolored_meshes == 0:
        _fail("Production visual: material tim/jersey tidak diterapkan pada mesh yang sudah diretarget")

    var player := visual.rigged_animation_player
    if player == null:
        _fail("Production visual: AnimationPlayer sumber tidak ditemukan")
        visual.queue_free()
        return
    var animation_names := player.get_animation_list()
    for required_name in ["tarkam/Idle", "tarkam/Walk", "tarkam/Run", "tarkam/Sprint"]:
        if not animation_names.has(required_name):
            _fail("Production visual: clip locomotion hilang " + required_name)

    var limb_indices := [
        visual.rigged_skeleton.find_bone("LeftUpperLeg"),
        visual.rigged_skeleton.find_bone("RightUpperLeg"),
        visual.rigged_skeleton.find_bone("LeftUpperArm"),
        visual.rigged_skeleton.find_bone("RightUpperArm")
    ]
    visual.set_locomotion(3.2, "walk")
    player.advance(0.24)
    await process_frame
    var changed_walk := 0
    for bone_index in limb_indices:
        if bone_index >= 0:
            var rest_rotation := visual.rigged_skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
            if visual.rigged_skeleton.get_bone_pose_rotation(bone_index).angle_to(rest_rotation) > 0.015:
                changed_walk += 1
    if changed_walk < 2:
        _fail("Production visual: animasi Walk tidak menggerakkan target limb")
    else:
        print("PASS: production player visual Walk menggerakkan ", changed_walk, " target limb.")

    visual.set_locomotion(6.0, "sprint")
    player.advance(0.24)
    await process_frame
    var changed_sprint := 0
    for bone_index in limb_indices:
        if bone_index >= 0:
            var rest_rotation := visual.rigged_skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
            if visual.rigged_skeleton.get_bone_pose_rotation(bone_index).angle_to(rest_rotation) > 0.015:
                changed_sprint += 1
    if changed_sprint < 2:
        _fail("Production visual: animasi Sprint tidak menggerakkan target limb")
    else:
        print("PASS: production player visual Sprint menggerakkan ", changed_sprint, " target limb.")

    visual.play_authored_action("Fall", 0.68)
    if not player.current_animation.ends_with("/Fall"):
        _fail("Production visual: authored Fall clip tidak mulai diputar")
    if not visual.kinemiq_retarget_modifier.active:
        _fail("Production visual: retarget modifier harus tetap aktif selama authored Fall")
    player.advance(0.18)
    await process_frame
    var fall_pose_changed := false
    for bone_index in limb_indices:
        if bone_index >= 0:
            var rest_rotation := visual.rigged_skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
            if visual.rigged_skeleton.get_bone_pose_rotation(bone_index).angle_to(rest_rotation) > 0.015:
                fall_pose_changed = true
    if not fall_pose_changed:
        _fail("Production visual: authored Fall clip tidak mengubah pose target")

    visual.play_authored_action("GetUp", 0.34)
    if not player.current_animation.ends_with("/GetUp"):
        _fail("Production visual: authored GetUp clip tidak mulai diputar")
    player.advance(0.18)
    await process_frame
    var getup_pose_changed := false
    for bone_index in limb_indices:
        if bone_index >= 0:
            var rest_rotation := visual.rigged_skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
            if visual.rigged_skeleton.get_bone_pose_rotation(bone_index).angle_to(rest_rotation) > 0.015:
                getup_pose_changed = true
    if not getup_pose_changed:
        _fail("Production visual: authored GetUp clip tidak mengubah pose target")
    else:
        print("PASS: production player visual authored Fall and GetUp clips retarget into target limbs.")

    visual.set_action_pose(5, 0.5)
    if visual.kinemiq_retarget_modifier.active:
        _fail("Production visual: modifier harus berhenti sementara pose aksi sepak bola diterapkan")
    visual.set_action_pose(-1, 0.0)
    if not visual.kinemiq_retarget_modifier.active:
        _fail("Production visual: modifier tidak aktif kembali setelah aksi sepak bola")
    else:
        print("PASS: football action pose dapat membekukan dan melanjutkan retarget locomotion.")
    visual.queue_free()
    await process_frame


func _remove_source_meshes(node: Node) -> void:
    for child in node.get_children():
        if child is MeshInstance3D:
            node.remove_child(child)
            child.free()
        else:
            _remove_source_meshes(child)


func _collect_target_meshes_except(node: Node, excluded: Node,
        meshes: Array[MeshInstance3D]) -> void:
    if node == excluded:
        return
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect_target_meshes_except(child, excluded, meshes)


func _collect_target_meshes(node: Node, meshes: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect_target_meshes(child, meshes)


func _capture_retarget_pose(skeleton: Skeleton3D, indices: Dictionary,
        mapping: Dictionary) -> void:
    # SkeletonModifier3D applies retargeting temporarily during its update.
    # Godot documents that the modified pose must be read from
    # modification_processed, not later in the frame.
    for profile_name in mapping:
        if not indices.has(profile_name):
            continue
        var bone_index: int = indices[profile_name]
        var pose_rotation := skeleton.get_bone_pose_rotation(bone_index)
        var rest_rotation := skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
        retarget_pose_snapshot[profile_name] = pose_rotation.angle_to(rest_rotation)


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
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        detail += " skin=%s skeleton=%s aabb=%s" % [
            str(mesh_instance.skin != null), str(mesh_instance.skeleton),
            str(mesh_instance.get_aabb())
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
    print("--- AVAILABLE TARGET BODY SKELETON TOPOLOGIES ---")
    var target_bone_names := [
        "Hips", "Spine", "Spine01", "Spine02", "neck", "Head",
        "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
        "RightShoulder", "RightArm", "RightForeArm", "RightHand",
        "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
        "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"
    ]
    # Only man-slim.glb is currently included in the repository. The README
    # explicitly records that the other body variants are pending; don't
    # pretend missing assets have been validated.
    var body_files: Array[String] = ["man-slim.glb"]
    for filename in body_files:
        var target_path: String = "res://assets/characters/base_bodies/" + filename
        var document := GLTFDocument.new()
        var state := GLTFState.new()
        if document.append_from_file(target_path, state) != OK:
            _fail("Target body: " + filename + " gagal dimuat")
            continue
        var instance := document.generate_scene(state)
        if instance == null:
            _fail("Target body: scene null untuk " + filename)
            continue
        var players: Array[AnimationPlayer] = []
        var skeletons: Array[Skeleton3D] = []
        _collect(instance, players, skeletons)
        if skeletons.is_empty():
            _fail("Target body: Skeleton3D tidak ditemukan pada " + filename)
            instance.free()
            continue
        var target_names: Dictionary = {}
        for skeleton in skeletons:
            print("TARGET SKELETON: ", filename, "/", skeleton.name,
                " bones=", skeleton.get_bone_count())
            for bone_index in range(skeleton.get_bone_count()):
                var bone_name := skeleton.get_bone_name(bone_index)
                target_names[bone_name] = true
        if target_names.size() < 20:
            _fail("Target body: jumlah tulang kurang dari 20 pada " + filename)
        var mapped_count := 0
        for bone_name in target_bone_names:
            if target_names.has(bone_name):
                mapped_count += 1
            else:
                _fail("Target body: " + filename + " tidak memiliki tulang humanoid " + bone_name)
        if mapped_count == target_bone_names.size():
            print("PASS: ", filename, " memiliki seluruh ", mapped_count,
                " target bones untuk KinemIQ humanoid mapping.")
        instance.free()
    print("INFO: man-average, man-heavy, and man-short are not present; they remain unvalidated.")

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
