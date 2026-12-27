extends Node3D
class_name TarkamPlayerVisual

const LATERAL_POSE_MODIFIER_SCRIPT = preload("res://scripts/tarkam/actors/lateral_pose_modifier.gd")

var age_scale := 1.0
var shirt_color := Color(0.08, 0.28, 0.92)
var walk_phase := 0.0
var walk_amount := 0.0
var movement_turn := 0.0
var movement_lateral := 0.0
var movement_backward := false
var movement_sprinting := false
var movement_has_ball := false
const RUN_STYLE_COUNT := 6
const IDLE_TRANSITION_BLEND_SECONDS := 0.18
const LOCOMOTION_SPEED_BLEND_RATE := 10.0
var rigged_locomotion_speed_target := 1.0
var rigged_locomotion_speed_blending := false
var run_style_index := 0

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
var head_visual: MeshInstance3D
var hair_style_index := 0
var skin_tone_index := 1
var body_variant_index := 0
var face_variant_index := 0
var current_head_variant_path := ""
var shirt_hem_flaps: Array[Node3D] = []
var shorts_side_flaps: Array[Node3D] = []
var motion_intensity := 0.0
var jersey_number_front: Label3D
var jersey_number_back: Label3D
var jersey_number_value := 0
var jersey_front_attachment: BoneAttachment3D
var jersey_back_attachment: BoneAttachment3D
var team_badge_front: MeshInstance3D
var team_badge_back: MeshInstance3D
var team_badge_material: StandardMaterial3D

# Production path: imported skinned humanoid GLB; face and hair variants must be authored mesh assets.
var rigged_body: Node3D
var rigged_animation_player: AnimationPlayer
var rigged_model_active := false
var rigged_grab3d_body := false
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
var rigged_skeleton_base_transform := Transform3D.IDENTITY
var rigged_bone_indices: Dictionary = {}
var rigged_rest_rotations: Dictionary = {}
var kinemiq_source_scene: Node3D
var kinemiq_source_scene_base_transform := Transform3D.IDENTITY
var kinemiq_source_skeleton: Skeleton3D
var kinemiq_source_skeleton_base_transform := Transform3D.IDENTITY
var kinemiq_retarget_modifier: RetargetModifier3D
var lateral_pose_modifier: TarkamLateralPoseModifier

