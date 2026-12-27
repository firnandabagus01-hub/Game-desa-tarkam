extends SceneTree

const DRIVER_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")

class VisualStub extends Node3D:
    var authored_clips: Array[String] = []

    func play_authored_action(clip_name: String, _duration: float) -> bool:
        authored_clips.append(clip_name)
        return true

    func set_action_pose(_action_id: int, _progress: float) -> void:
        pass

    func set_locomotion(_speed: float, _state: String = "") -> void:
        pass

    func set_motion_intensity(_amount: float) -> void:
        pass

    func set_movement_context(_velocity: Vector3, _facing: Vector3, _sprinting: bool, _has_ball: bool) -> void:
        pass

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("KEEPER THROW ACTION TEST FAILED: " + message)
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

    var contacts: Array[int] = []
    driver.action_contact.connect(func(action: int) -> void:
        contacts.append(action)
    )
    driver.play_action(TarkamAnimationDriver.Motion.KEEPER_THROW, 0.20, 0.08)
    await create_timer(0.05).timeout
    if not _expect(
            visual.authored_clips.count("Keeper_Overhand_Throw") == 1,
            "Keeper throw state must start the dedicated KinemIQ authored clip exactly once."):
        return
    await create_timer(0.07).timeout
    if not _expect(
            contacts.size() == 1 and contacts[0] == TarkamAnimationDriver.Motion.KEEPER_THROW,
            "Keeper ball release marker must emit exactly one KEEPER_THROW contact event."):
        return
    await create_timer(0.14).timeout
    if not _expect(
            driver.motion == TarkamAnimationDriver.Motion.IDLE,
            "Keeper throw action must return to idle after its action window."):
        return

    driver.queue_free()
    visual.queue_free()
    print("KEEPER AUTHORED THROW ACTION AND RELEASE MARKER PASS")
    quit(0)
