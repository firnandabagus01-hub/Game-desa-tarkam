extends Node
class_name TarkamGoalkeeperController

@export var goalkeeper: CharacterBody3D
@export var ball: Node3D
@export var goal_center := Vector3.ZERO
@export var goal_width := 7.0
@export var move_speed := 4.0
@export var dive_distance := 2.0
@export var gravity := 18.0

var home_offset := Vector3(0, 0, 2.0)
var dive_cooldown := 0.0

func _physics_process(delta: float):
    if not is_instance_valid(goalkeeper) or not is_instance_valid(ball):
        return
    dive_cooldown = maxf(0.0, dive_cooldown - delta)
    if goalkeeper.is_on_floor():
        if goalkeeper.velocity.y < 0.0:
            goalkeeper.velocity.y = 0.0
    else:
        goalkeeper.velocity.y -= gravity * delta

    var target := goal_center + home_offset
    target.x = clampf(ball.global_position.x, goal_center.x - goal_width * 0.45, goal_center.x + goal_width * 0.45)
    target.y = goalkeeper.global_position.y
    target.z = goal_center.z + home_offset.z

    var distance := goalkeeper.global_position.distance_to(target)
    if distance > 0.15:
        var direction := (target - goalkeeper.global_position).normalized()
        goalkeeper.velocity.x = direction.x * move_speed
        goalkeeper.velocity.z = direction.z * move_speed
    else:
        goalkeeper.velocity.x = move_toward(goalkeeper.velocity.x, 0.0, move_speed * delta)
        goalkeeper.velocity.z = move_toward(goalkeeper.velocity.z, 0.0, move_speed * delta)

    goalkeeper.move_and_slide()
    _try_dive()

func _try_dive():
    if dive_cooldown > 0.0:
        return
    if ball.global_position.distance_to(goalkeeper.global_position) > dive_distance:
        return
    if ball.global_position.y < 0.2:
        return
    var side := signf(ball.global_position.x - goalkeeper.global_position.x)
    goalkeeper.velocity.x += side * 5.0
    goalkeeper.velocity.y = 2.0
    dive_cooldown = 1.2
