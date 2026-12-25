extends Node
class_name TarkamAIController

@export var actor_path: NodePath
@export var ball_path: NodePath
@export var support_distance: float = 5.0
@export var chase_speed: float = 3.5

var actor: TarkamPlayerController
var ball: Node3D
var home_position := Vector3.ZERO
var is_goalkeeper := false
var enabled := true

func _ready() -> void:
    actor = get_node_or_null(actor_path) as TarkamPlayerController
    ball = get_node_or_null(ball_path) as Node3D
    if actor != null:
        home_position = actor.global_position

func _physics_process(_delta: float) -> void:
    if not enabled or actor == null or ball == null:
        return

    var target := home_position
    var ball_position := ball.global_position
    var distance_to_ball := actor.global_position.distance_to(ball_position)

    if is_goalkeeper:
        target = Vector3(
            clampf(ball_position.x, -2.7, 2.7),
            home_position.y,
            home_position.z
        )
    elif distance_to_ball < support_distance:
        target = ball_position
    else:
        target = home_position + Vector3(
            clampf(ball_position.x - home_position.x, -2.5, 2.5),
            0,
            clampf(ball_position.z - home_position.z, -3.0, 3.0)
        ) * 0.35

    var offset := target - actor.global_position
    offset.y = 0
    var axis := Vector2(offset.x, offset.z)
    actor.set_move_axis(axis.normalized() if axis.length() > 0.65 else Vector2.ZERO)
    actor.sprinting = distance_to_ball > 5.0 and not is_goalkeeper
