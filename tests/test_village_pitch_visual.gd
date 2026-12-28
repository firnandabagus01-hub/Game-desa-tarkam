extends SceneTree

const ENVIRONMENT_SCRIPT = preload("res://scripts/tarkam/world/village_environment.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var environment = ENVIRONMENT_SCRIPT.new()
    environment.build_on_ready = false
    environment.include_spectators = false
    environment.include_village_props = false
    root.add_child(environment)
    environment.build_environment()
    await process_frame

    var pitch := environment.get_node_or_null("PackedEarthPitch") as MeshInstance3D
    if pitch == null or pitch.mesh == null:
        failures.append("Playable packed-earth pitch mesh is missing.")
    else:
        var material := pitch.material_override as StandardMaterial3D
        if material == null or material.albedo_texture == null:
            failures.append("Playable pitch does not have its authored earth texture.")
        else:
            var texture_image := (material.albedo_texture as Texture2D).get_image()
            if texture_image == null or texture_image.is_empty():
                failures.append("Playable pitch earth texture cannot be read.")
            else:
                var sample := texture_image.get_pixel(texture_image.get_width() / 2, texture_image.get_height() / 2)
                if not (sample.r > sample.g and sample.g > sample.b):
                    failures.append("Playable pitch texture is not earth-brown; possible green-grass regression.")
                print("PITCH TEXTURE SAMPLE: ", sample)

    var earth_base := environment.get_node_or_null("PackedEarthBase") as MeshInstance3D
    if earth_base == null or not (earth_base.mesh is BoxMesh):
        failures.append("Solid packed-earth fallback underlay is missing.")
    else:
        var base_material := earth_base.material_override as StandardMaterial3D
        if base_material == null or not (base_material.albedo_color.r > base_material.albedo_color.g and base_material.albedo_color.g > base_material.albedo_color.b):
            failures.append("Solid packed-earth fallback underlay is not brown.")

    var village_ground := environment.get_node_or_null("VillageGround") as MeshInstance3D
    if village_ground == null:
        failures.append("Village ground base is missing.")
    else:
        var ground_material := village_ground.material_override as StandardMaterial3D
        if ground_material == null:
            failures.append("Village ground material is missing.")
        else:
            var ground_color := ground_material.albedo_color
            if not (ground_color.r > ground_color.g and ground_color.g > ground_color.b):
                failures.append("Village ground base is no longer a brown earth/sand color.")

    # The four green slabs must remain outside the 24 x 42 m playable pitch.
    var grass_names := ["GrassAreaWest", "GrassAreaEast", "GrassAreaNorth", "GrassAreaSouth"]
    for grass_name in grass_names:
        var grass := environment.get_node_or_null(grass_name) as MeshInstance3D
        if grass == null or not (grass.mesh is BoxMesh):
            failures.append("Surrounding grass slab is missing or malformed: " + grass_name)
            continue
        var size: Vector3 = (grass.mesh as BoxMesh).size
        var center := grass.position
        var overlaps_pitch := (
            center.x + size.x * 0.5 > -12.0
            and center.x - size.x * 0.5 < 12.0
            and center.z + size.z * 0.5 > -21.0
            and center.z - size.z * 0.5 < 21.0
        )
        if overlaps_pitch:
            failures.append("Green grass slab overlaps the playable dirt pitch: " + grass_name)

    for required_marking in ["TouchlineNorth_DugGroove", "TouchlineSouth_DugGroove", "HalfwayLine_DugGroove", "CenterCircle_00_DugGroove", "PenaltyWestFront_DugGroove", "PenaltyEastFront_DugGroove"]:
        if environment.get_node_or_null(required_marking) == null:
            failures.append("Village pitch marking is missing: " + required_marking)

    var bamboo_posts := 0
    var bamboo_crossbars := 0
    for child in environment.get_children():
        if str(child.name).begins_with("BambooGoalPost"):
            bamboo_posts += 1
        elif str(child.name).begins_with("BambooCrossbar"):
            bamboo_crossbars += 1
    if bamboo_posts < 4 or bamboo_crossbars < 2:
        failures.append("Both hand-built village bamboo goals must have complete posts and crossbars.")

    var tree_backdrop := environment.get_node_or_null("VillageTreeBackdrop") as Node3D
    if tree_backdrop == null or tree_backdrop.get_child_count() < 26:
        failures.append("Dense village tree backdrop is missing or too sparse.")
    elif tree_backdrop != null:
        if tree_backdrop.get_child_count() < 30:
            failures.append("Village tree line must frame both touchlines and both ends of the pitch.")
        for tree in tree_backdrop.get_children():
            var tree_node := tree as Node3D
            var tree_position := tree_node.position
            if absf(tree_position.x) <= 16.0 and absf(tree_position.z) <= 23.0:
                failures.append("Village tree intrudes into the playable pitch: " + tree.name)
            if tree_node.get_node_or_null("BroadleafTrunk") == null or tree_node.get_node_or_null("LeafCrown") == null:
                failures.append("Village broadleaf tree is missing its trunk or main canopy: " + tree.name)
            var foliage_clusters := 0
            for foliage in tree_node.get_children():
                if str(foliage.name).begins_with("LeafCluster_") or str(foliage.name).begins_with("OuterCanopy_"):
                    foliage_clusters += 1
            if foliage_clusters < 8:
                failures.append("Village tree canopy is too sparse: " + tree.name)

    environment.queue_free()
    await process_frame

    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return

    print("PASS: playable pitch keeps its brown packed-earth texture and all green grass slabs stay outside the field.")
    quit(0)
