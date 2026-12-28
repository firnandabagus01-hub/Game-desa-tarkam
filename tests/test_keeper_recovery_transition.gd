extends SceneTree

const DRIVER_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")

class VisualStub extends Node3D:
    var authored_clips: Array[String] = []
    var locomotion_calls := 0

    func play_authored_action(clip_name: String, _duration: float) -> bool:
        authored_clips.append(clip_name)
        return true

    func set_action_pose(_action_id: int, _progress: float) -> void:
        pass

    func set_locomotion(_speed: float, _state: String = "") -> void:
        locomotion_calls += 1

    func set_motion_intensity(_amount: float) -> void:
        pass

    func set_movement_context(_velocity: Vector3, _facing: Vector3, _sprinting: bool, _has_ball: bool) -> void:
        pass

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
    var visual := VisualStub.new()
    root.add_child(driver)
    root.add_child(visual)
    driver.set_visual(visual)

    for action in [TarkamAnimationDriver.Motion.KEEPER_CATCH, TarkamAnimationDriver.Motion.KEEPER_DIVE, TarkamAnimationDriver.Motion.KEEPER_PARRY_LEFT, TarkamAnimationDriver.Motion.KEEPER_PARRY_RIGHT]:
        visual.authored_clips.clear()
        driver.play_action(action, 0.08)
        var locomotion_before_action := visual.locomotion_calls
        await create_timer(0.04).timeout
        if action in [TarkamAnimationDriver.Motion.KEEPER_PARRY_LEFT, TarkamAnimationDriver.Motion.KEEPER_PARRY_RIGHT]:
            if not _expect(visual.locomotion_calls == locomotion_before_action,
                    "Directional parry must remain an active authored action without falling back to locomotion."):
                return
        var expected_clip := "Keeper_Parry_Left" if action == TarkamAnimationDriver.Motion.KEEPER_PARRY_LEFT else ("Keeper_Parry_Right" if action == TarkamAnimationDriver.Motion.KEEPER_PARRY_RIGHT else "Goalkeeper_Save_01")
        if not _expect(visual.authored_clips.has(expected_clip), "Keeper action must start its approved authored save/parry clip: " + expected_clip):
            return
        await create_timer(0.14).timeout
        if not _expect(driver.motion == TarkamAnimationDriver.Motion.RECOVER, "Keeper save must enter authored recovery after its save window."):
            return
        if not _expect(is_equal_approx(driver.action_duration, 0.48), "Keeper recovery window must remain long enough for the GetUp clip."):
            return
        if not _expect(visual.authored_clips.has("GetUp"), "Keeper recovery must start the authored KinemIQ GetUp clip."):
            return
        await create_timer(0.54).timeout
        if not _expect(driver.motion == TarkamAnimationDriver.Motion.IDLE, "Keeper must return to locomotion after recovery completes."):
            return
        if not _expect(visual.locomotion_calls > 0, "Locomotion must resume after keeper recovery."):
            return

    driver.queue_free()
    visual.queue_free()
    print("KEEPER SAVE AND AUTHORED GETUP RECOVERY PASS")
    quit(0)
