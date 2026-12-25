extends Node3D
class_name TarkamVillageEnvironment

@export var build_on_ready := true
@export var include_spectators := true
@export var include_village_props := true

var materials := {}

func _ready():
    if build_on_ready and get_child_count() == 0:
        build_environment()

func build_environment():
    _make_materials()
    _build_surroundings()
    _build_pitch()
    _build_goals()
    _build_lighting()
    if include_village_props:
        _build_houses()
        _build_warung()
        _build_coconut_trees()
    if include_spectators:
        _build_spectators()

func _make_materials():
    materials["grass"] = _mat(Color("#397b3c"))
    materials["field"] = _mat(Color("#4c9145"))
    materials["line"] = _mat(Color("#f5f0d8"))
    materials["wood"] = _mat(Color("#805333"))
    materials["wall"] = _mat(Color("#d6b58b"))
    materials["roof"] = _mat(Color("#8c4937"))
    materials["metal"] = _mat(Color("#bfc7c9"), 0.65)
    materials["skin"] = _mat(Color("#b97c56"))
    materials["shirt_a"] = _mat(Color("#e7e7df"))
    materials["shirt_b"] = _mat(Color("#d65a42"))
    materials["leaf"] = _mat(Color("#276c43"))
    materials["sand"] = _mat(Color("#b69a70"))
    materials["dark"] = _mat(Color("#26313b"))

