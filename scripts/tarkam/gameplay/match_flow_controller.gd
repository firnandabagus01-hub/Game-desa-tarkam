extends Node
class_name TarkamMatchFlowController

signal phase_changed(phase: String)
signal match_finished(home_score: int, away_score: int)
signal kickoff_requested()

enum Phase { PRE_MATCH, FIRST_HALF, HALF_TIME, SECOND_HALF, FULL_TIME, PAUSED }

@export_range(1, 15) var half_duration_minutes := 5

var phase: Phase = Phase.PRE_MATCH
var elapsed_seconds := 0.0
var home_score := 0
var away_score := 0
var clock_running := false

func start_match():
    home_score = 0
    away_score = 0
    elapsed_seconds = 0.0
    _set_phase(Phase.FIRST_HALF)
    clock_running = true
    kickoff_requested.emit()

func pause_match():
    if phase in [Phase.FIRST_HALF, Phase.SECOND_HALF]:
        clock_running = false
        _set_phase(Phase.PAUSED)

func resume_match(run_clock: bool = true):
    if phase == Phase.PAUSED:
        # Restarts may still be counting down after a pause. Restore the half
        # without advancing match time until the restart whistle is complete.
        clock_running = run_clock
        phase = Phase.FIRST_HALF if elapsed_seconds < _half_seconds() else Phase.SECOND_HALF
        phase_changed.emit(_phase_name())

func complete_restart() -> bool:
    if phase not in [Phase.FIRST_HALF, Phase.SECOND_HALF]:
        return false
    clock_running = true
    return true

func register_goal(is_home_team: bool):
    if phase not in [Phase.FIRST_HALF, Phase.SECOND_HALF]:
        return
    if is_home_team:
        home_score += 1
    else:
        away_score += 1

func _process(delta: float):
    if not clock_running:
        return
    elapsed_seconds += delta
    if elapsed_seconds >= _half_seconds() and phase == Phase.FIRST_HALF:
        clock_running = false
        _set_phase(Phase.HALF_TIME)
    elif elapsed_seconds >= _half_seconds() * 2.0 and phase == Phase.SECOND_HALF:
        clock_running = false
        _set_phase(Phase.FULL_TIME)
        match_finished.emit(home_score, away_score)

func begin_second_half():
    if phase != Phase.HALF_TIME:
        return
    _set_phase(Phase.SECOND_HALF)
    clock_running = true
    kickoff_requested.emit()

func _half_seconds() -> float:
    return float(half_duration_minutes) * 60.0

func _set_phase(next_phase: Phase):
    phase = next_phase
    phase_changed.emit(_phase_name())

func _phase_name() -> String:
    match phase:
        Phase.PRE_MATCH: return "PRE_MATCH"
        Phase.FIRST_HALF: return "FIRST_HALF"
        Phase.HALF_TIME: return "HALF_TIME"
        Phase.SECOND_HALF: return "SECOND_HALF"
        Phase.FULL_TIME: return "FULL_TIME"
        Phase.PAUSED: return "PAUSED"
    return "UNKNOWN"

func get_clock_text() -> String:
    var seconds := int(elapsed_seconds)
    return "%02d:%02d" % [seconds / 60, seconds % 60]
