extends Node
class_name TarkamMatchRules

signal goal_scored(home_team: bool)
signal ball_out(side: String)
signal restart_awarded(restart_type: String)

@export var pitch_half_length := 25.0
@export var pitch_half_width := 15.0
@export var goal_half_width := 3.5

var last_touch_home := true
var match_active := false

func start_rules():
    match_active = true

func stop_rules():
    match_active = false

func record_touch(by_home_team: bool):
    last_touch_home = by_home_team

func check_ball_position(ball_position: Vector3):
    if not match_active:
        return
    if absf(ball_position.x) > pitch_half_width:
        ball_out.emit("SIDELINE")
        restart_awarded.emit("THROW_IN")
        return
    if absf(ball_position.z) > pitch_half_length:
        if absf(ball_position.x) <= goal_half_width and ball_position.y < 3.0:
            var scored_by_home := ball_position.z < 0.0
            goal_scored.emit(scored_by_home)
        else:
            ball_out.emit("GOAL_LINE")
            restart_awarded.emit("CORNER_OR_GOAL_KICK")

func award_restart(restart_type: String):
    restart_awarded.emit(restart_type)
