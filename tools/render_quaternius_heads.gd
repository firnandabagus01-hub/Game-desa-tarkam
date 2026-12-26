extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const MALE_VARIANTS := [
    {"file":"casual_character.glb","label":"Casual"},
    {"file":"hoodie_character.glb","label":"Hoodie"},
    {"file":"punk.glb","label":"Punk"},
    {"file":"business_man.glb","label":"Business"},
    {"file":"adventurer.glb","label":"Adventurer"},
    {"file":"beach_character.glb","label":"Beach"}
]
const FEMALE_VARIANTS := [
    {"file":"animated_woman_alt.glb","label":"Woman Alt"},
    {"file":"suit.glb","label":"Suit"},
    {"file":"soldier.glb","label":"Soldier"},
    {"file":"animated_woman.glb","label":"Woman"}
]

var preview_viewport: SubViewport
var preview_world: Node3D
var visuals: Array[Node3D] = []
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    preview_viewport = SubViewport.new()
    preview_viewport.size = Vector2i(1600, 900)
    preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    preview_viewport.own_world_3d = true
    root.add_child(preview_viewport)

    preview_world = Node3D.new()
    preview_viewport.add_child(preview_world)

    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#aebdca")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#ffffff")
    environment.ambient_light_energy = 0.9
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    preview_world.add_child(world_environment)

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-28.0, -22.0, 0.0)
    key_light.light_energy = 1.35
    preview_world.add_child(key_light)

    var fill_light := DirectionalLight3D.new()
    fill_light.rotation_degrees = Vector3(-12.0, 155.0, 0.0)
    fill_light.light_energy = 0.45
    preview_world.add_child(fill_light)

    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 2.8
    camera.position = Vector3(0.0, 0.0, -14.0)
    camera.look_at(Vector3.ZERO, Vector3.UP)
    preview_world.add_child(camera)
    camera.make_current()

    for index in range(MALE_VARIANTS.size()):
        await _add_head_preview(0, index, MALE_VARIANTS[index], index, 1.05)

    for index in range(FEMALE_VARIANTS.size()):
        await _add_head_preview(1, index, FEMALE_VARIANTS[index], index + 6, -1.05)

    for _frame in range(12):
        await process_frame

    var image := preview_viewport.get_texture().get_image()
    if image == null or image.is_empty():
        push_error("QUATERNIUS HEAD PREVIEW FAILED: viewport returned an empty image")
        quit(1)
        return

    var output_path := "res://tools/quaternius_heads_contact_sheet.png"
    var save_error := image.save_png(output_path)
    if save_error != OK:
        push_error("QUATERNIUS HEAD PREVIEW FAILED: could not save contact sheet")
        quit(1)
        return

    if failures > 0:
        push_error("QUATERNIUS HEAD PREVIEW FAILED: %d head(s) could not be rendered." % failures)
        quit(1)
        return
    print("QUATERNIUS HEAD PREVIEW PASS: 10 authored face and hair meshes rendered to ", output_path)
    quit(0)

func _add_head_preview(body_group: int, face_index: int, variant: Dictionary, slot: int, row_y: float) -> void:
    var visual = VISUAL_SCRIPT.new()
    if visual == null or not visual is Node3D:
        failures += 1
        return
    preview_world.add_child(visual)
    visual.set_appearance(
        0 if body_group == 0 else 1,
        Color("#174a9a") if body_group == 0 else Color("#8b2d45"),
        Color("#25354a"),
        slot % 4,
        slot % 3,
        body_group,
        face_index
    )
    for _frame in range(5):
        await process_frame

    if not visual.rigged_model_active or not is_instance_valid(visual.rigged_skeleton):
        push_error("QUATERNIUS HEAD PREVIEW FAILED: player body did not load for " + str(variant.label))
        failures += 1
        visual.queue_free()
        return

    var head := visual._find_head_mesh(visual.rigged_skeleton) as MeshInstance3D
    if head == null or head.mesh == null or head.skin == null:
        push_error("QUATERNIUS HEAD PREVIEW FAILED: authored head missing for " + str(variant.label))
        failures += 1
        visual.queue_free()
        return

    var mesh_nodes: Array[MeshInstance3D] = []
    _collect_meshes(visual.rigged_skeleton, mesh_nodes)
    for mesh_node in mesh_nodes:
        mesh_node.visible = mesh_node == head

    var slot_x := (float(slot) - 2.5) * 1.48 if body_group == 0 else (float(slot - 6) - 1.5) * 1.48
    visual.position = Vector3(slot_x, 0.0, 0.0)
    visual.scale *= 1.22
    var bounds := head.get_aabb()
    var head_center := head.global_transform * bounds.get_center()
    visual.position.y += row_y - head_center.y

    var caption := Label3D.new()
    caption.text = str(variant.label)
    caption.font_size = 24
    caption.pixel_size = 0.0035
    caption.modulate = Color("#17212b")
    caption.outline_size = 3
    caption.outline_modulate = Color("#e6edf2")
    caption.rotation.y = PI
    caption.position = Vector3(slot_x, row_y - 0.62, -0.15)
    preview_world.add_child(caption)
    visuals.append(visual as Node3D)

func _collect_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        output.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect_meshes(child, output)
