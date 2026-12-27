extends SceneTree

const AUDIO_SCRIPT = preload("res://scripts/tarkam/core/audio_manager.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var manager: Node = AUDIO_SCRIPT.new()
    root.add_child(manager)
    await process_frame

    var expected_cues := {
        "TENDANGAN SUDUT": "corner",
        "TENDANGAN GAWANG": "goal_kick",
        "LEMPARAN KE DALAM": "throw_in"
    }
    var signatures: Dictionary = {}
    for restart_kind in expected_cues:
        var cue: String = manager.restart_cue_name(restart_kind)
        if cue != expected_cues[restart_kind]:
            push_error("TEST FAILED: %s mapped to %s instead of %s" % [restart_kind, cue, expected_cues[restart_kind]])
            manager.queue_free()
            quit(1)
            return
        var settings: Dictionary = manager._cue_settings(cue)
        if settings.is_empty():
            push_error("TEST FAILED: restart cue %s has no sound settings" % cue)
            manager.queue_free()
            quit(1)
            return
        var signature := "%s:%s:%s" % [settings["start_frequency"], settings["end_frequency"], settings["duration"]]
        if signatures.has(signature):
            push_error("TEST FAILED: restart cues must have distinct sound signatures")
            manager.queue_free()
            quit(1)
            return
        signatures[signature] = true
        var stream: AudioStreamWAV = manager._make_tone(
            float(settings["start_frequency"]),
            float(settings["end_frequency"]),
            float(settings["duration"]),
            float(settings["volume"])
        )
        if stream.data.is_empty() or stream.mix_rate != 22050:
            push_error("TEST FAILED: restart cue %s did not generate a valid WAV stream" % cue)
            manager.queue_free()
            quit(1)
            return

    var ambience: AudioStreamWAV = manager._make_crowd_ambience()
    if ambience.data.is_empty() or ambience.loop_mode != AudioStreamWAV.LOOP_FORWARD:
        push_error("TEST FAILED: village ambience must generate a looping WAV stream")
        manager.queue_free()
        quit(1)
        return

    manager.set_master_volume(0.0)
    if not is_equal_approx(float(manager.master_volume), 0.0):
        push_error("TEST FAILED: audio volume did not clamp to silence")
        manager.queue_free()
        quit(1)
        return
    manager.set_master_volume(1.0)
    if not is_equal_approx(float(manager.master_volume), 1.0):
        push_error("TEST FAILED: audio volume did not accept full level")
        manager.queue_free()
        quit(1)
        return

    # Audio output is intentionally disabled in CI headless mode; routing must remain safe.
    manager.play_restart_cue("TENDANGAN SUDUT")
    manager.play_restart_cue("TENDANGAN GAWANG")
    manager.play_restart_cue("LEMPARAN KE DALAM")
    manager.queue_free()
    print("PASS: corner, goal-kick and throw-in audio cues have distinct WAV signatures and safe headless routing.")
    quit(0)
