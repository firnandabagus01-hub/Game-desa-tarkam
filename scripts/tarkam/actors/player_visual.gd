extends Node3D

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
var torso: MeshInstance3D

func configure(age_group: int, tint: Color) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint

func set_appearance(age_group: int, tint: Color) -> void:
    age_scale = [0.78, 0.91, 1.0][clampi(age_group, 0, 2)]
    shirt_color = tint
    scale = Vector3.ONE * age_scale
    var torso := get_node_or_null("Torso") as MeshInstance3D
    if torso != null:
        torso.material_override = _make_material(shirt_color)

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

    var hair := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.235
    hair_mesh.height = 0.23
    hair.mesh = hair_mesh
    hair.position = Vector3(0, 2.08, 0)
    hair.material_override = _make_material(Color(0.12, 0.075, 0.045))
    add_child(hair)

    # Legs
    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.14, 0.78, 0)
    add_child(left_leg)
    _add_capsule(left_leg, 0.105, 0.72, Color(0.12, 0.12, 0.16), Vector3(0, -0.27, 0))

    right_leg = Node3D.new()
    right_leg.position = Vector3(0.14, 0.78, 0)
    add_child(right_leg)
    _add_capsule(right_leg, 0.105, 0.72, Color(0.12, 0.12, 0.16), Vector3(0, -0.27, 0))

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
    walk_amount = clampf(speed / 6.0, 0.0, 1.0)

func set_action_pose(action_id: int, progress: float) -> void:
    action_pose_id = action_id
    action_blend = clampf(progress, 0.0, 1.0)

func _process(delta: float) -> void:
    walk_phase += delta * lerpf(3.0, 11.0, walk_amount)
    var swing := sin(walk_phase) * walk_amount * 0.72

    if left_leg != null:
        var left_action := 0.0
        var right_action := 0.0
        var arm_action := 0.0
        var pulse := sin(action_blend * PI)
        match action_pose_id:
            8:
                left_action = -0.95 * pulse
                right_action = 0.55 * pulse
                arm_action = 0.65 * pulse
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
        left_arm.rotation.x = -swing * 0.7 - arm_action
        right_arm.rotation.x = swing * 0.7 + arm_action
        if torso != null:
            torso.rotation.z = sin(walk_phase * 0.5) * 0.035 * walk_amount
            torso.rotation.x = -0.12 * pulse if action_pose_id in [6, 8] else 0.0
