extends Node3D
class_name TarkamVillageEnvironment

@export var build_on_ready := true
@export var include_spectators := true
@export var include_village_props := true
@export var include_tree_backdrop := true

var materials := {}

func _ready():
    if build_on_ready and get_child_count() == 0:
        build_environment()

func build_environment():
    _make_materials()
    _build_surroundings()
    _build_pitch()
    _build_ground_patches()
    _build_pitch_boundaries()
    _build_goals()
    _build_lighting()
    if include_village_props:
        _build_houses()
        _build_warung()
        _build_coconut_trees()
        _build_kampung_details()
    if include_tree_backdrop:
        _build_tree_backdrop()
    if include_spectators:
        _build_spectators()

func _make_materials():
    materials["grass"] = _mat(Color("#397b3c"))
    materials["grass_light"] = _mat(Color("#548d43"))
    materials["grass_dark"] = _mat(Color("#285d35"))
    materials["canopy"] = _mat(Color("#286d3b"))
    materials["canopy_light"] = _mat(Color("#438c43"))
    materials["canopy_dark"] = _mat(Color("#1e5632"))
    materials["soil"] = _mat(Color("#897e6b"))
    materials["fence"] = _mat(Color("#765139"))
    materials["field"] = _mat(Color("#827561"))
    materials["line"] = _mat(Color("#e8dfc5"))
    materials["groove"] = _mat(Color("#60442f"))
    materials["chalk_a"] = _mat(Color("#f2eee0"))
    materials["chalk_b"] = _mat(Color("#cfc9b8"))
    materials["bamboo"] = _mat(Color("#b99a58"))
    materials["bamboo_joint"] = _mat(Color("#6e603b"))
    materials["raffia"] = _mat(Color("#d8c99a"))
    materials["mud"] = _mat(Color("#49382d"))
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
    materials["banana_leaf"] = _mat(Color("#3d7835"))
    materials["rubber"] = _mat(Color("#17191b"), 0.05)
    materials["motor"] = _mat(Color("#aeb7bd"), 0.35)
    materials["sign"] = _mat(Color("#244f3a"))
    materials["blue"] = _mat(Color("#275b88"), 0.2)
    materials["concrete"] = _mat(Color("#77736b"))

