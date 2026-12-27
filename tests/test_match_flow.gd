extends SceneTree

const FLOW_SCRIPT = preload("res://scripts/tarkam/gameplay/match_flow_controller.gd")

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

    for frame in range(30):
        flow._process(1.0 / 60.0)
    if not is_equal_approx(flow.elapsed_seconds, 0.5):
        push_error("TEST FAILED: match clock must preserve half-second frame accumulation")
        quit(1)
        return
    for frame in range(30):
        flow._process(1.0 / 60.0)
    if not is_equal_approx(flow.elapsed_seconds, 1.0):
        push_error("TEST FAILED: sixty 60-FPS frames must advance the match clock by one second")
        quit(1)
        return
    flow._process(11.0)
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

    # A restart pause restores the half but must leave match time stopped.
    flow.pause_match()
    flow.resume_match(false)
    if flow.phase != FLOW_SCRIPT.Phase.FIRST_HALF or flow.clock_running:
        push_error("TEST FAILED: resuming during a restart must keep match clock stopped")
        quit(1)
        return
    # Completing the restart is the only operation that resumes match time.
    if not flow.complete_restart() or not flow.clock_running:
        push_error("TEST FAILED: completed restart must restart the match clock")
        quit(1)
        return

    flow._process(60.0)
    if flow.phase != FLOW_SCRIPT.Phase.HALF_TIME or flow.clock_running:
        push_error("TEST FAILED: first-half timer must enter halftime and stop")
        quit(1)
        return

    if flow.complete_restart() or flow.clock_running:
        push_error("TEST FAILED: restart completion must be rejected during halftime")
        quit(1)
        return

    flow.begin_second_half()
    if flow.phase != FLOW_SCRIPT.Phase.SECOND_HALF or not flow.clock_running:
        push_error("TEST FAILED: begin_second_half must start second half")
        quit(1)
        return

    # The second-half restart follows the same paused-countdown lifecycle.
    flow.pause_match()
    flow.resume_match(false)
    if flow.clock_running or not flow.complete_restart() or not flow.clock_running:
        push_error("TEST FAILED: second-half restart must resume only when completed")
        quit(1)
        return

    flow._process(60.0)
    if flow.phase != FLOW_SCRIPT.Phase.FULL_TIME or flow.clock_running:
        push_error("TEST FAILED: second-half timer must finish match and stop")
        quit(1)
        return

    if flow.complete_restart() or flow.clock_running:
        push_error("TEST FAILED: restart completion must be rejected after full-time")
        quit(1)
        return

    flow.free()
    print("PASS: match flow start, pause/resume, halftime and full-time transitions.")
    quit(0)
