extends RefCounted

const MIN_SPEED_FACTOR := 0.55
const MAX_SPEED_FACTOR := 1.35
const VELOCITY_INFLUENCE := 0.35


static func estimate_arrival_time(
        distance: float,
        horizontal_velocity: Vector3,
        target_direction: Vector3,
        base_speed: float
    ) -> float:
    if distance <= 0.001:
        return 0.0
    var safe_base_speed := maxf(base_speed, 0.1)
    var direction := Vector3(target_direction.x, 0.0, target_direction.z)
    if direction.length_squared() <= 0.0001:
        return distance / safe_base_speed
    direction = direction.normalized()
    var velocity := Vector3(horizontal_velocity.x, 0.0, horizontal_velocity.z)
    var closing_speed := velocity.dot(direction)
    var effective_speed := safe_base_speed + clampf(
        closing_speed,
        -safe_base_speed * 0.65,
        safe_base_speed * 0.65
    ) * VELOCITY_INFLUENCE
    effective_speed = clampf(
        effective_speed,
        safe_base_speed * MIN_SPEED_FACTOR,
        safe_base_speed * MAX_SPEED_FACTOR
    )
    return distance / effective_speed
