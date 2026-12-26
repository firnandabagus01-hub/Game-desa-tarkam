extends SceneTree

const ANIMATION_DRIVER = preload("res://scripts/tarkam/actors/animation_driver.gd")
const PLAYER_VISUAL = preload("res://scripts/tarkam/actors/player_visual.gd")

class MotionProbe:
    extends Node3D
    var locomotion_speed := -1.0
    var locomotion_state := ""
    var context_velocity := Vector3.ZERO
    var context_facing := Vector3.ZERO
    var context_sprinting := false
    var context_has_ball := false
    var intensity := 0.0

    func set_locomotion(speed: float, state: String = "") -> void:
        locomotion_speed = speed
        locomotion_state = state

    func set_movement_context(velocity: Vector3, facing: Vector3, sprinting: bool, has_ball: bool) -> void:
        context_velocity = velocity
        context_facing = facing
        context_sprinting = sprinting
        context_has_ball = has_ball

    func set_motion_intensity(value: float) -> void:
        intensity = value

    func set_action_pose(_action_id: int, _progress: float) -> void:
        pass


func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var actor := CharacterBody3D.new()
    root.add_child(actor)
    actor.velocity = Vector3(3.5, 0.0, 0.0)

    var probe := MotionProbe.new()
    var driver = ANIMATION_DRIVER.new()
    actor.add_child(driver)
    driver.set_visual(probe)

    driver.set_motion_from_speed(3.5, true, true)
    assert(driver.motion == ANIMATION_DRIVER.Motion.DRIBBLE, "Ball-carry movement must select dribble even when sprint is held.")
    assert(driver.movement_sprinting and driver.movement_has_ball, "Movement intent must preserve sprint and possession context.")

    await process_frame
    assert(probe.locomotion_state == "dribble", "Authored dribble loop must receive the selected movement state.")
    assert(is_equal_approx(probe.locomotion_speed, 3.5), "Animation driver must pass measured speed to the visual.")
    assert(probe.context_sprinting and probe.context_has_ball, "Visual must receive sprint and ball-carry context.")
    assert(probe.context_velocity.x > 3.4, "Visual must receive actual horizontal velocity.")

    var visual = PLAYER_VISUAL.new()
    visual.set_movement_context(Vector3(3.5, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), true, true)
    assert(absf(visual.movement_turn) > 0.9, "Lateral movement must generate a counter-balance response.")
    assert(visual.movement_sprinting and visual.movement_has_ball, "Visual must retain sprint-dribble state.")

    driver.play_action(ANIMATION_DRIVER.Motion.SHOOT, 0.08)
    assert(driver.motion == ANIMATION_DRIVER.Motion.SHOOT, "Football action must temporarily override locomotion.")
    await create_timer(0.14).timeout
    assert(driver.motion == ANIMATION_DRIVER.Motion.IDLE, "Completed football action must release its animation lock.")

    visual.free()
    probe.free()
    actor.free()
    print("PLAYER MOTION CONTEXT PASS")
    quit(0)
