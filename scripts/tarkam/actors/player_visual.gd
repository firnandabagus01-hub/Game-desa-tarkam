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
var action_pose_id := -1
var action_blend := 0.0
var skill_variant := 0
var torso: MeshInstance3D
var shorts: MeshInstance3D
var secondary_color := Color("#25354a")

func configure(age_group: int, tint: Color) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint

func set_appearance(age_group: int, tint: Color, secondary_tint: Color = Color("#25354a")) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint
    secondary_color = secondary_tint
    scale = Vector3.ONE * age_scale
    if torso != null:
        torso.material_override = _make_material(shirt_color)
    if shorts != null:
        shorts.material_override = _make_material(secondary_color)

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
    head.material_override = _make_material(Color(0.68, 0.46, 0.32))
    add_child(head)

    _add_sphere(self, "LeftEar", 0.075, Color("#b97c56"), Vector3(-0.22, 1.92, 0))
    _add_sphere(self, "RightEar", 0.075, Color("#b97c56"), Vector3(0.22, 1.92, 0))
    _add_sphere(self, "LeftEyeWhite", 0.045, Color("#f7f3e8"), Vector3(-0.085, 1.98, -0.195))
    _add_sphere(self, "RightEyeWhite", 0.045, Color("#f7f3e8"), Vector3(0.085, 1.98, -0.195))
    _add_sphere(self, "LeftPupil", 0.022, Color("#171717"), Vector3(-0.085, 1.98, -0.232))
    _add_sphere(self, "RightPupil", 0.022, Color("#171717"), Vector3(0.085, 1.98, -0.232))
    _add_sphere(self, "Nose", 0.045, Color("#b97c56"), Vector3(0, 1.90, -0.22))

    var hair := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.235
    hair_mesh.height = 0.23
    hair.mesh = hair_mesh
    hair.position = Vector3(0, 2.08, 0)
    hair.material_override = _make_material(Color(0.12, 0.075, 0.045))
    add_child(hair)
    shorts = _add_capsule(self, 0.22, 0.48, secondary_color, Vector3(0, 0.82, 0))
    shorts.name = "Shorts"

    # Legs
    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.14, 0.78, 0)
    add_child(left_leg)
    _add_capsule(left_leg, 0.105, 0.72, Color(0.12, 0.12, 0.16), Vector3(0, -0.27, 0))

    right_leg = Node3D.new()
    right_leg.position = Vector3(0.14, 0.78, 0)
    add_child(right_leg)
    _add_capsule(right_leg, 0.105, 0.72, Color(0.12, 0.12, 0.16), Vector3(0, -0.27, 0))
    _add_box(left_leg, "LeftBoot", Vector3(0.22, 0.12, 0.38), Color("#171b22"), Vector3(0, -0.62, -0.06))
    _add_box(right_leg, "RightBoot", Vector3(0.22, 0.12, 0.38), Color("#171b22"), Vector3(0, -0.62, -0.06))

    # Arms
    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.31, 1.48, 0)
    add_child(left_arm)
    _add_capsule(left_arm, 0.095, 0.62, Color(0.68, 0.46, 0.32), Vector3(0, -0.25, 0))

    right_arm = Node3D.new()
    right_arm.position = Vector3(0.31, 1.48, 0)
    add_child(right_arm)
    _add_capsule(right_arm, 0.095, 0.62, Color(0.68, 0.46, 0.32), Vector3(0, -0.25, 0))

func set_locomotion(speed: float) -> void:
    walk_amount = clampf(speed / 5.8, 0.0, 1.0)

func set_action_pose(action_id: int, progress: float) -> void:
    action_pose_id = action_id
    action_blend = clampf(progress, 0.0, 1.0)

func set_skill_pose(variant: int, progress: float) -> void:
    skill_variant = clampi(variant, 0, 8)
    set_action_pose(8, progress)

func _process(delta: float) -> void:
    walk_phase += delta * lerpf(0.0, 10.5, walk_amount)
    var swing := sin(walk_phase) * walk_amount * 0.58
    var counter_swing := cos(walk_phase) * walk_amount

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
        left_arm.rotation.x = -swing * 0.82 - arm_action
        right_arm.rotation.x = swing * 0.82 + arm_action
        left_arm.rotation.z = -0.06 - counter_swing * 0.035
        right_arm.rotation.z = 0.06 + counter_swing * 0.035
        if torso != null:
            torso.rotation.z = sin(walk_phase * 0.5) * 0.025 * walk_amount
            var running_lean := -0.075 * walk_amount
            var action_lean := -0.22 * pulse if action_pose_id == 7 else (-0.10 * pulse if action_pose_id in [6, 8] else 0.0)
            torso.rotation.x = running_lean + action_lean
