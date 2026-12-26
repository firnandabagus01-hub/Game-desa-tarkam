extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var actor := CharacterBody3D.new()
    root.add_child(actor)

    var visual := TarkamPlayerVisual.new()
    actor.add_child(visual)

    var driver := TarkamAnimationDriver.new()
    actor.add_child(driver)
    driver.set_visual(visual)

    actor.velocity = Vector3(3.0, 0.0, 0.0)
    driver.set_motion_from_speed(3.0, false, false)
    await process_frame

    assert(visual.walk_amount > 0.0, "Controlled locomotion must drive leg and arm stride.")
    assert(absf(visual.movement_turn) > 0.1, "Lateral movement must produce a counter-balance lean.")

    driver.set_motion_from_speed(6.5, true, true)
    assert(driver.motion == TarkamAnimationDriver.Motion.SPRINT, "Sprint state must be selected when sprint input is active.")

    driver.play_action(TarkamAnimationDriver.Motion.SHOOT, 0.08)
    assert(driver.motion == TarkamAnimationDriver.Motion.SHOOT, "Shot action must override locomotion.")
    await create_timer(0.14).timeout
    assert(driver.motion == TarkamAnimationDriver.Motion.IDLE, "Completed action must release back to locomotion.")

    print("PLAYER MOTION REGRESSION PASS")
    quit(0)
