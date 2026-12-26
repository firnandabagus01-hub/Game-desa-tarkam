extends Node3D
class_name TarkamPlayerVisual

var age_scale := 1.0
var shirt_color := Color(0.08, 0.28, 0.92)
var walk_phase := 0.0
var walk_amount := 0.0

var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_knee: Node3D
var right_knee: Node3D
var left_elbow: Node3D
var right_elbow: Node3D
var action_pose_id := -1
var action_blend := 0.0
var skill_variant := 0
var rigged_action_base_poses: Dictionary = {}
var torso: MeshInstance3D
var shorts: MeshInstance3D
var secondary_color := Color("#25354a")
var skin_color := Color("#b97c56")
var skin_parts: Array[MeshInstance3D] = []
var hair_visual: MeshInstance3D
var head_visual: MeshInstance3D
var hair_style_index := 0
var skin_tone_index := 1
var body_variant_index := 0
var hair_locks: Array[Node3D] = []
var shirt_hem_flaps: Array[Node3D] = []
var shorts_side_flaps: Array[Node3D] = []
var motion_intensity := 0.0
var jersey_number_front: Label3D
var jersey_number_back: Label3D

# Production path: skinned humanoid GLB. Procedural meshes remain a temporary fallback.
var rigged_body: Node3D
var rigged_animation_player: AnimationPlayer
var rigged_model_active := false
var rigged_animation_name := ""
var rigged_action_paused_locomotion := false
var rigged_base_position := Vector3.ZERO
var rigged_base_rotation := Vector3.ZERO
var rigged_ground_offset := 0.0
var rigged_ground_aligned := false
var rigged_idle_breathing := true
var rigged_idle_phase := 0.0
var rigged_gait_phase := 0.0
var rigged_skeleton: Skeleton3D
var rigged_hair_attachment: BoneAttachment3D
var rigged_hair_style_root: Node3D
var rigged_bone_indices: Dictionary = {}
var rigged_rest_rotations: Dictionary = {}
var kinemiq_source_scene: Node3D
var kinemiq_source_skeleton: Skeleton3D
var kinemiq_retarget_modifier: RetargetModifier3D

static var _kinemiq_animation_library_cache: Dictionary = {}
var pack05_source_scene: Node3D
var pack05_source_skeleton: Skeleton3D
var pack05_source_player: AnimationPlayer
var pack05_retarget_modifier: RetargetModifier3D
var pack05_original_skeleton_parent: Node
var pack05_original_skeleton_transform := Transform3D.IDENTITY
var pack05_action_token := 0
var pack05_previous_animation_player: AnimationPlayer
var pack05_previous_animation_name := ""
const PACK05_ACTIONS := {
    "Side_Foot_Kick": "08_Side_Foot_Kick_ue5.fbx",
    "Power_Kick": "09_Power_Kick_ue5.fbx",
    "Defending_01": "18_Defending_01_ue5.fbx",
    "Defending_02": "19_Defending_02_ue5.fbx",
    "Goalkeeper_Save_01": "15_Goalkeeper_Save_01_ue5.fbx",
    "Dribble_01": "01_Dribble_01_ue5.fbx",
    "Dribble_02": "02_Dribble_02_ue5.fbx"
}
const PACK05_SOURCE_MAPPING := {
    "Hips":"pelvis", "Spine":"spine_01", "Chest":"spine_03",
    "UpperChest":"spine_05", "Neck":"neck_01", "Head":"head",
    "LeftShoulder":"clavicle_l", "LeftUpperArm":"upperarm_l",
    "LeftLowerArm":"lowerarm_l", "LeftHand":"hand_l",
    "RightShoulder":"clavicle_r", "RightUpperArm":"upperarm_r",
    "RightLowerArm":"lowerarm_r", "RightHand":"hand_r",
    "LeftUpperLeg":"thigh_l", "LeftLowerLeg":"calf_l",
    "LeftFoot":"foot_l", "LeftToes":"ball_l",
    "RightUpperLeg":"thigh_r", "RightLowerLeg":"calf_r",
    "RightFoot":"foot_r", "RightToes":"ball_r"
}
# Only the licensed man-slim body is currently present in the repository.
# Keep the runtime on one consistent skinned model until the other variants
# are actually added and validated; do not silently switch to procedural bodies.
const RIGGED_BODY_FILES := [
    "res://assets/characters/base_bodies/man-slim.glb"
]

func configure(age_group: int, tint: Color) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint

func set_appearance(age_group: int, tint: Color, secondary_tint: Color = Color("#25354a"), skin_tone: int = 1, hair_style: int = 0, body_variant: int = 0) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint
    secondary_color = secondary_tint
    skin_tone_index = clampi(skin_tone, 0, 3)
    body_variant_index = clampi(body_variant, 0, RIGGED_BODY_FILES.size() - 1)
    skin_color = [Color("#d9a47d"), Color("#b97c56"), Color("#986044"), Color("#704832")][skin_tone_index]
    hair_style_index = clampi(hair_style, 0, 2)
    scale = Vector3.ONE * age_scale
    if rigged_model_active:
        var desired_path: String = RIGGED_BODY_FILES[body_variant_index]
        if str(rigged_body.get_meta("source_path", "")) != desired_path:
            _clear_kinemiq_retarget()
            rigged_body.queue_free()
            rigged_body = null
            rigged_model_active = false
            rigged_animation_player = null
            rigged_skeleton = null
            if not _load_rigged_body():
                push_warning("TARKAM SORE: model karakter gagal dimuat; tidak memakai kepala atau tubuh prosedural.")
        else:
            rigged_body.scale = Vector3.ONE
    if rigged_model_active:
        _apply_rigged_appearance()
    if torso != null:
        torso.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
    if shorts != null:
        shorts.material_override = TarkamCharacterMaterials.fabric(secondary_color, 1)
    for skin_part in skin_parts:
        if is_instance_valid(skin_part):
            skin_part.material_override = _make_material(skin_color)
    if is_instance_valid(hair_visual):
        hair_visual.material_override = _make_material([Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index])
        var hair_mesh := hair_visual.mesh as SphereMesh
        if hair_mesh != null:
            hair_mesh.height = [0.23, 0.30, 0.18][hair_style_index]
    for lock in hair_locks:
        var lock_mesh := lock as MeshInstance3D
        if lock_mesh != null:
            lock_mesh.material_override = _make_material([Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index])
    for flap in shirt_hem_flaps:
        var flap_mesh := flap.get_child(0) as MeshInstance3D
        if flap_mesh != null:
            flap_mesh.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
    for flap in shorts_side_flaps:
        var flap_mesh := flap.get_child(0) as MeshInstance3D
        if flap_mesh != null:
            flap_mesh.material_override = TarkamCharacterMaterials.fabric(secondary_color, 1)

func _ready() -> void:
    set_process_priority(100)
    if not _load_rigged_body():
        push_warning("TARKAM SORE: model karakter berlisensi tidak tersedia; visual pemain dinonaktifkan, tanpa fallback prosedural.")

func _find_animation_player(root: Node) -> AnimationPlayer:
    if root is AnimationPlayer:
        return root as AnimationPlayer
    for child in root.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _find_skeleton(root: Node) -> Skeleton3D:
    if root is Skeleton3D:
        return root as Skeleton3D
    for child in root.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null

func _cache_rigged_skeleton() -> void:
    # Retarget setup reparents the target Skeleton3D beneath the source
    # modifier; keep that live reference instead of searching only rigged_body.
    if not (is_instance_valid(kinemiq_retarget_modifier) and is_instance_valid(rigged_skeleton)):
        rigged_skeleton = _find_skeleton(rigged_body) if is_instance_valid(rigged_body) else null
    rigged_bone_indices.clear()
    rigged_rest_rotations.clear()
    if rigged_skeleton == null:
        push_warning("TARKAM SORE: skeleton humanoid tidak ditemukan; animasi GLB tetap digunakan tanpa overlay aksi.")
        return
    for bone_index in range(rigged_skeleton.get_bone_count()):
        var bone_name := rigged_skeleton.get_bone_name(bone_index).to_lower().replace(" ", "").replace("_", "")
        rigged_bone_indices[bone_name] = bone_index
        rigged_rest_rotations[bone_name] = Quaternion.IDENTITY

func _find_animation_name(wanted: PackedStringArray) -> String:
    if rigged_animation_player == null:
        return ""
    for clip_name in rigged_animation_player.get_animation_list():
        var separator := clip_name.rfind("/")
        var simple_name := clip_name.substr(separator + 1) if separator >= 0 else clip_name
        var normalized := simple_name.to_lower().replace(" ", "").replace("_", "")
        for candidate in wanted:
            if normalized == candidate.to_lower().replace(" ", "").replace("_", ""):
                return clip_name
    return ""

func _play_rigged_animation(candidates: PackedStringArray, fade := 0.16) -> void:
    if not rigged_model_active or rigged_animation_player == null:
        return
    var selected := _find_animation_name(candidates)
    if selected.is_empty():
        return
    if selected == rigged_animation_name:
        if rigged_action_paused_locomotion or not rigged_animation_player.is_playing():
            rigged_animation_player.play(selected, fade)
            rigged_action_paused_locomotion = false
        return
    rigged_animation_name = selected
    rigged_animation_player.play(selected, fade)
    rigged_action_paused_locomotion = false

func _hold_rigged_idle_pose() -> void:
    if not rigged_model_active or rigged_animation_player == null:
        return
    rigged_action_paused_locomotion = false

    var idle_clip := _find_animation_name(PackedStringArray(["Idle"]))
    if not idle_clip.is_empty():
        _play_rigged_animation(PackedStringArray(["Idle"]), 0.0)
        rigged_animation_player.seek(0.0, true)
        rigged_animation_player.pause()
        return

    # This GLB has Walk and Run but no Idle. Hold the first Walk frame.
    var walk_clip := _find_animation_name(PackedStringArray(["Walk"]))
    if walk_clip.is_empty():
        push_warning("TARKAM SORE: GLB tidak memiliki klip Idle atau Walk.")
        return

    if rigged_animation_name != walk_clip:
        rigged_animation_name = walk_clip
        rigged_animation_player.play(walk_clip, 0.0)
    elif not rigged_animation_player.is_playing():
        rigged_animation_player.play(walk_clip, 0.0)

    rigged_animation_player.seek(0.0, true)
    rigged_animation_player.pause()

