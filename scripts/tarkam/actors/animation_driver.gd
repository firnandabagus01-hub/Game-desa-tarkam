extends Node
class_name TarkamAnimationDriver

enum Motion { IDLE, WALK, RUN, SPRINT, DRIBBLE, PASS, SHOOT, TACKLE, SKILL, FALL, RECOVER, HEADER, KEEPER_CATCH, KEEPER_DIVE, KEEPER_THROW, THROW_IN, KEEPER_PARRY_LEFT, KEEPER_PARRY_RIGHT, SOMERSAULT }

signal action_contact(action: int)

@export var visual_path: NodePath
@export var movement_speed_walk := 2.0
@export var movement_speed_run := 4.0
@export var movement_speed_sprint := 6.0
@export var blend_speed := 8.0

var visual: Node3D
var motion: Motion = Motion.IDLE
var blend_amount := 0.0
var motion_time := 0.0
var movement_speed := 0.0
var movement_sprinting := false
var movement_has_ball := false
var action_time := 0.0
var action_duration := 0.35
var action_contact_time := -1.0
var action_contact_fired := false
var action_motion: Motion = Motion.IDLE
var authored_action_motion: Motion = Motion.IDLE
var authored_action_started := false
var authored_action_visual_id := 0
var skill_variant := 0

func _ready():
    if not visual_path.is_empty():
        visual = get_node_or_null(visual_path) as Node3D

func set_visual(node: Node3D):
    visual = node

func set_motion_from_speed(speed: float, has_ball: bool, sprinting: bool):
    movement_speed = maxf(0.0, speed)
    movement_has_ball = has_ball
    movement_sprinting = sprinting
    if motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER, Motion.HEADER, Motion.KEEPER_CATCH, Motion.KEEPER_DIVE, Motion.KEEPER_THROW, Motion.THROW_IN, Motion.KEEPER_PARRY_LEFT, Motion.KEEPER_PARRY_RIGHT, Motion.SOMERSAULT]:
        return
    if speed < 0.15:
        motion = Motion.IDLE
    elif has_ball:
        motion = Motion.DRIBBLE
    elif sprinting:
        motion = Motion.SPRINT
    elif motion == Motion.WALK:
        motion = Motion.RUN if speed >= movement_speed_walk + 0.2 else Motion.WALK
    elif motion == Motion.RUN:
        motion = Motion.WALK if speed <= movement_speed_walk - 0.2 else Motion.RUN
    elif speed < movement_speed_walk:
        motion = Motion.WALK
    else:
        motion = Motion.RUN

func play_action(action: Motion, duration := 0.4, contact_time := -1.0):
    action_motion = action
    motion = action
    action_duration = maxf(duration, 0.05)
    action_time = 0.0
    action_contact_time = clampf(contact_time, 0.0, action_duration) if contact_time >= 0.0 else -1.0
    action_contact_fired = false

func reset_motion() -> void:
    motion = Motion.IDLE
    action_motion = Motion.IDLE
    movement_speed = 0.0
    movement_sprinting = false
    movement_has_ball = false
    action_time = 0.0
    action_duration = 0.35
    action_contact_time = -1.0
    action_contact_fired = false
    authored_action_motion = Motion.IDLE
    authored_action_started = false
    authored_action_visual_id = 0
    blend_amount = 0.0
    if is_instance_valid(visual):
        if visual.has_method("set_action_pose"):
            visual.call("set_action_pose", -1, 0.0)
        if visual.has_method("set_locomotion"):
            visual.call("set_locomotion", 0.0)
        if visual.has_method("set_motion_intensity"):
            visual.call("set_motion_intensity", 0.0)

func play_skill(skill_id: String, duration: float) -> void:
    var variants := {
        "step_over": 0, "body_feint": 1, "roulette": 2,
        "elastico": 3, "rainbow_flick": 4, "heel_flick": 5,
        "nutmeg": 6, "bicycle_kick": 7, "power_shot": 8
    }
    var normalized_skill_id := skill_id.strip_edges().to_lower().replace("-", "_").replace(" ", "_")
    if not variants.has(normalized_skill_id):
        push_warning("TARKAM SORE: skill sepak bola tidak dikenal: " + skill_id)
        return
    skill_variant = int(variants[normalized_skill_id])
    play_action(Motion.SKILL, duration, duration * 0.42)

