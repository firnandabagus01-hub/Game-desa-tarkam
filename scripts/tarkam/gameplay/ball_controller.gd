extends RigidBody3D
class_name TarkamBallController

@export var maximum_shot_power: float = 16.0
@export var pass_power: float = 6.5

func kick(direction: Vector3, power: float = 9.0, lift: float = 0.15) -> void:
    var impulse_direction := direction.normalized()
    impulse_direction.y = lift
    apply_central_impulse(impulse_direction.normalized() * clampf(power, 0.0, maximum_shot_power))

func pass_to(target: Vector3) -> void:
    var direction := target - global_position
    direction.y = 0
    if direction.length_squared() > 0.01:
        kick(direction, pass_power, 0.06)

func stop_ball() -> void:
    linear_velocity = Vector3.ZERO
    angular_velocity = Vector3.ZERO
