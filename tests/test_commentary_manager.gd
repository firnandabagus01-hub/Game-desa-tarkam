extends SceneTree

const COMMENTARY_SCRIPT = preload("res://scripts/tarkam/core/commentary_manager.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var manager = COMMENTARY_SCRIPT.new()
    root.add_child(manager)
    await process_frame
    var announced: Array[String] = []
    manager.line_announced.connect(func(line: String, category: String) -> void:
        announced.append(category)
    )
    var required_events := [
        "kickoff", "pass", "through_pass", "lofted_pass", "clearance",
        "shot", "tackle", "skill", "goal", "corner", "goal_kick",
        "throw_in", "halftime", "second_half", "full_time"
    ]
    for event_name in required_events:
        var line: String = manager.announce_event(event_name, true)
        if line.is_empty():
            push_error("TEST FAILED: commentary event %s did not produce a line" % event_name)
            manager.queue_free()
            quit(1)
            return
    if announced.size() != required_events.size():
        push_error("TEST FAILED: each accepted event must emit exactly one commentary signal")
        manager.queue_free()
        quit(1)
        return
    for i in range(required_events.size()):
        if announced[i] != required_events[i]:
            push_error("TEST FAILED: commentary signal category mismatch at event %s" % required_events[i])
            manager.queue_free()
            quit(1)
            return
    if manager.announce_event("unknown_event", true) != "":
        push_error("TEST FAILED: unknown commentary events must be ignored")
        manager.queue_free()
        quit(1)
        return
    if manager.announce_event("goal", true) != "":
        push_error("TEST FAILED: repeated goal commentary bypassed its event cooldown")
        manager.queue_free()
        quit(1)
        return
    manager.queue_free()

    var cooldown_manager = COMMENTARY_SCRIPT.new()
    root.add_child(cooldown_manager)
    await process_frame
    if cooldown_manager.announce_event("kickoff", true).is_empty():
        push_error("TEST FAILED: urgent kickoff commentary was not accepted")
        cooldown_manager.queue_free()
        quit(1)
        return
    if cooldown_manager.announce_event("pass", false) != "":
        push_error("TEST FAILED: normal commentary bypassed the global cooldown")
        cooldown_manager.queue_free()
        quit(1)
        return
    if cooldown_manager.announce_event("pass", true).is_empty():
        push_error("TEST FAILED: urgent commentary should bypass only the global cooldown")
        cooldown_manager.queue_free()
        quit(1)
        return
    cooldown_manager.queue_free()
    print("PASS: commentary event coverage, signal delivery, unknown-event filtering, and cooldown rules.")
    quit(0)