func _process(delta: float):
    motion_time += delta
    if motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER, Motion.HEADER, Motion.KEEPER_CATCH, Motion.KEEPER_DIVE, Motion.KEEPER_THROW, Motion.THROW_IN, Motion.KEEPER_PARRY_LEFT, Motion.KEEPER_PARRY_RIGHT, Motion.SOMERSAULT]:
        action_time += delta
        if not action_contact_fired and action_contact_time >= 0.0 and action_time >= action_contact_time:
            action_contact_fired = true
            action_contact.emit(motion)
        if action_time >= action_duration:
            if motion == Motion.FALL:
                motion = Motion.RECOVER
                action_time = 0.0
                action_duration = 0.34
            elif motion in [Motion.KEEPER_CATCH, Motion.KEEPER_DIVE, Motion.KEEPER_PARRY_LEFT, Motion.KEEPER_PARRY_RIGHT]:
                # A save is a two-part action: complete the authored save first,
                # then play the existing GetUp recovery clip before locomotion resumes.
                motion = Motion.RECOVER
                action_time = 0.0
                action_duration = 0.48
            else:
                motion = Motion.IDLE
    var target_blend = 0.0 if motion == Motion.IDLE else 1.0
    blend_amount = move_toward(blend_amount, target_blend, blend_speed * delta)
    if is_instance_valid(visual):
        var actor := get_parent() as CharacterBody3D
        if actor != null and visual.has_method("set_movement_context"):
            var horizontal_velocity := Vector3(actor.velocity.x, 0.0, actor.velocity.z)
            var facing_direction := -actor.transform.basis.z
            if actor.is_inside_tree():
                facing_direction = -actor.global_transform.basis.z
            visual.call(
                "set_movement_context",
                horizontal_velocity,
                facing_direction,
                movement_sprinting,
                movement_has_ball
            )
        # A replacement visual has its own AnimationPlayer/action state. Do not
        # inherit the previous rig's one-shot latch when visuals are swapped.
        var current_visual_id := visual.get_instance_id()
        if authored_action_visual_id != current_visual_id:
            authored_action_visual_id = current_visual_id
            authored_action_motion = Motion.IDLE
            authored_action_started = false
        var action_active := motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER, Motion.HEADER, Motion.KEEPER_CATCH, Motion.KEEPER_DIVE, Motion.KEEPER_THROW, Motion.THROW_IN, Motion.KEEPER_PARRY_LEFT, Motion.KEEPER_PARRY_RIGHT, Motion.SOMERSAULT]
        if not action_active:
            # Release the one-shot latch so a later pass/shot/tackle can replay its captured clip.
            authored_action_motion = Motion.IDLE
            authored_action_started = false
            if visual.has_method("set_locomotion"):
                visual.call("set_locomotion", movement_speed, _locomotion_state_name())
        _animate_visual(delta)
        if visual.has_method("set_action_pose"):
            var action_progress := clampf(action_time / action_duration, 0.0, 1.0) if motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.SKILL, Motion.FALL, Motion.RECOVER, Motion.HEADER, Motion.KEEPER_CATCH, Motion.KEEPER_DIVE, Motion.KEEPER_THROW, Motion.THROW_IN, Motion.KEEPER_PARRY_LEFT, Motion.KEEPER_PARRY_RIGHT, Motion.SOMERSAULT] else 0.0
            if motion in [Motion.FALL, Motion.RECOVER] and visual.has_method("play_authored_action"):
                # Start each authored recovery clip once on state entry. Calling
                # play_authored_action every frame can restart a clip after it
                # reaches its end but before the gameplay action window expires.
                if authored_action_motion != motion:
                    authored_action_motion = motion
                    authored_action_started = bool(visual.call(
                        "play_authored_action",
                        "Fall" if motion == Motion.FALL else "GetUp",
                        action_duration
                    ))
                if authored_action_started:
                    # Authored clips drive the skeleton; do not layer procedural fall/recover offsets.
                    visual.call("set_action_pose", -1, 0.0)
                else:
                    # Never synthesize a procedural fall/recovery pose when an
                    # authored clip is missing. Resume natural locomotion instead.
                    visual.call("set_action_pose", -1, 0.0)
                    if visual.has_method("set_locomotion"):
                        visual.call("set_locomotion", movement_speed, _locomotion_state_name())
            elif motion in [Motion.PASS, Motion.SHOOT, Motion.TACKLE, Motion.KEEPER_CATCH, Motion.KEEPER_DIVE, Motion.KEEPER_THROW, Motion.THROW_IN, Motion.KEEPER_PARRY_LEFT, Motion.KEEPER_PARRY_RIGHT] and visual.has_method("play_authored_action"):
                # Soccer Mocap Pack 05 is mandatory for these football actions.
                # Start once per state; if unavailable, do not fake the action
                # with procedural posing. Keep natural locomotion visible instead.
                if authored_action_motion != motion:
                    authored_action_motion = motion
                    var mocap_clip := "Keeper_Overhand_Throw" if motion in [Motion.KEEPER_THROW, Motion.THROW_IN] else _soccer_mocap_clip_for_motion(motion)
                    authored_action_started = not mocap_clip.is_empty() and bool(
                        visual.call("play_authored_action", mocap_clip, action_duration)
                    )
                if authored_action_started:
                    visual.call("set_action_pose", -1, 0.0)
                else:
                    visual.call("set_action_pose", -1, 0.0)
                    if visual.has_method("set_locomotion"):
                        visual.call("set_locomotion", movement_speed, _locomotion_state_name())
            elif motion == Motion.SKILL:
                # Nine dedicated football skill variants are supported by the
                # visual pose library; keep their selected choreography active.
                authored_action_motion = Motion.IDLE
                authored_action_started = false
                if visual.has_method("set_skill_pose"):
                    visual.call("set_skill_pose", skill_variant, action_progress)
                else:
                    visual.call("set_action_pose", -1, 0.0)
                    if visual.has_method("set_locomotion"):
                        visual.call("set_locomotion", movement_speed, _locomotion_state_name())
            else:
                # HEADER, SOMERSAULT and any other action without a mapped
                # authored clip remain visually unsupported instead of being
                # synthesized from procedural bone offsets.
                authored_action_motion = Motion.IDLE
                authored_action_started = false
                visual.call("set_action_pose", -1, 0.0)
                if visual.has_method("set_locomotion"):
                    visual.call("set_locomotion", movement_speed, _locomotion_state_name())

func _soccer_mocap_clip_for_motion(action: Motion) -> String:
    match action:
        Motion.PASS:
            return "Side_Foot_Kick"
        Motion.SHOOT:
            return "Power_Kick"
        Motion.TACKLE:
            return "Defending_01"
        Motion.KEEPER_CATCH, Motion.KEEPER_DIVE:
            return "Goalkeeper_Save_01"
        Motion.KEEPER_PARRY_LEFT:
            return "Keeper_Parry_Left"
        Motion.KEEPER_PARRY_RIGHT:
            return "Keeper_Parry_Right"
        _:
            return ""


func _locomotion_state_name() -> String:
    match motion:
        Motion.IDLE:
            return "idle"
        Motion.WALK:
            return "walk"
        Motion.SPRINT:
            return "sprint"
        Motion.DRIBBLE:
            return "dribble"
        _:
            return "run"

func _animate_visual(_delta: float):
    # The character visual owns its own body bob and cloth/hair secondary motion.
    # Do not overwrite visual.position.y here; that previously cancelled the gait bounce.
    if visual.has_method("set_motion_intensity"):
        visual.call("set_motion_intensity", blend_amount)
