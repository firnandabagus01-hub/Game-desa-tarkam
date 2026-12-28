extends SceneTree

const COMMENTARY_SCRIPT = preload("res://scripts/tarkam/core/commentary_manager.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var manager = COMMENTARY_SCRIPT.new()
    root.add_child(manager)
    await process_frame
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
    print("PASS: commentary covers match events, ignores unknown events, and prevents repeated lines.")
    quit(0)
