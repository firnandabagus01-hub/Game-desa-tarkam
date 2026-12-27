extends SceneTree

const DRIVER_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KEEPER RECOVERY TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var driver: TarkamAnimationDriver = DRIVER_SCRIPT.new()
    root.add_child(driver)
    for action in [TarkamAnimationDriver.Motion.KEEPER_CATCH, TarkamAnimationDriver.Motion.KEEPER_DIVE]:
        driver.play_action(action, 0.08)
        await create_timer(0.14).timeout
        if not _expect(driver.motion == TarkamAnimationDriver.Motion.RECOVER, "Keeper save must enter authored recovery after its save window."):
            return
        if not _expect(is_equal_approx(driver.action_duration, 0.48), "Keeper recovery window must remain long enough for the GetUp clip."):
            return
        await create_timer(0.54).timeout
        if not _expect(driver.motion == TarkamAnimationDriver.Motion.IDLE, "Keeper must return to locomotion after recovery completes."):
            return
    driver.queue_free()
    print("KEEPER SAVE RECOVERY TRANSITION PASS")
    quit(0)
