extends SceneTree

const FLOW_SCRIPT = preload("res://scripts/tarkam/gameplay/match_flow_controller.gd")
const MATCH_MANAGER = preload("res://scripts/tarkam/gameplay/match_manager.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var flow: Variant = FLOW_SCRIPT.new()
    root.add_child(flow)
    flow.half_duration_minutes = 1

    flow.start_match()
    if flow.phase != FLOW_SCRIPT.Phase.FIRST_HALF or not flow.clock_running:
        push_error("TEST FAILED: start_match must start first half and clock")
        quit(1)
        return

    flow._process(12.0)
    var before_pause: float = float(flow.elapsed_seconds)
    flow.pause_match()
    if flow.phase != FLOW_SCRIPT.Phase.PAUSED or flow.clock_running:
        push_error("TEST FAILED: pause must stop match clock")
        quit(1)
        return
    flow._process(20.0)
    if not is_equal_approx(flow.elapsed_seconds, before_pause):
        push_error("TEST FAILED: elapsed time advanced while paused")
        quit(1)
        return

    flow.resume_match()
    if flow.phase != FLOW_SCRIPT.Phase.FIRST_HALF or not flow.clock_running:
        push_error("TEST FAILED: resume must restore the current half")
        quit(1)
        return

    flow._process(60.0)
    if flow.phase != FLOW_SCRIPT.Phase.HALF_TIME or flow.clock_running:
        push_error("TEST FAILED: first-half timer must enter halftime and stop")
        quit(1)
        return

    flow.begin_second_half()
    if flow.phase != FLOW_SCRIPT.Phase.SECOND_HALF or not flow.clock_running:
        push_error("TEST FAILED: begin_second_half must start second half")
        quit(1)
        return

    flow._process(60.0)
    if flow.phase != FLOW_SCRIPT.Phase.FULL_TIME or flow.clock_running:
        push_error("TEST FAILED: second-half timer must finish match and stop")
        quit(1)
        return

    flow.free()

    # The production match manager must accumulate fractional frame time.
    # Rounding each 1/60-second frame upward would finish a five-minute half
    # in only a few seconds on a typical 60 FPS device.
    var manager = MATCH_MANAGER.new()
    root.add_child(manager)
    manager.half_duration_seconds = 120
    manager.start_match()
    for frame in range(30):
        manager._process(1.0 / 60.0)
    if manager.seconds_remaining != 120:
        push_error("TEST FAILED: match clock must not lose a whole second after only half a second of frames")
        quit(1)
        return
    for frame in range(30):
        manager._process(1.0 / 60.0)
    if manager.seconds_remaining != 119:
        push_error("TEST FAILED: sixty 60-FPS frames must advance the match clock by exactly one second")
        quit(1)
        return
    for frame in range(60 * 119):
        manager._process(1.0 / 60.0)
    if manager.period != 2 or manager.seconds_remaining != 120 or manager.finished:
        push_error("TEST FAILED: accumulated first-half time must transition cleanly to halftime")
        quit(1)
        return
    for frame in range(60 * 120):
        manager._process(1.0 / 60.0)
    if not manager.finished or manager.running:
        push_error("TEST FAILED: accumulated second-half time must finish the match")
        quit(1)
        return
    manager.free()

    print("PASS: match flow lifecycle and frame-rate-independent match clock.")
    quit(0)
