extends CharacterBody3D
class_name TarkamPlayerController

@export var profile: PlayerProfile
@export var shirt_color: Color = Color(0.08, 0.28, 0.92)
@export var age_group: int = PlayerProfile.AgeGroup.ADULT
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.5
@export var acceleration: float = 18.0
@export var gravity: float = 24.0
@export var player_name: String = "Pemain"

var move_axis := Vector2.ZERO
var sprinting := false
var visual: TarkamPlayerVisual

func _ready() -> void:
    if profile != null:
        age_group = int(profile.age_group)
        player_name = profile.player_name

    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    var physical_scale := profile.height_scale() if profile != null else 1.0
    capsule.radius = 0.30 * physical_scale
    capsule.height = 1.65 * physical_scale
    collision.shape = capsule
    collision.position.y = 0.83 * physical_scale
    add_child(collision)

    visual = TarkamPlayerVisual.new()
    visual.configure(age_group, shirt_color)
    if profile != null:
        visual.set_appearance(age_group, shirt_color, Color("#263445"), int(profile.skin_tone), int(profile.hair_style), int(profile.body_variant), int(profile.face_variant))
    else:
        visual.set_appearance(age_group, shirt_color)
    add_child(visual)

func set_move_axis(value: Vector2) -> void:
    move_axis = value.limit_length(1.0)

func _physics_process(delta: float) -> void:
    var direction := Vector3(move_axis.x, 0, move_axis.y)
    if direction.length_squared() > 1.0:
        direction = direction.normalized()

    var max_speed := sprint_speed if sprinting else walk_speed
    var desired := direction * max_speed

    velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)
    if is_on_floor():
        if velocity.y < 0.0:
            velocity.y = 0.0
    else:
        velocity.y = maxf(velocity.y - gravity * delta, -18.0)

    move_and_slide()

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    if visual != null:
        visual.set_locomotion(horizontal_speed)

    if horizontal_speed > 0.2:
        var target_angle := atan2(-velocity.x, -velocity.z)
        rotation.y = lerp_angle(rotation.y, target_angle, minf(delta * 10.0, 1.0))

func kick_ball(ball: RigidBody3D, direction: Vector3,
        power: float = 8.0, lift: float = 0.12) -> void:
    if ball == null:
        return
    var shot_direction := direction.normalized()
    shot_direction.y = lift
    ball.apply_central_impulse(shot_direction.normalized() * power)
