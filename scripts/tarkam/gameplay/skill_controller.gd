extends Node
class_name TarkamSkillController

signal skill_started(skill_id: String)
signal skill_finished(skill_id: String)
signal skill_failed(reason: String)

const SKILLS := {
    "step_over": {"name": "Step Over", "duration": 0.65, "cooldown": 0.7},
    "body_feint": {"name": "Body Feint", "duration": 0.5, "cooldown": 0.55},
    "roulette": {"name": "Roulette", "duration": 0.9, "cooldown": 1.0},
    "elastico": {"name": "Elastico", "duration": 0.6, "cooldown": 0.8},
    "rainbow_flick": {"name": "Rainbow Flick", "duration": 0.8, "cooldown": 1.1},
    "heel_flick": {"name": "Heel Flick", "duration": 0.55, "cooldown": 0.7},
    "nutmeg": {"name": "Nutmeg", "duration": 0.6, "cooldown": 0.85},
    "bicycle_kick": {"name": "Bicycle Kick", "duration": 1.0, "cooldown": 1.3},
    "power_shot": {"name": "Power Shot", "duration": 0.75, "cooldown": 1.0}
}

var active_skill := ""
var remaining_time := 0.0
var elapsed_time := 0.0
var cooldown_time := 0.0
var ball_action_applied := false
var ball_action_contact_fired := false
var ball_action_ready := false
var pending_ball_skill_id := ""
var actor: Node3D
var ball: Node3D
var animation_driver: Node
var opponents: Array[Node3D] = []

const ANIMATION_DRIVER_SCRIPT := preload("res://scripts/tarkam/actors/animation_driver.gd")
const SKILL_CONTACT_RADIUS := 2.0

func configure(player: Node3D, ball_node: Node3D, animation: Node = null) -> void:
    actor = player
    ball = ball_node
    animation_driver = animation
    if is_instance_valid(animation_driver) and animation_driver.has_signal("action_contact"):
        var callback := Callable(self, "_on_animation_action_contact")
        if not animation_driver.is_connected("action_contact", callback):
            animation_driver.connect("action_contact", callback)

func _on_animation_action_contact(action: int) -> void:
    if action == ANIMATION_DRIVER_SCRIPT.Motion.SKILL and not active_skill.is_empty():
        ball_action_contact_fired = true

func set_opponents(values: Array[Node3D]) -> void:
    opponents = values.duplicate()

func _nearest_opponent(max_distance: float, require_forward: bool = false) -> Node3D:
    if not is_instance_valid(actor):
        return null
    var forward := -actor.global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var nearest: Node3D
    var nearest_distance := max_distance
    for candidate in opponents:
        if not is_instance_valid(candidate):
            continue
        var offset := candidate.global_position - actor.global_position
        offset.y = 0.0
        var distance := offset.length()
        if distance > nearest_distance or distance < 0.05:
            continue
        if require_forward and forward.dot(offset.normalized()) < 0.25:
            continue
        nearest = candidate
        nearest_distance = distance
    return nearest

func _trigger_defender_bite(skill_id: String) -> void:
    if skill_id not in ["step_over", "body_feint", "roulette", "elastico", "nutmeg"]:
        return
    var defender := _nearest_opponent(3.2, false)
    if not is_instance_valid(defender):
        return
    var forward := -actor.global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var side := actor.global_transform.basis.x
    side.y = 0.0
    side = side.normalized()
    var relative := defender.global_position - actor.global_position
    var side_sign := 1.0 if side.dot(relative) >= 0.0 else -1.0
    var fake_direction := side * side_sign
    if skill_id == "roulette":
        fake_direction = -forward
    elif skill_id == "nutmeg":
        fake_direction = forward
    defender.set_meta("skill_bite_time", 0.38 if skill_id == "body_feint" else 0.30)
    defender.set_meta("skill_bite_target", actor.global_position + fake_direction * 2.0 + forward * 0.45)

