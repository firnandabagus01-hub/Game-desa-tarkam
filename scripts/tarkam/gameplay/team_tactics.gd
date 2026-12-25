extends Node
class_name TarkamTeamTactics

enum Strategy { BALANCED, ATTACK, DEFEND, PRESS }

@export var strategy: Strategy = Strategy.BALANCED
@export var team_is_home := true

var formation_positions := [
    Vector3(0, 0, 0),
    Vector3(-5, 0, -7),
    Vector3(5, 0, -7),
    Vector3(-3, 0, -13),
    Vector3(3, 0, -13)
]

func get_position_for_player(index: int, ball_position: Vector3) -> Vector3:
    if index < 0 or index >= formation_positions.size():
        return Vector3.ZERO
    var target: Vector3 = formation_positions[index]
    if not team_is_home:
        target.z = -target.z
        target.x = -target.x
    match strategy:
        Strategy.ATTACK:
            target.z += 3.0 if team_is_home else -3.0
        Strategy.DEFEND:
            target.z -= 3.0 if team_is_home else -3.0
        Strategy.PRESS:
            target = target.lerp(ball_position, 0.25)
        Strategy.BALANCED:
            target = target.lerp(ball_position, 0.10)
    return target

func set_strategy(value: Strategy):
    strategy = value

func get_strategy_name() -> String:
    match strategy:
        Strategy.BALANCED: return "Seimbang"
        Strategy.ATTACK: return "Menyerang"
        Strategy.DEFEND: return "Bertahan"
        Strategy.PRESS: return "Tekan lawan"
    return "Seimbang"