func _load_gltf_scene(resource_path: String, require_skeleton := false,
        require_animation_player := false, require_skinned_mesh := false) -> Node3D:
    if not FileAccess.file_exists(resource_path):
        return null
    if ResourceLoader.exists(resource_path):
        var packed := load(resource_path) as PackedScene
        if packed != null:
            var packed_instance := packed.instantiate() as Node3D
            if packed_instance != null:
                var has_required_skeleton := not require_skeleton or _find_skeleton(packed_instance) != null
                var has_required_player := not require_animation_player or _find_animation_player(packed_instance) != null
                var has_required_skin := not require_skinned_mesh or _has_skinned_mesh(packed_instance)
                if has_required_skeleton and has_required_player and has_required_skin:
                    return packed_instance
                packed_instance.free()
    # Some imported PackedScene cache variants omit the skeletal subtree.
    # Rebuild from the source GLB whenever the required runtime nodes are absent.
    var document := GLTFDocument.new()
    var state := GLTFState.new()
    if document.append_from_file(resource_path, state) != OK:
        return null
    var generated := document.generate_scene(state) as Node3D
    if generated == null:
        return null
    if require_skeleton and _find_skeleton(generated) == null:
        generated.free()
        return null
    if require_animation_player and _find_animation_player(generated) == null:
        generated.free()
        return null
    if require_skinned_mesh and not _has_skinned_mesh(generated):
        generated.free()
        return null
    return generated


func _load_rigged_body() -> bool:
    var model_path: String = RIGGED_BODY_FILES[body_variant_index]
    if not FileAccess.file_exists(model_path):
        push_warning("TARKAM SORE: file GLB humanoid tidak ditemukan: " + model_path)
        return false

    var instance := _load_gltf_scene(model_path, true, false, true)
    if instance == null:
        push_warning("TARKAM SORE: GLB humanoid gagal dimuat: " + model_path)
        return false
    rigged_body = instance
    rigged_body.name = "RiggedHumanoid"
    rigged_body.set_meta("source_path", model_path)
    # Base bodies face +Z; rotate the imported model to match the initial first-half home attack direction.
    rigged_body.rotation.y = PI
    rigged_base_position = rigged_body.position
    rigged_base_rotation = rigged_body.rotation
    rigged_ground_offset = 0.0
    rigged_ground_aligned = false
    rigged_idle_breathing = true
    rigged_idle_phase = 0.0
    rigged_body.scale = Vector3.ONE
    add_child(rigged_body)
    var body_animation_player := _find_animation_player(rigged_body)
    rigged_skeleton = _find_skeleton(rigged_body)
    rigged_animation_player = body_animation_player
    if rigged_skeleton != null and _setup_kinemiq_retarget():
        rigged_animation_player = _find_animation_player(kinemiq_source_scene)
        call_deferred("_finalize_kinemiq_initialization")
    else:
        call_deferred("_align_rigged_body_to_ground")
    _cache_rigged_skeleton()
    rigged_model_active = true
    rigged_animation_name = ""
    _apply_rigged_appearance()
    _hold_rigged_idle_pose()
    return true



func _kinemiq_source_mapping() -> Dictionary:
    return {
        "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02",
        "UpperChest": "spine_03", "Neck": "neck_01", "Head": "Head",
        "LeftShoulder": "clavicle_l", "LeftUpperArm": "upperarm_l",
        "LeftLowerArm": "lowerarm_l", "LeftHand": "hand_l",
        "RightShoulder": "clavicle_r", "RightUpperArm": "upperarm_r",
        "RightLowerArm": "lowerarm_r", "RightHand": "hand_r",
        "LeftUpperLeg": "thigh_l", "LeftLowerLeg": "calf_l",
        "LeftFoot": "foot_l", "LeftToes": "ball_l",
        "RightUpperLeg": "thigh_r", "RightLowerLeg": "calf_r",
        "RightFoot": "foot_r", "RightToes": "ball_r"
    }


func _kinemiq_target_mapping() -> Dictionary:
    return {
        "Hips": "Hips", "Spine": "Spine", "Chest": "Spine01",
        "UpperChest": "Spine02", "Neck": "neck", "Head": "Head",
        "LeftShoulder": "LeftShoulder", "LeftUpperArm": "LeftArm",
        "LeftLowerArm": "LeftForeArm", "LeftHand": "LeftHand",
        "RightShoulder": "RightShoulder", "RightUpperArm": "RightArm",
        "RightLowerArm": "RightForeArm", "RightHand": "RightHand",
        "LeftUpperLeg": "LeftUpLeg", "LeftLowerLeg": "LeftLeg",
        "LeftFoot": "LeftFoot", "LeftToes": "LeftToeBase",
        "RightUpperLeg": "RightUpLeg", "RightLowerLeg": "RightLeg",
        "RightFoot": "RightFoot", "RightToes": "RightToeBase"
    }


func _setup_kinemiq_retarget() -> bool:
    const MANNEQUIN_PATH := "res://assets/animations/kinemiq_cc0/KinemIQ_Mannequin.glb"
    if rigged_skeleton == null:
        return false
    kinemiq_source_scene = _load_gltf_scene(MANNEQUIN_PATH, true)
    if kinemiq_source_scene == null:
        push_warning("TARKAM SORE: KinemIQ mannequin tidak dapat dimuat; memakai animasi GLB bawaan.")
        return false
    kinemiq_source_scene.name = "KinemIQAnimationSource"
    add_child(kinemiq_source_scene)
    # Keep the source scene visible only for its authored facial meshes.
    # The full mannequin body is stripped below; the target body stays separate.
    kinemiq_source_scene.visible = true

    var source_player := _find_animation_player(kinemiq_source_scene)
    kinemiq_source_skeleton = _find_skeleton(kinemiq_source_scene)
    if source_player == null or kinemiq_source_skeleton == null:
        push_warning("TARKAM SORE: source rig KinemIQ tidak lengkap; retarget dilewati.")
        _clear_kinemiq_retarget()
        return false

    # The source mannequin mesh is not rendered; only its skeleton and animation player drive the visible player.
    _strip_kinemiq_source_meshes(kinemiq_source_scene)
    var source_mapping := _kinemiq_source_mapping()
    var target_mapping := _kinemiq_target_mapping()
    for profile_name in source_mapping:
        var source_index := kinemiq_source_skeleton.find_bone(source_mapping[profile_name])
        if source_index < 0:
            push_warning("TARKAM SORE: source bone KinemIQ hilang: " + str(source_mapping[profile_name]))
            _clear_kinemiq_retarget()
            return false
    for profile_name in target_mapping:
        if rigged_skeleton.find_bone(target_mapping[profile_name]) < 0:
            push_warning("TARKAM SORE: target bone hilang: " + str(target_mapping[profile_name]))
            _clear_kinemiq_retarget()
            return false

    # Detach Skin resources while bone names are changed. Skeleton3D validates
    # attached Skin names on every rename, so remapping in place causes transient
    # missing-bone errors while only part of the rig has been renamed.
    var source_skin_bindings := _detach_kinemiq_skin_binds(kinemiq_source_scene)
    var target_skin_bindings := _detach_kinemiq_skin_binds(rigged_body)
    for profile_name in source_mapping:
        kinemiq_source_skeleton.set_bone_name(
            kinemiq_source_skeleton.find_bone(source_mapping[profile_name]),
            str(profile_name)
        )
    for profile_name in target_mapping:
        rigged_skeleton.set_bone_name(
            rigged_skeleton.find_bone(target_mapping[profile_name]),
            str(profile_name)
        )
    # Restore the now-consistent Skin resources only after both skeletons
    # have completed their Humanoid renaming.
    _restore_kinemiq_skin_binds(source_skin_bindings, kinemiq_source_skeleton, source_mapping)
    _restore_kinemiq_skin_binds(target_skin_bindings, rigged_skeleton, target_mapping, source_mapping)

    source_player.root_node = source_player.get_path_to(kinemiq_source_scene)
    var animation_root := source_player.get_node_or_null(source_player.root_node)
    if animation_root == null:
        push_warning("TARKAM SORE: root AnimationPlayer KinemIQ tidak ditemukan.")
        _clear_kinemiq_retarget()
        return false
    var source_skeleton_path: NodePath = animation_root.get_path_to(kinemiq_source_skeleton)
    var animation_library := _get_kinemiq_animation_library(
        source_skeleton_path, source_mapping
    )
    if animation_library == null:
        push_warning("TARKAM SORE: library animasi KinemIQ gagal dibuat.")
        _clear_kinemiq_retarget()
        return false
    if source_player.add_animation_library("tarkam", animation_library) != OK:
        push_warning("TARKAM SORE: library animasi KinemIQ gagal dipasang.")
        _clear_kinemiq_retarget()
        return false

    var modifier := RetargetModifier3D.new()
    modifier.name = "KinemIQToPlayerRetarget"
    modifier.profile = SkeletonProfileHumanoid.new()
    modifier.set_position_enabled(false)
    modifier.set_rotation_enabled(true)
    modifier.set_scale_enabled(false)
    kinemiq_source_skeleton.add_child(modifier)
    kinemiq_retarget_modifier = modifier

    var target_global_transform := rigged_skeleton.global_transform
    var target_parent := rigged_skeleton.get_parent()
    if target_parent == null:
        _clear_kinemiq_retarget()
        return false
    # Capture skinned mesh references before moving the skeleton. Godot may
    # invalidate the current skin binding as soon as the old parent is removed.
    var meshes: Array[MeshInstance3D] = []
    _collect_rigged_meshes(rigged_body, meshes)
    var skinned_meshes: Array[MeshInstance3D] = []
    for mesh in meshes:
        if mesh.skin != null:
            skinned_meshes.append(mesh)
    target_parent.remove_child(rigged_skeleton)
    modifier.add_child(rigged_skeleton)
    rigged_skeleton.global_transform = target_global_transform

    var rebound_mesh_count := 0
    for mesh in skinned_meshes:
        var target_node_path: NodePath = mesh.get_path_to(rigged_skeleton)
        mesh.skeleton = target_node_path
        var resolved_skeleton := mesh.get_node_or_null(target_node_path)
        if resolved_skeleton == rigged_skeleton:
            rebound_mesh_count += 1
    if rebound_mesh_count == 0:
        push_warning("TARKAM SORE: mesh target tidak berhasil dihubungkan ke skeleton retarget; target skeleton dipulihkan.")
        modifier.remove_child(rigged_skeleton)
        target_parent.add_child(rigged_skeleton)
        rigged_skeleton.global_transform = target_global_transform
        for mesh in skinned_meshes:
            mesh.skeleton = mesh.get_path_to(rigged_skeleton)
        _clear_kinemiq_retarget()
        return false

    return true


