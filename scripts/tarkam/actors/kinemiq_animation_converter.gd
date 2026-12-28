extends RefCounted
class_name TarkamKinemIQAnimationConverter

# Converts standalone KinemIQ Node3D transform tracks into Skeleton3D bone
# tracks on the SAME source rig. This is not cross-skeleton retargeting.
static func to_skeleton_tracks(source: Animation, skeleton_path: NodePath,
        valid_bones: Dictionary) -> Animation:
    if source == null:
        return null

    var converted := Animation.new()
    converted.length = source.length
    converted.step = source.step
    converted.loop_mode = source.loop_mode

    for source_index in range(source.get_track_count()):
        var source_path := source.track_get_path(source_index)
        if source_path.get_name_count() == 0:
            continue

        var bone_name := str(source_path.get_name(source_path.get_name_count() - 1))
        if not valid_bones.has(_normalize_bone_name(bone_name)):
            continue

        var track_type := source.track_get_type(source_index)
        if track_type not in [
            Animation.TYPE_POSITION_3D,
            Animation.TYPE_ROTATION_3D,
            Animation.TYPE_SCALE_3D
        ]:
            continue

        var target_index := converted.add_track(track_type)
        converted.track_set_path(
            target_index, NodePath("%s:%s" % [str(skeleton_path), bone_name])
        )
        converted.track_set_interpolation_type(
            target_index, source.track_get_interpolation_type(source_index)
        )
        converted.track_set_interpolation_loop_wrap(
            target_index, source.track_get_interpolation_loop_wrap(source_index)
        )
        converted.track_set_enabled(
            target_index, source.track_is_enabled(source_index)
        )

        for key_index in range(source.track_get_key_count(source_index)):
            converted.track_insert_key(
                target_index,
                source.track_get_key_time(source_index, key_index),
                source.track_get_key_value(source_index, key_index)
            )

    return converted

static func _normalize_bone_name(value: String) -> String:
    return value.to_lower().replace(" ", "").replace("_", "").replace("-", "")
