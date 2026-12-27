extends RefCounted

static func get_lane_offset(slot_index: int, slot_count: int, spacing: float = 2.4) -> float:
    if slot_count <= 1:
        return 0.0
    var centered_index := float(slot_index) - float(slot_count - 1) * 0.5
    return centered_index * maxf(spacing, 0.0)
