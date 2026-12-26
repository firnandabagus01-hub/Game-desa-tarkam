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
var torso: MeshInstance3D
var shorts: MeshInstance3D
var secondary_color := Color("#25354a")
var skin_color := Color("#b97c56")
var skin_parts: Array[MeshInstance3D] = []
var hair_visual: MeshInstance3D
var hair_style_index := 0
var movement_velocity := Vector3.ZERO
var movement_turn := 0.0
var locomotion_sprinting := false
var locomotion_has_ball := false

func configure(age_group: int, tint: Color) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint

func set_appearance(age_group: int, tint: Color, secondary_tint: Color = Color("#25354a"), skin_tone: int = 1, hair_style: int = 0) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint
    secondary_color = secondary_tint
    skin_color = [Color("#e0b18b"), Color("#b97c56"), Color("#89583f"), Color("#593a2b")][clampi(skin_tone, 0, 3)]
    hair_style_index = clampi(hair_style, 0, 2)
    scale = Vector3.ONE * age_scale
    if torso != null:
        torso.material_override = _make_material(shirt_color)
    if shorts != null:
        shorts.material_override = _make_material(secondary_color)
    for skin_part in skin_parts:
        if is_instance_valid(skin_part):
            skin_part.material_override = _make_material(skin_color)
    if is_instance_valid(hair_visual):
        hair_visual.material_override = _make_material([Color("#17120f"), Color("#382319"), Color("#704329")][hair_style_index])
        var hair_mesh := hair_visual.mesh as SphereMesh
        if hair_mesh != null:
            hair_mesh.height = [0.23, 0.30, 0.18][hair_style_index]

func _ready() -> void:
    _build_character()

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
    torso.name = "Torso"

    # Head and hair
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position = Vector3(0, 1.94, 0)
    head.material_override = _make_material(skin_color)
    add_child(head)
    skin_parts.append(head)

    _add_sphere(self, "LeftEar", 0.075, Color("#b97c56"), Vector3(-0.22, 1.92, 0))
    _add_sphere(self, "RightEar", 0.075, Color("#b97c56"), Vector3(0.22, 1.92, 0))
    _add_sphere(self, "LeftEyeWhite", 0.045, Color("#f7f3e8"), Vector3(-0.085, 1.98, -0.195))
    _add_sphere(self, "RightEyeWhite", 0.045, Color("#f7f3e8"), Vector3(0.085, 1.98, -0.195))
    _add_sphere(self, "LeftPupil", 0.022, Color("#171717"), Vector3(-0.085, 1.98, -0.232))
    _add_sphere(self, "RightPupil", 0.022, Color("#171717"), Vector3(0.085, 1.98, -0.232))
    _add_sphere(self, "Nose", 0.045, Color("#b97c56"), Vector3(0, 1.90, -0.22))

    var hair := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.235 if hair_style_index != 2 else 0.245
    hair_mesh.height = [0.23, 0.30, 0.18][hair_style_index]
    hair.mesh = hair_mesh
    hair.position = Vector3(0, [2.08, 2.10, 2.05][hair_style_index], 0)
    hair.material_override = _make_material([Color("#17120f"), Color("#382319"), Color("#704329")][hair_style_index])
    hair_visual = hair
    add_child(hair)
    shorts = _add_capsule(self, 0.22, 0.48, secondary_color, Vector3(0, 0.82, 0))
    shorts.name = "Shorts"

    # Legs: separate thigh, knee, shin, ankle and shoe joints.
    left_leg = Node3D.new()
    left_leg.name = "LeftHip"
    left_leg.position = Vector3(-0.14, 0.79, 0)
    add_child(left_leg)
    _add_capsule(left_leg, 0.125, 0.48, Color("#30333a"), Vector3(0, -0.22, 0))
    left_knee = Node3D.new()
    left_knee.name = "LeftKnee"
    left_knee.position = Vector3(0, -0.44, 0)
    left_leg.add_child(left_knee)
    _add_capsule(left_knee, 0.085, 0.43, Color("#252a32"), Vector3(0, -0.20, 0))
    _add_sphere(left_knee, "LeftAnkle", 0.075, Color("#b97c56"), Vector3(0, -0.40, 0))
    _add_box(left_knee, "LeftBoot", Vector3(0.19, 0.13, 0.34), Color("#171b22"), Vector3(0, -0.43, -0.105))
    _add_box(left_knee, "LeftBootSole", Vector3(0.195, 0.035, 0.33), Color("#080b0f"), Vector3(0, -0.495, -0.105))

    right_leg = Node3D.new()
    right_leg.name = "RightHip"
    right_leg.position = Vector3(0.14, 0.79, 0)
    add_child(right_leg)
    _add_capsule(right_leg, 0.125, 0.48, Color("#30333a"), Vector3(0, -0.22, 0))
    right_knee = Node3D.new()
    right_knee.name = "RightKnee"
    right_knee.position = Vector3(0, -0.44, 0)
    right_leg.add_child(right_knee)
    _add_capsule(right_knee, 0.085, 0.43, Color("#252a32"), Vector3(0, -0.20, 0))
    _add_sphere(right_knee, "RightAnkle", 0.075, Color("#b97c56"), Vector3(0, -0.40, 0))
    _add_box(right_knee, "RightBoot", Vector3(0.19, 0.13, 0.34), Color("#171b22"), Vector3(0, -0.43, -0.105))
    _add_box(right_knee, "RightBootSole", Vector3(0.195, 0.035, 0.33), Color("#080b0f"), Vector3(0, -0.495, -0.105))

    # Arms: shoulder caps, upper arms, elbow joints, forearms, palms and five fingers.
    var skin := Color("#b97c56")
    left_arm = Node3D.new()
    left_arm.name = "LeftShoulder"
    left_arm.position = Vector3(-0.30, 1.49, 0)
    add_child(left_arm)
    _add_sphere(left_arm, "LeftShoulderCap", 0.13, shirt_color, Vector3(0, -0.015, 0))
    skin_parts.append(_add_capsule(left_arm, 0.082, 0.39, skin, Vector3(0, -0.19, 0)))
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
    skin_parts.append(_add_capsule(right_arm, 0.082, 0.39, skin, Vector3(0, -0.19, 0)))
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