func request_skill(skill_id: String) -> bool:
    if not SKILLS.has(skill_id):
        skill_failed.emit("Skill tidak ditemukan.")
        return false
    if cooldown_time > 0.0 or not active_skill.is_empty():
        skill_failed.emit("Pemain masih dalam animasi atau cooldown.")
        return false
    if not is_instance_valid(actor) or not is_instance_valid(ball):
        skill_failed.emit("Pemain atau bola belum siap.")
        return false
    if actor.global_position.distance_to(ball.global_position) > 1.85:
        skill_failed.emit("Dekati bola terlebih dahulu untuk melakukan skill.")
        return false
    if skill_id == "bicycle_kick" and ball.global_position.y < 0.55:
        skill_failed.emit("Bicycle Kick membutuhkan bola yang sedang melambung.")
        return false
    if skill_id == "nutmeg" and _nearest_opponent(2.15, true) == null:
        skill_failed.emit("Nutmeg hanya bisa dilakukan saat lawan dekat di depan.")
        return false

    active_skill = skill_id
    _trigger_defender_bite(skill_id)
    remaining_time = float(SKILLS[skill_id]["duration"])
    elapsed_time = 0.0
    ball_action_applied = false
    ball_action_contact_fired = false
    ball_action_ready = false
    pending_ball_skill_id = ""
    cooldown_time = float(SKILLS[skill_id]["cooldown"])
    if is_instance_valid(animation_driver):
        if animation_driver.has_method("play_skill"):
            animation_driver.call("play_skill", skill_id, remaining_time)
        elif animation_driver.has_method("play_action"):
            animation_driver.call("play_action", TarkamAnimationDriver.Motion.SKILL, remaining_time)
    _spawn_skill_effect(skill_id)
    skill_started.emit(skill_id)
    return true