func _get_kinemiq_animation_library(skeleton_path: NodePath,
        source_mapping: Dictionary) -> AnimationLibrary:
    var cache_key := str(skeleton_path)
    if _kinemiq_animation_library_cache.has(cache_key):
        return _kinemiq_animation_library_cache[cache_key] as AnimationLibrary

    var library := AnimationLibrary.new()
    var valid_source_bones: Dictionary = {}
    for source_bone in source_mapping.values():
        valid_source_bones[TarkamKinemIQAnimationConverter._normalize_bone_name(str(source_bone))] = true
    var clips := {
        "Idle": "Idle_relaxed.glb",
        "Walk": "Walk_forwards.glb",
        "Run": "Run_jog_forwards.glb",
        "Jog": "Run_jog_forwards.glb",
        "Sprint": "Run_sprint.glb",
        "Fall": "Death_fall_backwards.glb",
        "GetUp": "Move_get_up_from_the_ground.glb"
    }
    for animation_name in clips:
        var clip_path := "res://assets/animations/kinemiq_cc0/" + str(clips[animation_name])
        var clip_scene := _load_gltf_scene(clip_path, false, true)
        if clip_scene == null:
            push_warning("TARKAM SORE: clip KinemIQ tidak dapat dimuat: " + clip_path)
            return null
        var clip_player := _find_animation_player(clip_scene)
        if clip_player == null or clip_player.get_animation_list().is_empty():
            clip_scene.free()
            push_warning("TARKAM SORE: AnimationPlayer clip kosong: " + clip_path)
            return null
        var source_animation := clip_player.get_animation(clip_player.get_animation_list()[0])
        var converted := TarkamKinemIQAnimationConverter.to_skeleton_tracks(
            source_animation, skeleton_path, valid_source_bones
        )
        clip_scene.free()
        if converted == null or converted.get_track_count() < 18:
            push_warning("TARKAM SORE: hasil konversi clip tidak lengkap: " + clip_path)
            return null
        for track_index in range(converted.get_track_count()):
            var old_path: NodePath = converted.track_get_path(track_index)
            if old_path.get_subname_count() != 1:
                continue
            var old_bone := str(old_path.get_subname(0))
            var profile_name := ""
            for candidate in source_mapping:
                if str(source_mapping[candidate]) == old_bone:
                    profile_name = str(candidate)
                    break
            if not profile_name.is_empty():
                converted.track_set_path(
                    track_index,
                    NodePath("%s:%s" % [str(old_path.get_concatenated_names()), profile_name])
                )
        if library.add_animation(str(animation_name), converted) != OK:
            push_warning("TARKAM SORE: gagal menambahkan clip " + str(animation_name))
            return null

    _kinemiq_animation_library_cache[cache_key] = library
    return library


func _has_skinned_mesh(root: Node) -> bool:
    var meshes: Array[MeshInstance3D] = []
    _collect_rigged_meshes(root, meshes)
    for mesh in meshes:
        if mesh.skin != null:
            return true
    return false


func _detach_kinemiq_skin_binds(root: Node) -> Array[Dictionary]:
    var detached: Array[Dictionary] = []
    var meshes: Array[MeshInstance3D] = []
    _collect_rigged_meshes(root, meshes)
    for mesh in meshes:
        if mesh.skin == null:
            continue
        detached.append({
            "mesh": mesh,
            "skin": mesh.skin.duplicate() as Skin
        })
        mesh.skin = null
    return detached


func _restore_kinemiq_skin_binds(detached: Array[Dictionary],
        skeleton: Skeleton3D, bone_mapping: Dictionary,
        alias_mapping: Dictionary = {}) -> void:
    if not is_instance_valid(skeleton):
        push_error("TARKAM SORE: skeleton tujuan Skin bind tidak valid.")
        return
    var old_to_profile: Dictionary = {}
    for profile_name in bone_mapping:
        old_to_profile[str(bone_mapping[profile_name])] = str(profile_name)
    for profile_name in alias_mapping:
        old_to_profile[str(alias_mapping[profile_name])] = str(profile_name)
    for binding in detached:
        var mesh := binding.get("mesh") as MeshInstance3D
        var remapped_skin := binding.get("skin") as Skin
        if not is_instance_valid(mesh) or remapped_skin == null:
            continue
        for bind_index in range(remapped_skin.get_bind_count()):
            var old_name := str(remapped_skin.get_bind_name(bind_index))
            var target_name := str(old_to_profile.get(old_name, old_name))
            var target_bone_index := skeleton.find_bone(target_name)
            if target_bone_index < 0:
                push_error("TARKAM SORE: Skin bind tidak memiliki pasangan pada skeleton tujuan: " + old_name)
                continue
            remapped_skin.set_bind_bone(bind_index, target_bone_index)
            remapped_skin.set_bind_name(bind_index, target_name)
        mesh.skin = remapped_skin


func _strip_kinemiq_source_meshes(node: Node) -> void:
    for child in node.get_children():
        if child is MeshInstance3D:
            # KinemIQ ships authored, skinned eye and eyebrow meshes. Keep only
            # those facial parts; discard its unrelated superhero body mesh.
            var face_part := child.name.to_lower()
            if face_part in ["eyes", "eyebrows"]:
                child.visible = true
            else:
                # Remove discarded source-body meshes synchronously. queue_free()
                # leaves their Skin attached until end-of-frame, so renaming the
                # source skeleton first emits stale named-bind errors.
                node.remove_child(child)
                child.free()
        else:
            _strip_kinemiq_source_meshes(child)