func set_locomotion(speed: float) -> void:
    walk_amount = clampf(speed / 5.8, 0.0, 1.0)

func set_movement_context(velocity: Vector3, facing: Vector3, sprinting: bool, has_ball: bool) -> void:
    movement_velocity = Vector3(velocity.x, 0.0, velocity.z)
    locomotion_sprinting = sprinting
    locomotion_has_ball = has_ball
    if movement_velocity.length_squared() > 0.04 and facing.length_squared() > 0.04:
        movement_turn = clampf(facing.normalized().cross(movement_velocity.normalized()).y, -1.0, 1.0)
    else:
        movement_turn = move_toward(movement_turn, 0.0, 0.12)

func set_action_pose(action_id: int, progress: float) -> void:
    action_pose_id = action_id
    action_blend = clampf(progress, 0.0, 1.0)

func set_skill_pose(variant: int, progress: float) -> void:
    skill_variant = clampi(variant, 0, 8)
    set_action_pose(8, progress)

func _process(delta: float) -> void:
    var stride_rate := 8.7 + (2.8 if locomotion_sprinting else 0.0)
    walk_phase += delta * lerpf(0.0, stride_rate, walk_amount)
    var stride_strength := walk_amount * (1.0 if locomotion_sprinting else 0.82)
    var swing := sin(walk_phase) * stride_strength * (0.56 if locomotion_sprinting else 0.48)
    var counter_swing := cos(walk_phase) * stride_strength

    if left_leg != null:
        var left_action := 0.0
        var right_action := 0.0
        var arm_action := 0.0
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
            7, 9:
                left_action = -0.8 * pulse
                right_action = 0.8 * pulse
                arm_action = 0.9 * pulse
        left_leg.rotation.x = swing + left_action
        right_leg.rotation.x = -swing + right_action
        # Natural knee flexion: the trailing leg bends slightly during the recovery phase.
        if left_knee != null:
            left_knee.rotation.x = maxf(0.0, -swing) * 0.42 + maxf(0.0, left_action) * 0.22
        if right_knee != null:
            right_knee.rotation.x = maxf(0.0, swing) * 0.42 + maxf(0.0, right_action) * 0.22
        left_arm.rotation.x = -swing * 0.82 - arm_action
        right_arm.rotation.x = swing * 0.82 + arm_action
        if left_elbow != null:
            left_elbow.rotation.x = -0.12 - maxf(0.0, swing) * 0.24
        if right_elbow != null:
            right_elbow.rotation.x = -0.12 - maxf(0.0, -swing) * 0.24
        left_arm.rotation.z = -0.06 - counter_swing * 0.035
        right_arm.rotation.z = 0.06 + counter_swing * 0.035
        if torso != null:
            var counter_balance := -movement_turn * 0.095 * walk_amount
            torso.rotation.z = sin(walk_phase * 0.5) * 0.025 * walk_amount + counter_balance
            var running_lean := -0.085 * walk_amount - (0.035 if locomotion_has_ball else 0.0)
            var action_lean := -0.22 * pulse if action_pose_id == 7 else (-0.10 * pulse if action_pose_id in [6, 8] else 0.0)
            torso.rotation.x = running_lean + action_lean
            left_arm.rotation.z -= movement_turn * 0.035 * walk_amount
            right_arm.rotation.z -= movement_turn * 0.035 * walk_amount
