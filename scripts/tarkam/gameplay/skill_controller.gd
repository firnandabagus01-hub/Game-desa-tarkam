extends Node
class_name TarkamSkillController

signal skill_started(skill_id: String)
signal skill_finished(skill_id: String)
signal skill_failed(reason: String)

const SKILLS := {
    "step_over": {"name": "Step Over", "duration": 0.65, "cooldown": 0.7, "power": 0.0},
    "body_feint": {"name": "Body Feint", "duration": 0.5, "cooldown": 0.55, "power": 0.0},
    "roulette": {"name": "Roulette", "duration": 0.9, "cooldown": 1.0, "power": 0.0},
    "elastico": {"name": "Elastico", "duration": 0.6, "cooldown": 0.8, "power": 0.0},
    "rainbow_flick": {"name": "Rainbow Flick", "duration": 0.8, "cooldown": 1.1, "power": 4.0},
    "heel_flick": {"name": "Heel Flick", "duration": 0.55, "cooldown": 0.7, "power": 2.0},
    "nutmeg": {"name": "Nutmeg", "duration": 0.6, "cooldown": 0.85, "power": 0.0},
    "bicycle_kick": {"name": "Bicycle Kick", "duration": 1.0, "cooldown": 1.3, "power": 7.0},
    "power_shot": {"name": "Power Shot", "duration": 0.75, "cooldown": 1.0, "power": 10.0}
}

var active_skill := ""
var remaining_time := 0.0
var cooldown_time := 0.0
var actor: Node3D
var ball: Node3D
var animation_driver: Node

func configure(player: Node3D, ball_node: Node3D, animation: Node = null):
    actor = player
    ball = ball_node
    animation_driver = animation

func request_skill(skill_id: String) -> bool:
    if not SKILLS.has(skill_id):
        skill_failed.emit("Skill tidak ditemukan.")
        return false
    if cooldown_time > 0.0 or not active_skill.is_empty():
        skill_failed.emit("Pemain masih dalam animasi atau cooldown.")
        return false
    if not is_instance_valid(actor):
        skill_failed.emit("Pemain belum terhubung.")
        return false

    active_skill = skill_id
    remaining_time = float(SKILLS[skill_id]["duration"])
    cooldown_time = float(SKILLS[skill_id]["cooldown"])
    if is_instance_valid(animation_driver):
        if animation_driver.has_method("play_skill"):
            animation_driver.call("play_skill", skill_id, remaining_time)
        elif animation_driver.has_method("play_action"):
            animation_driver.call("play_action", TarkamAnimationDriver.Motion.SKILL, remaining_time)
    _apply_skill_impulse(skill_id)
    skill_started.emit(skill_id)
    return true

func _apply_skill_impulse(skill_id: String):
    if not actor is CharacterBody3D:
        return
    var body := actor as CharacterBody3D
    var forward := -actor.global_transform.basis.z
    var side := actor.global_transform.basis.x
    match skill_id:
        "rainbow_flick", "heel_flick":
            if is_instance_valid(ball) and ball is RigidBody3D:
                (ball as RigidBody3D).apply_central_impulse(Vector3.UP * float(SKILLS[skill_id]["power"]) + forward * 1.5)
        "power_shot", "bicycle_kick":
            if is_instance_valid(ball) and ball is RigidBody3D:
                (ball as RigidBody3D).apply_central_impulse(forward * float(SKILLS[skill_id]["power"]) + Vector3.UP * 1.5)
        "roulette":
            body.velocity += side * 2.0
        "elastico", "body_feint":
            body.velocity += side * 1.5
        "step_over", "nutmeg":
            body.velocity += forward * 1.2

func _process(delta: float):
    if cooldown_time > 0.0:
        cooldown_time = maxf(0.0, cooldown_time - delta)
    if not active_skill.is_empty():
        remaining_time -= delta
        if remaining_time <= 0.0:
            var completed := active_skill
            active_skill = ""
            skill_finished.emit(completed)

func get_skill_list() -> Array:
    return SKILLS.keys()

func get_skill_name(skill_id: String) -> String:
    if not SKILLS.has(skill_id):
        return ""
    return str(SKILLS[skill_id]["name"])