func _spawn_skill_effect(skill_id: String) -> void:
    if not is_instance_valid(actor):
        return
    var effect_color := Color("#48e0c2")
    if skill_id in ["rainbow_flick", "heel_flick", "bicycle_kick"]:
        effect_color = Color("#ffd166")
    elif skill_id == "power_shot":
        effect_color = Color("#ff784f")
    var effect := MeshInstance3D.new()
    effect.name = "SkillBurst"
    var ring := TorusMesh.new()
    ring.inner_radius = 0.38
    ring.outer_radius = 0.52
    ring.rings = 16
    ring.ring_segments = 32
    effect.mesh = ring
    effect.position = Vector3(0, 0.10, 0)
    effect.scale = Vector3(0.35, 0.35, 0.35)
    effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var glow := StandardMaterial3D.new()
    glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glow.albedo_color = Color(effect_color.r, effect_color.g, effect_color.b, 0.82)
    glow.emission_enabled = true
    glow.emission = effect_color
    glow.emission_energy_multiplier = 1.8
    effect.material_override = glow
    actor.add_child(effect)
    var duration := minf(float(SKILLS[skill_id]["duration"]), 0.72)
    var tween := effect.create_tween()
    tween.set_parallel(true)
    tween.tween_property(effect, "scale", Vector3(2.2, 2.2, 2.2), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(glow, "albedo_color", Color(effect_color.r, effect_color.g, effect_color.b, 0.0), duration)
    tween.finished.connect(effect.queue_free)

func _apply_skill_ball_action(skill_id: String) -> void:
    if not is_instance_valid(actor) or not is_instance_valid(ball) or not ball is RigidBody3D:
        return
    # The ball can roll away during the skill wind-up. Never apply a remote
    # impulse: the action is consumed, but contact only succeeds in reach.
    if actor.global_position.distance_to(ball.global_position) > SKILL_CONTACT_RADIUS:
        return
    var body := actor as CharacterBody3D
    var ball_body := ball as RigidBody3D
    var forward := -actor.global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var side := actor.global_transform.basis.x
    side.y = 0.0
    side = side.normalized()
    var opponent := _nearest_opponent(3.0, false)
    var opponent_side := 1.0
    if is_instance_valid(opponent):
        var relative := opponent.global_position - actor.global_position
        opponent_side = 1.0 if side.dot(relative) >= 0.0 else -1.0
    var impulse := Vector3.ZERO
    match skill_id:
        "step_over":
            # Small outside touch: the player circles the ball without knocking it away.
            impulse = forward * 1.05 + side * -opponent_side * 0.72
            body.velocity += side * -opponent_side * 0.45
        "body_feint":
            # Sell the body movement one way, then push the ball the other way.
            impulse = forward * 0.85 + side * -opponent_side * 1.65
            body.velocity += side * opponent_side * 1.65
        "roulette":
            # Turn away from pressure and roll the ball around the player's pivot.
            var turn_sign := -opponent_side
            impulse = forward * 1.25 + side * turn_sign * 1.05
            body.velocity += side * turn_sign * 0.9
            actor.rotation.y += turn_sign * PI * 0.72
        "elastico":
            # A sharper lateral exit, biased away from the closest defender.
            impulse = forward * 1.15 + side * -opponent_side * 1.9
            body.velocity += side * -opponent_side * 1.2
        "rainbow_flick":
            impulse = forward * 2.1 + Vector3.UP * 4.6
        "heel_flick":
            impulse = forward * 1.0 + Vector3.UP * 2.6
        "nutmeg":
            # Aim through the opponent's forward-facing lane, not straight ahead blindly.
            if not is_instance_valid(opponent):
                return
            var gap_target := opponent.global_position + forward * 0.9 + Vector3.UP * 0.15
            var through_gap := gap_target - ball.global_position
            through_gap.y = 0.0
            if through_gap.length_squared() < 0.01:
                through_gap = forward
            impulse = through_gap.normalized() * 4.8 + Vector3.UP * 0.12
            if opponent is CharacterBody3D:
                var defender := opponent as CharacterBody3D
                defender.velocity += forward * 1.25
                defender.set_meta("fall_time", 0.22)
        "bicycle_kick":
            impulse = forward * 7.5 + Vector3.UP * 4.8
        "power_shot":
            impulse = forward * 10.0 + Vector3.UP * 1.35
    # Wake the rigid body before applying the impulse; Godot may discard
    # impulses sent to a sleeping body.
    ball_body.sleeping = false
    ball_body.apply_central_impulse(impulse)

func _process(delta: float) -> void:
    if cooldown_time > 0.0:
        cooldown_time = maxf(0.0, cooldown_time - delta)
    if active_skill.is_empty():
        return
    elapsed_time += delta
    remaining_time -= delta
    var duration := float(SKILLS[active_skill]["duration"])
    # Prefer the animation driver's one-shot contact marker. The duration
    # threshold remains a safe fallback if an authored driver is unavailable.
    if not ball_action_applied and not ball_action_ready and (ball_action_contact_fired or elapsed_time >= duration * 0.42):
        ball_action_ready = true
        pending_ball_skill_id = active_skill
    if remaining_time <= 0.0:
        var completed := active_skill
        if not ball_action_applied and not ball_action_ready:
            ball_action_ready = true
            pending_ball_skill_id = completed
        active_skill = ""
        skill_finished.emit(completed)

func _physics_process(_delta: float) -> void:
    if not ball_action_ready or ball_action_applied or pending_ball_skill_id.is_empty():
        return
    _apply_skill_ball_action(pending_ball_skill_id)
    ball_action_applied = true
    ball_action_ready = false
    pending_ball_skill_id = ""

func reset_state() -> void:
    active_skill = ""
    remaining_time = 0.0
    elapsed_time = 0.0
    cooldown_time = 0.0
    ball_action_applied = false
    ball_action_contact_fired = false
    ball_action_ready = false
    pending_ball_skill_id = ""
    opponents.clear()

func get_skill_list() -> Array:
    return SKILLS.keys()

func get_skill_name(skill_id: String) -> String:
    if not SKILLS.has(skill_id):
        return ""
    return str(SKILLS[skill_id]["name"])