func _mat(color: Color, metallic := 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    return material

func _box(parent: Node3D, name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _sphere(parent: Node3D, name: String, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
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

func _cylinder(parent: Node3D, name: String, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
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
    # Keep green ground strictly outside the playable dirt pitch. A broad green
    # slab underneath the field can show through on mobile if terrain rendering
    # or material import fails, changing the game's village-football identity.
    _box(self, "GrassAreaWest", Vector3(23.5, 0.12, 58), Vector3(-24.25, -0.12, 0), materials["grass"])
    _box(self, "GrassAreaEast", Vector3(23.5, 0.12, 58), Vector3(24.25, -0.12, 0), materials["grass"])
    _box(self, "GrassAreaNorth", Vector3(25, 0.12, 8), Vector3(0, -0.12, -25), materials["grass"])
    _box(self, "GrassAreaSouth", Vector3(25, 0.12, 8), Vector3(0, -0.12, 25), materials["grass"])
    _box(self, "GardenPatchWest", Vector3(13, 0.08, 18), Vector3(-21, -0.035, 4), materials["grass_dark"])
    _box(self, "GardenPatchEast", Vector3(12, 0.08, 16), Vector3(21, -0.035, -5), materials["grass_light"])
    _box(self, "WornSoilNear", Vector3(7, 0.04, 3), Vector3(0, -0.015, 24), materials["soil"])
    _box(self, "WornSoilWest", Vector3(4, 0.04, 12), Vector3(-14, -0.015, 0), materials["soil"])

func get_pitch_surface_height(x: float, z: float) -> float:
    return 0.083 + _pitch_height(x, z)


func _pitch_height(x: float, z: float) -> float:
    # Gentle, broad village-ground undulation. Keep the playable surface subtle
    # enough for reliable barefoot foot planting and predictable ball movement.
    var broad := sin(x * 0.31 + z * 0.12) * 0.018
    var cross_slope := cos(z * 0.19 - x * 0.08) * 0.012
    var worn_rut := sin(z * 0.72 + sin(x * 0.43) * 1.4) * 0.006
    return broad + cross_slope + worn_rut

func _build_pitch() -> void:
    const GRID_X := 49
    const GRID_Z := 85
    const PITCH_WIDTH := 24.0
    const PITCH_LENGTH := 42.0
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()
    for z_index in range(GRID_Z):
        var z := -PITCH_LENGTH * 0.5 + PITCH_LENGTH * float(z_index) / float(GRID_Z - 1)
        for x_index in range(GRID_X):
            var x := -PITCH_WIDTH * 0.5 + PITCH_WIDTH * float(x_index) / float(GRID_X - 1)
            var h := _pitch_height(x, z)
            vertices.append(Vector3(x, h, z))
            uvs.append(Vector2(float(x_index) / float(GRID_X - 1), float(z_index) / float(GRID_Z - 1)))
            var dx := (_pitch_height(x + 0.05, z) - _pitch_height(x - 0.05, z)) / 0.1
            var dz := (_pitch_height(x, z + 0.05) - _pitch_height(x, z - 0.05)) / 0.1
            normals.append(Vector3(-dx, 1.0, -dz).normalized())
    for z_index in range(GRID_Z - 1):
        for x_index in range(GRID_X - 1):
            var a := z_index * GRID_X + x_index
            var b := a + 1
            var c := a + GRID_X
            var d := c + 1
            # Clockwise winding as viewed from above (front faces point upward).
            indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = indices
    # Solid brown underlay keeps the playable field visibly earthy on
    # mobile renderers even if the runtime-generated detail texture is lost.
    # It sits below the contoured mesh and does not affect collision.
    _box(self, "PackedEarthBase", Vector3(PITCH_WIDTH, 0.02, PITCH_LENGTH),
        Vector3(0.0, 0.0, 0.0), materials["field"])

    var pitch_mesh := ArrayMesh.new()
    pitch_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

    var ground := MeshInstance3D.new()
    ground.name = "PackedEarthPitch"
    ground.mesh = pitch_mesh
    ground.position.y = 0.083
    ground.material_override = _make_earth_material()
    add_child(ground)

    # A heightmap collider gives CharacterBody3D a stable continuous floor.
    # The visual mesh remains triangulated; both use the same sampled heights.
    var pitch_height_data := PackedFloat32Array()
    for z_index in range(GRID_Z):
        var z := -PITCH_LENGTH * 0.5 + PITCH_LENGTH * float(z_index) / float(GRID_Z - 1)
        for x_index in range(GRID_X):
            var x := -PITCH_WIDTH * 0.5 + PITCH_WIDTH * float(x_index) / float(GRID_X - 1)
            pitch_height_data.append(_pitch_height(x, z))
    var pitch_body := StaticBody3D.new()
    pitch_body.name = "PitchCollision"
    pitch_body.collision_layer = 1
    pitch_body.collision_mask = 0
    add_child(pitch_body)
    var pitch_collision := CollisionShape3D.new()
    pitch_collision.name = "PitchHeightmapShape"
    var pitch_shape := HeightMapShape3D.new()
    pitch_shape.map_width = GRID_X
    pitch_shape.map_depth = GRID_Z
    pitch_shape.map_data = pitch_height_data
    pitch_collision.shape = pitch_shape
    pitch_collision.position.y = 0.083
    pitch_collision.scale = Vector3(
        PITCH_WIDTH / float(GRID_X - 1), 1.0,
        PITCH_LENGTH / float(GRID_Z - 1)
    )
    pitch_body.add_child(pitch_collision)

    # Chalk follows the broad surface contour instead of floating above a plane.
    _earth_line("TouchlineNorth", Vector3(-12, 0, -21), Vector3(12, 0, -21), 0.13)
    _earth_line("TouchlineSouth", Vector3(-12, 0, 21), Vector3(12, 0, 21), 0.13)
    _earth_line("TouchlineWest", Vector3(-12, 0, -21), Vector3(-12, 0, 21), 0.13)
    _earth_line("TouchlineEast", Vector3(12, 0, -21), Vector3(12, 0, 21), 0.13)
    _earth_line("HalfwayLine", Vector3(0, 0, -21), Vector3(0, 0, 21), 0.10)
    _earth_ring("CenterCircle", 3.0, 0.105)
    _earth_line("PenaltyWestNorth", Vector3(-6.5, 0, -21), Vector3(-6.5, 0, -14.5), 0.11)
    _earth_line("PenaltyWestFront", Vector3(-6.5, 0, -14.5), Vector3(6.5, 0, -14.5), 0.11)
    _earth_line("PenaltyWestSouth", Vector3(6.5, 0, -14.5), Vector3(6.5, 0, -21), 0.11)
    _earth_line("PenaltyEastNorth", Vector3(-6.5, 0, 21), Vector3(-6.5, 0, 14.5), 0.11)
    _earth_line("PenaltyEastFront", Vector3(-6.5, 0, 14.5), Vector3(6.5, 0, 14.5), 0.11)
    _earth_line("PenaltyEastSouth", Vector3(6.5, 0, 14.5), Vector3(6.5, 0, 21), 0.11)
    _sphere(self, "CenterSpot", 0.12, 0.035, Vector3(0, 0.115 + _pitch_height(0, 0), 0), materials["chalk_a"])

func _make_earth_material() -> StandardMaterial3D:
    const MAP_WIDTH := 256
    const MAP_HEIGHT := 384
    var image := Image.create(MAP_WIDTH, MAP_HEIGHT, false, Image.FORMAT_RGBA8)
    var height_map := Image.create(MAP_WIDTH, MAP_HEIGHT, false, Image.FORMAT_RF)
    for y in range(MAP_HEIGHT):
        for x in range(MAP_WIDTH):
            var grain := sin(float(x) * 1.71 + float(y) * 0.37) * 0.035 + cos(float(y) * 1.13 - float(x) * 0.29) * 0.025
            var patch := sin(float(x) * 0.045) * cos(float(y) * 0.032)
            var rut := sin(float(x) * 0.11 + sin(float(y) * 0.025) * 2.0) * 0.5
            var height := patch * 0.42 + rut * 0.12 + sin(float(x + y) * 0.31) * 0.035
            height_map.set_pixel(x, y, Color(height, height, height, 1))
            var base := Color("#92836d")
            if patch < -0.48:
                base = Color("#554b3d") # damp, dark mud
            elif patch > 0.62:
                base = Color("#aa987b") # dry dusty earth
            var crack := (x % 47 == 0 and y % 31 < 19) or ((x + y * 3) % 89 == 0 and y % 23 < 12)
            if crack:
                base = base.darkened(0.32)
            var shade := 1.0 + grain - maxf(0.0, -height) * 0.10
            image.set_pixel(x, y, Color(clampf(base.r * shade, 0, 1), clampf(base.g * shade, 0, 1), clampf(base.b * shade, 0, 1), 1))

    # Bake shallow ruts and packed-earth bumps into a tangent-space normal map.
    # The collision plane stays stable so ball/player physics are not made bumpy.
    var normal_image := Image.create(MAP_WIDTH, MAP_HEIGHT, false, Image.FORMAT_RGBA8)
    for y in range(MAP_HEIGHT):
        for x in range(MAP_WIDTH):
            var left := height_map.get_pixel(maxi(0, x - 1), y).r
            var right := height_map.get_pixel(mini(MAP_WIDTH - 1, x + 1), y).r
            var up := height_map.get_pixel(x, maxi(0, y - 1)).r
            var down := height_map.get_pixel(x, mini(MAP_HEIGHT - 1, y + 1)).r
            var normal := Vector3((left - right) * 2.2, 1.0, (up - down) * 2.2).normalized()
            normal_image.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5, 1))

    var material := StandardMaterial3D.new()
    material.albedo_texture = ImageTexture.create_from_image(image)
    material.normal_enabled = true
    material.normal_texture = ImageTexture.create_from_image(normal_image)
    material.normal_scale = 0.72
    material.roughness = 1.0
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    material.uv1_scale = Vector3(2.0, 2.0, 1.0)
    return material

func _earth_line(label: String, from: Vector3, to: Vector3, width: float) -> void:
    var delta := to - from
    var length := delta.length()
    var midpoint := (from + to) * 0.5
    var angle := atan2(delta.x, delta.z)
    var groove_y := 0.083 + _pitch_height(midpoint.x, midpoint.z) + 0.009
    var groove := _box(self, label + "_DugGroove", Vector3(width + 0.08, 0.018, length), Vector3(midpoint.x, groove_y, midpoint.z), materials["groove"])
    groove.rotation.y = angle
    var pieces := maxi(2, int(length / 0.75))
    for i in range(pieces):
        if i % 7 == 6:
            continue # worn-away chalk gaps
        var t := (float(i) + 0.5) / float(pieces)
        var p := from.lerp(to, t)
        var paint_width := width * (0.58 + 0.28 * sin(float(i) * 1.7))
        var paint_length := length / float(pieces) * 0.68
        var paint_y := 0.083 + _pitch_height(p.x, p.z) + 0.019
        var paint := _box(self, label + "_Chalk_%02d" % i, Vector3(paint_width, 0.012, paint_length), Vector3(p.x, paint_y, p.z), materials["chalk_a"] if i % 3 != 1 else materials["chalk_b"])
        paint.rotation.y = angle

func _earth_ring(label: String, radius: float, y: float) -> void:
    var count := 48
    for i in range(count):
        var a := TAU * float(i) / float(count)
        var b := TAU * float(i + 1) / float(count)
        _earth_line("%s_%02d" % [label, i], Vector3(cos(a) * radius, 0, sin(a) * radius), Vector3(cos(b) * radius, 0, sin(b) * radius), 0.09)

func _build_ground_patches() -> void:
    # Wet and dusty patches sit on the same uneven height field as the pitch.
    var puddle_points := [Vector2(-8.2, -12.0), Vector2(7.4, -7.0), Vector2(-5.8, 5.5), Vector2(8.8, 15.0), Vector2(1.8, -18.0)]
    for i in range(puddle_points.size()):
        var point: Vector2 = puddle_points[i]
        var patch_y := 0.083 + _pitch_height(point.x, point.y) + 0.008
        var wet := _sphere(self, "WetMudPatch_%02d" % i, 1.0, 0.12, Vector3(point.x, patch_y, point.y), materials["mud"])
        wet.scale = Vector3(1.8 + float(i % 3) * 0.55, 0.16, 0.75 + float(i % 2) * 0.3)
    var dry_points := [Vector2(-9.0, 2.0), Vector2(5.0, 10.0), Vector2(-2.5, -5.0), Vector2(9.0, -17.0)]
    for i in range(dry_points.size()):
        var point: Vector2 = dry_points[i]
        var patch_y := 0.083 + _pitch_height(point.x, point.y) + 0.006
        var dry := _sphere(self, "DryDustPatch_%02d" % i, 1.0, 0.10, Vector3(point.x, patch_y, point.y), materials["sand"])
        dry.scale = Vector3(1.4, 0.12, 0.9)

func _build_pitch_boundaries() -> void:
    # Solid low barriers stop players leaving the playable village pitch.
    # End barriers leave the full goal mouth open so goals remain valid.
    # Keep the rail outside the touchline so the full ball can cross before throw-in.
    _boundary_box("BoundaryWest", Vector3(0.35, 1.4, 44.0), Vector3(-12.55, 0.7, 0))
    _boundary_box("BoundaryEast", Vector3(0.35, 1.4, 44.0), Vector3(12.55, 0.7, 0))
    for side in [-1.0, 1.0]:
        var z := float(side) * 22.2
        _boundary_box("EndBoundaryLeft", Vector3(8.0, 1.4, 0.35), Vector3(-8.0, 0.7, z))
        _boundary_box("EndBoundaryRight", Vector3(8.0, 1.4, 0.35), Vector3(8.0, 0.7, z))

func _boundary_box(label: String, dimensions: Vector3, pos: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.collision_layer = 1
    body.collision_mask = 0
    body.position = pos
    add_child(body)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    var rail := _box(body, "BoundaryRail", Vector3(dimensions.x, 0.12, dimensions.z), Vector3(0, dimensions.y * 0.5, 0), materials["fence"])

func _build_grass_detail() -> void:
    # Alternating worn and lush strips make the open field read as village grass.
    for i in range(9):
        var x := -10.0 + float(i) * 2.5
        if i % 2 == 0:
            _box(self, "GrassWear_%02d" % i, Vector3(1.1, 0.018, 39.0), Vector3(x, 0.091, 0), materials["grass_light"])
    for i in range(18):
        var x := -34.0 + float((i * 7) % 17) * 4.0
        var z := -26.0 + float((i * 11) % 13) * 4.0
        if absf(x) > 13.5 or absf(z) > 22.5:
            var tuft := _sphere(self, "GrassTuft_%02d" % i, 0.16, 0.12, Vector3(x, 0.0, z), materials["grass_light"])
            tuft.scale = Vector3(1.8, 0.35, 1.0)

func _build_goals() -> void:
    for side in [-1.0, 1.0]:
        var z := float(side) * 21.0
        var frame_z := z + float(side) * 1.3
        # Hand-built bamboo posts and crossbar, with visible dark bamboo joints.
        for post_index in range(2):
            var x := -3.5 if post_index == 0 else 3.5
            _cylinder(self, "BambooGoalPost_%s_%d" % ["near" if side < 0.0 else "far", post_index],
                0.105, 2.4, Vector3(x, 1.2, frame_z), materials["bamboo"])
            for joint_index in range(4):
                var joint_y: float = [0.28, 0.92, 1.58, 2.22][joint_index]
                _cylinder(self, "BambooNode_%s_%d_%d" % ["near" if side < 0.0 else "far", post_index, joint_index],
                    0.112, 0.055, Vector3(x, joint_y, frame_z), materials["bamboo_joint"])
        var crossbar := _cylinder(self, "BambooCrossbar_%s" % ["near" if side < 0.0 else "far"],
            0.105, 7.0, Vector3(0, 2.4, frame_z), materials["bamboo"])
        crossbar.rotation.z = PI * 0.5
        for x in [-3.5, 3.5]:
            var joint := _cylinder(self, "CrossbarBinding", 0.116, 0.07, Vector3(x, 2.4, frame_z), materials["bamboo_joint"])
            joint.rotation.z = PI * 0.5
        var goal_collision := StaticBody3D.new()
        goal_collision.name = "GoalFrameCollision"
        add_child(goal_collision)
        _goal_collision_box(goal_collision, Vector3(0.22, 2.4, 0.22), Vector3(-3.5, 1.2, frame_z))
        _goal_collision_box(goal_collision, Vector3(0.22, 2.4, 0.22), Vector3(3.5, 1.2, frame_z))
        _goal_collision_box(goal_collision, Vector3(7.0, 0.22, 0.22), Vector3(0, 2.4, frame_z))

        # Raffia net: thin rope strands on the back, roof and both side panels.
        var back_z := z + float(side) * 2.5
        for net_y in [0.25, 0.65, 1.05, 1.45, 1.85, 2.25]:
            _rope_segment(Vector3(-3.5, net_y, back_z), Vector3(3.5, net_y, back_z), 0.018)
        for net_x in [-3.5, -2.8, -2.1, -1.4, -0.7, 0.0, 0.7, 1.4, 2.1, 2.8, 3.5]:
            _rope_segment(Vector3(net_x, 0.15, back_z), Vector3(net_x, 2.4, back_z), 0.018)
        for net_x in [-3.5, -2.1, 0.0, 2.1, 3.5]:
            _rope_segment(Vector3(net_x, 2.4, frame_z), Vector3(net_x, 2.4, back_z), 0.018)
        for net_z in [frame_z, frame_z + float(side) * 0.65, frame_z + float(side) * 1.3, back_z]:
            _rope_segment(Vector3(-3.5, 2.4, net_z), Vector3(3.5, 2.4, net_z), 0.018)
        for x_side in [-3.5, 3.5]:
            for net_y in [0.25, 0.65, 1.05, 1.45, 1.85, 2.25]:
                _rope_segment(Vector3(x_side, net_y, frame_z), Vector3(x_side, net_y, back_z), 0.018)
            for net_z in [frame_z, frame_z + float(side) * 0.65, frame_z + float(side) * 1.3, back_z]:
                _rope_segment(Vector3(x_side, 0.15, net_z), Vector3(x_side, 2.4, net_z), 0.018)

func _rope_segment(from: Vector3, to: Vector3, radius: float) -> void:
    var delta := to - from
    var rope := _cylinder(self, "RaffiaRope", radius, delta.length(), (from + to) * 0.5, materials["raffia"])
    rope.quaternion = Quaternion(Vector3.UP, delta.normalized())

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
    sun.light_energy = 1.05
    # Real cast shadows give players, bamboo goals, trees and houses contact with the ground.
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.directional_shadow_max_distance = 68.0
    sun.shadow_bias = 0.075
    sun.shadow_normal_bias = 1.1
    sun.shadow_blur = 1.2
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
    environment.ambient_light_energy = 0.48
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 1.0
    world.environment = environment
    add_child(world)

func _build_houses():
    _house(Vector3(-34, 0, -12), Vector3(8, 5, 7))
    _house(Vector3(34, 0, 13), Vector3(9, 5, 8))
    _house(Vector3(-36, 0, 18), Vector3(7, 4.5, 7))
    _house(Vector3(28, 0, -28), Vector3(8, 4.8, 7))
    _house(Vector3(-25, 0, 29), Vector3(9, 4.6, 7))
    _house(Vector3(39, 0, -4), Vector3(6, 4.2, 6))
    # Visible kampung frontage behind the far touchline.
    _house(Vector3(-16.5, 0, -24.0), Vector3(6.5, 4.2, 6.0))
    _house(Vector3(-16.5, 0, -11.5), Vector3(7.0, 4.6, 6.5))
    _house(Vector3(-16.5, 0, 1.5), Vector3(6.0, 3.8, 6.0))
    _house(Vector3(-16.5, 0, 14.0), Vector3(7.0, 4.4, 6.0))
    _house(Vector3(-16.5, 0, 26.0), Vector3(6.5, 4.1, 6.0))
    _build_gang_fences()

func _house(pos: Vector3, size: Vector3):
    var house := Node3D.new()
    house.position = pos
    add_child(house)
    _box(house, "HouseWall", size, Vector3(0, size.y * 0.5, 0), materials["wall"])
    _box(house, "HouseRoof", Vector3(size.x + 1.2, 0.5, size.z + 1.2), Vector3(0, size.y + 0.25, 0), materials["roof"])
    _box(house, "Door", Vector3(1.2, 2.2, 0.12), Vector3(0, 1.1, size.z * 0.5 + 0.07), materials["wood"])
    _box(house, "Window", Vector3(1.2, 1.0, 0.1), Vector3(-2, 2.5, size.z * 0.5 + 0.08), materials["dark"])

func _build_gang_fences() -> void:
    for side in [-1.0, 1.0]:
        for i in range(5):
            var x := float(side) * 19.0
            var z := -18.0 + float(i) * 8.0
            _box(self, "GangFencePost", Vector3(0.16, 1.0, 0.16), Vector3(x, 0.5, z), materials["wood"])
        _box(self, "GangFenceRail", Vector3(0.16, 0.12, 34.0), Vector3(float(side) * 19.0, 0.8, 0), materials["wood"])

func _build_warung():
    var stall := Node3D.new()
    stall.name = "WarungKampung"
    stall.position = Vector3(31, 0, -18)
    add_child(stall)
    _box(stall, "WarungCounter", Vector3(5, 1.2, 2), Vector3(0, 0.6, 0), materials["wood"])
    _box(stall, "WarungRoof", Vector3(6, 0.25, 4), Vector3(0, 3.2, 0), materials["roof"])
    for x in [-2.3, 2.3]:
        _box(stall, "WarungPost", Vector3(0.15, 3.2, 0.15), Vector3(x, 1.6, -1.5), materials["wood"])
    _box(stall, "WarungSignBoard", Vector3(3.6, 0.72, 0.12), Vector3(0, 2.55, 2.08), materials["sign"])
    var sign_text := Label3D.new()
    sign_text.name = "WarungSignText"
    sign_text.text = "WARUNG BU SARI"
    sign_text.font_size = 48
    sign_text.pixel_size = 0.004
    sign_text.modulate = Color("#fff0c8")
    sign_text.outline_size = 6
    sign_text.position = Vector3(0, 2.43, 2.16)
    sign_text.rotation.y = PI
    stall.add_child(sign_text)
    var menu_text := Label3D.new()
    menu_text.name = "WarungMenuText"
    menu_text.text = "ES TEH  •  KOPI  •  AIR MINERAL"
    menu_text.font_size = 20
    menu_text.pixel_size = 0.003
    menu_text.modulate = Color("#f6e6c8")
    menu_text.position = Vector3(0, 1.45, 1.06)
    menu_text.rotation.y = PI
    stall.add_child(menu_text)

func _build_coconut_trees():
    for pos in [
        Vector3(-39, 0, -29), Vector3(39, 0, 27),
        Vector3(-40, 0, 26), Vector3(40, 0, -28),
        Vector3(0, 0, -35)
    ]:
        _tree(pos)

func _build_tree_backdrop() -> void:
    # Dense tropical greenery frames the dirt pitch like a village clearing.
    # Keep every trunk beyond the touchlines and goal lines so play stays clear.
    var backdrop := Node3D.new()
    backdrop.name = "VillageTreeBackdrop"
    add_child(backdrop)
    var positions: Array[Vector3] = []
    for z in [-20.0, -13.5, -7.0, 0.0, 7.0, 13.5, 20.0]:
        positions.append(Vector3(-19.0, 0.0, z))
        positions.append(Vector3(19.0, 0.0, z))
    for x in [-34.0, -26.0, -18.0, -10.0, 10.0, 18.0, 26.0, 34.0]:
        positions.append(Vector3(x, 0.0, -27.0))
        positions.append(Vector3(x, 0.0, 27.0))
    for i in range(positions.size()):
        _broadleaf_tree(backdrop, positions[i], i)

func _broadleaf_tree(parent: Node3D, pos: Vector3, variant: int) -> void:
    var tree := Node3D.new()
    tree.name = "VillageBroadleaf_%02d" % variant
    tree.position = pos
    parent.add_child(tree)
    var trunk_height := 4.2 + float(variant % 4) * 0.48
    _cylinder(tree, "BroadleafTrunk", 0.20 + float(variant % 3) * 0.035,
        trunk_height, Vector3(0.0, trunk_height * 0.5, 0.0), materials["wood"])
    var canopy_material: Material = materials["canopy"]
    if variant % 3 == 1:
        canopy_material = materials["canopy_light"]
    elif variant % 3 == 2:
        canopy_material = materials["canopy_dark"]
    var crown := _sphere(tree, "LeafCrown", 1.0, 2.0,
        Vector3(0.0, trunk_height + 0.35, 0.0), canopy_material)
    crown.scale = Vector3(1.75 + float(variant % 3) * 0.22, 1.35, 1.65)
    # Layer overlapping leaf masses at varied heights and radii so the
    # distant canopy reads as a leafy tropical tree line, not a row of balls.
    for leaf_index in range(6):
        var angle := TAU * float(leaf_index) / 6.0 + float(variant % 5) * 0.17
        var radius := 0.92 + float((leaf_index + variant) % 3) * 0.18
        var cluster := _sphere(tree, "LeafCluster_%02d" % leaf_index, 1.0, 2.0,
            Vector3(cos(angle) * radius,
                trunk_height + 0.02 + float((leaf_index + variant) % 3) * 0.24,
                sin(angle) * radius), canopy_material)
        var width := 0.78 + float((leaf_index * 2 + variant) % 4) * 0.12
        cluster.scale = Vector3(width, 0.72 + float(leaf_index % 2) * 0.12, 0.82 + float((variant + leaf_index) % 3) * 0.10)
    for outer_index in range(2):
        var outer_angle := TAU * float(outer_index) / 2.0 + float(variant % 4) * 0.31
        var outer_cluster := _sphere(tree, "OuterCanopy_%02d" % outer_index, 0.82, 1.55,
            Vector3(cos(outer_angle) * 1.72, trunk_height - 0.12, sin(outer_angle) * 1.72),
            materials["canopy_light"] if outer_index == 0 else canopy_material)
        outer_cluster.scale = Vector3(1.0, 0.88, 1.12)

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


func _build_kampung_details() -> void:
    # Familiar Indonesian kampung details sit outside the playable boundary.
    _banana_tree(Vector3(-31, 0, -29))
    _banana_tree(Vector3(31, 0, 29))
    _banana_tree(Vector3(25, 0, -31))
    _parked_motorcycle(Vector3(-25, 0, -25), 0.15)
    _parked_motorcycle(Vector3(26, 0, 25), PI + 0.2)
    _build_wooden_bench(Vector3(27, 0, -13))
    _build_wooden_bench(Vector3(-27, 0, 14))
    _box(self, "GangDrain", Vector3(0.45, 0.12, 19.0), Vector3(-15.2, -0.02, 2.0), materials["concrete"])
    _box(self, "GangDrainWater", Vector3(0.25, 0.025, 18.5), Vector3(-15.2, 0.045, 2.0), materials["dark"])

func _banana_tree(pos: Vector3) -> void:
    var plant := Node3D.new()
    plant.name = "PohonPisang"
    plant.position = pos
    add_child(plant)
    _cylinder(plant, "BananaStem", 0.19, 2.5, Vector3(0, 1.25, 0), materials["leaf"])
    for i in range(6):
        var angle := TAU * float(i) / 6.0
        var leaf := _sphere(plant, "BananaLeaf_%02d" % i, 1.0, 0.18, Vector3(cos(angle) * 1.0, 2.35 + sin(float(i) * 0.7) * 0.18, sin(angle) * 1.0), materials["banana_leaf"])
        leaf.scale = Vector3(0.42, 0.16, 1.35)
        leaf.rotation.y = -angle
        leaf.rotation.z = -0.35
    _sphere(plant, "BananaBunch", 0.25, 0.55, Vector3(0.22, 1.75, 0.18), materials["sand"])

func _parked_motorcycle(pos: Vector3, yaw: float) -> void:
    var bike := Node3D.new()
    bike.name = "MotorKampung"
    bike.position = pos
    bike.rotation.y = yaw
    add_child(bike)
    for x in [-0.62, 0.62]:
        var wheel_mesh := TorusMesh.new()
        wheel_mesh.inner_radius = 0.20
        wheel_mesh.outer_radius = 0.29
        var wheel := MeshInstance3D.new()
        wheel.name = "MotorWheel"
        wheel.mesh = wheel_mesh
        wheel.material_override = materials["rubber"]
        wheel.position = Vector3(x, 0.30, 0)
        wheel.rotation.y = PI * 0.5
        bike.add_child(wheel)
        var hub := _cylinder(bike, "WheelHub", 0.075, 0.12, Vector3(x, 0.30, 0), materials["motor"])
        hub.rotation.z = PI * 0.5
    _box(bike, "MotorFrame", Vector3(1.05, 0.13, 0.16), Vector3(0, 0.58, 0), materials["motor"])
    _box(bike, "MotorSeat", Vector3(0.52, 0.12, 0.30), Vector3(0.12, 0.84, 0), materials["dark"])
    _sphere(bike, "MotorFuelTank", 0.30, 0.34, Vector3(-0.08, 0.78, 0), materials["blue"])
    _box(bike, "MotorFootboard", Vector3(0.46, 0.08, 0.38), Vector3(0.10, 0.42, 0), materials["dark"])
    var handle := _cylinder(bike, "MotorHandle", 0.035, 0.78, Vector3(-0.48, 1.02, 0), materials["motor"])
    handle.rotation.z = PI * 0.5
    _sphere(bike, "MotorHeadlamp", 0.12, 0.12, Vector3(-0.53, 0.91, -0.02), materials["chalk_a"])

func _build_wooden_bench(pos: Vector3) -> void:
    var bench := Node3D.new()
    bench.name = "BangkuWarga"
    bench.position = pos
    add_child(bench)
    for x in [-0.72, 0.72]:
        _box(bench, "BenchLeg", Vector3(0.12, 0.55, 0.55), Vector3(x, 0.28, 0), materials["wood"])
    for z in [-0.18, 0.0, 0.18]:
        _box(bench, "BenchSeatSlat", Vector3(1.65, 0.08, 0.13), Vector3(0, 0.58, z), materials["wood"])
    _box(bench, "BenchBack", Vector3(1.65, 0.10, 0.12), Vector3(0, 0.88, 0.24), materials["wood"])