static var _kinemiq_animation_library_cache: Dictionary = {}
var pack05_source_scene: Node3D
var pack05_source_skeleton: Skeleton3D
var pack05_source_player: AnimationPlayer
var pack05_retarget_modifier: RetargetModifier3D
var pack05_original_skeleton_parent: Node
var pack05_original_skeleton_transform := Transform3D.IDENTITY
var pack05_action_token := 0
var pack05_loop_action_active := false
var pack05_current_action_name := ""
var pack05_locomotion_speed_target := 1.0
var pack05_locomotion_speed_blending := false
var pack05_previous_animation_player: AnimationPlayer
var pack05_previous_animation_name := ""
const PACK05_ACTIONS := {
    "Side_Foot_Kick": "08_Side_Foot_Kick_ue5.fbx",
    "Power_Kick": "09_Power_Kick_ue5.fbx",
    "Defending_01": "18_Defending_01_ue5.fbx",
    "Defending_02": "19_Defending_02_ue5.fbx",
    "Goalkeeper_Save_01": "15_Goalkeeper_Save_01_ue5.fbx",
    "Keeper_Overhand_Throw": "action_overhand_throw.glb",
    "Keeper_Parry_Left": "keeper_parry_left.glb",
    "Keeper_Parry_Right": "keeper_parry_right.glb",
    "Walk_Backwards": "walk_backwards.glb",
    "Walk_Backwards_Left": "walk_backwards_left.glb",
    "Walk_Backwards_Right": "walk_backwards_right.glb",
    "Run_Backwards": "run_backwards.glb",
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
# Authored Quaternius modular player bodies. Each body group has a matching
# set of head meshes with the same skeleton rest pose; no procedural head fallback.
const GRAB3D_BODY_START_INDEX := 2
const RIGGED_BODY_FILES := [
    # Quaternius full-body models are checked into the repository.
    "res://assets/characters/quaternius/base/beach_character.glb",
    "res://assets/characters/quaternius/base/animated_woman.glb",
    # Approved CC0 youth bodies live in the project asset tree so local Godot
    # projects and offline Android exports resolve the same files as CI.
    "res://assets/characters/youth/teen-character-rigged.glb",
    "res://assets/characters/youth/teen-girl-rigged.glb",
    "res://assets/characters/youth/hoodie-teen-rigged.glb",
    "res://assets/characters/youth/child-rigged.glb"
]
const FALLBACK_BODY_FILE := "res://assets/characters/base_bodies/man-slim.glb"
const QUATERNIUS_HEAD_VARIANTS := [
    [
        "res://assets/characters/quaternius/heads/casual_character.glb",
        "res://assets/characters/quaternius/heads/hoodie_character.glb",
        "res://assets/characters/quaternius/heads/punk.glb",
        "res://assets/characters/quaternius/heads/business_man.glb",
        "res://assets/characters/quaternius/heads/adventurer.glb",
        "res://assets/characters/quaternius/base/beach_character.glb"
    ],
    [
        "res://assets/characters/quaternius/heads/animated_woman_alt.glb",
        "res://assets/characters/quaternius/heads/suit.glb",
        "res://assets/characters/quaternius/heads/soldier.glb",
        "res://assets/characters/quaternius/base/animated_woman.glb"
    ]
]

func set_jersey_number(number: int) -> void:
    # Jersey numbers are shown in the roster/HUD only. World-space Label3D
    # text can detach visually from retargeted youth skeletons and clutter play.
    jersey_number_value = clampi(number, 1, 99)


func _ensure_jersey_number_labels() -> void:
    # World-space jersey numbers are intentionally disabled; the roster/HUD owns numbering.
    # Keep compact team-color badges attached to the chest of authored youth models.
    if not rigged_grab3d_body or not is_instance_valid(rigged_skeleton):
        return
    var attachment_bone := "UpperChest"
    if rigged_skeleton.find_bone(attachment_bone) < 0:
        attachment_bone = "Chest"
    if rigged_skeleton.find_bone(attachment_bone) < 0:
        return
    if not is_instance_valid(jersey_front_attachment):
        jersey_front_attachment = BoneAttachment3D.new()
        jersey_front_attachment.name = "TeamBadgeFrontAttachment"
        jersey_front_attachment.bone_name = attachment_bone
        rigged_skeleton.add_child(jersey_front_attachment)
    if not is_instance_valid(jersey_back_attachment):
        jersey_back_attachment = BoneAttachment3D.new()
        jersey_back_attachment.name = "TeamBadgeBackAttachment"
        jersey_back_attachment.bone_name = attachment_bone
        rigged_skeleton.add_child(jersey_back_attachment)
    _ensure_grab3d_team_badges()


func _ensure_grab3d_team_badges() -> void:
    if not rigged_grab3d_body or not is_instance_valid(jersey_front_attachment) or not is_instance_valid(jersey_back_attachment):
        return
    if not is_instance_valid(team_badge_material):
        team_badge_material = StandardMaterial3D.new()
        team_badge_material.roughness = 0.88
        team_badge_material.metallic = 0.0
    team_badge_material.albedo_color = shirt_color
    if not is_instance_valid(team_badge_front):
        var front_mesh := BoxMesh.new()
        front_mesh.size = Vector3(0.17, 0.11, 0.012)
        team_badge_front = MeshInstance3D.new()
        team_badge_front.name = "TeamColorBadgeFront"
        team_badge_front.mesh = front_mesh
        team_badge_front.material_override = team_badge_material
        team_badge_front.position = Vector3(0.0, 0.02, -0.195)
        jersey_front_attachment.add_child(team_badge_front)
    if not is_instance_valid(team_badge_back):
        var back_mesh := BoxMesh.new()
        back_mesh.size = Vector3(0.17, 0.11, 0.012)
        team_badge_back = MeshInstance3D.new()
        team_badge_back.name = "TeamColorBadgeBack"
        team_badge_back.mesh = back_mesh
        team_badge_back.material_override = team_badge_material
        team_badge_back.position = Vector3(0.0, 0.02, 0.195)
        team_badge_back.rotation.y = PI
        jersey_back_attachment.add_child(team_badge_back)


func configure(age_group: int, tint: Color) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint

func set_appearance(age_group: int, tint: Color, secondary_tint: Color = Color("#25354a"), skin_tone: int = 1, hair_style: int = 0, body_variant: int = 0, face_variant: int = 0) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint
    secondary_color = secondary_tint
    skin_tone_index = clampi(skin_tone, 0, 3)
    body_variant_index = posmod(body_variant, RIGGED_BODY_FILES.size())
    rigged_grab3d_body = body_variant_index >= GRAB3D_BODY_START_INDEX
    if rigged_model_active and is_instance_valid(rigged_body):
        rigged_grab3d_body = rigged_grab3d_body or str(rigged_body.get_meta("source_path", "")) == FALLBACK_BODY_FILE
    if rigged_grab3d_body:
        age_scale = 1.0
    _ensure_grab3d_team_badges()
    face_variant_index = maxi(0, face_variant)
    # Roster index also selects a stable locomotion personality per player.
    run_style_index = posmod(face_variant_index, RUN_STYLE_COUNT)
    skin_color = [Color("#d9a47d"), Color("#b97c56"), Color("#986044"), Color("#704832")][skin_tone_index]
    hair_style_index = clampi(hair_style, 0, 2)
    scale = Vector3.ONE * age_scale
    if rigged_model_active:
        var desired_path: String = RIGGED_BODY_FILES[body_variant_index]
        if str(rigged_body.get_meta("requested_source_path", rigged_body.get_meta("source_path", ""))) != desired_path:
            _clear_kinemiq_retarget()
            rigged_body.queue_free()
            rigged_body = null
            jersey_number_front = null
            jersey_number_back = null
            jersey_front_attachment = null
            jersey_back_attachment = null
            team_badge_front = null
            team_badge_back = null
            team_badge_material = null
            rigged_model_active = false
            rigged_animation_player = null
            rigged_skeleton = null
            current_head_variant_path = ""
            if not _load_rigged_body():
                push_warning("TARKAM SORE: model karakter gagal dimuat; kepala/tubuh tidak diganti dengan geometri prosedural.")
        else:
            rigged_body.scale = Vector3.ONE
    if rigged_model_active:
        if rigged_grab3d_body:
            _ensure_jersey_number_labels()
            _apply_youth_head_shape_variant(face_variant_index)
        else:
            _apply_rigged_appearance()
            _apply_quaternius_head_variant(face_variant_index)
    if torso != null:
        torso.material_override = TarkamCharacterMaterials.fabric(shirt_color, 0)
    if shorts != null:
        shorts.material_override = TarkamCharacterMaterials.fabric(secondary_color, 1)
    for skin_part in skin_parts:
        if is_instance_valid(skin_part):
            skin_part.material_override = _make_material(skin_color)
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
    # Preserve caller priority: Walk must win over Jog/Run for a walk request,
    # regardless of the AnimationLibrary's alphabetical clip enumeration.
    var available_clips := rigged_animation_player.get_animation_list()
    for candidate in wanted:
        var normalized_candidate := candidate.to_lower().replace(" ", "").replace("_", "")
        for clip_name in available_clips:
            var separator := clip_name.rfind("/")
            var simple_name := clip_name.substr(separator + 1) if separator >= 0 else clip_name
            var normalized := simple_name.to_lower().replace(" ", "").replace("_", "")
            if normalized == normalized_candidate:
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
        _play_rigged_animation(PackedStringArray(["Idle"]), IDLE_TRANSITION_BLEND_SECONDS)
        rigged_locomotion_speed_target = 0.52
        rigged_locomotion_speed_blending = true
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
    # In exported Android PCKs, imported GLB resources are available through
    # ResourceLoader even when the original source path is not exposed to
    # FileAccess. Checking FileAccess alone silently disables every player.
    if not ResourceLoader.exists(resource_path) and not FileAccess.file_exists(resource_path):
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
    var requested_model_path: String = RIGGED_BODY_FILES[body_variant_index]
    var model_path := requested_model_path
    var instance: Node3D = null
    if ResourceLoader.exists(model_path) or FileAccess.file_exists(model_path):
        instance = _load_gltf_scene(model_path, true, false, true)
    if instance == null:
        # A missing child/teen model must never silently turn a village youth
        # player into an adult man-slim fallback. CI and Android exports stage
        # these approved CC0 models; local editor copies must stage them too.
        if requested_model_path.contains("/characters/youth/"):
            push_error("TARKAM SORE: model anak/remaja belum tersedia di assets/characters/youth. Jalankan tools/stage-youth-models.sh: " + requested_model_path)
            return false
        # Keep the checked-in full-body CC0 fallback only for legacy adult variants.
        push_warning("TARKAM SORE: model roster gagal dimuat; memakai full-body man-slim fallback: " + model_path)
        model_path = FALLBACK_BODY_FILE
        if ResourceLoader.exists(model_path) or FileAccess.file_exists(model_path):
            instance = _load_gltf_scene(model_path, true, false, true)
    if instance == null:
        push_error("TARKAM SORE: model roster dan full-body fallback gagal dimuat.")
        return false
    rigged_body = instance
    rigged_body.name = "RiggedHumanoid"
    rigged_body.set_meta("source_path", model_path)
    rigged_body.set_meta("requested_source_path", requested_model_path)
    rigged_grab3d_body = model_path.contains("/characters/youth/") or model_path == FALLBACK_BODY_FILE
    if rigged_grab3d_body:
        age_scale = 1.0
        scale = Vector3.ONE
    # Quaternius base bodies face +Z; Grab3D GLBs use the imported humanoid forward axis.
    rigged_body.rotation.y = 0.0 if rigged_grab3d_body else PI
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
    if rigged_skeleton != null:
        rigged_skeleton_base_transform = rigged_skeleton.transform
    rigged_animation_player = body_animation_player
    if rigged_skeleton != null and _setup_kinemiq_retarget():
        rigged_animation_player = _find_animation_player(kinemiq_source_scene)
        call_deferred("_finalize_kinemiq_initialization")
    else:
        call_deferred("_align_rigged_body_to_ground")
    _cache_rigged_skeleton()
    rigged_model_active = true
    rigged_animation_name = ""
    if rigged_grab3d_body:
        _ensure_jersey_number_labels()
    else:
        _apply_rigged_appearance()
        _apply_quaternius_head_variant(face_variant_index)
        _ensure_jersey_number_labels()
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
    if rigged_grab3d_body:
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
    # Quaternius modular humanoid rig. The same named bones/rest pose are
    # shared by the Beach and Animated Woman body groups.
    return {
        # Rename the existing Chest bone first to avoid a temporary duplicate
        # while Torso is promoted to the Humanoid Chest slot.
        "UpperChest": "Chest", "Chest": "Torso", "Spine": "Abdomen",
        "Hips": "Hips", "Neck": "Neck", "Head": "Head",
        "LeftShoulder": "Shoulder.L", "LeftUpperArm": "UpperArm.L",
        "LeftLowerArm": "LowerArm.L", "LeftHand": "Wrist.L",
        "RightShoulder": "Shoulder.R", "RightUpperArm": "UpperArm.R",
        "RightLowerArm": "LowerArm.R", "RightHand": "Wrist.R",
        "LeftUpperLeg": "UpperLeg.L", "LeftLowerLeg": "LowerLeg.L",
        "LeftFoot": "Foot.L", "LeftToes": "PT.L",
        "RightUpperLeg": "UpperLeg.R", "RightLowerLeg": "LowerLeg.R",
        "RightFoot": "Foot.R", "RightToes": "PT.R"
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
    kinemiq_source_scene_base_transform = kinemiq_source_scene.transform
    # Keep the source scene visible only for its authored facial meshes.
    # The full mannequin body is stripped below; the target body stays separate.
    kinemiq_source_scene.visible = true

    var source_player := _find_animation_player(kinemiq_source_scene)
    kinemiq_source_skeleton = _find_skeleton(kinemiq_source_scene)
    if kinemiq_source_skeleton != null:
        kinemiq_source_skeleton_base_transform = kinemiq_source_skeleton.transform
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
    rigged_skeleton_base_transform = rigged_skeleton.transform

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
        rigged_skeleton_base_transform = rigged_skeleton.transform
        for mesh in skinned_meshes:
            mesh.skeleton = mesh.get_path_to(rigged_skeleton)
        _clear_kinemiq_retarget()
        return false

    # Run after RetargetModifier3D so lateral offsets compose on the final target pose.
    lateral_pose_modifier = LATERAL_POSE_MODIFIER_SCRIPT.new() as TarkamLateralPoseModifier
    lateral_pose_modifier.name = "TarkamLateralFootwork"
    kinemiq_source_skeleton.add_child(lateral_pose_modifier)
    lateral_pose_modifier.configure(rigged_skeleton)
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
        if animation_name in ["Idle", "Walk", "Run", "Jog", "Sprint"]:
            converted.loop_mode = Animation.LOOP_LINEAR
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
    lateral_pose_modifier = null


func get_foot_contact_positions() -> Dictionary:
    # Return live world-space toe positions after the animation pose is evaluated.
    # Fall back to ankle/foot bones for rigs without authored toe joints.
    if not is_instance_valid(rigged_skeleton):
        return {}
    # Animation clips can contain root-node translation. The player root owns
    # world movement, so restore the captured local rig anchors before sampling.
    if is_instance_valid(kinemiq_source_scene):
        kinemiq_source_scene.transform = kinemiq_source_scene_base_transform
    if is_instance_valid(kinemiq_source_skeleton):
        kinemiq_source_skeleton.transform = kinemiq_source_skeleton_base_transform
    rigged_skeleton.transform = rigged_skeleton_base_transform
    # Retargeting reparents the target skeleton beneath the KinemIQ source rig.
    # Refresh the full Node3D ancestry before reading world-space toe positions;
    # otherwise a restarted/teleported player can report stale foot coordinates.
    var transform_ancestors: Array[Node3D] = []
    var ancestor := rigged_skeleton.get_parent() as Node3D
    while ancestor != null:
        transform_ancestors.append(ancestor)
        ancestor = ancestor.get_parent() as Node3D
    for ancestor_index in range(transform_ancestors.size() - 1, -1, -1):
        transform_ancestors[ancestor_index].force_update_transform()
    rigged_skeleton.force_update_transform()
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

func _apply_rigged_appearance() -> void:
    if not rigged_model_active or not is_instance_valid(rigged_body):
        return
    var hair_tint: Color = [Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index]
    if is_instance_valid(kinemiq_retarget_modifier) and is_instance_valid(rigged_skeleton):
        # The skinned meshes move with Skeleton3D under the retarget modifier.
        _hide_named_footwear(rigged_skeleton)
        _apply_rigged_materials_recursive(rigged_skeleton, hair_tint)
    else:
        _hide_named_footwear(rigged_body)
        _apply_rigged_materials_recursive(rigged_body, hair_tint)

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

func _apply_rigged_materials_recursive(node: Node, _hair_tint: Color) -> void:
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.mesh != null and not mesh_instance.mesh.resource_name.to_lower().contains("_head"):
            for surface in range(mesh_instance.mesh.get_surface_count()):
                var existing_override := mesh_instance.get_surface_override_material(surface)
                if existing_override is ShaderMaterial and existing_override.get_meta("tarkam_atlas_recolor", false):
                    (existing_override as ShaderMaterial).set_shader_parameter("team_color", shirt_color)
                    (existing_override as ShaderMaterial).set_shader_parameter("shorts_color", secondary_color)
                    (existing_override as ShaderMaterial).set_shader_parameter("skin_tone_color", skin_color)
                    (existing_override as ShaderMaterial).set_shader_parameter("hair_color", _hair_tint)
                    continue
                if existing_override is StandardMaterial3D and existing_override.get_meta("tarkam_team_recolor", false):
                    var existing_team_material := existing_override as StandardMaterial3D
                    match str(existing_team_material.get_meta("tarkam_team_role", "")):
                        "skin":
                            existing_team_material.albedo_color = skin_color
                        "shirt":
                            existing_team_material.albedo_color = shirt_color
                        "shorts":
                            existing_team_material.albedo_color = secondary_color
                    continue

                var source_material := mesh_instance.mesh.surface_get_material(surface)
                if source_material == null:
                    source_material = mesh_instance.get_active_material(surface)
                if not source_material is StandardMaterial3D:
                    continue

                var standard := source_material as StandardMaterial3D
                if standard.albedo_texture == null:
                    var material_name := str(standard.resource_name).to_lower()
                    var mesh_name := mesh_instance.mesh.resource_name.to_lower()
                    var team_role := ""
                    var team_tint := standard.albedo_color
                    if material_name.contains("skin"):
                        team_role = "skin"
                        team_tint = skin_color
                    elif mesh_name.contains("_body") and (
                            material_name.contains("lightbrown") or material_name.contains("white")
                            or material_name.contains("red") or material_name.contains("blue")):
                        team_role = "shirt"
                        team_tint = shirt_color
                    elif mesh_name.contains("_legs") or mesh_name.contains("_feet"):
                        team_role = "shorts"
                        team_tint = secondary_color
                    if not team_role.is_empty():
                        var team_material := standard.duplicate() as StandardMaterial3D
                        team_material.albedo_color = team_tint
                        team_material.set_meta("tarkam_team_recolor", true)
                        team_material.set_meta("tarkam_team_role", team_role)
                        mesh_instance.set_surface_override_material(surface, team_material)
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

func _find_head_mesh(root: Node) -> MeshInstance3D:
    if root is MeshInstance3D:
        var candidate := root as MeshInstance3D
        if candidate.mesh != null and candidate.mesh.resource_name.to_lower().contains("_head"):
            return candidate
    for child in root.get_children():
        var found := _find_head_mesh(child)
        if found != null:
            return found
    return null


func _find_youth_head_mesh(root: Node) -> MeshInstance3D:
    if root is MeshInstance3D:
        var candidate := root as MeshInstance3D
        var node_name := str(candidate.name).to_lower()
        var mesh_name := candidate.mesh.resource_name.to_lower() if candidate.mesh != null else ""
        if candidate.mesh != null and (node_name.contains("head") or mesh_name.contains("head")):
            return candidate
    for child in root.get_children():
        var found := _find_youth_head_mesh(child)
        if found != null:
            return found
    return null


func _apply_youth_head_shape_variant(variant_index: int) -> void:
    if not rigged_model_active or not rigged_grab3d_body or not is_instance_valid(rigged_body):
        return
    var head_mesh := _find_youth_head_mesh(rigged_body)
    if head_mesh == null:
        push_warning("TARKAM SORE: mesh kepala model youth tidak ditemukan; bentuk wajah tetap memakai model sumber.")
        return
    # Store the imported head transform once so repeated roster refreshes never
    # compound scaling. Six restrained silhouette presets make youth faces
    # distinguishable without replacing the authored mesh or breaking its rig.
    if not head_mesh.has_meta("tarkam_head_base_transform"):
        head_mesh.set_meta("tarkam_head_base_transform", head_mesh.transform)
    var base_transform: Transform3D = head_mesh.get_meta("tarkam_head_base_transform")
    var face_shapes := [
        Vector3(0.96, 1.04, 1.00),
        Vector3(1.05, 0.97, 1.00),
        Vector3(0.92, 0.98, 1.06),
        Vector3(1.08, 1.02, 0.96),
        Vector3(0.98, 1.08, 0.94),
        Vector3(1.03, 0.94, 1.07)
    ]
    var shape_scale: Vector3 = face_shapes[posmod(variant_index, face_shapes.size())]
    var adjusted := base_transform
    adjusted.basis = base_transform.basis * Basis.from_scale(shape_scale)
    head_mesh.transform = adjusted


func _apply_quaternius_head_variant(variant_index: int) -> bool:
    if not rigged_model_active or rigged_grab3d_body or not is_instance_valid(rigged_skeleton):
        return false
    var group_index := clampi(body_variant_index, 0, QUATERNIUS_HEAD_VARIANTS.size() - 1)
    var variants: Array = QUATERNIUS_HEAD_VARIANTS[group_index]
    if variants.is_empty():
        return false
    var selected_index := posmod(variant_index, variants.size())
    var source_path: String = str(variants[selected_index])
    if source_path == current_head_variant_path:
        # Roster appearance can change skin tone or hair without changing the
        # selected head mesh. Refresh its material overrides on that fast path.
        var existing_head := _find_head_mesh(rigged_skeleton)
        if existing_head == null or existing_head.mesh == null:
            return false
        _apply_quaternius_head_materials(existing_head)
        return true

    var target_head := _find_head_mesh(rigged_skeleton)
    if target_head == null:
        push_warning("TARKAM SORE: mesh kepala asli pada model Quaternius tidak ditemukan.")
        return false
    var packed := ResourceLoader.load(source_path) as PackedScene
    if packed == null:
        push_warning("TARKAM SORE: sumber kepala Quaternius gagal dimuat: " + source_path)
        return false
    var source_instance := packed.instantiate()
    var source_skeleton := _find_skeleton(source_instance)
    var source_head := _find_head_mesh(source_instance)
    if source_skeleton == null or source_head == null or source_head.skin == null or source_head.mesh == null:
        push_warning("TARKAM SORE: sumber kepala tidak memiliki mesh/Skin rigged: " + source_path)
        source_instance.free()
        return false

    # Head meshes are reused only across models that share the exact same
    # 79-bone rest pose. This prevents face offsets and broken neck deformation.
    if source_skeleton.get_bone_count() != rigged_skeleton.get_bone_count():
        push_warning("TARKAM SORE: jumlah tulang kepala tidak cocok dengan tubuh: " + source_path)
        source_instance.free()
        return false
    var target_mapping := _kinemiq_target_mapping()
    var source_to_profile: Dictionary = {}
    for profile_name in target_mapping:
        source_to_profile[str(target_mapping[profile_name])] = str(profile_name)
    for bone_index in range(source_skeleton.get_bone_count()):
        var source_name := str(source_skeleton.get_bone_name(bone_index))
        var expected_target_name := str(source_to_profile.get(source_name, source_name))
        if str(rigged_skeleton.get_bone_name(bone_index)) != expected_target_name:
            push_warning("TARKAM SORE: nama tulang kepala berbeda pada indeks " + str(bone_index) + ": " + source_path)
            source_instance.free()
            return false
        var source_rest := source_skeleton.get_bone_rest(bone_index)
        var target_rest := rigged_skeleton.get_bone_rest(bone_index)
        if (
                source_rest.origin.distance_to(target_rest.origin) > 0.0005
                or source_rest.basis.x.distance_to(target_rest.basis.x) > 0.0005
                or source_rest.basis.y.distance_to(target_rest.basis.y) > 0.0005
                or source_rest.basis.z.distance_to(target_rest.basis.z) > 0.0005
        ):
            push_warning("TARKAM SORE: rest pose kepala berbeda; varian ditolak agar leher tidak rusak: " + source_path)
            source_instance.free()
            return false

    var remapped_skin := source_head.skin.duplicate(true) as Skin
    for bind_index in range(remapped_skin.get_bind_count()):
        var old_name := str(remapped_skin.get_bind_name(bind_index))
        var target_name := str(source_to_profile.get(old_name, old_name))
        var target_bone_index := rigged_skeleton.find_bone(target_name)
        if target_bone_index < 0:
            push_warning("TARKAM SORE: Skin kepala merujuk tulang yang tidak ada: " + old_name)
            source_instance.free()
            return false
        remapped_skin.set_bind_bone(bind_index, target_bone_index)
        remapped_skin.set_bind_name(bind_index, target_name)

    target_head.mesh = source_head.mesh
    target_head.skin = remapped_skin
    target_head.skeleton = target_head.get_path_to(rigged_skeleton)
    target_head.transform = source_head.transform
    target_head.visible = true
    target_head.material_override = source_head.material_override
    for surface in range(target_head.mesh.get_surface_count()):
        target_head.set_surface_override_material(surface, source_head.get_surface_override_material(surface))
    _apply_quaternius_head_materials(target_head)
    current_head_variant_path = source_path
    source_instance.free()
    return true


func _apply_quaternius_head_materials(head_mesh: MeshInstance3D) -> void:
    if head_mesh == null or head_mesh.mesh == null:
        return
    var hair_tint: Color = [Color("#100e0d"), Color("#211712"), Color("#302018")][hair_style_index]
    for surface in range(head_mesh.mesh.get_surface_count()):
        var source_material := head_mesh.mesh.surface_get_material(surface)
        if not source_material is StandardMaterial3D:
            continue
        var material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
        var material_name := str(source_material.resource_name).to_lower()
        if material_name.contains("skin"):
            material.albedo_color = skin_color
        elif material_name.contains("hair") or material_name.contains("eyebrow"):
            material.albedo_color = hair_tint
        head_mesh.set_surface_override_material(surface, material)


func _make_material(tint: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.82
    return material

func _sync_lateral_pose_modifier() -> void:
    if is_instance_valid(lateral_pose_modifier):
        var locomotion_weight := walk_amount if action_pose_id < 0 else 0.0
        var phase := fposmod(walk_phase / TAU, 1.0)
        if rigged_model_active and is_instance_valid(rigged_animation_player) and rigged_animation_player.is_playing() and not rigged_animation_name.is_empty():
            var animation := rigged_animation_player.get_animation(rigged_animation_name)
            if animation != null and animation.length > 0.001:
                phase = fposmod(rigged_animation_player.current_animation_position / animation.length, 1.0)
        lateral_pose_modifier.set_motion_context(
            movement_lateral, locomotion_weight, phase, movement_sprinting, run_style_index, movement_has_ball, movement_turn
        )


func set_movement_context(velocity: Vector3, facing: Vector3, sprinting: bool, has_ball: bool) -> void:
    var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
    movement_sprinting = sprinting
    movement_has_ball = has_ball
    if horizontal_velocity.length_squared() > 0.04 and facing.length_squared() > 0.04:
        var facing_direction := facing.normalized()
        var right_direction := facing_direction.cross(Vector3.UP).normalized()
        movement_turn = clampf(facing_direction.cross(horizontal_velocity.normalized()).y, -1.0, 1.0)
        movement_lateral = clampf(horizontal_velocity.normalized().dot(right_direction), -1.0, 1.0)
        # Locomotion always uses forward-facing gait. The actor itself turns
        # toward the stick-driven movement direction; temporary rotation lag
        # must never select a backwards-walking animation.
        movement_backward = false
    else:
        movement_turn = move_toward(movement_turn, 0.0, 0.14)
        movement_lateral = move_toward(movement_lateral, 0.0, 0.14)
        movement_backward = false


func _backward_diagonal_action_name() -> String:
    # KinemIQ "backwards left/right" clips are diagonal reverse-walk cycles.
    # Select them only when reverse movement also has a clear lateral component.
    if movement_lateral < -0.18:
        return "Walk_Backwards_Left"
    if movement_lateral > 0.18:
        return "Walk_Backwards_Right"
    return ""


func _backward_locomotion_state(requested_state: String) -> String:
    # The available diagonal authored clips are walking cycles, not running.
    # Never slow a requested run/sprint into a diagonal walk; keep run fallback
    # until dedicated diagonal backward-run assets are imported.
    var normalized_state := requested_state.to_lower()
    if normalized_state == "walk":
        return "backward_diagonal" if not _backward_diagonal_action_name().is_empty() else "walk_backwards"
    if normalized_state in ["run", "sprint"]:
        return "run_backwards"
    return normalized_state


func _locomotion_candidates_for_state(state: String) -> PackedStringArray:
    match state.to_lower():
        "walk_backwards":
            return PackedStringArray(["Walk_Backwards", "WalkBackwards", "Backwards_Walk", "Walk_Backward", "Walk"])
        "run_backwards":
            return PackedStringArray(["Run_Backwards", "RunBackwards", "Backwards_Run", "Run_Backward", "Run"])
        "dribble":
            return PackedStringArray(["Dribble", "Run", "Jog", "Walk"])
        "sprint":
            return PackedStringArray(["Sprint", "Run", "Jog"])
        "walk":
            return PackedStringArray(["Walk", "Jog", "Run"])
        _:
            return PackedStringArray(["Run", "Jog", "Walk"])


func set_locomotion(speed: float, requested_state: String = "") -> void:
    var safe_speed := maxf(0.0, speed)
    walk_amount = clampf(safe_speed / 5.8, 0.0, 1.0)
    if not rigged_model_active:
        return

    # The player always turns to face the movement direction. Never play
    # reverse-walk/run clips while the body is catching up with a stick turn.
    var state := requested_state.to_lower()
    if state == "backward_diagonal":
        var backward_action := _backward_diagonal_action_name()
        if play_authored_loop_action(backward_action):
            if is_instance_valid(pack05_source_player):
                pack05_locomotion_speed_target = clampf(safe_speed / 2.0, 0.68, 1.68)
                pack05_locomotion_speed_blending = true
            return
        state = "walk_backwards" if requested_locomotion_state == "walk" else "run_backwards"
    if state == "walk_backwards" and play_authored_loop_action("Walk_Backwards"):
        if is_instance_valid(pack05_source_player):
            pack05_locomotion_speed_target = clampf(safe_speed / 2.0, 0.68, 1.68)
            pack05_locomotion_speed_blending = true
        return
    if state == "run_backwards" and play_authored_loop_action("Run_Backwards"):
        if is_instance_valid(pack05_source_player):
            pack05_locomotion_speed_target = clampf(safe_speed / 4.8, 0.68, 1.68)
            pack05_locomotion_speed_blending = true
        return
    if state == "dribble" and safe_speed >= 0.15:
        rigged_idle_breathing = false
        var dribble_clip := "Dribble_01" if body_variant_index % 2 == 0 else "Dribble_02"
        if play_authored_loop_action(dribble_clip):
            if is_instance_valid(pack05_source_player):
                pack05_locomotion_speed_target = clampf(safe_speed / 3.8, 0.68, 1.68)
                pack05_locomotion_speed_blending = true
            return
    if pack05_loop_action_active or (is_instance_valid(pack05_source_scene) and not pack05_loop_action_active):
        _restore_pack05_action_now()

    if safe_speed < 0.15 or state == "idle":
        rigged_idle_breathing = true
        _hold_rigged_idle_pose()
        return

    rigged_idle_breathing = false
    var candidates := _locomotion_candidates_for_state(state)
    var reference_speed := 4.0
    match state:
        "dribble":
            # If a Pack05 loop cannot be loaded, use only an existing authored
            # KinemIQ locomotion clip; never synthesize a dribble pose.
            reference_speed = 3.8
        "sprint", "run_backwards":
            reference_speed = 6.0 if state == "sprint" else 4.8
        "walk", "walk_backwards":
            reference_speed = 2.0
        _:
            reference_speed = 4.8 if safe_speed > 4.8 else 4.0

    _play_rigged_animation(candidates)
    if rigged_animation_player != null and not rigged_animation_name.is_empty():
        rigged_locomotion_speed_target = clampf(safe_speed / reference_speed, 0.68, 1.68)
        rigged_locomotion_speed_blending = true


func _rename_pack05_animation_tracks(
        player: AnimationPlayer,
        source_mapping: Dictionary = PACK05_SOURCE_MAPPING
    ) -> void:
    for animation_name in player.get_animation_list():
        var animation := player.get_animation(animation_name)
        for track_index in range(animation.get_track_count()):
            var old_path: NodePath = animation.track_get_path(track_index)
            if old_path.get_subname_count() != 1:
                continue
            var old_bone := str(old_path.get_subname(0))
            # RetargetModifier3D consumes Humanoid profile bone names. Preserve
            # the imported skeleton path and rename only the animated bone track.
            if source_mapping.values().has(old_bone):
                var profile_name: String = str(source_mapping.find_key(old_bone))
                animation.track_set_path(
                    track_index,
                    NodePath("%s:%s" % [
                        str(old_path.get_concatenated_names()),
                        profile_name
                    ])
                )

func _collect_pack05_target_meshes() -> Array[MeshInstance3D]:
    var meshes: Array[MeshInstance3D] = []
    # KinemIQ setup reparents the target Skeleton3D beneath its source
    # RetargetModifier3D. In the imported Quaternius GLB, the skinned body mesh
    # is a child of that Skeleton3D, so it is no longer under rigged_body.
    # Collect from the live skeleton or the mesh will never be rebound when
    # switching from KinemIQ to Pack05.
    if is_instance_valid(rigged_skeleton):
        _collect_rigged_meshes(rigged_skeleton, meshes)
    elif is_instance_valid(rigged_body):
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


func _play_pack05_action(action_name: String, duration: float, loop_action := false) -> bool:
    if pack05_loop_action_active and not loop_action:
        _restore_pack05_action_now()
    if not PACK05_ACTIONS.has(action_name):
        return false
    if not is_instance_valid(kinemiq_retarget_modifier) or not is_instance_valid(rigged_skeleton):
        push_warning("TARKAM SORE: sumber retarget KinemIQ atau skeleton pemain tidak valid untuk Pack 05.")
        return false
    if not is_instance_valid(pack05_source_scene):
        var is_kinemiq_glb_action := action_name in [
            "Keeper_Overhand_Throw",
            "Keeper_Parry_Left",
            "Keeper_Parry_Right",
            "Walk_Backwards",
            "Walk_Backwards_Left",
            "Walk_Backwards_Right",
            "Run_Backwards"
        ]
        var source_path := (
            "res://assets/animations/kinemiq_cc0/" + str(PACK05_ACTIONS[action_name])
            if is_kinemiq_glb_action
            else "res://assets/animations/soccer_mocap_pack05/" + str(PACK05_ACTIONS[action_name])
        )
        if not FileAccess.file_exists(source_path):
            push_warning("TARKAM SORE: file aksi animasi tidak ditemukan: " + source_path)
            return false
        if is_kinemiq_glb_action:
            pack05_source_scene = _load_gltf_scene(source_path, true, true)
        else:
            var source_pack := ResourceLoader.load(source_path) as PackedScene
            if source_pack != null:
                pack05_source_scene = source_pack.instantiate() as Node3D
        if pack05_source_scene == null:
            push_warning("TARKAM SORE: scene sumber animasi gagal dimuat: " + source_path)
            return false
        if not is_kinemiq_glb_action:
            pack05_source_scene.name = "SoccerMocapPack05ActionSource"
        add_child(pack05_source_scene)
        pack05_source_skeleton = _find_skeleton(pack05_source_scene)
        pack05_source_player = _find_animation_player(pack05_source_scene)
        if pack05_source_skeleton == null or pack05_source_player == null:
            push_warning("TARKAM SORE: skeleton atau AnimationPlayer aksi tidak ditemukan pada " + source_path)
            _dispose_pack05_source()
            return false
        var source_mapping: Dictionary = _kinemiq_source_mapping() if is_kinemiq_glb_action else PACK05_SOURCE_MAPPING
        for old_bone in source_mapping.values():
            if pack05_source_skeleton.find_bone(str(old_bone)) < 0:
                push_warning("TARKAM SORE: tulang sumber animasi tidak ditemukan: " + str(old_bone) + " pada " + source_path)
                _dispose_pack05_source()
                return false
        _strip_pack05_source_meshes(pack05_source_scene)
        # The GLB source is animation-only; Pack05 FBX source meshes retain
        # their hidden face mesh and therefore require Skin bind remapping.
        var source_skin_bindings: Array[Dictionary] = []
        if not is_kinemiq_glb_action:
            source_skin_bindings = _detach_kinemiq_skin_binds(pack05_source_scene)
        for profile_bone in source_mapping:
            var source_index := pack05_source_skeleton.find_bone(str(source_mapping[profile_bone]))
            pack05_source_skeleton.set_bone_name(source_index, str(profile_bone))
        if not is_kinemiq_glb_action:
            _restore_kinemiq_skin_binds(
                source_skin_bindings,
                pack05_source_skeleton,
                source_mapping
            )
        _rename_pack05_animation_tracks(pack05_source_player, source_mapping)
        if not is_kinemiq_glb_action:
            pack05_source_player.root_node = pack05_source_player.get_path_to(pack05_source_scene)
        pack05_retarget_modifier = RetargetModifier3D.new()
        pack05_retarget_modifier.name = "Pack05ToQuaterniusRetarget"
        pack05_retarget_modifier.profile = SkeletonProfileHumanoid.new()
        pack05_retarget_modifier.set_position_enabled(false)
        pack05_retarget_modifier.set_rotation_enabled(true)
        pack05_retarget_modifier.set_scale_enabled(false)
        pack05_source_skeleton.add_child(pack05_retarget_modifier)

    if not is_instance_valid(pack05_original_skeleton_parent):
        pack05_original_skeleton_parent = rigged_skeleton.get_parent()
        pack05_original_skeleton_transform = rigged_skeleton.global_transform
    if pack05_original_skeleton_parent == null:
        push_warning("TARKAM SORE: parent awal skeleton pemain tidak ditemukan sebelum retarget Pack 05.")
        return false

    # The target skeleton is driven by exactly one source modifier at a time.
    # Move it from KinemIQ to Pack 05; never layer two source rigs over one mesh.
    if rigged_skeleton.get_parent() != pack05_retarget_modifier:
        var current_parent := rigged_skeleton.get_parent()
        if current_parent != null:
            current_parent.remove_child(rigged_skeleton)
        pack05_retarget_modifier.add_child(rigged_skeleton)
        rigged_skeleton.global_transform = pack05_original_skeleton_transform
        var rebound_mesh_count: int = _rebind_pack05_target_meshes()
        if rebound_mesh_count == 0:
            push_warning("TARKAM SORE: mesh pemain tidak berhasil diikat ulang ke skeleton Pack 05; periksa Skin dan jalur Skeleton.")
            pack05_retarget_modifier.remove_child(rigged_skeleton)
            pack05_original_skeleton_parent.add_child(rigged_skeleton)
            rigged_skeleton.global_transform = pack05_original_skeleton_transform
            _rebind_pack05_target_meshes()
            _dispose_pack05_source()
            return false

    var animation_names := pack05_source_player.get_animation_list()
    if animation_names.is_empty():
        push_warning("TARKAM SORE: FBX Pack 05 tidak memiliki klip animasi yang dapat diputar: " + action_name)
        _restore_pack05_action_now()
        return false
    var selected_animation := str(animation_names[0])
    var animation := pack05_source_player.get_animation(selected_animation)
    if animation == null:
        push_warning("TARKAM SORE: resource animasi Pack 05 kosong: " + selected_animation)
        _restore_pack05_action_now()
        return false
    pack05_previous_animation_player = rigged_animation_player
    pack05_previous_animation_name = rigged_animation_name
    rigged_animation_player = pack05_source_player
    rigged_animation_name = selected_animation
    if loop_action:
        animation.loop_mode = Animation.LOOP_LINEAR
        pack05_loop_action_active = true
        pack05_current_action_name = action_name
        pack05_source_player.speed_scale = 1.0
        pack05_source_player.play(selected_animation, 0.08)
    else:
        pack05_loop_action_active = false
        pack05_current_action_name = action_name
        pack05_source_player.speed_scale = clampf(
            animation.length / maxf(duration, 0.05), 0.5, 4.0
        )
        pack05_source_player.play(selected_animation, 0.08)
        pack05_action_token += 1
        call_deferred("_restore_pack05_action_after", pack05_action_token, maxf(duration, 0.05))
    return true


func play_authored_loop_action(action_name: String) -> bool:
    if not rigged_model_active or not PACK05_ACTIONS.has(action_name):
        return false
    if pack05_loop_action_active and pack05_current_action_name == action_name:
        return is_instance_valid(pack05_source_player) and pack05_source_player.is_playing()
    if is_instance_valid(pack05_source_scene):
        _restore_pack05_action_now()
    return _play_pack05_action(action_name, 0.0, true)


func stop_authored_loop_action() -> void:
    if pack05_loop_action_active:
        _restore_pack05_action_now()


func _update_pack05_locomotion_animation_speed(delta: float) -> void:
    if not pack05_locomotion_speed_blending or not is_instance_valid(pack05_source_player):
        return
    if not pack05_loop_action_active:
        pack05_locomotion_speed_blending = false
        return
    var blend_weight := 1.0 - exp(-LOCOMOTION_SPEED_BLEND_RATE * maxf(delta, 0.0))
    pack05_source_player.speed_scale = lerpf(
        pack05_source_player.speed_scale, pack05_locomotion_speed_target, blend_weight
    )
    if absf(pack05_source_player.speed_scale - pack05_locomotion_speed_target) <= 0.005:
        pack05_source_player.speed_scale = pack05_locomotion_speed_target
        pack05_locomotion_speed_blending = false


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
        rigged_animation_name = pack05_previous_animation_name
    elif is_instance_valid(kinemiq_source_scene):
        rigged_animation_player = _find_animation_player(kinemiq_source_scene)
        rigged_animation_name = (
            rigged_animation_player.current_animation
            if is_instance_valid(rigged_animation_player) and rigged_animation_player.is_playing()
            else ""
        )
    pack05_previous_animation_player = null
    pack05_previous_animation_name = ""
    pack05_loop_action_active = false
    pack05_current_action_name = ""
    pack05_locomotion_speed_blending = false
    pack05_locomotion_speed_target = 1.0
    _dispose_pack05_source()


func _strip_pack05_source_meshes(node: Node) -> void:
    for child in node.get_children().duplicate():
        if child is MeshInstance3D:
            # Keep the hidden Manny facial mesh so authored blend-shape tracks
            # resolve cleanly; it is never rendered over the actual game face.
            if child.name == "HeadFace":
                child.visible = false
                continue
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
    rigged_locomotion_speed_blending = false
    if _play_pack05_action(action_name, duration):
        return true
    if PACK05_ACTIONS.has(action_name):
        push_warning("TARKAM SORE: aksi Pack 05 gagal disiapkan; tidak menggantinya dengan pose prosedural: " + action_name)
        return false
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
        if entering_action:
            rigged_locomotion_speed_blending = false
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
    # While locomotion is active, add a small lateral foot/arm set so side steps
    # do not look like a forward run with only the root rotated.
    if action_pose_id < 0:
        return
    if action_blend <= 0.0:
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
        8: # Nine distinct football skill poses, each with its own wind-up/contact/recovery arc.
            match skill_variant:
                0: # Step Over: circle the striking foot around the ball, then plant.
                    var step_over := _phase_pulse_at(action_blend, 0.08, 0.38, 0.78)
                    right_leg_angle = 0.48 * step_over
                    right_knee_angle = 0.32 * step_over
                    right_foot_angle = -0.18 * step_over
                    left_leg_angle = -0.10 * step_over
                    left_arm_angle = -0.22 * step_over
                    right_arm_angle = 0.30 * step_over
                    torso_twist = 0.18 * step_over
                1: # Body Feint: sell the shoulder and torso one way before the exit.
                    var body_feint := _phase_pulse_at(action_blend, 0.06, 0.34, 0.72)
                    left_leg_angle = 0.18 * body_feint
                    right_leg_angle = -0.26 * body_feint
                    left_arm_angle = 0.62 * body_feint
                    right_arm_angle = -0.48 * body_feint
                    torso_lean = 0.16 * body_feint
                    torso_twist = 0.48 * body_feint
                    torso_roll = -0.12 * body_feint
                2: # Roulette: pivot on the support leg with a full torso counter-rotation.
                    var roulette := _phase_pulse_at(action_blend, 0.04, 0.52, 0.96)
                    left_leg_angle = -0.42 * roulette
                    right_leg_angle = 0.56 * roulette
                    left_knee_angle = 0.24 * roulette
                    right_knee_angle = 0.46 * roulette
                    left_arm_angle = 0.78 * roulette
                    right_arm_angle = -0.74 * roulette
                    torso_twist = -0.68 * roulette
                    torso_roll = 0.18 * roulette
                3: # Elastico: sharp outside-to-inside ankle and hip snap.
                    var elastico := _phase_pulse_at(action_blend, 0.10, 0.48, 0.86)
                    right_leg_angle = -0.38 * elastico
                    right_knee_angle = 0.62 * elastico
                    right_foot_angle = 0.34 * elastico
                    left_leg_angle = 0.12 * elastico
                    left_arm_angle = -0.46 * elastico
                    right_arm_angle = 0.56 * elastico
                    torso_twist = -0.42 * elastico
                4: # Rainbow Flick: crouch, scoop the ball, then lift the striking leg.
                    var rainbow := _phase_pulse_at(action_blend, 0.08, 0.56, 0.94)
                    left_leg_angle = 0.22 * rainbow
                    right_leg_angle = -0.96 * rainbow
                    right_knee_angle = 0.72 * rainbow
                    right_foot_angle = 0.40 * rainbow
                    left_arm_angle = 0.72 * rainbow
                    right_arm_angle = 0.86 * rainbow
                    torso_lean = -0.38 * rainbow
                5: # Heel Flick: fold the knee and snap the heel behind the body.
                    var heel_flick := _phase_pulse_at(action_blend, 0.12, 0.46, 0.86)
                    right_leg_angle = 0.38 * heel_flick
                    right_knee_angle = 0.92 * heel_flick
                    right_foot_angle = -0.48 * heel_flick
                    left_leg_angle = -0.08 * heel_flick
                    left_arm_angle = 0.42 * heel_flick
                    right_arm_angle = 0.64 * heel_flick
                    torso_lean = 0.12 * heel_flick
                6: # Nutmeg: narrow the stance and punch the ball through the defender's lane.
                    var nutmeg := _phase_pulse_at(action_blend, 0.10, 0.44, 0.82)
                    left_leg_angle = -0.18 * nutmeg
                    right_leg_angle = 0.52 * nutmeg
                    right_knee_angle = 0.38 * nutmeg
                    right_foot_angle = -0.24 * nutmeg
                    left_arm_angle = -0.36 * nutmeg
                    right_arm_angle = 0.48 * nutmeg
                    torso_lean = 0.10 * nutmeg
                    torso_twist = 0.32 * nutmeg
                7: # Bicycle Kick: scissor the legs while reclining and opening the arms.
                    var bicycle := _phase_pulse_at(action_blend, 0.08, 0.52, 0.96)
                    left_leg_angle = -1.28 * bicycle
                    right_leg_angle = 1.24 * bicycle
                    left_knee_angle = 0.56 * bicycle
                    right_knee_angle = 0.62 * bicycle
                    left_arm_angle = 1.02 * bicycle
                    right_arm_angle = -1.02 * bicycle
                    torso_lean = 0.48 * bicycle
                    torso_twist = 0.16 * bicycle
                8: # Power Shot: long backswing, braced support leg, and full follow-through.
                    var power_shot := _phase_pulse_at(action_blend, 0.06, 0.48, 0.94)
                    right_leg_angle = -1.42 * power_shot
                    left_leg_angle = 0.28 * power_shot
                    right_knee_angle = 0.64 * power_shot
                    right_foot_angle = -0.20 * power_shot
                    left_knee_angle = 0.10 * power_shot
                    left_arm_angle = -0.62 * power_shot
                    right_arm_angle = 0.78 * power_shot
                    torso_lean = -0.34 * power_shot
                    torso_twist = 0.18 * power_shot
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

func _update_locomotion_animation_speed(delta: float) -> void:
    if not rigged_locomotion_speed_blending or not is_instance_valid(rigged_animation_player):
        return
    if action_pose_id >= 0 or rigged_action_paused_locomotion:
        return
    var blend_weight := 1.0 - exp(-LOCOMOTION_SPEED_BLEND_RATE * maxf(delta, 0.0))
    rigged_animation_player.speed_scale = lerpf(
        rigged_animation_player.speed_scale, rigged_locomotion_speed_target, blend_weight
    )
    if absf(rigged_animation_player.speed_scale - rigged_locomotion_speed_target) <= 0.005:
        rigged_animation_player.speed_scale = rigged_locomotion_speed_target
        rigged_locomotion_speed_blending = false


func _process(delta: float) -> void:
    _sync_lateral_pose_modifier()
    _update_locomotion_animation_speed(delta)
    _update_pack05_locomotion_animation_speed(delta)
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
                cos(rigged_gait_phase) * 0.014 * walk_amount - movement_turn * 0.065 * walk_amount - movement_lateral * 0.035 * walk_amount
            )
        else:
            rigged_body.position = rigged_base_position
            rigged_body.rotation = rigged_base_rotation
        _process_rigged_pose()
        return
    # Shorter, quicker child-like steps with restrained vertical travel.
    # The actor controller owns world translation; this visual cycle only adds gait.
    var stride_rate := 12.2 + (2.0 if movement_sprinting else 0.0)
    walk_phase += delta * lerpf(0.0, stride_rate, walk_amount)
    var stride_amplitude := 0.50 if movement_has_ball else 0.56
    var swing := sin(walk_phase) * walk_amount * stride_amplitude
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
            torso.rotation.z = sin(walk_phase * 0.5) * 0.025 * walk_amount - movement_turn * 0.085 * walk_amount - movement_lateral * 0.045 * walk_amount
            var running_lean := -0.075 * walk_amount
            var action_lean := -0.22 * pulse if action_pose_id == 7 else (-0.10 * pulse if action_pose_id in [6, 8] else 0.0)
            torso.rotation.x = running_lean + action_lean + (0.38 * pulse if action_pose_id in [11, 12] else 0.0)
