extends Node
class_name TarkamMatchManager

signal score_changed(home_score: int, away_score: int)
signal clock_changed(seconds_remaining: int)
signal match_finished(home_score: int, away_score: int)
signal period_changed(period_number: int)

@export var half_duration_seconds: int = 300

var home_score := 0
var away_score := 0
var period := 1
var seconds_remaining := 300
var running := false
var finished := false

func start_match() -> void:
    home_score = 0
    away_score = 0
    period = 1
    seconds_remaining = half_duration_seconds
    finished = false
    running = true
    score_changed.emit(home_score, away_score)
    clock_changed.emit(seconds_remaining)
    period_changed.emit(period)

func add_goal(home_team: bool) -> void:
    if finished:
        return
    if home_team:
        home_score += 1
    else:
        away_score += 1
    score_changed.emit(home_score, away_score)

func _process(delta: float) -> void:
    if not running or finished:
        return

    seconds_remaining = maxi(0, seconds_remaining - int(ceil(delta)))
    clock_changed.emit(seconds_remaining)

    if seconds_remaining == 0:
        if period == 1:
            period = 2
            seconds_remaining = half_duration_seconds
            period_changed.emit(period)
            clock_changed.emit(seconds_remaining)
        else:
            finished = true
            running = false
            match_finished.emit(home_score, away_score)
