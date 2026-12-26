extends Node
class_name TarkamAnimationDriver

enum Motion { IDLE, WALK, RUN, SPRINT, DRIBBLE, PASS, SHOOT, TACKLE, SKILL, FALL, RECOVER }

@export var visual_path: NodePath
@export var movement_speed_walk := 2.0
@export var movement_speed_run := 4.0
@export var movement_speed_sprint := 6.0
@export var blend_speed := 8.0

var visual: Node3D
var motion: Motion = Motion.IDLE
var blend_amount := 0.0
var motion_time := 0.0
var action_time := 0.0
var action_duration := 0.35
var action_motion: Motion = Motion.IDLE
var skill_variant := 0

func _ready():
    if not visual_path.is_empty():
        visual = get_node_or_null(visual_path) as Node3D

func set_visual(node: Node3D):
    visual = node

func set_motion_from_speed(speed: float, has_ball: bool, sprinting: bool):
    if motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER]:
        return
    if speed < 0.15:
        motion = Motion.IDLE
    elif sprinting:
        motion = Motion.SPRINT
    elif has_ball:
        motion = Motion.DRIBBLE
    elif speed < movement_speed_walk:
        motion = Motion.WALK
    else:
        motion = Motion.RUN

func play_action(action: Motion, duration := 0.4):
    action_motion = action
    motion = action
    action_duration = maxf(duration, 0.05)
    action_time = 0.0

func play_skill(skill_id: String, duration: float) -> void:
    var variants := {
        "step_over": 0, "body_feint": 1, "roulette": 2,
        "elastico": 3, "rainbow_flick": 4, "heel_flick": 5,
        "nutmeg": 6, "bicycle_kick": 7, "power_shot": 8
    }
    skill_variant = int(variants.get(skill_id, 0))
    play_action(Motion.SKILL, duration)

func _process(delta: float):
    motion_time += delta
    if motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER]:
        action_time += delta
        if action_time >= action_duration:
            motion = Motion.IDLE
    var target_blend = 0.0 if motion == Motion.IDLE else 1.0
    blend_amount = move_toward(blend_amount, target_blend, blend_speed * delta)
    if is_instance_valid(visual):
        var actor := get_parent() as CharacterBody3D
        if actor != null:
            var horizontal_velocity := Vector3(actor.velocity.x, 0.0, actor.velocity.z)
            if visual.has_method("set_locomotion"):
                visual.call("set_locomotion", horizontal_velocity.length())
            if visual.has_method("set_movement_context"):
                visual.call(
                    "set_movement_context",
                    horizontal_velocity,
                    -actor.global_transform.basis.z,
                    motion == Motion.SPRINT,
                    motion == Motion.DRIBBLE
                )
        _animate_visual(delta)
        if visual.has_method("set_action_pose"):
            var action_progress := clampf(action_time / action_duration, 0.0, 1.0) if motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER] else 0.0
            if motion == Motion.SKILL and visual.has_method("set_skill_pose"):
                visual.call("set_skill_pose", skill_variant, action_progress)
            else:
                visual.call("set_action_pose", int(motion) if action_progress > 0.0 else -1, action_progress)

func _animate_visual(_delta: float):
    var bob := 0.0
    var sway := 0.0
    match motion:
        Motion.WALK:
            bob = 0.018
            sway = 0.045
        Motion.RUN, Motion.DRIBBLE:
            bob = 0.026
            sway = 0.065
        Motion.SPRINT:
            bob = 0.035
            sway = 0.085
        Motion.SKILL:
            sway = 0.10
        Motion.SHOOT, Motion.PASS:
            sway = 0.075
        Motion.TACKLE, Motion.FALL:
            sway = 0.12
    visual.position.y = minf(bob * absf(sin(motion_time * 9.0)) * blend_amount, 0.035)
    visual.rotation.z = sin(motion_time * 5.5) * sway * blend_amount