func _collect_rigged_meshes(node: Node, meshes: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        meshes.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect_rigged_meshes(child, meshes)


func _finalize_kinemiq_initialization() -> void:
    await get_tree().process_frame
    if not is_instance_valid(kinemiq_source_skeleton) or not is_instance_valid(rigged_skeleton):
        return
    kinemiq_source_skeleton.force_update_all_bone_transforms()
    rigged_skeleton.force_update_all_bone_transforms()
    _align_rigged_body_to_ground()
    _hold_rigged_idle_pose()


func _align_rigged_body_to_ground() -> void:
    if rigged_ground_aligned or not is_instance_valid(rigged_body):
        return

    var meshes: Array[MeshInstance3D] = []
    _collect_rigged_meshes(rigged_body, meshes)
    var body_inverse := rigged_body.global_transform.affine_inverse()
    var lowest_y := INF
    var found_bounds := false

    # Imported GLB roots are not guaranteed to sit at the feet. Measure the
    # visible skinned mesh bounds in the body-root coordinate space and offset
    # the visual once so the soles meet the CharacterBody3D ground plane.
    for mesh in meshes:
        if not is_instance_valid(mesh) or mesh.mesh == null:
            continue
        var bounds := mesh.get_aabb()
        if bounds.size.length_squared() <= 0.000001:
            continue
        var mesh_to_body := body_inverse * mesh.global_transform
        for x in [bounds.position.x, bounds.end.x]:
            for y in [bounds.position.y, bounds.end.y]:
                for z in [bounds.position.z, bounds.end.z]:
                    var point_in_body: Vector3 = mesh_to_body * Vector3(x, y, z)
                    lowest_y = minf(lowest_y, point_in_body.y)
                    found_bounds = true

    # Some imported skinned GLBs report an empty MeshInstance3D AABB even
    # though their Skeleton3D is valid. In that case use the live ankle/toe
    # bone transforms as the grounding reference instead of leaving the
    # character floating at the imported root origin.
    if not found_bounds and is_instance_valid(rigged_skeleton):
        var skeleton_to_body := body_inverse * rigged_skeleton.global_transform
        for bone_name in ["LeftFoot", "LeftToeBase", "RightFoot", "RightToeBase"]:
            var bone_index := rigged_skeleton.find_bone(bone_name)
            if bone_index < 0:
                continue
            var bone_pose := rigged_skeleton.get_bone_global_pose(bone_index)
            var point_in_body: Vector3 = skeleton_to_body * bone_pose.origin
            lowest_y = minf(lowest_y, point_in_body.y)
            found_bounds = true

    if not found_bounds or not is_finite(lowest_y):
        push_warning("TARKAM SORE: batas bawah mesh dan tulang kaki humanoid tidak dapat dihitung; offset model tidak diubah.")
        return

    rigged_ground_offset = -lowest_y
    rigged_body.position.y += rigged_ground_offset
    rigged_base_position = rigged_body.position
    rigged_ground_aligned = true
    print("TARKAM SORE: humanoid ground alignment offset=", rigged_ground_offset)


func _clear_kinemiq_retarget() -> void:
    if is_instance_valid(kinemiq_source_scene):
        kinemiq_source_scene.queue_free()
    kinemiq_source_scene = null
    kinemiq_source_skeleton = null
    kinemiq_retarget_modifier = null


func get_foot_contact_positions() -> Dictionary:
    # Return live world-space toe positions after the animation pose is evaluated.
    # Fall back to ankle/foot bones for rigs without authored toe joints.
    if not is_instance_valid(rigged_skeleton):
        return {}
    rigged_skeleton.force_update_all_bone_transforms()
    var contacts: Dictionary = {}
    var skeleton_transform := rigged_skeleton.global_transform
    for side in ["Left", "Right"]:
        var bone_index := rigged_skeleton.find_bone(side + "ToeBase")
        if bone_index < 0:
            bone_index = rigged_skeleton.find_bone(side + "Foot")
        if bone_index < 0:
            continue
        var bone_pose := rigged_skeleton.get_bone_global_pose(bone_index)
        contacts[side.to_lower()] = skeleton_transform * bone_pose.origin
    return contacts

func _find_head_bone() -> String:
    if not is_instance_valid(rigged_skeleton):
        return ""
    for bone_index in range(rigged_skeleton.get_bone_count()):
        var candidate := rigged_skeleton.get_bone_name(bone_index).to_lower()
        candidate = candidate.replace(" ", "").replace("_", "").replace("-", "").replace(":", "")
        if candidate.ends_with("head"):
            return rigged_skeleton.get_bone_name(bone_index)
    return ""

func _ensure_rigged_hair_style() -> void:
    if not is_instance_valid(rigged_skeleton):
        return
    var head_bone := _find_head_bone()
    if head_bone.is_empty():
        push_warning("TARKAM SORE: tulang kepala tidak ditemukan; rambut bawaan model dipertahankan.")
        return
    if not is_instance_valid(rigged_hair_attachment):
        rigged_hair_attachment = BoneAttachment3D.new()
        rigged_hair_attachment.name = "TarkamHairAttachment"
        rigged_hair_attachment.bone_name = head_bone
        rigged_skeleton.add_child(rigged_hair_attachment)
    else:
        rigged_hair_attachment.bone_name = head_bone
    if is_instance_valid(rigged_hair_style_root):
        rigged_hair_style_root.queue_free()
    rigged_hair_style_root = Node3D.new()
    rigged_hair_style_root.name = "DistinctHairStyle"
    rigged_hair_attachment.add_child(rigged_hair_style_root)
    var hair_material := StandardMaterial3D.new()
    hair_material.albedo_color = [Color("#17110f"), Color("#29201b"), Color("#100f0e")][hair_style_index]
    hair_material.roughness = 0.92
    var cap := MeshInstance3D.new()
    var cap_mesh := SphereMesh.new()
    cap_mesh.radius = 0.135
    cap_mesh.height = [0.105, 0.145, 0.125][hair_style_index]
    cap.mesh = cap_mesh
    cap.position = Vector3(0.0, 0.085, 0.0)
    cap.material_override = hair_material
    rigged_hair_style_root.add_child(cap)
    if hair_style_index == 1:
        var fringe := MeshInstance3D.new()
        var fringe_mesh := SphereMesh.new()
        fringe_mesh.radius = 0.105
        fringe_mesh.height = 0.075
        fringe.mesh = fringe_mesh
        fringe.scale = Vector3(1.0, 0.75, 0.72)
        fringe.position = Vector3(0.025, 0.055, 0.105)
        fringe.material_override = hair_material
        rigged_hair_style_root.add_child(fringe)
    elif hair_style_index == 2:
        for curl_index in range(5):
            var curl := MeshInstance3D.new()
            var curl_mesh := SphereMesh.new()
            curl_mesh.radius = 0.052
            curl_mesh.height = 0.075
            curl.mesh = curl_mesh
            var angle := TAU * float(curl_index) / 5.0
            curl.position = Vector3(cos(angle) * 0.085, 0.125, sin(angle) * 0.075)
            curl.material_override = hair_material
            rigged_hair_style_root.add_child(curl)
func _apply_rigged_appearance() -> void:
    if not rigged_model_active or not is_instance_valid(rigged_body):
        return
    var hair_tint: Color = [Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index]
    _hide_named_footwear(rigged_body)
    if is_instance_valid(kinemiq_retarget_modifier) and is_instance_valid(rigged_skeleton):
        # The skinned body mesh moves with its Skeleton3D under the retarget
        # modifier, so apply team/skin materials to that live subtree.
        _apply_rigged_materials_recursive(rigged_skeleton, hair_tint)
        _ensure_rigged_hair_style()
        _ensure_barefoot_attachments()
    else:
        _apply_rigged_materials_recursive(rigged_body, hair_tint)
        _hide_named_footwear(rigged_body)

func _hide_named_footwear(root: Node) -> void:
    # Hide only explicitly named footwear nodes; preserve legs and foot meshes.
    for child in root.get_children():
        var node_name := str(child.name).to_lower()
        if child is MeshInstance3D and (
                node_name.contains("shoe") or node_name.contains("boot")
                or node_name.contains("sneaker") or node_name.contains("footwear")):
            (child as MeshInstance3D).visible = false
        _hide_named_footwear(child)

func _find_foot_bone(side: String) -> String:
    if rigged_skeleton == null:
        return ""
    var wanted := side.to_lower() + "foot"
    for bone_index in range(rigged_skeleton.get_bone_count()):
        var candidate := rigged_skeleton.get_bone_name(bone_index).to_lower()
        candidate = candidate.replace(" ", "").replace("_", "").replace("-", "").replace(":", "")
        if candidate.ends_with(wanted):
            return rigged_skeleton.get_bone_name(bone_index)
    return ""

func _ensure_barefoot_attachments() -> void:
    if rigged_skeleton == null:
        return
    var skin_material := StandardMaterial3D.new()
    skin_material.albedo_color = skin_color
    skin_material.roughness = 0.88
    for side in ["Left", "Right"]:
        var foot_bone := _find_foot_bone(side)
        if foot_bone.is_empty():
            push_warning("TARKAM SORE: tulang telapak %s tidak ditemukan; kaki GLB asli dipertahankan." % side)
            continue
        var attachment_name: String = "TarkamBare" + str(side) + "Foot"
        var attachment := rigged_skeleton.get_node_or_null(attachment_name) as BoneAttachment3D
        if attachment == null:
            attachment = BoneAttachment3D.new()
            attachment.name = attachment_name
            attachment.bone_name = foot_bone
            rigged_skeleton.add_child(attachment)
        else:
            attachment.bone_name = foot_bone
        var foot := attachment.get_node_or_null("BareFoot") as MeshInstance3D
        if foot == null:
            foot = MeshInstance3D.new()
            foot.name = "BareFoot"
            var foot_mesh := SphereMesh.new()
            foot_mesh.radius = 0.105
            foot_mesh.height = 0.095
            foot.mesh = foot_mesh
            foot.scale = Vector3(0.78, 0.62, 1.55)
            foot.position = Vector3(0.0, -0.015, 0.075)
            attachment.add_child(foot)
        foot.material_override = skin_material
        for part in attachment.get_children():
            if part is MeshInstance3D:
                part.material_override = skin_material

func _apply_rigged_materials_recursive(node: Node, _hair_tint: Color) -> void:
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.mesh != null:
            for surface in range(mesh_instance.mesh.get_surface_count()):
                var existing_override := mesh_instance.get_surface_override_material(surface)
                if existing_override is ShaderMaterial and existing_override.get_meta("tarkam_atlas_recolor", false):
                    (existing_override as ShaderMaterial).set_shader_parameter("team_color", shirt_color)
                    (existing_override as ShaderMaterial).set_shader_parameter("shorts_color", secondary_color)
                    (existing_override as ShaderMaterial).set_shader_parameter("skin_tone_color", skin_color)
                    (existing_override as ShaderMaterial).set_shader_parameter("hair_color", _hair_tint)
                    continue

                var source_material := mesh_instance.mesh.surface_get_material(surface)
                if source_material == null:
                    source_material = mesh_instance.get_active_material(surface)
                if not source_material is StandardMaterial3D:
                    continue

                var standard := source_material as StandardMaterial3D
                if standard.albedo_texture == null:
                    continue

                var shader := Shader.new()
                shader.code = """
shader_type spatial;

uniform sampler2D base_color_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 team_color : source_color = vec4(0.08, 0.28, 0.92, 1.0);
uniform vec4 shorts_color : source_color = vec4(0.15, 0.18, 0.22, 1.0);
uniform vec4 skin_tone_color : source_color = vec4(0.72, 0.49, 0.34, 1.0);
uniform vec4 hair_color : source_color = vec4(0.08, 0.06, 0.05, 1.0);
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal_texture = false;
uniform float normal_depth = 1.0;
uniform float material_roughness : hint_range(0.0, 1.0) = 0.82;
uniform float material_metallic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 texel = texture(base_color_texture, UV);
    vec3 atlas_rgb = texel.rgb;
    float brightest = max(atlas_rgb.r, max(atlas_rgb.g, atlas_rgb.b));
    float darkest = min(atlas_rgb.r, min(atlas_rgb.g, atlas_rgb.b));
    float saturation = (brightest - darkest) / max(brightest, 0.001);
    float luminance = dot(atlas_rgb, vec3(0.2126, 0.7152, 0.0722));

    // The source atlas uses warm/saturated colors for skin and brown hair,
    // dark low-luminance colors for shorts, and neutral mid-light gray for shirts.
    float neutral_fabric = 1.0 - smoothstep(0.10, 0.22, saturation);
    float shirt_value = smoothstep(0.24, 0.36, luminance)
        * (1.0 - smoothstep(0.78, 0.90, luminance));
    float shirt_mask = clamp(neutral_fabric * shirt_value, 0.0, 1.0);

    // Separate neutral dark shorts from warm dark hair so the secondary kit color applies.
    float warm_bias = atlas_rgb.r - atlas_rgb.b;
    float shorts_mask = (1.0 - smoothstep(0.10, 0.22, saturation))
        * (1.0 - smoothstep(0.10, 0.22, luminance));
    vec3 shaded_shorts_color = shorts_color.rgb * (0.50 + luminance * 0.90);
    vec3 shorts_adjusted = mix(atlas_rgb, shaded_shorts_color, shorts_mask);

    float skin_mask = smoothstep(0.12, 0.22, saturation)
        * smoothstep(0.03, 0.10, warm_bias)
        * smoothstep(0.24, 0.34, luminance)
        * (1.0 - smoothstep(0.82, 0.93, luminance));
    vec3 shaded_skin_color = skin_tone_color.rgb * (0.55 + luminance * 0.85);
    
    // Warm dark-brown atlas islands are hair; neutral dark shorts remain intact.
    float hair_mask = smoothstep(0.06, 0.14, saturation)
        * smoothstep(0.015, 0.065, warm_bias)
        * (1.0 - smoothstep(0.15, 0.25, luminance));
    vec3 shaded_hair_color = hair_color.rgb * (0.45 + luminance * 0.85);
    vec3 hair_adjusted = mix(shorts_adjusted, shaded_hair_color, hair_mask);
    vec3 skin_and_hair_adjusted = mix(hair_adjusted, shaded_skin_color, skin_mask);

    vec3 shaded_team_color = team_color.rgb * (0.50 + luminance * 0.95);
    ALBEDO = mix(skin_and_hair_adjusted, shaded_team_color, shirt_mask);
    ALPHA = texel.a;
    ROUGHNESS = material_roughness;
    METALLIC = material_metallic;
    if (use_normal_texture) {
        NORMAL_MAP = texture(normal_texture, UV).rgb;
        NORMAL_MAP_DEPTH = normal_depth;
    }
}
"""
                var recolor_material := ShaderMaterial.new()
                recolor_material.shader = shader
                recolor_material.set_meta("tarkam_atlas_recolor", true)
                recolor_material.set_shader_parameter("base_color_texture", standard.albedo_texture)
                recolor_material.set_shader_parameter("team_color", shirt_color)
                recolor_material.set_shader_parameter("shorts_color", secondary_color)
                recolor_material.set_shader_parameter("skin_tone_color", skin_color)
                recolor_material.set_shader_parameter("hair_color", _hair_tint)
                recolor_material.set_shader_parameter("material_roughness", standard.roughness)
                recolor_material.set_shader_parameter("material_metallic", standard.metallic)
                recolor_material.set_shader_parameter("use_normal_texture", standard.normal_enabled and standard.normal_texture != null)
                if standard.normal_texture != null:
                    recolor_material.set_shader_parameter("normal_texture", standard.normal_texture)
                    recolor_material.set_shader_parameter("normal_depth", standard.normal_scale)
                mesh_instance.set_surface_override_material(surface, recolor_material)

    for child in node.get_children():
        _apply_rigged_materials_recursive(child, _hair_tint)

func _make_material(tint: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.82
    return material

func _add_capsule(parent: Node3D, radius: float, height: float,
        tint: Color, local_position: Vector3) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    visual.mesh = mesh
    visual.material_override = _make_material(tint)
    visual.position = local_position
    parent.add_child(visual)
    return visual

func _add_sphere(parent: Node3D, name: String, radius: float, tint: Color, local_position: Vector3) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    visual.mesh = mesh
    visual.material_override = _make_material(tint)
    visual.position = local_position
    parent.add_child(visual)
    return visual

func _add_box(parent: Node3D, name: String, dimensions: Vector3, tint: Color, local_position: Vector3) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    visual.mesh = mesh
    visual.material_override = _make_material(tint)
    visual.position = local_position
    parent.add_child(visual)
    return visual

func _build_character() -> void:
    scale = Vector3.ONE * age_scale

    # Torso
    torso = _add_capsule(self, 0.27, 0.82, shirt_color, Vector3(0, 1.25, 0))
    torso.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
    torso.name = "Torso"

    # Head and hair
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.255 if age_scale < 0.85 else (0.242 if age_scale < 0.96 else 0.23)
    head_mesh.height = head_mesh.radius * 2.0
    head.mesh = head_mesh
    head_visual = head
    head.position = Vector3(0, 1.91 if age_scale < 0.85 else 1.94, 0)
    head.material_override = _make_material(skin_color)
    add_child(head)
    skin_parts.append(head)
    var neck := _add_capsule(self, 0.085, 0.20, skin_color, Vector3(0, 1.66, 0))
    skin_parts.append(neck)
    skin_parts.append(_add_sphere(self, "LeftEar", 0.075, skin_color, Vector3(-0.24, 1.92, 0)))
    skin_parts.append(_add_sphere(self, "RightEar", 0.075, skin_color, Vector3(0.24, 1.92, 0)))
    _add_sphere(self, "LeftEyeWhite", 0.045, Color("#f7f3e8"), Vector3(-0.085, 1.98, -0.195))
    _add_sphere(self, "RightEyeWhite", 0.045, Color("#f7f3e8"), Vector3(0.085, 1.98, -0.195))
    _add_sphere(self, "LeftPupil", 0.022, Color("#171717"), Vector3(-0.085, 1.98, -0.232))
    _add_sphere(self, "RightPupil", 0.022, Color("#171717"), Vector3(0.085, 1.98, -0.232))
    _add_sphere(self, "Nose", 0.045, skin_color, Vector3(0, 1.90, -0.22))

    var hair := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.255 if age_scale < 0.85 else 0.235
    hair_mesh.height = [0.23, 0.28, 0.18][hair_style_index]
    hair.mesh = hair_mesh
    hair.position = Vector3(0, [2.08, 2.10, 2.05][hair_style_index], 0)
    hair.material_override = _make_material([Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index])
    hair_visual = hair
    add_child(hair)
    _build_hair_locks()
    _build_loose_clothing()
    shorts = _add_capsule(self, 0.22, 0.48, secondary_color, Vector3(0, 0.82, 0))
    shorts.material_override = TarkamCharacterMaterials.fabric(secondary_color, 1)
    shorts.name = "Shorts"

    # Legs: separate thigh, knee, shin, ankle and shoe joints.
    left_leg = Node3D.new()
    left_leg.name = "LeftHip"
    left_leg.position = Vector3(-0.14, 0.79, 0)
    add_child(left_leg)
    var left_thigh := _add_capsule(left_leg, 0.125, 0.48, Color("#30333a"), Vector3(0, -0.22, 0))
    left_thigh.material_override = TarkamCharacterMaterials.fabric(Color("#30333a"), 2)
    left_knee = Node3D.new()
    left_knee.name = "LeftKnee"
    left_knee.position = Vector3(0, -0.44, 0)
    left_leg.add_child(left_knee)
    _add_capsule(left_knee, 0.085, 0.43, Color("#252a32"), Vector3(0, -0.20, 0))
    skin_parts.append(_add_sphere(left_knee, "LeftAnkle", 0.075, skin_color, Vector3(0, -0.40, 0)))
    # Bare foot: heel, instep and toes are shaped as skin, not footwear.
    skin_parts.append(_add_sphere(left_knee, "LeftBareFoot", 0.105, skin_color, Vector3(0, -0.435, -0.105)))
    skin_parts.append(_add_sphere(left_knee, "LeftToes", 0.065, skin_color, Vector3(0, -0.455, -0.205)))

    right_leg = Node3D.new()
    right_leg.name = "RightHip"
    right_leg.position = Vector3(0.14, 0.79, 0)
    add_child(right_leg)
    var right_thigh := _add_capsule(right_leg, 0.125, 0.48, Color("#30333a"), Vector3(0, -0.22, 0))
    right_thigh.material_override = TarkamCharacterMaterials.fabric(Color("#30333a"), 2)
    right_knee = Node3D.new()
    right_knee.name = "RightKnee"
    right_knee.position = Vector3(0, -0.44, 0)
    right_leg.add_child(right_knee)
    _add_capsule(right_knee, 0.085, 0.43, Color("#252a32"), Vector3(0, -0.20, 0))
    skin_parts.append(_add_sphere(right_knee, "RightAnkle", 0.075, skin_color, Vector3(0, -0.40, 0)))
    skin_parts.append(_add_sphere(right_knee, "RightBareFoot", 0.105, skin_color, Vector3(0, -0.435, -0.105)))
    skin_parts.append(_add_sphere(right_knee, "RightToes", 0.065, skin_color, Vector3(0, -0.455, -0.205)))

    # Arms: shoulder caps, upper arms, elbow joints, forearms, palms and five fingers.
    var skin := skin_color
    left_arm = Node3D.new()
    left_arm.name = "LeftShoulder"
    left_arm.position = Vector3(-0.30, 1.49, 0)
    add_child(left_arm)
    _add_sphere(left_arm, "LeftShoulderCap", 0.13, shirt_color, Vector3(0, -0.015, 0))
    var left_sleeve := _add_capsule(left_arm, 0.092, 0.39, shirt_color, Vector3(0, -0.19, 0))
    left_sleeve.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
    left_elbow = Node3D.new()
    left_elbow.name = "LeftElbow"
    left_elbow.position = Vector3(0, -0.37, 0)
    left_arm.add_child(left_elbow)
    skin_parts.append(_add_sphere(left_elbow, "LeftElbowJoint", 0.075, skin, Vector3.ZERO))
    skin_parts.append(_add_capsule(left_elbow, 0.068, 0.34, skin, Vector3(0, -0.16, 0)))
    skin_parts.append(_add_sphere(left_elbow, "LeftPalm", 0.083, skin, Vector3(0, -0.34, -0.015)))
    for finger in range(4):
        skin_parts.append(_add_capsule(left_elbow, 0.018, 0.105, skin, Vector3(-0.052 + finger * 0.034, -0.405, -0.045)))
    skin_parts.append(_add_capsule(left_elbow, 0.018, 0.09, skin, Vector3(-0.085, -0.355, -0.005)))

    right_arm = Node3D.new()
    right_arm.name = "RightShoulder"
    right_arm.position = Vector3(0.30, 1.49, 0)
    add_child(right_arm)
    _add_sphere(right_arm, "RightShoulderCap", 0.13, shirt_color, Vector3(0, -0.015, 0))
    var right_sleeve := _add_capsule(right_arm, 0.092, 0.39, shirt_color, Vector3(0, -0.19, 0))
    right_sleeve.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
    right_elbow = Node3D.new()
    right_elbow.name = "RightElbow"
    right_elbow.position = Vector3(0, -0.37, 0)
    right_arm.add_child(right_elbow)
    skin_parts.append(_add_sphere(right_elbow, "RightElbowJoint", 0.075, skin, Vector3.ZERO))
    skin_parts.append(_add_capsule(right_elbow, 0.068, 0.34, skin, Vector3(0, -0.16, 0)))
    skin_parts.append(_add_sphere(right_elbow, "RightPalm", 0.083, skin, Vector3(0, -0.34, -0.015)))
    for finger in range(4):
        skin_parts.append(_add_capsule(right_elbow, 0.018, 0.105, skin, Vector3(-0.052 + finger * 0.034, -0.405, -0.045)))
    skin_parts.append(_add_capsule(right_elbow, 0.018, 0.09, skin, Vector3(0.085, -0.355, -0.005)))

    # Small football-kit details make the procedural figures read as players,
    # rather than plain coloured mannequins. Numbers are visible from both sides.
    var chest_badge := _add_sphere(self, "JerseyBadge", 0.035, Color("#f3df9a"), Vector3(-0.16, 1.48, -0.245))
    chest_badge.scale = Vector3(1.0, 1.0, 0.42)
    _add_box(self, "JerseyPipingLeft", Vector3(0.025, 0.48, 0.018), Color("#e9dfc7"), Vector3(-0.225, 1.27, -0.145))
    _add_box(self, "JerseyPipingRight", Vector3(0.025, 0.48, 0.018), Color("#e9dfc7"), Vector3(0.225, 1.27, -0.145))
    _add_box(self, "ShortsHemLeft", Vector3(0.12, 0.025, 0.025), Color("#d7c7a7"), Vector3(-0.16, 0.60, -0.19))
    _add_box(self, "ShortsHemRight", Vector3(0.12, 0.025, 0.025), Color("#d7c7a7"), Vector3(0.16, 0.60, -0.19))
    _add_box(left_knee, "LeftSockBand", Vector3(0.16, 0.045, 0.14), Color("#d9d4c5"), Vector3(0, -0.31, -0.012))
    _add_box(right_knee, "RightSockBand", Vector3(0.16, 0.045, 0.14), Color("#d9d4c5"), Vector3(0, -0.31, -0.012))

    jersey_number_front = Label3D.new()
    jersey_number_front.name = "JerseyNumberFront"
    jersey_number_front.font_size = 48
    jersey_number_front.pixel_size = 0.0024
    jersey_number_front.outline_size = 8
    jersey_number_front.modulate = Color("#fff3d7")
    jersey_number_front.position = Vector3(0, 0.02, -0.274)
    torso.add_child(jersey_number_front)

    jersey_number_back = Label3D.new()
    jersey_number_back.name = "JerseyNumberBack"
    jersey_number_back.font_size = 48
    jersey_number_back.pixel_size = 0.0024
    jersey_number_back.outline_size = 8
    jersey_number_back.modulate = Color("#fff3d7")
    jersey_number_back.position = Vector3(0, 0.02, 0.274)
    jersey_number_back.rotation.y = PI
    torso.add_child(jersey_number_back)

    _add_box(self, "LeftEyebrow", Vector3(0.075, 0.018, 0.018), Color("#38251c"), Vector3(-0.085, 2.045, -0.205))
    _add_box(self, "RightEyebrow", Vector3(0.075, 0.018, 0.018), Color("#38251c"), Vector3(0.085, 2.045, -0.205))
    _add_box(self, "Mouth", Vector3(0.065, 0.012, 0.018), Color("#633d32"), Vector3(0, 1.845, -0.238))

func set_jersey_number(number: int) -> void:
    var jersey_text := str(clampi(number, 1, 99))
    if is_instance_valid(jersey_number_front):
        jersey_number_front.text = jersey_text
    if is_instance_valid(jersey_number_back):
        jersey_number_back.text = jersey_text

func _build_hair_locks() -> void:
    var hair_root := Node3D.new()
    hair_root.name = "LooseHair"
    hair_root.position = Vector3(0, 2.075, -0.015)
    add_child(hair_root)
    var lock_color: Color = [Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index]
    for i in range(5):
        var lock := _add_capsule(hair_root, 0.045, 0.17, lock_color, Vector3(-0.15 + float(i) * 0.075, 0.015, -0.105))
        lock.rotation.z = -0.18 + float(i) * 0.09
        hair_locks.append(lock)

func _build_loose_clothing() -> void:
    # Small independent fabric panels make hems react instead of behaving like rigid armor.
    for side in [-1.0, 1.0]:
        var shirt_flap := Node3D.new()
        shirt_flap.name = "ShirtHemFlap"
        shirt_flap.position = Vector3(side * 0.205, 0.91, -0.015)
        add_child(shirt_flap)
        var shirt_panel := _add_box(shirt_flap, "FabricHem", Vector3(0.14, 0.19, 0.045), shirt_color, Vector3(0, -0.045, 0))
        shirt_panel.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
        shirt_hem_flaps.append(shirt_flap)
        var shorts_flap := Node3D.new()
        shorts_flap.name = "ShortsHemFlap"
        shorts_flap.position = Vector3(side * 0.17, 0.70, -0.012)
        add_child(shorts_flap)
        var shorts_panel := _add_box(shorts_flap, "ShortsHem", Vector3(0.12, 0.16, 0.045), secondary_color, Vector3(0, -0.025, 0))
        shorts_panel.material_override = TarkamCharacterMaterials.fabric(secondary_color, 1)
        shorts_side_flaps.append(shorts_flap)

func set_locomotion(speed: float, requested_state: String = "") -> void:
    if is_instance_valid(pack05_source_scene):
        _restore_pack05_action_now()
    var safe_speed := maxf(0.0, speed)
    walk_amount = clampf(safe_speed / 5.8, 0.0, 1.0)
    if not rigged_model_active:
        return

    var state := requested_state.to_lower()
    if safe_speed < 0.15 or state == "idle":
        rigged_idle_breathing = true
        _hold_rigged_idle_pose()
        return

    rigged_idle_breathing = false
    var candidates := PackedStringArray()
    var reference_speed := 4.0
    match state:
        "dribble":
            # Prefer authored Soccer Mocap Pack 05 clips when they have been
            # imported into this AnimationPlayer. Existing KinemIQ locomotion
            # remains the safe fallback until the external FBX retarget is ready.
            candidates = PackedStringArray(["Dribble_01", "Dribble_02", "Dribble", "Run", "Jog", "Walk"])
            reference_speed = 3.8
        "sprint":
            candidates = PackedStringArray(["Sprint", "Run", "Jog"])
            reference_speed = 6.0
        "walk":
            candidates = PackedStringArray(["Walk", "Jog", "Run"])
            reference_speed = 2.0
        _:
            if safe_speed > 4.8:
                candidates = PackedStringArray(["Run", "Sprint", "Jog"])
                reference_speed = 4.8
            else:
                candidates = PackedStringArray(["Run", "Jog", "Walk"])
                reference_speed = 4.0

    _play_rigged_animation(candidates)
    # The physics controller owns translation. Scale the in-place authored cycle
    # to measured speed so gait cadence does not drift away from foot travel.
    if rigged_animation_player != null and not rigged_animation_name.is_empty():
        rigged_animation_player.speed_scale = clampf(safe_speed / reference_speed, 0.68, 1.68)


func _rename_pack05_animation_tracks(player: AnimationPlayer) -> void:
    for animation_name in player.get_animation_list():
        var animation := player.get_animation(animation_name)
        for track_index in range(animation.get_track_count()):
            var old_path: NodePath = animation.track_get_path(track_index)
            if old_path.get_subname_count() != 1:
                continue
            var old_bone := str(old_path.get_subname(0))
            if PACK05_SOURCE_MAPPING.has(old_bone):
                animation.track_set_path(
                    track_index,
                    NodePath("%s:%s" % [
                        str(old_path.get_concatenated_names()),
                        str(PACK05_SOURCE_MAPPING.find_key(old_bone))
                    ])
                )


func _collect_pack05_target_meshes() -> Array[MeshInstance3D]:
    var meshes: Array[MeshInstance3D] = []
    if is_instance_valid(rigged_body):
        _collect_rigged_meshes(rigged_body, meshes)
    return meshes


func _rebind_pack05_target_meshes() -> int:
    var rebound := 0
    for mesh in _collect_pack05_target_meshes():
        if mesh.skin == null:
            continue
        var target_path: NodePath = mesh.get_path_to(rigged_skeleton)
        mesh.skeleton = target_path
        if mesh.get_node_or_null(target_path) == rigged_skeleton:
            rebound += 1
    return rebound


func _play_pack05_action(action_name: String, duration: float) -> bool:
    if not PACK05_ACTIONS.has(action_name):
        return false
    if not is_instance_valid(kinemiq_retarget_modifier) or not is_instance_valid(rigged_skeleton):
        return false
    if not is_instance_valid(pack05_source_scene):
        var source_path := "res://assets/_ci_mocap_pack05/" + str(PACK05_ACTIONS[action_name])
        if not FileAccess.file_exists(source_path):
            return false
        var source_pack := ResourceLoader.load(source_path) as PackedScene
        if source_pack == null:
            push_warning("TARKAM SORE: FBX Pack 05 gagal dimuat: " + source_path)
            return false
        pack05_source_scene = source_pack.instantiate() as Node3D
        if pack05_source_scene == null:
            return false
        pack05_source_scene.name = "SoccerMocapPack05ActionSource"
        add_child(pack05_source_scene)
        pack05_source_skeleton = _find_skeleton(pack05_source_scene)
        pack05_source_player = _find_animation_player(pack05_source_scene)
        if pack05_source_skeleton == null or pack05_source_player == null:
            push_warning("TARKAM SORE: skeleton atau AnimationPlayer Pack 05 tidak ditemukan.")
            _dispose_pack05_source()
            return false
        for old_bone in PACK05_SOURCE_MAPPING.values():
            if pack05_source_skeleton.find_bone(str(old_bone)) < 0:
                push_warning("TARKAM SORE: tulang Pack 05 tidak ditemukan: " + str(old_bone))
                _dispose_pack05_source()
                return false
        _strip_pack05_source_meshes(pack05_source_scene)
        for profile_bone in PACK05_SOURCE_MAPPING:
            var source_index := pack05_source_skeleton.find_bone(str(PACK05_SOURCE_MAPPING[profile_bone]))
            pack05_source_skeleton.set_bone_name(source_index, str(profile_bone))
        _rename_pack05_animation_tracks(pack05_source_player)
        pack05_source_player.root_node = pack05_source_player.get_path_to(pack05_source_scene)
        pack05_retarget_modifier = RetargetModifier3D.new()
        pack05_retarget_modifier.name = "Pack05ToManSlimRetarget"
        pack05_retarget_modifier.profile = SkeletonProfileHumanoid.new()
        pack05_retarget_modifier.set_position_enabled(false)
        pack05_retarget_modifier.set_rotation_enabled(true)
        pack05_retarget_modifier.set_scale_enabled(false)
        pack05_source_skeleton.add_child(pack05_retarget_modifier)

    if not is_instance_valid(pack05_original_skeleton_parent):
        pack05_original_skeleton_parent = rigged_skeleton.get_parent()
        pack05_original_skeleton_transform = rigged_skeleton.global_transform
    if pack05_original_skeleton_parent == null:
        return false

    # The target skeleton is driven by exactly one source modifier at a time.
    # Move it from KinemIQ to Pack 05; never layer two source rigs over one mesh.
    if rigged_skeleton.get_parent() != pack05_retarget_modifier:
        var current_parent := rigged_skeleton.get_parent()
        if current_parent != null:
            current_parent.remove_child(rigged_skeleton)
        pack05_retarget_modifier.add_child(rigged_skeleton)
        rigged_skeleton.global_transform = pack05_original_skeleton_transform
        if _rebind_pack05_target_meshes() == 0:
            pack05_retarget_modifier.remove_child(rigged_skeleton)
            pack05_original_skeleton_parent.add_child(rigged_skeleton)
            rigged_skeleton.global_transform = pack05_original_skeleton_transform
            _rebind_pack05_target_meshes()
            _dispose_pack05_source()
            return false

    var animation_names := pack05_source_player.get_animation_list()
    if animation_names.is_empty():
        _restore_pack05_action_now()
        return false
    var selected_animation := str(animation_names[0])
    var animation := pack05_source_player.get_animation(selected_animation)
    if animation == null:
        _restore_pack05_action_now()
        return false
    pack05_previous_animation_player = rigged_animation_player
    pack05_previous_animation_name = rigged_animation_name
    rigged_animation_player = pack05_source_player
    rigged_animation_name = selected_animation
    pack05_source_player.speed_scale = clampf(
        animation.length / maxf(duration, 0.05), 0.5, 4.0
    )
    pack05_source_player.play(selected_animation, 0.08)
    pack05_action_token += 1
    call_deferred("_restore_pack05_action_after", pack05_action_token, maxf(duration, 0.05))
    return true


func _restore_pack05_action_after(token: int, duration: float) -> void:
    await get_tree().create_timer(duration).timeout
    if token == pack05_action_token:
        _restore_pack05_action_now()


func _restore_pack05_action_now() -> void:
    if not is_instance_valid(rigged_skeleton) or not is_instance_valid(pack05_original_skeleton_parent):
        return
    if rigged_skeleton.get_parent() == pack05_retarget_modifier:
        pack05_retarget_modifier.remove_child(rigged_skeleton)
        pack05_original_skeleton_parent.add_child(rigged_skeleton)
        rigged_skeleton.global_transform = pack05_original_skeleton_transform
        _rebind_pack05_target_meshes()
    if is_instance_valid(pack05_source_player):
        pack05_source_player.stop()
    if is_instance_valid(pack05_previous_animation_player):
        rigged_animation_player = pack05_previous_animation_player
        rigged_animation_name = ""
    elif is_instance_valid(kinemiq_source_scene):
        rigged_animation_player = _find_animation_player(kinemiq_source_scene)
        rigged_animation_name = ""
    pack05_previous_animation_player = null
    pack05_previous_animation_name = ""
    _dispose_pack05_source()


func _strip_pack05_source_meshes(node: Node) -> void:
    for child in node.get_children().duplicate():
        if child is MeshInstance3D:
            node.remove_child(child)
            child.free()
        else:
            _strip_pack05_source_meshes(child)


func _dispose_pack05_source() -> void:
    if is_instance_valid(pack05_source_scene):
        remove_child(pack05_source_scene)
        pack05_source_scene.free()
    pack05_source_scene = null
    pack05_source_skeleton = null
    pack05_source_player = null
    pack05_retarget_modifier = null
    pack05_original_skeleton_parent = null
    pack05_action_token += 1


func play_authored_action(action_name: String, duration: float) -> bool:
    if not rigged_model_active or rigged_animation_player == null:
        return false
    if _play_pack05_action(action_name, duration):
        return true
    var selected := _find_animation_name(PackedStringArray([action_name]))
    if selected.is_empty():
        push_warning("TARKAM SORE: authored action clip tidak tersedia: " + action_name)
        return false
    var animation := rigged_animation_player.get_animation(selected)
    if animation != null:
        # Fit the complete authored fall/get-up cycle to the gameplay action
        # window without transferring source-root translation into physics.
        rigged_animation_player.speed_scale = clampf(
            animation.length / maxf(duration, 0.05), 0.5, 4.5
        )
    _play_rigged_animation(PackedStringArray([action_name]), 0.08)
    return true


func set_motion_intensity(value: float) -> void:
    motion_intensity = clampf(value, 0.0, 1.0)

func set_action_pose(action_id: int, progress: float) -> void:
    if action_id != action_pose_id:
        var entering_action := action_id >= 0 and action_pose_id < 0
        _restore_rigged_action_base_pose()
        rigged_action_base_poses.clear()
        if action_id >= 0 and rigged_skeleton != null:
            for bone_name in rigged_bone_indices.keys():
                var bone_index: int = int(rigged_bone_indices[bone_name])
                rigged_action_base_poses[bone_index] = rigged_skeleton.get_bone_pose_rotation(bone_index)
        # Freeze the current walk/run frame before layering a football action.
        # Otherwise the animated gait keeps cycling underneath the kick pose,
        # making the player look as if they are walking while striking the ball.
        if entering_action and rigged_animation_player != null and rigged_animation_player.is_playing():
            rigged_animation_player.pause()
            rigged_action_paused_locomotion = true
        if entering_action and is_instance_valid(kinemiq_retarget_modifier):
            kinemiq_retarget_modifier.active = false
        elif action_id < 0 and is_instance_valid(kinemiq_retarget_modifier):
            kinemiq_retarget_modifier.active = true
    action_pose_id = action_id
    action_blend = clampf(progress, 0.0, 1.0)
    rigged_idle_breathing = action_id < 0 or action_blend <= 0.0
    # Locomotion is resumed by set_locomotion() when the action driver exits
    # the action state; football-specific poses are layered over the frozen frame.

func _restore_rigged_action_base_pose() -> void:
    if rigged_skeleton == null:
        return
    for bone_index in rigged_action_base_poses.keys():
        rigged_skeleton.set_bone_pose_rotation(int(bone_index), rigged_action_base_poses[bone_index])

func set_skill_pose(variant: int, progress: float) -> void:
    skill_variant = clampi(variant, 0, 8)
    set_action_pose(8, progress)

func _set_rigged_bone_pose(fragment: String, axis: Vector3, angle: float) -> void:
    if rigged_skeleton == null or absf(angle) < 0.0001:
        return
    var wanted := fragment.to_lower().replace(" ", "").replace("_", "")
    var profile_aliases := {
        "leftupleg": "leftupperleg", "rightupleg": "rightupperleg",
        "leftleg": "leftlowerleg", "rightleg": "rightlowerleg",
        "leftarm": "leftupperarm", "rightarm": "rightupperarm",
        "righttoebase": "righttoes"
    }
    var profile_wanted := str(profile_aliases.get(wanted, wanted))
    for bone_name in rigged_bone_indices.keys():
        var normalized_bone_name := str(bone_name).to_lower().replace(" ", "").replace("_", "")
        if normalized_bone_name.ends_with(wanted) or normalized_bone_name.ends_with(profile_wanted):
            var bone_index: int = int(rigged_bone_indices[bone_name])
            var base_pose: Quaternion = rigged_skeleton.get_bone_pose_rotation(bone_index)
            if rigged_action_base_poses.has(bone_index):
                base_pose = rigged_action_base_poses[bone_index]
            rigged_skeleton.set_bone_pose_rotation(bone_index, base_pose * Quaternion(axis.normalized(), angle))
            return

func _phase_pulse(progress: float, start: float, finish: float) -> float:
    if finish <= start:
        return 0.0
    var phase := clampf((progress - start) / (finish - start), 0.0, 1.0)
    return sin(phase * PI)

func _phase_pulse_at(progress: float, start: float, peak: float, finish: float) -> float:
    if peak <= start or finish <= peak:
        return 0.0
    if progress <= start or progress >= finish:
        return 0.0
    if progress <= peak:
        var windup_phase := clampf((progress - start) / (peak - start), 0.0, 1.0)
        return sin(windup_phase * PI * 0.5)
    var follow_phase := clampf((finish - progress) / (finish - peak), 0.0, 1.0)
    return sin(follow_phase * PI * 0.5)

func _process_rigged_pose() -> void:
    if rigged_skeleton == null:
        return
    # AnimationPlayer updates the imported locomotion first; this late process
    # priority composes a short action offset on the currently animated pose.
    if action_pose_id < 0 or action_blend <= 0.0:
        return
    var pulse := sin(action_blend * PI)
    var left_leg_angle := 0.0
    var right_leg_angle := 0.0
    var left_knee_angle := 0.0
    var right_knee_angle := 0.0
    var left_foot_angle := 0.0
    var right_foot_angle := 0.0
    var right_toe_angle := 0.0
    var left_arm_angle := 0.0
    var right_arm_angle := 0.0
    var torso_lean := 0.0
    var torso_twist := 0.0
    var torso_roll := 0.0
    match action_pose_id:
        5: # Pass: compact backswing, braced support leg, then recovery.
            var pass_windup := _phase_pulse(action_blend, 0.0, 0.42)
            var pass_contact := _phase_pulse_at(action_blend, 0.16, 0.43, 0.82)
            var pass_follow := _phase_pulse(action_blend, 0.62, 1.0)
            right_leg_angle = -0.38 * pass_windup - 0.72 * pass_contact - 0.20 * pass_follow
            left_leg_angle = 0.12 * pass_contact + 0.08 * pass_follow
            right_knee_angle = 0.30 * pass_contact + 0.12 * pass_follow
            right_foot_angle = -0.12 * pass_contact + 0.05 * pass_follow
            right_toe_angle = -0.035 * pass_contact
            left_knee_angle = 0.07 * pass_contact
            left_arm_angle = -0.18 * pass_contact - 0.12 * pass_follow
            right_arm_angle = 0.24 * pass_contact + 0.12 * pass_follow
            torso_lean = -0.08 * pass_contact - 0.04 * pass_follow
            torso_roll = -0.055 * pass_contact + 0.025 * pass_follow
        6: # Shot: stronger backswing and longer striking-leg follow-through.
            var shot_windup := _phase_pulse(action_blend, 0.0, 0.44)
            var shot_contact := _phase_pulse_at(action_blend, 0.16, 0.40, 0.82)
            var shot_follow := _phase_pulse(action_blend, 0.58, 1.0)
            right_leg_angle = -0.58 * shot_windup - 1.18 * shot_contact - 0.34 * shot_follow
            # The planted leg counters the striking leg instead of hanging neutral.
            left_leg_angle = 0.18 * shot_contact + 0.24 * shot_follow
            # Bend the striking knee and articulate ankle/toe through contact;
            # the support knee remains softly flexed to avoid a rigid straight leg.
            right_knee_angle = 0.48 * shot_contact + 0.16 * shot_follow
            right_foot_angle = -0.20 * shot_contact + 0.08 * shot_follow
            right_toe_angle = -0.06 * shot_contact
            left_knee_angle = 0.09 * shot_contact + 0.05 * shot_follow
            left_foot_angle = -0.035 * shot_contact
            left_arm_angle = -0.30 * shot_contact - 0.18 * shot_follow
            right_arm_angle = 0.42 * shot_contact + 0.24 * shot_follow
            torso_lean = -0.18 * shot_contact - 0.08 * shot_follow
            torso_twist = 0.12 * shot_contact + 0.06 * shot_follow
            torso_roll = -0.085 * shot_contact + 0.035 * shot_follow
        7: # Tackle
            left_leg_angle = -0.82 * pulse
            right_leg_angle = 0.58 * pulse
            left_arm_angle = 0.92 * pulse
            right_arm_angle = 0.75 * pulse
            torso_lean = 0.28 * pulse
        8: # Skills
            match skill_variant:
                0, 3, 6:
                    left_leg_angle = -0.42 * pulse
                    right_leg_angle = 0.58 * pulse
                    torso_twist = 0.24 * pulse
                1, 2:
                    left_leg_angle = -0.68 * pulse
                    right_leg_angle = 0.72 * pulse
                    left_arm_angle = 0.75 * pulse
                    right_arm_angle = -0.65 * pulse
                    torso_twist = 0.38 * pulse
                4, 5:
                    right_leg_angle = -1.12 * pulse
                    left_arm_angle = 0.55 * pulse
                    right_arm_angle = 0.70 * pulse
                    torso_lean = -0.18 * pulse
                7:
                    left_leg_angle = -1.30 * pulse
                    right_leg_angle = 1.28 * pulse
                    left_arm_angle = 1.05 * pulse
                    right_arm_angle = -1.05 * pulse
                    torso_lean = 0.32 * pulse
                8:
                    right_leg_angle = -1.35 * pulse
                    left_leg_angle = 0.28 * pulse
                    left_arm_angle = -0.55 * pulse
                    right_arm_angle = 0.72 * pulse
                    torso_lean = -0.30 * pulse
        9: # Fall
            left_leg_angle = -0.72 * pulse
            right_leg_angle = 0.82 * pulse
            left_arm_angle = 1.05 * pulse
            right_arm_angle = 1.05 * pulse
            torso_lean = 0.55 * pulse
        10: # Recover
            left_leg_angle = 0.42 * pulse
            right_leg_angle = 0.42 * pulse
            left_arm_angle = -0.62 * pulse
            right_arm_angle = -0.62 * pulse
            torso_lean = 0.26 * pulse
        11: # Header
            left_leg_angle = -0.18 * pulse
            right_leg_angle = -0.18 * pulse
            left_arm_angle = 0.48 * pulse
            right_arm_angle = -0.48 * pulse
            torso_lean = -0.34 * pulse
        12, 13: # Keeper catch / dive
            left_leg_angle = -0.72 * pulse
            right_leg_angle = 0.68 * pulse
            left_arm_angle = -1.0 * pulse
            right_arm_angle = 1.0 * pulse
            torso_twist = 0.42 * pulse
        14: # Somersault
            left_leg_angle = -1.15 * pulse
            right_leg_angle = -1.15 * pulse
            left_arm_angle = 0.95 * pulse
            right_arm_angle = 0.95 * pulse
            torso_lean = 0.75 * pulse
    _set_rigged_bone_pose("leftupleg", Vector3.RIGHT, left_leg_angle)
    _set_rigged_bone_pose("rightupleg", Vector3.RIGHT, right_leg_angle)
    _set_rigged_bone_pose("leftleg", Vector3.RIGHT, left_knee_angle)
    _set_rigged_bone_pose("rightleg", Vector3.RIGHT, right_knee_angle)
    _set_rigged_bone_pose("leftfoot", Vector3.RIGHT, left_foot_angle)
    _set_rigged_bone_pose("rightfoot", Vector3.RIGHT, right_foot_angle)
    _set_rigged_bone_pose("righttoebase", Vector3.RIGHT, right_toe_angle)
    _set_rigged_bone_pose("leftarm", Vector3.RIGHT, left_arm_angle)
    _set_rigged_bone_pose("rightarm", Vector3.RIGHT, right_arm_angle)
    _set_rigged_bone_pose("spine", Vector3.RIGHT, torso_lean)
    _set_rigged_bone_pose("spine", Vector3.BACK, torso_roll)
    _set_rigged_bone_pose("spine01", Vector3.UP, torso_twist)

func _process(delta: float) -> void:
    if rigged_model_active:
        if rigged_idle_breathing and rigged_animation_player != null and not rigged_animation_player.is_playing():
            # The source GLB has no Idle clip. Add restrained breathing and
            # weight sway to its held neutral frame without moving the actor root.
            rigged_idle_phase += delta * 1.7
            var breath := sin(rigged_idle_phase)
            rigged_body.position = rigged_base_position + Vector3.UP * (0.004 + breath * 0.003)
            rigged_body.rotation = rigged_base_rotation + Vector3(0.0, 0.0, sin(rigged_idle_phase * 0.5) * 0.008)
        elif action_pose_id < 0 and walk_amount > 0.02:
            # Secondary body weight shift keeps the imported gait from reading as
            # a perfectly rigid mechanical loop. Root translation remains physics-owned.
            rigged_gait_phase += delta * lerpf(5.0, 12.0, walk_amount)
            var gait_sway := sin(rigged_gait_phase)
            var gait_bounce := absf(cos(rigged_gait_phase * 2.0))
            rigged_body.position = rigged_base_position + Vector3.UP * gait_bounce * 0.004 * walk_amount
            rigged_body.rotation = rigged_base_rotation + Vector3(
                0.0,
                gait_sway * 0.012 * walk_amount,
                cos(rigged_gait_phase) * 0.014 * walk_amount
            )
        else:
            rigged_body.position = rigged_base_position
            rigged_body.rotation = rigged_base_rotation
        _process_rigged_pose()
        return
    # Shorter, quicker child-like steps with restrained vertical travel.
    # The actor controller owns world translation; this visual cycle only adds gait.
    walk_phase += delta * lerpf(0.0, 12.2, walk_amount)
    var swing := sin(walk_phase) * walk_amount * 0.56
    var counter_swing := cos(walk_phase) * walk_amount
    var stride_lift := absf(cos(walk_phase)) * walk_amount * 0.026
    position.y = stride_lift + sin(walk_phase * 2.0) * walk_amount * 0.006
    var fabric_flutter := (0.025 + motion_intensity * 0.075) * walk_amount
    for i in range(shirt_hem_flaps.size()):
        var side_phase := 1.0 if i == 0 else -1.0
        shirt_hem_flaps[i].rotation.x = sin(walk_phase + side_phase * 0.7) * fabric_flutter
        shirt_hem_flaps[i].rotation.z = side_phase * (0.025 + absf(sin(walk_phase)) * fabric_flutter * 0.7)
    for i in range(shorts_side_flaps.size()):
        var side_phase := 1.0 if i == 0 else -1.0
        shorts_side_flaps[i].rotation.x = sin(walk_phase + side_phase) * fabric_flutter * 0.8
        shorts_side_flaps[i].rotation.z = side_phase * absf(cos(walk_phase)) * fabric_flutter * 0.35
    for i in range(hair_locks.size()):
        hair_locks[i].rotation.x = sin(walk_phase * 0.7 + float(i) * 0.6) * (0.025 + motion_intensity * 0.08) * walk_amount
        hair_locks[i].rotation.z = sin(walk_phase * 0.5 + float(i)) * 0.035 * walk_amount

    if left_leg != null:
        var left_action := 0.0
        var right_action := 0.0
        var arm_action := 0.0
        var head_action := 0.0
        var body_roll := 0.0
        var pulse := sin(action_blend * PI)
        match action_pose_id:
            8:
                match skill_variant:
                    0:
                        left_action = -0.8 * pulse
                        right_action = 0.45 * pulse
                        arm_action = 0.35 * pulse
                    1:
                        left_action = -0.35 * pulse
                        right_action = 0.35 * pulse
                        arm_action = 0.85 * pulse
                    2:
                        left_action = -0.9 * pulse
                        right_action = 0.9 * pulse
                        arm_action = 0.6 * pulse
                    3:
                        left_action = 0.55 * pulse
                        right_action = -0.75 * pulse
                        arm_action = 0.45 * pulse
                    4:
                        right_action = -1.45 * pulse
                        left_action = 0.35 * pulse
                        arm_action = 0.7 * pulse
                    5:
                        left_action = 0.35 * pulse
                        right_action = 0.95 * pulse
                        arm_action = 0.35 * pulse
                    6:
                        left_action = -0.9 * pulse
                        right_action = 0.9 * pulse
                        arm_action = 0.25 * pulse
                    7:
                        left_action = -1.25 * pulse
                        right_action = 1.35 * pulse
                        arm_action = 1.0 * pulse
                    8:
                        right_action = -1.5 * pulse
                        arm_action = 0.8 * pulse
            6:
                right_action = -1.35 * pulse
                arm_action = 0.35 * pulse
            5:
                left_action = -0.45 * pulse
                arm_action = 0.25 * pulse
            7:
                left_action = -0.95 * pulse
                right_action = 0.75 * pulse
                arm_action = 1.15 * pulse
                body_roll = 0.28 * pulse
            9:
                left_action = -0.8 * pulse
                right_action = 0.8 * pulse
                arm_action = 1.25 * pulse
                body_roll = 0.35 * pulse
            10:
                left_action = 0.55 * pulse
                right_action = -0.55 * pulse
                arm_action = -0.35 * pulse
            11:
                left_action = -0.32 * pulse
                right_action = -1.10 * pulse
                arm_action = 0.85 * pulse
                head_action = -0.38 * pulse
            12:
                left_action = -0.72 * pulse
                right_action = -0.72 * pulse
                arm_action = -1.25 * pulse
                head_action = 0.18 * pulse
            13:
                left_action = -1.0 * pulse
                right_action = 0.8 * pulse
                arm_action = 1.35 * pulse
                body_roll = 0.72 * pulse
            14:
                left_action = -1.35 * pulse
                right_action = -1.35 * pulse
                arm_action = 1.0 * pulse
                body_roll = 0.0
        left_leg.rotation.x = swing + left_action
        right_leg.rotation.x = -swing + right_action
        # Natural knee flexion: the trailing leg bends slightly during the recovery phase.
        if left_knee != null:
            left_knee.rotation.x = maxf(0.0, -swing) * 0.78 + stride_lift * 4.0 + maxf(0.0, left_action) * 0.22
        if right_knee != null:
            right_knee.rotation.x = maxf(0.0, swing) * 0.78 + stride_lift * 4.0 + maxf(0.0, right_action) * 0.22
        left_arm.rotation.x = -swing * 0.82 - arm_action
        right_arm.rotation.x = swing * 0.82 + arm_action
        if left_elbow != null:
            left_elbow.rotation.x = -0.20 - maxf(0.0, swing) * 0.34
        if right_elbow != null:
            right_elbow.rotation.x = -0.20 - maxf(0.0, -swing) * 0.34
        left_arm.rotation.z = -0.06 - counter_swing * 0.035 - body_roll
        right_arm.rotation.z = 0.06 + counter_swing * 0.035 + body_roll
        if is_instance_valid(head_visual):
            head_visual.rotation.x = head_action
        if action_pose_id == 14 or (action_pose_id == 8 and skill_variant == 7):
            rotation.x = action_blend * TAU
        elif action_pose_id == 13:
            rotation.z = body_roll
        else:
            rotation.x = 0.0
            rotation.z = 0.0
        if torso != null:
            torso.rotation.z = sin(walk_phase * 0.5) * 0.025 * walk_amount
            var running_lean := -0.075 * walk_amount
            var action_lean := -0.22 * pulse if action_pose_id == 7 else (-0.10 * pulse if action_pose_id in [6, 8] else 0.0)
            torso.rotation.x = running_lean + action_lean + (0.38 * pulse if action_pose_id in [11, 12] else 0.0)