func _mat(color: Color, metallic := 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    return material

func _box(parent: Node3D, name: String, size: Vector3, pos: Vector3, material: Material):
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _sphere(parent: Node3D, name: String, radius: float, height: float, pos: Vector3, material: Material):
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = height
    var node := MeshInstance3D.new()
    node.name = name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _cylinder(parent: Node3D, name: String, radius: float, height: float, pos: Vector3, material: Material):
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    var node := MeshInstance3D.new()
    node.name = name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _build_surroundings():
    _box(self, "VillageGround", Vector3(100, 0.3, 100), Vector3(0, -0.35, 0), materials["sand"])
    _box(self, "GrassArea", Vector3(72, 0.12, 58), Vector3(0, -0.12, 0), materials["grass"])

func _build_pitch():
    _box(self, "FootballPitch", Vector3(24, 0.16, 42), Vector3(0, 0, 0), materials["field"])
    var pitch_body := StaticBody3D.new()
    pitch_body.name = "PitchCollision"
    add_child(pitch_body)
    var pitch_collision := CollisionShape3D.new()
    var pitch_shape := BoxShape3D.new()
    pitch_shape.size = Vector3(24, 0.16, 42)
    pitch_collision.shape = pitch_shape
    pitch_body.add_child(pitch_collision)
    var y := 0.095
    _box(self, "TouchlineNorth", Vector3(24, 0.035, 0.12), Vector3(0, y, -21), materials["line"])
    _box(self, "TouchlineSouth", Vector3(24, 0.035, 0.12), Vector3(0, y, 21), materials["line"])
    _box(self, "GoalLineWest", Vector3(0.12, 0.035, 42), Vector3(-12, y, 0), materials["line"])
    _box(self, "GoalLineEast", Vector3(0.12, 0.035, 42), Vector3(12, y, 0), materials["line"])
    _box(self, "HalfwayLine", Vector3(0.08, 0.035, 30), Vector3(0, y, 0), materials["line"])
    _ring(self, "CenterCircle", 3.0, y, materials["line"])
    _sphere(self, "CenterSpot", 0.12, 0.035, Vector3(0, y + 0.025, 0), materials["line"])

func _build_goals():
    for side in [-1.0, 1.0]:
        var z: float = float(side) * 21.0
        var frame_z: float = z + float(side) * 1.3
        _box(self, "GoalPost", Vector3(0.18, 2.4, 0.18), Vector3(-3.5, 1.2, frame_z), materials["metal"])
        _box(self, "GoalPost", Vector3(0.18, 2.4, 0.18), Vector3(3.5, 1.2, frame_z), materials["metal"])
        _box(self, "GoalCrossbar", Vector3(7.0, 0.18, 0.18), Vector3(0, 2.4, frame_z), materials["metal"])
        var goal_collision := StaticBody3D.new()
        goal_collision.name = "GoalFrameCollision"
        add_child(goal_collision)
        _goal_collision_box(goal_collision, Vector3(0.18, 2.4, 0.18), Vector3(-3.5, 1.2, frame_z))
        _goal_collision_box(goal_collision, Vector3(0.18, 2.4, 0.18), Vector3(3.5, 1.2, frame_z))
        _goal_collision_box(goal_collision, Vector3(7.0, 0.18, 0.18), Vector3(0, 2.4, frame_z))
        _box(self, "GoalNetTop", Vector3(7.0, 0.06, 2.5), Vector3(0, 2.25, z + side * 1.2), materials["line"])
        var net_back_z: float = z + float(side) * 2.5
        for net_y in [0.3, 0.8, 1.3, 1.8, 2.3]:
            _box(self, "GoalNetHorizontal", Vector3(7.0, 0.025, 0.025), Vector3(0, net_y, net_back_z), materials["line"])
        for net_x in [-3.5, -1.75, 0.0, 1.75, 3.5]:
            _box(self, "GoalNetVertical", Vector3(0.025, 2.4, 0.025), Vector3(net_x, 1.2, net_back_z), materials["line"])

func _goal_collision_box(parent: Node3D, dimensions: Vector3, local_position: Vector3) -> void:
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    collision.position = local_position
    parent.add_child(collision)

func _ring(parent: Node3D, ring_name: String, radius: float, y: float, material: Material) -> void:
    var segments := 48
    for i in range(segments):
        var angle_a := TAU * float(i) / float(segments)
        var angle_b := TAU * float(i + 1) / float(segments)
        var point_a := Vector3(cos(angle_a) * radius, y, sin(angle_a) * radius)
        var point_b := Vector3(cos(angle_b) * radius, y, sin(angle_b) * radius)
        var midpoint := (point_a + point_b) * 0.5
        var length := point_a.distance_to(point_b)
        var segment: MeshInstance3D = _box(parent, "%s_%02d" % [ring_name, i], Vector3(length + 0.025, 0.035, 0.07), midpoint, material)
        segment.rotation.y = -atan2(point_b.z - point_a.z, point_b.x - point_a.x)

func _build_lighting():
    var sun := DirectionalLight3D.new()
    sun.name = "LateAfternoonSun"
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_color = Color("#ffd19a")
    sun.light_energy = 1.15
    sun.shadow_enabled = false
    add_child(sun)

    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color("#315477")
    sky_material.sky_horizon_color = Color("#f2a66f")
    sky_material.ground_bottom_color = Color("#443c38")
    sky_material.ground_horizon_color = Color("#c98b65")
    sky.sky_material = sky_material
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#c5b7a0")
    environment.ambient_light_energy = 0.55
    world.environment = environment
    add_child(world)

func _build_houses():
    _house(Vector3(-34, 0, -12), Vector3(8, 5, 7))
    _house(Vector3(34, 0, 13), Vector3(9, 5, 8))
    _house(Vector3(-36, 0, 18), Vector3(7, 4.5, 7))

func _house(pos: Vector3, size: Vector3):
    var house := Node3D.new()
    house.position = pos
    add_child(house)
    _box(house, "HouseWall", size, Vector3(0, size.y * 0.5, 0), materials["wall"])
    _box(house, "HouseRoof", Vector3(size.x + 1.2, 0.5, size.z + 1.2), Vector3(0, size.y + 0.25, 0), materials["roof"])
    _box(house, "Door", Vector3(1.2, 2.2, 0.12), Vector3(0, 1.1, size.z * 0.5 + 0.07), materials["wood"])
    _box(house, "Window", Vector3(1.2, 1.0, 0.1), Vector3(-2, 2.5, size.z * 0.5 + 0.08), materials["dark"])

func _build_warung():
    var stall := Node3D.new()
    stall.name = "WarungKampung"
    stall.position = Vector3(31, 0, -18)
    add_child(stall)
    _box(stall, "WarungCounter", Vector3(5, 1.2, 2), Vector3(0, 0.6, 0), materials["wood"])
    _box(stall, "WarungRoof", Vector3(6, 0.25, 4), Vector3(0, 3.2, 0), materials["roof"])
    for x in [-2.3, 2.3]:
        _box(stall, "WarungPost", Vector3(0.15, 3.2, 0.15), Vector3(x, 1.6, -1.5), materials["wood"])

func _build_coconut_trees():
    for pos in [
        Vector3(-39, 0, -29), Vector3(39, 0, 27),
        Vector3(-40, 0, 26), Vector3(40, 0, -28),
        Vector3(0, 0, -35)
    ]:
        _tree(pos)

func _tree(pos: Vector3):
    var tree := Node3D.new()
    tree.position = pos
    add_child(tree)
    _cylinder(tree, "PalmTrunk", 0.25, 7.0, Vector3(0, 3.5, 0), materials["wood"])
    for i in range(7):
        var angle := TAU * float(i) / 7.0
        var direction := Vector3(cos(angle), 0, sin(angle))
        var leaf: MeshInstance3D = _box(tree, "PalmLeaf", Vector3(0.35, 0.12, 3.8), Vector3(direction.x * 1.5, 7.0, direction.z * 1.5), materials["leaf"])
        leaf.rotation.y = -angle
        leaf.rotation.z = -0.35

func _build_spectators():
    for i in range(12):
        var side := -1.0 if i < 6 else 1.0
        var index := i % 6
        var pos := Vector3(-10.0 + index * 4.0, 0, side * 23.5)
        _spectator(pos, i % 2 == 0)

func _spectator(pos: Vector3, alternate: bool):
    var person := Node3D.new()
    person.position = pos
    add_child(person)
    var shirt = materials["shirt_a"] if alternate else materials["shirt_b"]
    _cylinder(person, "Body", 0.28, 0.85, Vector3(0, 1.05, 0), shirt)
    _sphere(person, "Head", 0.22, 0.42, Vector3(0, 1.72, 0), materials["skin"])
    _cylinder(person, "Legs", 0.12, 0.65, Vector3(0, 0.35, 0), materials["dark"])
