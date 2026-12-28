extends Node3D

const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
const MATCH_FLOW_SCRIPT = preload("res://scripts/tarkam/gameplay/match_flow_controller.gd")
const SKILL_SCRIPT = preload("res://scripts/tarkam/gameplay/skill_controller.gd")
const ANIMATION_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")
const SKILL_CATALOG_SCRIPT = preload("res://scripts/tarkam/gameplay/skill_catalog.gd")
const VILLAGE_ENVIRONMENT_SCRIPT = preload("res://scripts/tarkam/world/village_environment.gd")
const AUDIO_SCRIPT = preload("res://scripts/tarkam/core/audio_manager.gd")
const COMMENTARY_SCRIPT = preload("res://scripts/tarkam/core/commentary_manager.gd")
const MATCH_GEOMETRY_SCRIPT = preload("res://scripts/tarkam/gameplay/match_geometry.gd")
const RESTART_RULES_SCRIPT = preload("res://scripts/tarkam/gameplay/restart_rules.gd")
const BALL_INTERCEPT_SCRIPT = preload("res://scripts/tarkam/gameplay/ball_intercept_prediction.gd")
const AI_INTERCEPT_SELECTION_SCRIPT = preload("res://scripts/tarkam/gameplay/ai_intercept_selection.gd")
const SECOND_BALL_SUPPORT_SCRIPT = preload("res://scripts/tarkam/gameplay/second_ball_support.gd")
const TEAM_TACTICAL_ROLES_SCRIPT = preload("res://scripts/tarkam/gameplay/team_tactical_roles.gd")
const STAMINA_SYSTEM_SCRIPT = preload("res://scripts/tarkam/gameplay/stamina_system.gd")
const KEEPER_SAVE_DECISION_SCRIPT = preload("res://scripts/tarkam/gameplay/keeper_save_decision.gd")

var player: CharacterBody3D
var controlled_cursor: Label3D
var manual_switch_priority := 0.0
var manual_steering_grace := 0.0
var auto_switch_cooldown := 0.0
# Keep manual control stable after a joystick release; auto-switch must not
# make the selected player appear to snap back to their formation spot.
const MANUAL_STEERING_GRACE_DURATION := 8.0
const AUTO_SWITCH_INTERVAL := 0.16
const MANUAL_SWITCH_PRIORITY := 1.6
var default_player: CharacterBody3D
var ball: RigidBody3D
var village_environment: TarkamVillageEnvironment
var camera: Camera3D
var joystick: Control
var hud: Label
var clock_label: Label
var message_label: Label
var commentary_label: Label
var commentary_manager: TarkamCommentaryManager
var commentary_time_left := 0.0
var control_mode_label: Label
var stamina_label: Label
var halftime_button: Button
var match_flow: TarkamMatchFlowController
var audio_manager: TarkamAudioManager
var player_skills: TarkamSkillController
var player_animation: TarkamAnimationDriver
var skill_select: OptionButton
var title_label: Label
var hud_buttons: Dictionary = {}
var hud_button_actions: Dictionary = {}
var hud_touch_owners: Dictionary = {}
var hud_button_touch_counts: Dictionary = {}
var match_controls_enabled := false
var pause_panel: PanelContainer
var pause_button: Button
var result_panel: PanelContainer
var result_label: Label
var move_axis := Vector2.ZERO
var sprinting := false
var sprint_button_down := false
var pressure_mode := false
var home_score := 0
var away_score := 0
var home_team: Array[Dictionary] = []
var away_team: Array[Dictionary] = []
var keeper_save_cooldowns: Dictionary = {}
var ai_kick_cooldowns: Dictionary = {}
var ai_tackle_cooldowns: Dictionary = {}
var pending_ai_contacts: Dictionary = {}
var pending_player_tackle: Dictionary = {}
var ai_chaser_ids: Dictionary = {}
var ball_last_touch_home := true
var keeper_ball_carrier: CharacterBody3D
var keeper_hold_elapsed := 0.0
var pending_keeper_throw: Dictionary = {}
const KEEPER_HOLD_MIN_TIME := 0.85
const KEEPER_THROW_DURATION := 1.30
const KEEPER_THROW_RELEASE_MARKER := 0.62
var home_attack_sign := -1.0
var game_message := "TARKAM SORE"
var active_team_name := "BIRU"
var match_config: MatchConfig
var restart_countdown := 0.0
var restart_type := ""
var restart_team_home := true
var restart_taker: CharacterBody3D
var restart_delivery_pending := false
var paused_ball_linear_velocity := Vector3.ZERO
var paused_ball_angular_velocity := Vector3.ZERO
var ball_frozen_before_pause := false
var tackle_cooldown := 0.0
var header_cooldown := 0.0
var match_stats: Dictionary = {}
# Broadcast-style sideline camera: the long side of the pitch stays visible.
var camera_yaw := PI * 0.5
var camera_pitch := deg_to_rad(28.0)
var camera_distance := 10.5
var camera_context_zoom := 1.0
var camera_focus_velocity := Vector3.ZERO
var camera_dragging := false
var camera_last_pointer := Vector2.ZERO
var camera_touch_index := -1
var control_mode_home := true
var control_mode_refresh := 0.0
var pending_ball_contact_time := 0.0
var pending_ball_impulse := Vector3.ZERO
var pending_ball_contact_label := ""
var pending_ball_contact_action: int = TarkamAnimationDriver.Motion.PASS
var pending_ball_contact_actor_id := 0
var pending_ball_contact_marker_fired := false
var dribble_touch_time := 0.0
var shot_charge_active := false
var shot_charge_time := 0.0
var shot_release_handled := false
const SHOT_CHARGE_MAX := 1.15
var transition_layer: CanvasLayer
var transition_overlay: ColorRect
var transition_title: Label
var transition_status: Label
var transition_spinner: Label
var transition_tween: Tween
var match_start_pending := false

func _ready():
    match_flow = MATCH_FLOW_SCRIPT.new()
    add_child(match_flow)
    audio_manager = AUDIO_SCRIPT.new()
    add_child(audio_manager)
    commentary_manager = COMMENTARY_SCRIPT.new()
    commentary_manager.name = "CommentaryManager"
    add_child(commentary_manager)
    match_flow.phase_changed.connect(_on_match_phase_changed)
    village_environment = VILLAGE_ENVIRONMENT_SCRIPT.new()
    add_child(village_environment)
    make_player()
    default_player = player
    make_ball()
    player_animation = ANIMATION_SCRIPT.new()
    player_animation.name = "AnimationDriver"
    player.add_child(player_animation)
    player_animation.set_visual(player.get_node("BodyVisual") as Node3D)
    _connect_action_contact(player_animation, player)
    player_skills = SKILL_SCRIPT.new()
    player_skills.name = "SkillController"
    player.add_child(player_skills)
    player_skills.configure(player, ball, player_animation)
    _connect_skill_signals(player_skills)
    make_teams()
    _set_player_cursor(player)
    make_camera()
    make_hud()
    _create_transition_overlay()
    update_score()
    var menu_manager = get_node_or_null("MenuLayer/MenuManager")
    if menu_manager != null:
        menu_manager.match_requested.connect(_on_match_requested)
        menu_manager.audio_volume_changed.connect(audio_manager.set_master_volume)
        audio_manager.set_master_volume(menu_manager.selected_audio_volume)
    audio_manager.start_menu_music()
    set_physics_process(false)

func _create_transition_overlay() -> void:
    transition_layer = CanvasLayer.new()
    transition_layer.layer = 20
    add_child(transition_layer)

    transition_overlay = ColorRect.new()
    transition_overlay.name = "MatchLoadingTransition"
    transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    transition_overlay.color = Color("#101a1b")
    transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    transition_overlay.visible = false
    transition_layer.add_child(transition_overlay)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    transition_overlay.add_child(center)

    var content := VBoxContainer.new()
    content.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_theme_constant_override("separation", 12)
    center.add_child(content)

    transition_spinner = Label.new()
    transition_spinner.text = "◌"
    transition_spinner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    transition_spinner.add_theme_font_size_override("font_size", 52)
    transition_spinner.add_theme_color_override("font_color", Color("#ffbd72"))
    transition_spinner.custom_minimum_size = Vector2(64, 64)
    transition_spinner.pivot_offset = Vector2(32, 32)
    content.add_child(transition_spinner)

    transition_title = Label.new()
    transition_title.text = "MENYIAPKAN PERTANDINGAN"
    transition_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    transition_title.add_theme_font_size_override("font_size", 22)
    transition_title.add_theme_color_override("font_color", Color("#fff0d4"))
    content.add_child(transition_title)

    transition_status = Label.new()
    transition_status.text = "FORMASI  •  LAPANGAN  •  BOLA"
    transition_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    transition_status.add_theme_font_size_override("font_size", 12)
    transition_status.add_theme_color_override("font_color", Color("#e4d6c4"))
    content.add_child(transition_status)

func _show_match_transition(title_text: String, status_text: String) -> void:
    if not is_instance_valid(transition_overlay):
        return
    if is_instance_valid(transition_tween):
        transition_tween.kill()
    transition_title.text = title_text
    transition_status.text = status_text
    transition_spinner.rotation = 0.0
    transition_spinner.scale = Vector2.ONE
    transition_overlay.modulate.a = 1.0
    transition_overlay.visible = true
    transition_tween = create_tween().set_loops()
    transition_tween.tween_property(transition_spinner, "rotation", TAU, 0.9).from(0.0)
    transition_tween.tween_property(transition_spinner, "scale", Vector2(1.08, 1.08), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    transition_tween.tween_property(transition_spinner, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _hide_match_transition() -> void:
    if not is_instance_valid(transition_overlay):
        match_start_pending = false
        return
    if is_instance_valid(transition_tween):
        transition_tween.kill()
    var fade := create_tween()
    fade.tween_property(transition_overlay, "modulate:a", 0.0, 0.24)
    fade.finished.connect(func() -> void:
        transition_overlay.visible = false
        transition_overlay.modulate.a = 1.0
        match_start_pending = false
    )

func material(color: Color, roughness := 0.9) -> StandardMaterial3D:
    var m = StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _pitch_ground_y(x: float, z: float) -> float:
    if is_instance_valid(village_environment):
        return village_environment.get_pitch_surface_height(x, z)
    return 0.083


func _grounded_pitch_position(position: Vector3, clearance: float = 0.04) -> Vector3:
    position.y = _pitch_ground_y(position.x, position.z) + clearance
    return position


func make_character(tint: Color, at: Vector3, is_keeper := false, body_variant: int = 2, age_group: int = 1) -> CharacterBody3D:
    at = _grounded_pitch_position(at)
    var youth_age_group := clampi(age_group, PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN)
    var youth_body_variant := 5 if youth_age_group == PlayerProfile.AgeGroup.CHILD else clampi(body_variant if body_variant >= 2 and body_variant <= 4 else 2 + posmod(body_variant, 2), 2, 4)
    var body = CharacterBody3D.new()
    body.position = at
    body.set_meta("keeper", is_keeper)
    body.set_meta("body_variant", youth_body_variant)
    body.set_meta("age_group", youth_age_group)
    # Player capsules collide with the pitch, not with one another.
    # This prevents stacked capsules from being pushed vertically into the air.
    body.collision_layer = 2
    body.collision_mask = 1
    # Keep the recovery margin small so scaled youth capsules can settle onto the pitch.
    body.safe_margin = 0.001
    body.floor_snap_length = 0.2
    add_child(body)

    var visual := TarkamPlayerVisual.new()
    visual.name = "BodyVisual"
    visual.configure(youth_age_group, tint)
    visual.set_appearance(youth_age_group, tint, Color("#e7e8ec"), 1, 0, youth_body_variant, 0)
    body.add_child(visual)

    var physical_scale := 0.78 if youth_age_group == PlayerProfile.AgeGroup.CHILD else 0.91
    var collision = CollisionShape3D.new()
    var shape = CapsuleShape3D.new()
    shape.radius = 0.30 * physical_scale
    shape.height = 1.70 * physical_scale
    collision.shape = shape
    collision.name = "PlayerCollision"
    collision.position.y = 0.85 * physical_scale
    body.add_child(collision)
    return body

func make_player():
    player = make_character(Color(0.08, 0.28, 0.92), Vector3(0, 0.08, 8), false, 2, PlayerProfile.AgeGroup.TEEN)
    var visual := player.get_node_or_null("BodyVisual") as TarkamPlayerVisual
    if visual != null:
        visual.set_jersey_number(10)

func make_ball():
    ball = RigidBody3D.new()
    ball.position = Vector3(0, 0.0, 5)
    ball.position.y = village_environment.get_pitch_surface_height(ball.position.x, ball.position.z) + 0.12
    ball.mass = 0.43
    ball.linear_damp = 0.5
    ball.angular_damp = 0.5
    ball.continuous_cd = true
    var ball_physics_material := PhysicsMaterial.new()
    ball_physics_material.friction = 0.65
    ball_physics_material.bounce = 0.22
    ball.physics_material_override = ball_physics_material
    # Player bodies live on layer 2; include that layer so the ball has
    # real body contact instead of passing through footballers.
    ball.collision_layer = 1
    ball.collision_mask = 3
    ball.contact_monitor = true
    ball.max_contacts_reported = 8
    add_child(ball)
    ball.body_entered.connect(_on_ball_body_entered)

    var visual := MeshInstance3D.new()
    visual.name = "BallVisual"
    # A slightly enlarged visual shell keeps the regulation-size physics ball
    # readable from the broadcast camera on small Android screens.
    visual.position.y = 0.02
    var sphere := SphereMesh.new()
    sphere.radius = 0.14
    sphere.height = 0.28
    visual.mesh = sphere
    var ball_visual_material := StandardMaterial3D.new()
    ball_visual_material.albedo_color = Color("#f7f4e9")
    ball_visual_material.roughness = 0.78
    ball_visual_material.metallic = 0.0
    ball_visual_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    visual.material_override = ball_visual_material
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    ball.add_child(visual)

    # High-contrast dark panels make the ball distinguishable from the dusty
    # pitch even when it occupies only a few pixels at mobile camera distance.
    var panel_material := StandardMaterial3D.new()
    panel_material.albedo_color = Color("#202329")
    panel_material.roughness = 0.82
    panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    for panel_index in range(6):
        var angle := TAU * float(panel_index) / 6.0
        var panel := MeshInstance3D.new()
        panel.name = "BallPanel_%02d" % panel_index
        var panel_mesh := SphereMesh.new()
        panel_mesh.radius = 0.026
        panel_mesh.height = 0.018
        panel.mesh = panel_mesh
        panel.material_override = panel_material
        var panel_direction := Vector3(cos(angle) * 0.55, 0.68, sin(angle) * 0.55).normalized()
        panel.position = panel_direction * 0.134
        panel.scale = Vector3(1.0, 0.55, 1.0)
        visual.add_child(panel)

    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 0.12
    collision.shape = shape
    collision.name = "BallCollision"
    ball.add_child(collision)

func make_teams():
    var blue = Color(0.08, 0.28, 0.92)
    var red = Color(0.88, 0.12, 0.09)

    var home_positions = [
        Vector3(0, 0.08, 16),
        Vector3(-5, 0.08, 9),
        Vector3(5, 0.08, 9),
        Vector3(-3, 0.08, 1)
    ]
    var home_body_variants := [2, 3, 5, 4]
    var home_age_groups := [1, 1, 0, 1]
    for i in range(home_positions.size()):
        home_positions[i] = _grounded_pitch_position(home_positions[i])
        var keeper = i == 0
        var p = make_character(blue, home_positions[i], keeper, home_body_variants[i], home_age_groups[i])
        p.set_meta("position_name", ["GK", "CB", "FB", "CM"][i])
        _apply_ai_appearance(p, i, blue, Color("#e7e8ec"), home_body_variants[i], home_age_groups[i])
        _attach_player_components(p)
        home_team.append({"node": p, "home": home_positions[i]})

    # The controlled player is the fifth member of the home team.
    # Keeping the actor in the roster makes team AI, passing, switching,
    # appearance assignment, and match resets share one consistent lineup.
    default_player.set_meta("position_name", "ST")
    home_team.append({"node": default_player, "home": default_player.global_position})

    var away_positions = [
        Vector3(0, 0.08, -17),
        Vector3(-5, 0.08, -10),
        Vector3(5, 0.08, -10),
        Vector3(-3, 0.08, -3),
        Vector3(3, 0.08, -3)
    ]
    var away_body_variants := [3, 2, 5, 4, 3]
    var away_age_groups := [1, 1, 0, 1, 1]
    for i in range(away_positions.size()):
        away_positions[i] = _grounded_pitch_position(away_positions[i])
        var keeper = i == 0
        var p = make_character(red, away_positions[i], keeper, away_body_variants[i], away_age_groups[i])
        p.set_meta("position_name", ["GK", "CB", "FB", "CM", "ST"][i])
        _apply_ai_appearance(p, i + 2, red, Color("#252b34"), away_body_variants[i], away_age_groups[i])
        _attach_player_components(p)
        away_team.append({"node": p, "home": away_positions[i]})

func _apply_ai_appearance(
        actor: CharacterBody3D,
        index: int,
        primary: Color,
        secondary: Color,
        body_variant: int = 0,
        age_group: int = 2
    ) -> void:
    var visual := actor.get_node_or_null("BodyVisual") as TarkamPlayerVisual
    if visual == null:
        return
    var skin_tones := [0, 1, 2, 3]
    var hair_styles := [0, 1, 2]
    visual.set_appearance(age_group, primary, secondary, skin_tones[index % skin_tones.size()], hair_styles[index % hair_styles.size()], body_variant, index)
    visual.set_jersey_number(index + 1)

func _attach_player_components(actor: CharacterBody3D) -> void:
    if actor.get_node_or_null("AnimationDriver") == null:
        var animation: TarkamAnimationDriver = ANIMATION_SCRIPT.new()
        animation.name = "AnimationDriver"
        actor.add_child(animation)
        animation.set_visual(actor.get_node("BodyVisual") as Node3D)
    var actor_animation := actor.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
    if actor_animation != null:
        _connect_action_contact(actor_animation, actor)
    if actor.get_node_or_null("SkillController") == null:
        var skills: TarkamSkillController = SKILL_SCRIPT.new()
        skills.name = "SkillController"
        actor.add_child(skills)
        skills.configure(actor, ball, actor.get_node("AnimationDriver") as Node)
        _connect_skill_signals(skills)

func _connect_action_contact(animation: TarkamAnimationDriver, actor: CharacterBody3D) -> void:
    if animation == null or actor == null:
        return
    var callback := Callable(self, "_on_animation_action_contact").bind(actor)
    if not animation.action_contact.is_connected(callback):
        animation.action_contact.connect(callback)


func _on_animation_action_contact(action: int, actor: CharacterBody3D) -> void:
    if not is_instance_valid(actor):
        return
    var actor_id := actor.get_instance_id()
    if not pending_keeper_throw.is_empty():
        if actor_id == int(pending_keeper_throw.get("actor_id", 0)) and action == TarkamAnimationDriver.Motion.KEEPER_THROW:
            _complete_keeper_ball_release()
            return
    if pending_ball_contact_time > 0.0 and actor_id == pending_ball_contact_actor_id and action == pending_ball_contact_action:
        pending_ball_contact_marker_fired = true
        return
    if not pending_player_tackle.is_empty():
        if actor_id == int(pending_player_tackle.get("actor_id", 0)) and action == TarkamAnimationDriver.Motion.TACKLE:
            pending_player_tackle["marker_fired"] = true
            return
    if pending_ai_contacts.has(actor_id):
        var pending: Dictionary = pending_ai_contacts[actor_id]
        if int(pending.get("action", -1)) == action:
            pending["marker_fired"] = true
            pending_ai_contacts[actor_id] = pending


func _connect_skill_signals(skills: TarkamSkillController) -> void:
    skills.skill_started.connect(_on_skill_started)
    skills.skill_finished.connect(_on_skill_finished)
    skills.skill_failed.connect(_on_skill_failed)

func _on_skill_started(skill_id: String) -> void:
    # A validated skill starts only within ball-control range; treat it as home possession.
    ball_last_touch_home = true
    var skill := SKILL_CATALOG_SCRIPT.find_skill(skill_id)
    game_message = "SKILL: %s" % str(skill.get("name", skill_id))

func _on_skill_finished(skill_id: String) -> void:
    game_message = "SKILL SELESAI: %s" % skill_id

func _on_skill_failed(reason: String) -> void:
    game_message = reason

func _switch_player() -> void:
    manual_switch_priority = MANUAL_SWITCH_PRIORITY
    var player_is_listed := false
    for entry in home_team:
        if entry["node"] == player:
            player_is_listed = true
            break
    if not player_is_listed:
        home_team.append({"node": player, "home": player.global_position})
    var candidate: CharacterBody3D
    var best_intercept_score := INF
    for entry in home_team:
        var actor: CharacterBody3D = entry["node"]
        if actor == player or actor.get_meta("keeper", false):
            continue
        # Avoid switching to a teammate who is still recovering from a fall.
        if float(actor.get_meta("fall_time", 0.0)) > 0.25:
            continue
        var distance_to_ball := actor.global_position.distance_to(ball.global_position)
        var intercept_time := clampf(distance_to_ball / 6.0, 0.0, 0.7)
        var predicted_ball_position := ball.global_position + ball.linear_velocity * intercept_time
        predicted_ball_position.y = _pitch_ground_y(predicted_ball_position.x, predicted_ball_position.z) + 0.12
        var intercept_distance := actor.global_position.distance_to(predicted_ball_position)
        # Prefer the teammate who can reach the ball's likely path soonest,
        # with a small bias toward players already close to the current ball.
        var intercept_score := intercept_distance + distance_to_ball * 0.12
        if intercept_score < best_intercept_score:
            best_intercept_score = intercept_score
            candidate = actor
    if candidate == null:
        game_message = "TIDAK ADA PEMAIN YANG BISA DIGANTI"
        return
    _set_controlled_player(candidate, true)

func _set_controlled_player(candidate: CharacterBody3D, manual: bool = false) -> void:
    if not is_instance_valid(candidate) or candidate == player:
        return
    player = candidate
    player_animation = player.get_node("AnimationDriver") as TarkamAnimationDriver
    player_skills = player.get_node("SkillController") as TarkamSkillController
    _set_player_cursor(player)
    if manual:
        manual_switch_priority = MANUAL_SWITCH_PRIORITY
    game_message = "PEMAIN DIKENDALIKAN: %s" % str(player.get_meta("player_name", "Pemain"))

func _set_player_cursor(actor: CharacterBody3D) -> void:
    if is_instance_valid(controlled_cursor):
        controlled_cursor.queue_free()
        controlled_cursor = null
    if not is_instance_valid(actor):
        return
    # PES-style control marker: a small arrow above the selected player's head,
    # not a large ground ring that can be mistaken for a gameplay target.
    controlled_cursor = Label3D.new()
    controlled_cursor.name = "ControlCursor"
    controlled_cursor.text = "▼"
    controlled_cursor.font_size = 40
    controlled_cursor.pixel_size = 0.0022
    controlled_cursor.position = Vector3(0.0, 1.92, 0.0)
    controlled_cursor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    controlled_cursor.no_depth_test = true
    controlled_cursor.modulate = Color("#ffd34e")
    controlled_cursor.outline_size = 4
    controlled_cursor.outline_modulate = Color("#4b3510")
    actor.add_child(controlled_cursor)

func _update_auto_player_switch(delta: float) -> void:
    manual_switch_priority = maxf(0.0, manual_switch_priority - delta)
    auto_switch_cooldown = maxf(0.0, auto_switch_cooldown - delta)
    if manual_switch_priority > 0.0 or auto_switch_cooldown > 0.0 or not is_instance_valid(player):
        return
    # Never transfer the camera/control target while the user is actively steering.
    # Without this guard, auto-interception can make a running player appear to
    # snap back toward the ball when control silently changes to a nearby teammate.
    if move_axis.length_squared() > 0.04 or manual_steering_grace > 0.0:
        return
    # Keep the selected actor stable while a user-authored action is waiting
    # for its contact marker; do not transfer control mid-pass, shot, skill or tackle.
    if pending_ball_contact_time > 0.0 or not pending_player_tackle.is_empty() or keeper_ball_carrier != null:
        return
    if is_instance_valid(player_animation) and player_animation.motion in [
        TarkamAnimationDriver.Motion.PASS,
        TarkamAnimationDriver.Motion.SHOOT,
        TarkamAnimationDriver.Motion.TACKLE,
        TarkamAnimationDriver.Motion.SKILL,
        TarkamAnimationDriver.Motion.HEADER
    ]:
        return
    # Never steal control from a home player who is already in possession range.
    if ball_last_touch_home and player.global_position.distance_to(ball.global_position) <= 1.8:
        return
    var prediction: Dictionary = BALL_INTERCEPT_SCRIPT.predict_landing_position(ball.global_position, ball.linear_velocity)
    var focus: Vector3 = prediction["position"] if bool(prediction.get("airborne", false)) else ball.global_position
    var current_offset := focus - player.global_position
    current_offset.y = 0.0
    var current_time := AI_INTERCEPT_SELECTION_SCRIPT.estimate_arrival_time(
        current_offset.length(), player.velocity, current_offset, 5.2
    )
    var best_actor: CharacterBody3D
    var best_time := current_time
    for entry in home_team:
        var candidate: CharacterBody3D = entry["node"]
        if candidate == player or candidate.get_meta("keeper", false) or float(candidate.get_meta("fall_time", 0.0)) > 0.25:
            continue
        var offset := focus - candidate.global_position
        offset.y = 0.0
        var arrival := AI_INTERCEPT_SELECTION_SCRIPT.estimate_arrival_time(
            offset.length(), candidate.velocity, offset, 5.2
        )
        if arrival < best_time:
            best_time = arrival
            best_actor = candidate
    # A meaningful lead prevents rapid cursor oscillation between nearby teammates.
    if is_instance_valid(best_actor) and AI_INTERCEPT_SELECTION_SCRIPT.should_auto_switch(current_time, best_time):
        _set_controlled_player(best_actor)
        auto_switch_cooldown = 0.65

func make_camera():
    camera = Camera3D.new()
    camera.position = Vector3(20, 12, 0)
    camera.fov = 58.0
    camera.current = true
    add_child(camera)
    update_camera()

func make_hud():
    var layer = CanvasLayer.new()
    add_child(layer)

    hud = Label.new()
    hud.position = Vector2(20, 15)
    hud.add_theme_font_size_override("font_size", 28)
    hud.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(hud)

    title_label = Label.new()
    title_label.text = "TARKAM SORE"
    title_label.position = Vector2(20, 55)
    title_label.add_theme_font_size_override("font_size", 18)
    title_label.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(title_label)

    clock_label = Label.new()
    clock_label.position = Vector2(20, 85)
    clock_label.text = "00:00"
    clock_label.add_theme_font_size_override("font_size", 22)
    clock_label.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(clock_label)

    stamina_label = Label.new()
    stamina_label.name = "PlayerStamina"
    stamina_label.text = "TENAGA 100%"
    stamina_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stamina_label.add_theme_font_size_override("font_size", 15)
    stamina_label.add_theme_color_override("font_color", Color("#a8d6a0"))
    layer.add_child(stamina_label)

    message_label = Label.new()
    message_label.position = Vector2(470, 24)
    message_label.size = Vector2(340, 42)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 22)
    message_label.add_theme_color_override("font_color", Color("#ffcf8b"))
    layer.add_child(message_label)

    commentary_label = Label.new()
    commentary_label.name = "CommentaryTicker"
    commentary_label.position = Vector2(300, 68)
    commentary_label.size = Vector2(680, 40)
    commentary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    commentary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    commentary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    commentary_label.add_theme_font_size_override("font_size", 16)
    commentary_label.add_theme_color_override("font_color", Color("#fff0c2"))
    commentary_label.visible = false
    layer.add_child(commentary_label)

    control_mode_label = Label.new()
    control_mode_label.text = "MENYERANG"
    control_mode_label.add_theme_font_size_override("font_size", 16)
    control_mode_label.add_theme_color_override("font_color", Color("#fff0c2"))
    control_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layer.add_child(control_mode_label)

    halftime_button = Button.new()
    halftime_button.text = "MULAI BABAK KEDUA"
    halftime_button.position = Vector2(360, 250)
    halftime_button.size = Vector2(300, 70)
    halftime_button.visible = false
    halftime_button.pressed.connect(_begin_second_half)
    layer.add_child(halftime_button)

    pause_button = Button.new()
    pause_button.text = "JEDA"
    pause_button.position = Vector2(1135, 18)
    pause_button.size = Vector2(120, 52)
    pause_button.pressed.connect(_toggle_pause)
    layer.add_child(pause_button)

    pause_panel = PanelContainer.new()
    pause_panel.position = Vector2(450, 210)
    pause_panel.size = Vector2(380, 260)
    pause_panel.visible = false
    layer.add_child(pause_panel)
    var pause_layout := VBoxContainer.new()
    pause_layout.add_theme_constant_override("separation", 14)
    pause_panel.add_child(pause_layout)
    var pause_title := Label.new()
    pause_title.text = "PERTANDINGAN DIJEDA"
    pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_layout.add_child(pause_title)
    var resume_button := Button.new()
    resume_button.text = "LANJUTKAN PERTANDINGAN"
    resume_button.custom_minimum_size.y = 56
    resume_button.pressed.connect(_resume_match)
    pause_layout.add_child(resume_button)
    var pause_menu_button := Button.new()
    pause_menu_button.text = "KEMBALI KE MENU UTAMA"
    pause_menu_button.custom_minimum_size.y = 48
    pause_menu_button.pressed.connect(_return_to_menu)
    pause_layout.add_child(pause_menu_button)

    result_panel = PanelContainer.new()
    result_panel.position = Vector2(390, 170)
    result_panel.size = Vector2(500, 360)
    result_panel.visible = false
    layer.add_child(result_panel)
    var result_layout := VBoxContainer.new()
    result_layout.add_theme_constant_override("separation", 16)
    result_panel.add_child(result_layout)
    var result_title := Label.new()
    result_title.text = "PERTANDINGAN SELESAI"
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_layout.add_child(result_title)
    result_label = Label.new()
    result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_label.add_theme_font_size_override("font_size", 30)
    result_layout.add_child(result_label)
    var rematch_button := Button.new()
    rematch_button.text = "MAIN LAGI"
    rematch_button.custom_minimum_size.y = 56
    rematch_button.pressed.connect(_restart_match)
    result_layout.add_child(rematch_button)
    var menu_button := Button.new()
    menu_button.text = "KEMBALI KE MENU UTAMA"
    menu_button.custom_minimum_size.y = 56
    menu_button.pressed.connect(_return_to_menu)
    result_layout.add_child(menu_button)

    joystick = JOYSTICK_SCRIPT.new()
    joystick.position = Vector2(25, 500)
    joystick.size = Vector2(180, 180)
    layer.add_child(joystick)
    joystick.moved.connect(_on_joystick_moved)

    # Contextual football controls: round action pads swap with possession.
    add_button(layer, "UMPAN", Vector2.ZERO, Vector2(88, 88), _on_pass)
    add_button(layer, "TEMBAK", Vector2.ZERO, Vector2(96, 96), _on_shoot_charge_down, _on_shoot_charge_up)
    # Keep keyboard/mouse and automated UI activation compatible with hold-to-charge.
    # On Android the raw touch router still owns down/up and does not emit this click fallback.
    hud_buttons["TEMBAK"].pressed.connect(_on_shoot_button_pressed)
    add_button(layer, "TEROBOS", Vector2.ZERO, Vector2(82, 82), _on_through_pass)
    add_button(layer, "SKILL", Vector2.ZERO, Vector2(78, 78), _on_skill_pressed)
    add_button(layer, "LAMBUNG", Vector2.ZERO, Vector2(72, 72), _on_lofted_pass)
    add_button(layer, "TEKEL", Vector2.ZERO, Vector2(88, 88), _on_tackle)
    add_button(layer, "PRESS", Vector2.ZERO, Vector2(82, 82), _on_pressure_down, _on_pressure_up)
    add_button(layer, "SAPU", Vector2.ZERO, Vector2(88, 88), _on_clearance)
    add_button(layer, "GANTI", Vector2.ZERO, Vector2(78, 78), _switch_player)
    add_button(layer, "SLIDE", Vector2.ZERO, Vector2(72, 72), _on_slide_tackle)
    add_button(layer, "SPRINT", Vector2.ZERO, Vector2(72, 72), _on_sprint_down, _on_sprint_up)

    skill_select = OptionButton.new()
    skill_select.position = Vector2(870, 105)
    skill_select.size = Vector2(220, 42)
    for skill in SKILL_CATALOG_SCRIPT.all_skills():
        skill_select.add_item(str(skill["name"]))
    skill_select.select(0)
    layer.add_child(skill_select)
    _refresh_control_mode(true)
    get_viewport().size_changed.connect(_layout_hud)
    _layout_hud()

func _layout_hud() -> void:
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    var width: float = viewport_size.x
    var height: float = viewport_size.y
    var portrait: bool = height > width
    var margin := 14.0
    hud.position = Vector2(margin, margin)
    title_label.position = Vector2(margin, margin + 38.0)
    clock_label.position = Vector2(margin, margin + 66.0)
    stamina_label.position = Vector2((width - 170.0) * 0.5, margin + 54.0)
    stamina_label.size = Vector2(170.0, 24.0)
    message_label.position = Vector2(margin, margin + 98.0) if portrait else Vector2(width * 0.36, margin + 8.0)
    message_label.size = Vector2(width - margin * 2.0, 38.0) if portrait else Vector2(width * 0.30, 42.0)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_button.position = Vector2(width - 104.0, margin)
    pause_button.size = Vector2(90.0, 44.0)
    halftime_button.position = Vector2((width - 280.0) * 0.5, height * 0.42)
    halftime_button.size = Vector2(280.0, 62.0)
    pause_panel.position = Vector2((width - 320.0) * 0.5, (height - 230.0) * 0.5)
    pause_panel.size = Vector2(320.0, 230.0)
    result_panel.position = Vector2((width - 340.0) * 0.5, (height - 330.0) * 0.5)
    result_panel.size = Vector2(340.0, 330.0)
    var joystick_size := 150.0 if portrait else 170.0
    joystick.position = Vector2(margin, height - joystick_size - margin)
    joystick.size = Vector2.ONE * joystick_size
    var button_size := 76.0 if portrait else 88.0
    var primary_size := 88.0 if portrait else 100.0
    var gap := 9.0
    var right := width - margin - primary_size
    var bottom := height - margin - primary_size
    # Football-game diamond cluster; the shot button is the largest and most prominent.
    _place_hud_button("TEMBAK", right, bottom, primary_size, primary_size)
    _place_hud_button("UMPAN", right - button_size - gap, bottom + 5.0, button_size, button_size)
    _place_hud_button("TEROBOS", right, bottom - button_size - gap, button_size, button_size)
    _place_hud_button("SKILL", right - button_size - gap, bottom - button_size - gap, button_size, button_size)
    _place_hud_button("LAMBUNG", right - button_size - gap, bottom - button_size * 2.0 - gap * 2.0, button_size, button_size)
    _place_hud_button("TEKEL", right, bottom, primary_size, primary_size)
    _place_hud_button("PRESS", right - button_size - gap, bottom + 5.0, button_size, button_size)
    _place_hud_button("SAPU", right, bottom - button_size - gap, button_size, button_size)
    var switch_x := right - button_size * 2.0 - gap * 2.0
    var switch_y := bottom - button_size - gap
    if portrait:
        switch_x = width - margin - button_size
        switch_y = margin + 58.0
    _place_hud_button("GANTI", switch_x, switch_y, button_size, button_size)
    _place_hud_button("SLIDE", right - button_size - gap, bottom - button_size * 2.0 - gap * 2.0, button_size, button_size)
    _place_hud_button("SPRINT", margin + joystick_size * 0.72, height - margin - joystick_size - 70.0, 66.0, 66.0)
    control_mode_label.position = Vector2(right - button_size - gap, bottom - button_size * 2.0 - gap * 2.0 - 24.0)
    control_mode_label.size = Vector2(button_size * 2.0 + gap, 22.0)
    skill_select.position = Vector2(margin, margin + (146.0 if portrait else 110.0))
    skill_select.size = Vector2(190.0 if portrait else 220.0, 42.0)

func _place_hud_button(caption: String, x: float, y: float, width: float, height: float) -> void:
    var button: Button = hud_buttons.get(caption)
    if button != null:
        button.position = Vector2(x, y)
        button.size = Vector2(width, height)
func add_button(layer: CanvasLayer, caption: String, pos: Vector2, dimensions: Vector2, down: Callable, up: Callable = Callable()):
    var b = Button.new()
    b.text = caption
    b.name = caption.replace(" ", "_")
    b.position = pos
    b.size = dimensions
    b.add_theme_font_size_override("font_size", 12 if caption.length() >= 7 else 15)
    b.add_theme_color_override("font_color", Color("#fff8e9"))
    b.add_theme_color_override("font_pressed_color", Color.WHITE)
    b.add_theme_color_override("font_hover_color", Color("#fff0c2"))
    var button_color := Color("#183e32")
    if caption in ["TEMBAK", "TEKEL"]:
        button_color = Color("#a94d27")
    elif caption in ["PRESS", "SLIDE", "SAPU"]:
        button_color = Color("#70412d")
    elif caption == "SPRINT":
        button_color = Color("#244d75")
    var normal := StyleBoxFlat.new()
    normal.bg_color = button_color
    normal.border_color = Color("#d6b56d")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(999)
    normal.shadow_color = Color(0, 0, 0, 0.42)
    normal.shadow_size = 7
    normal.content_margin_left = 4
    normal.content_margin_right = 4
    normal.content_margin_top = 4
    normal.content_margin_bottom = 4
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("#c66b27")
    pressed.border_color = Color("#fff0c2")
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#28654d")
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("focus", hover)
    b.add_theme_color_override("font_color", Color("#fff8e9"))
    layer.add_child(b)
    hud_buttons[caption] = b
    b.button_down.connect(down)
    if up.is_valid():
        b.button_up.connect(up)

    # Android touch is routed centrally in _input with per-finger ownership.
    # Ignore the emulated mouse event on mobile to prevent duplicate callbacks.
    if OS.has_feature("mobile"):
        b.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_button_actions[caption] = {"down": down, "up": up}
    hud_button_touch_counts[caption] = 0

func _refresh_control_mode(force := false) -> void:
    control_mode_refresh += get_physics_process_delta_time()
    if not force and control_mode_refresh < 0.12:
        return
    control_mode_refresh = 0.0
    # Keep the action bank stable until a real ball-contact event changes possession.
    # Nearest-player heuristics made controls swap while the ball merely passed nearby.
    var next_control_mode_home := ball_last_touch_home
    if next_control_mode_home != control_mode_home:
        _release_all_hud_touches()
        # A held action can become hidden during a possession transition. Release
        # its gameplay state here so PRESS/SPRINT cannot remain stuck indefinitely.
        pressure_mode = false
        sprint_button_down = false
        sprinting = false
    control_mode_home = next_control_mode_home
    if is_instance_valid(control_mode_label):
        control_mode_label.text = "MENYERANG" if control_mode_home else "BERTAHAN"
        control_mode_label.add_theme_color_override("font_color", Color("#9ee6b2") if control_mode_home else Color("#ffbd8b"))
    for name in ["UMPAN", "TEMBAK", "TEROBOS", "SKILL", "LAMBUNG"]:
        if hud_buttons.has(name):
            hud_buttons[name].visible = control_mode_home
    for name in ["TEKEL", "PRESS", "SAPU", "SLIDE"]:
        if hud_buttons.has(name):
            hud_buttons[name].visible = not control_mode_home
    # Player switching is useful in both phases, not only while defending.
    if hud_buttons.has("GANTI"):
        hud_buttons["GANTI"].visible = true
    if hud_buttons.has("SPRINT"):
        hud_buttons["SPRINT"].visible = true
    if is_instance_valid(skill_select):
        skill_select.visible = control_mode_home
func _clear_control_holds() -> void:
    # Cancelling a held shot (pause, focus loss, possession change or restart)
    # must not turn the synthetic button-up into a real kick.
    var cancelled_shot := shot_charge_active
    shot_charge_active = false
    shot_charge_time = 0.0
    if cancelled_shot:
        # Desktop Button emits its paired pressed signal after button_up.
        # Consume that click because this release was cancellation, not intent.
        shot_release_handled = true
    _release_all_hud_touches()
    pressure_mode = false
    sprint_button_down = false
    sprinting = false
    move_axis = Vector2.ZERO
    if is_instance_valid(joystick) and joystick.has_method("cancel_touch"):
        joystick.call("cancel_touch")

func _set_match_controls_enabled(enabled: bool) -> void:
    var active_phase := match_flow != null and match_flow.phase in [
        TarkamMatchFlowController.Phase.FIRST_HALF,
        TarkamMatchFlowController.Phase.SECOND_HALF
    ]
    var can_control := enabled and active_phase and restart_countdown <= 0.0
    match_controls_enabled = can_control
    for button in hud_buttons.values():
        if is_instance_valid(button):
            button.disabled = not can_control
    if is_instance_valid(skill_select):
        skill_select.disabled = not can_control
    if is_instance_valid(joystick):
        joystick.mouse_filter = Control.MOUSE_FILTER_STOP if can_control else Control.MOUSE_FILTER_IGNORE
        if not can_control:
            joystick.cancel_touch()
            _release_all_hud_touches()

func _on_pressure_down() -> void:
    pressure_mode = true
    sprinting = true
    _face_ball()

func _on_pressure_up() -> void:
    pressure_mode = false
    sprinting = sprint_button_down

func _face_ball() -> void:
    if not is_instance_valid(player) or not is_instance_valid(ball):
        return
    var toward := ball.global_position - player.global_position
    toward.y = 0.0
    if toward.length_squared() > 0.01:
        player.rotation.y = atan2(-toward.x, -toward.z)

func _on_through_pass() -> void:
    if pending_ball_contact_time > 0.0 or player.global_position.distance_to(ball.global_position) > 2.15:
        game_message = "DEKATI BOLA UNTUK TEROBOSAN"
        return
    audio_manager.play_cue("kick")
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.PASS, 0.48, 0.20)
    var forward := -player.global_transform.basis.z
    var lead := player.global_position + forward * 10.0
    var target := lead - ball.global_position
    target.y = 0.0
    if not _queue_ball_contact(target.normalized() * 8.5 + Vector3.UP * 0.65, 0.20, "TEROBOSAN", TarkamAnimationDriver.Motion.PASS):
        return
    match_stats["passes"] = int(match_stats.get("passes", 0)) + 1
    _announce_commentary("through_pass")

func _on_lofted_pass() -> void:
    if pending_ball_contact_time > 0.0 or player.global_position.distance_to(ball.global_position) > 2.15:
        game_message = "DEKATI BOLA UNTUK UMPAN LAMBUNG"
        return
    var receiver: CharacterBody3D
    var best_score := -INF
    for entry in home_team:
        var teammate: CharacterBody3D = entry["node"]
        if teammate == player or teammate.get_meta("keeper", false):
            continue
        var forward_progress := (teammate.global_position.z - player.global_position.z) * home_attack_sign
        var separation := player.global_position.distance_to(teammate.global_position)
        if separation < 2.0 or separation > 18.0:
            continue
        var score := forward_progress - absf(player.global_position.x - teammate.global_position.x) * 0.35
        if score > best_score:
            best_score = score
            receiver = teammate
    if receiver == null:
        game_message = "TIDAK ADA REKAN UNTUK UMPAN LAMBUNG"
        return
    var direction := receiver.global_position - ball.global_position
    direction.y = 0.0
    if direction.length_squared() < 0.01:
        direction = -player.global_transform.basis.z
    if not _queue_ball_contact(direction.normalized() * 6.8 + Vector3.UP * 3.0, 0.25, "UMPAN LAMBUNG", TarkamAnimationDriver.Motion.PASS):
        return
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.PASS, 0.62, 0.25)
    audio_manager.play_cue("kick")
    ball_last_touch_home = true
    match_stats["passes"] = int(match_stats.get("passes", 0)) + 1
    game_message = "UMPAN LAMBUNG"
    _announce_commentary("lofted_pass")

func _on_clearance() -> void:
    if pending_ball_contact_time > 0.0 or player.global_position.distance_to(ball.global_position) > 2.15:
        game_message = "DEKATI BOLA UNTUK SAPUAN"
        return
    var clear_direction := Vector3(0.0, 0.0, home_attack_sign)
    if not _queue_ball_contact(clear_direction * 10.0 + Vector3.UP * 1.8, 0.20, "BOLA DISAPU JAUH", TarkamAnimationDriver.Motion.SHOOT):
        return
    audio_manager.play_cue("kick")
    _announce_commentary("clearance")
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.SHOOT, 0.5, 0.20)

func _on_joystick_moved(value: Vector2):
    move_axis = value

func _on_sprint_down():
    sprint_button_down = true
    sprinting = true

func _on_sprint_up():
    sprint_button_down = false
    sprinting = pressure_mode

func _on_shoot_charge_down() -> void:
    if keeper_ball_carrier != null:
        game_message = "KIPER SEDANG MENGUASAI BOLA"
        return
    if pending_ball_contact_time > 0.0:
        game_message = "TUNGGU TENDANGAN SEBELUMNYA"
        return
    if not is_instance_valid(player) or not is_instance_valid(ball) or player.global_position.distance_to(ball.global_position) > 2.15:
        game_message = "DEKATI BOLA UNTUK MENEMBAK"
        return
    shot_charge_active = true
    shot_charge_time = 0.0
    game_message = "TAHAN TEMBAK UNTUK MENAMBAH POWER"

func _on_shoot_charge_up() -> void:
    if not shot_charge_active:
        return
    shot_charge_active = false
    if not is_instance_valid(player) or not is_instance_valid(ball) or player.global_position.distance_to(ball.global_position) > 2.35:
        game_message = "TEMBAKAN GAGAL • BOLA TERLALU JAUH"
        return
    var charge := clampf(shot_charge_time / SHOT_CHARGE_MAX, 0.0, 1.0)
    var target := Vector3(0.0, 0.0, home_attack_sign * 20.0) - ball.global_position
    target.y = 0.0
    if target.length_squared() < 0.01:
        target = Vector3(0.0, 0.0, home_attack_sign)
    var shot_direction := target.normalized()
    var power := lerpf(7.2, 16.0, charge)
    var lift := lerpf(0.75, 2.45, charge)
    var shot_impulse := shot_direction * power + Vector3.UP * lift
    if not _queue_ball_contact(shot_impulse, 0.20, "TEMBAKAN", TarkamAnimationDriver.Motion.SHOOT):
        return
    game_message = "TEMBAKAN • POWER %d%%" % roundi(charge * 100.0)
    match_stats["shots"] = int(match_stats.get("shots", 0)) + 1
    audio_manager.play_cue("kick")
    _announce_commentary("shot")
    if is_instance_valid(player_animation):
        # Ball contact is queued 0.20 s after input. Keep the action window at
        # 0.50 s so the authored strike reaches its 40% contact peak for every
        # charge level; charge changes impulse power/lift, not contact timing.
        player_animation.play_action(TarkamAnimationDriver.Motion.SHOOT, 0.50, 0.20)
    shot_charge_time = 0.0
    shot_release_handled = true

func _on_shoot_button_pressed() -> void:
    # Button.pressed is emitted after button_up for a normal click. Consume that
    # paired signal so one tap never fires twice; synthesize a short tap only
    # when a caller activates the button without a down/up pair (desktop tests).
    if shot_release_handled:
        shot_release_handled = false
        return
    if shot_charge_active:
        return
    shot_charge_active = true
    shot_charge_time = 0.35
    _on_shoot_charge_up()

func _update_dribble(delta: float) -> void:
    if keeper_ball_carrier != null or not is_instance_valid(player) or not is_instance_valid(ball):
        return
    if pending_ball_contact_time > 0.0:
        return
    if is_instance_valid(player_skills) and not player_skills.active_skill.is_empty():
        return
    dribble_touch_time = maxf(0.0, dribble_touch_time - delta)
    var speed := Vector2(player.velocity.x, player.velocity.z).length()
    if speed < 0.35 or dribble_touch_time > 0.0:
        return
    # Avoid forcing a full skeleton pose update on every moving frame when the
    # ball is nowhere near the controlled player. The generous broad-phase
    # radius still covers a fully extended leg plus the validated toe-contact lane.
    if player.global_position.distance_to(ball.global_position) > 1.75:
        return

    # A dribble touch must happen at a live animated toe/foot position.
    # Never pull the ball merely because it sits somewhere in front of the
    # player capsule; this keeps touches tied to the actual leg swing.
    var body_visual := player.get_node_or_null("BodyVisual") as TarkamPlayerVisual
    if body_visual == null or not body_visual.has_method("get_foot_contact_positions"):
        return
    var foot_contacts: Dictionary = body_visual.get_foot_contact_positions()
    if foot_contacts.is_empty():
        return

    var forward := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
    if forward.length_squared() < 0.01:
        return
    var right := Vector3(-forward.z, 0.0, forward.x)
    var best_foot_distance := INF
    for foot_value in foot_contacts.values():
        if not (foot_value is Vector3):
            continue
        var foot_position: Vector3 = foot_value
        var ball_from_foot := ball.global_position - foot_position
        var vertical_gap := absf(ball_from_foot.y)
        ball_from_foot.y = 0.0
        var forward_distance := ball_from_foot.dot(forward)
        var lateral_distance := absf(ball_from_foot.dot(right))
        var foot_distance := ball_from_foot.length()
        if vertical_gap > 0.42 or forward_distance < -0.12 or forward_distance > 0.58:
            continue
        if lateral_distance > 0.34 or foot_distance > 0.58:
            continue
        best_foot_distance = minf(best_foot_distance, foot_distance)
    if best_foot_distance == INF:
        return

    # Add only enough impulse to bring the ball toward a modest lead speed.
    # A fixed impulse every touch would accumulate and make the ball run away.
    var ball_forward_speed := Vector2(ball.linear_velocity.x, ball.linear_velocity.z).dot(Vector2(forward.x, forward.z))
    var target_ball_speed := minf(speed * 1.08, 7.2)
    var speed_gap := target_ball_speed - ball_forward_speed
    if speed_gap < 0.35:
        return
    var touch_proximity := clampf(1.0 - best_foot_distance / 0.58, 0.0, 1.0)
    var tap_strength := clampf(speed_gap * ball.mass * 0.22 * touch_proximity, 0.05, 0.30)
    # Apply the equivalent delta-v directly so a toe tap is deterministic
    # even immediately after a menu/restart freeze transition.
    ball.linear_velocity += forward * (tap_strength / maxf(ball.mass, 0.001))
    ball.sleeping = false
    ball_last_touch_home = true
    dribble_touch_time = lerpf(0.28, 0.20, clampf(speed / 8.0, 0.0, 1.0))

func _on_ball_body_entered(body: Node) -> void:
    if body == null:
        return
    for entry in home_team:
        if entry["node"] == body:
            ball_last_touch_home = true
            return
    for entry in away_team:
        if entry["node"] == body:
            ball_last_touch_home = false
            return

func _find_ball_carrier(max_player_distance: float, max_ball_distance: float) -> CharacterBody3D:
    # A tackle must be reachable from the controlled player as well as from the opponent.
    # Without this guard, an opponent near the ball could be tackled from several metres away.
    if not is_instance_valid(player) or not is_instance_valid(ball) or player.global_position.distance_to(ball.global_position) > 2.15:
        return null
    var target: CharacterBody3D
    var best_score := INF
    for entry in away_team:
        var actor: CharacterBody3D = entry["node"]
        var player_distance := actor.global_position.distance_to(player.global_position)
        var ball_distance := actor.global_position.distance_to(ball.global_position)
        if player_distance > max_player_distance or ball_distance > max_ball_distance:
            continue
        var score := player_distance + ball_distance * 0.7
        if score < best_score:
            best_score = score
            target = actor
    return target

func _queue_player_tackle_contact(
        opponent: CharacterBody3D,
        impulse: Vector3,
        clear_direction: Vector3,
        fall_duration: float,
        sliding: bool
    ) -> bool:
    if not is_instance_valid(player) or not is_instance_valid(opponent) or not pending_player_tackle.is_empty():
        return false
    var action_duration := 0.72 if sliding else 0.55
    var contact_time := 0.28 if sliding else 0.20
    pending_player_tackle = {
        "actor_id": player.get_instance_id(),
        "actor": player,
        "opponent": opponent,
        "impulse": impulse,
        "clear_direction": clear_direction,
        "fall_duration": fall_duration,
        "sliding": sliding,
        "time_left": contact_time + 0.08,
        "marker_fired": false,
        "nearest_foot_distance": INF,
    }
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.TACKLE, action_duration, contact_time)
    else:
        pending_player_tackle["marker_fired"] = true
    return true


func _apply_pending_player_tackle() -> void:
    if pending_player_tackle.is_empty():
        return
    var pending: Dictionary = pending_player_tackle.duplicate(true)
    pending_player_tackle.clear()
    var tackle_actor := pending.get("actor") as CharacterBody3D
    var opponent := pending.get("opponent") as CharacterBody3D
    var fall_duration := float(pending.get("fall_duration", 0.68))
    if is_instance_valid(opponent):
        var opponent_impulse: Vector3 = pending.get("impulse", Vector3.ZERO)
        opponent.velocity += opponent_impulse
        opponent.set_meta("fall_time", fall_duration)
        var opponent_animation := opponent.get_node_or_null("AnimationDriver")
        if opponent_animation != null and opponent_animation.has_method("play_action"):
            opponent_animation.play_action(TarkamAnimationDriver.Motion.FALL, fall_duration)

    var nearest_foot_distance := float(pending.get("nearest_foot_distance", INF))
    var body_visual := tackle_actor.get_node_or_null("BodyVisual") as TarkamPlayerVisual if is_instance_valid(tackle_actor) else null
    if body_visual != null and body_visual.has_method("get_foot_contact_positions") and is_instance_valid(ball):
        var foot_contacts: Dictionary = body_visual.get_foot_contact_positions()
        for foot_value in foot_contacts.values():
            if foot_value is Vector3:
                var foot_position: Vector3 = foot_value
                nearest_foot_distance = minf(nearest_foot_distance, foot_position.distance_to(ball.global_position))
    var ball_was_touched := nearest_foot_distance <= 0.48
    if ball_was_touched and is_instance_valid(ball) and keeper_ball_carrier == null:
        var clear_direction: Vector3 = pending.get("clear_direction", Vector3(0.0, 0.0, -1.0))
        var sliding := bool(pending.get("sliding", false))
        var clear_impulse := clear_direction * (3.2 if sliding else 2.3) + Vector3.UP * 0.28
        ball.linear_velocity += clear_impulse / maxf(ball.mass, 0.001)
        ball.sleeping = false
        ball_last_touch_home = true
    match_stats["tackles"] = int(match_stats.get("tackles", 0)) + 1
    game_message = ("TEKEL BERHASIL" if not bool(pending.get("sliding", false)) else "SLIDE TACKLE BERHASIL") if ball_was_touched else "LAWAN TERGANGGU - BOLA BELUM TERSENTUH"


func _resolve_pending_player_tackle(delta: float) -> void:
    if pending_player_tackle.is_empty():
        return
    # Track the closest animated-foot pass throughout the tackle, not only at
    # the exact marker frame. The ball may roll away after the foot has touched it.
    var tackle_actor := pending_player_tackle.get("actor") as CharacterBody3D
    var body_visual := tackle_actor.get_node_or_null("BodyVisual") as TarkamPlayerVisual if is_instance_valid(tackle_actor) else null
    if body_visual != null and body_visual.has_method("get_foot_contact_positions") and is_instance_valid(ball):
        var foot_contacts: Dictionary = body_visual.get_foot_contact_positions()
        var nearest_foot_distance := float(pending_player_tackle.get("nearest_foot_distance", INF))
        for foot_value in foot_contacts.values():
            if foot_value is Vector3:
                var foot_position: Vector3 = foot_value
                nearest_foot_distance = minf(nearest_foot_distance, foot_position.distance_to(ball.global_position))
        pending_player_tackle["nearest_foot_distance"] = nearest_foot_distance
    if bool(pending_player_tackle.get("marker_fired", false)):
        _apply_pending_player_tackle()
        return
    var remaining := maxf(0.0, float(pending_player_tackle.get("time_left", 0.0)) - delta)
    if remaining <= 0.0:
        _apply_pending_player_tackle()
    else:
        pending_player_tackle["time_left"] = remaining


func _on_tackle() -> void:
    _execute_tackle(false)

func _on_slide_tackle() -> void:
    _execute_tackle(true)

func _execute_tackle(sliding: bool) -> void:
    if tackle_cooldown > 0.0 or not pending_player_tackle.is_empty():
        return
    # Only commit a tackle when the opponent is genuinely within body-contact
    # range and still close to the ball. Long-range lunges caused phantom tackles.
    var opponent := _find_ball_carrier(1.35 if sliding else 1.10, 1.05)
    if opponent == null:
        game_message = "DEKATI PEMBAWA BOLA UNTUK TEKEL"
        return
    var lunge_direction := opponent.global_position - player.global_position
    lunge_direction.y = 0.0
    if lunge_direction.length_squared() > 0.01:
        player.velocity += lunge_direction.normalized() * (6.0 if sliding else 4.8)
    var clear_direction := player.global_position - opponent.global_position
    clear_direction.y = 0.0
    if clear_direction.length_squared() < 0.01:
        clear_direction = -player.global_transform.basis.z
    clear_direction = clear_direction.normalized()
    var opponent_impulse := clear_direction * (3.8 if sliding else 2.5)
    if not _queue_player_tackle_contact(opponent, opponent_impulse, clear_direction, 0.82 if sliding else 0.68, sliding):
        return
    tackle_cooldown = 1.15 if sliding else 0.82
    audio_manager.play_cue("tackle")
    _announce_commentary("tackle")

func _on_skill_pressed() -> void:
    if not is_instance_valid(player_skills) or not is_instance_valid(skill_select):
        return
    var nearby_opponents: Array[Node3D] = []
    for entry in away_team:
        var opponent: CharacterBody3D = entry["node"]
        if is_instance_valid(opponent):
            nearby_opponents.append(opponent)
    player_skills.set_opponents(nearby_opponents)
    var skills := SKILL_CATALOG_SCRIPT.all_skills()
    if skill_select.selected >= 0 and skill_select.selected < skills.size():
        if player_skills.request_skill(str(skills[skill_select.selected]["id"])):
            match_stats["skills"] = int(match_stats.get("skills", 0)) + 1
            audio_manager.play_cue("skill")
            _announce_commentary("skill")

func _queue_ball_contact(impulse: Vector3, delay: float, label: String, action: int) -> bool:
    if keeper_ball_carrier != null or not is_instance_valid(ball) or pending_ball_contact_time > 0.0 or not pending_ai_contacts.is_empty():
        return false
    if not is_instance_valid(player) or player.global_position.distance_to(ball.global_position) > 2.15:
        game_message = "BOLA TERLALU JAUH UNTUK MENENDANG"
        return false
    pending_ball_impulse = impulse
    # The animation contact event is authoritative. This short extra window is
    # only a safety fallback if a source clip or action signal cannot start.
    pending_ball_contact_time = maxf(0.04, delay + (0.08 if is_instance_valid(player_animation) else 0.0))
    pending_ball_contact_label = label
    pending_ball_contact_action = action
    pending_ball_contact_actor_id = player.get_instance_id()
    pending_ball_contact_marker_fired = false
    return true

func _apply_pending_ball_contact() -> void:
    if pending_ball_contact_time <= 0.0:
        return
    if is_instance_valid(ball):
        var contact_action := pending_ball_contact_action
        ball.freeze = false
        ball.linear_velocity += pending_ball_impulse / maxf(ball.mass, 0.001)
        ball.sleeping = false
        ball_last_touch_home = true
        game_message = pending_ball_contact_label
        if restart_delivery_pending and match_flow != null:
            match_flow.complete_restart()
            restart_delivery_pending = false
    pending_ball_contact_time = 0.0
    pending_ball_impulse = Vector3.ZERO
    pending_ball_contact_label = ""
    pending_ball_contact_actor_id = 0
    pending_ball_contact_action = TarkamAnimationDriver.Motion.PASS
    pending_ball_contact_marker_fired = false

func _resolve_ball_contact(delta: float) -> void:
    if pending_ball_contact_time <= 0.0:
        return
    if pending_ball_contact_marker_fired:
        _apply_pending_ball_contact()
        return
    pending_ball_contact_time = maxf(0.0, pending_ball_contact_time - delta)
    if pending_ball_contact_time > 0.0:
        return
    _apply_pending_ball_contact()

func _queue_ai_contact(
        actor: CharacterBody3D,
        animation: TarkamAnimationDriver,
        impulse: Vector3,
        action: int,
        duration: float,
        contact_time: float,
        home_team_contact: bool,
        capture_ball: bool = false
    ) -> bool:
    if keeper_ball_carrier != null or not is_instance_valid(actor) or not is_instance_valid(ball):
        return false
    if pending_ball_contact_time > 0.0 or not pending_ai_contacts.is_empty():
        return false
    if animation == null:
        if capture_ball and _can_keeper_secure_ball(actor):
            _begin_keeper_possession(actor, home_team_contact)
        else:
            if restart_delivery_pending:
                ball.freeze = false
            # Apply the impulse as an equivalent velocity change. This is deterministic
            # for both live gameplay and marker-driven tests, including immediately
            # after a frozen restart or a manually resumed rigid body.
            ball.linear_velocity += impulse / maxf(ball.mass, 0.001)
            ball.sleeping = false
            ball_last_touch_home = home_team_contact
            if restart_delivery_pending and match_flow != null:
                match_flow.complete_restart()
                restart_delivery_pending = false
        return true
    _connect_action_contact(animation, actor)
    var actor_id := actor.get_instance_id()
    pending_ai_contacts[actor_id] = {
        "impulse": impulse,
        "action": action,
        "home": home_team_contact,
        "actor": actor,
        "capture_ball": capture_ball,
        "time_left": maxf(0.04, contact_time + 0.08),
        "marker_fired": false,
        "restart_delivery": restart_delivery_pending,
    }
    animation.play_action(action, duration, contact_time)
    return true


func _apply_pending_ai_contact(actor_id: int, pending: Dictionary) -> void:
    if is_instance_valid(ball):
        var actor := pending.get("actor") as CharacterBody3D
        if bool(pending.get("capture_ball", false)) and _can_keeper_secure_ball(actor):
            _begin_keeper_possession(actor, bool(pending.get("home", false)))
        else:
            var pending_action := int(pending.get("action", -1))
            var is_restart_delivery := bool(pending.get("restart_delivery", false))
            if is_restart_delivery:
                ball.freeze = false
            var impulse: Vector3 = pending.get("impulse", Vector3.ZERO)
            # Convert central impulse to delta-v explicitly so the save/clear
            # takes effect on the exact animation contact frame.
            ball.linear_velocity += impulse / maxf(ball.mass, 0.001)
            ball.sleeping = false
            ball_last_touch_home = bool(pending.get("home", false))
            if is_restart_delivery and match_flow != null:
                match_flow.complete_restart()
                restart_delivery_pending = false
    pending_ai_contacts.erase(actor_id)

func _can_keeper_secure_ball(actor: CharacterBody3D) -> bool:
    return is_instance_valid(actor) and is_instance_valid(ball) and keeper_ball_carrier == null and ball.global_position.distance_to(actor.global_position + Vector3.UP * 0.8) <= 1.35 and ball.global_position.y <= 1.55 and ball.linear_velocity.length() <= 11.5

func _begin_keeper_possession(actor: CharacterBody3D, home_team_carrier: bool) -> void:
    if not _can_keeper_secure_ball(actor):
        return
    keeper_ball_carrier = actor
    keeper_hold_elapsed = 0.0
    ball_last_touch_home = home_team_carrier
    # Cancel the keeper's approach momentum at the instant the catch is secured.
    # The held-ball AI then keeps the actor planted while the ball follows the hand anchor.
    actor.velocity.x = 0.0
    actor.velocity.z = 0.0
    ball.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
    ball.freeze = true
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    _position_ball_at_keeper_hands()

func _clear_keeper_possession() -> void:
    keeper_ball_carrier = null
    keeper_hold_elapsed = 0.0
    pending_keeper_throw.clear()
    if is_instance_valid(ball) and ball.freeze:
        ball.freeze = false

func _position_ball_at_keeper_hands() -> void:
    if not is_instance_valid(keeper_ball_carrier) or not is_instance_valid(ball):
        return
    var hand_offset := keeper_ball_carrier.global_transform.basis * Vector3(0.0, 1.12, -0.42)
    ball.global_position = keeper_ball_carrier.global_position + hand_offset

func _update_keeper_possession(delta: float) -> void:
    if not pending_keeper_throw.is_empty():
        return
    if not is_instance_valid(keeper_ball_carrier):
        keeper_ball_carrier = null
        keeper_hold_elapsed = 0.0
        return
    _position_ball_at_keeper_hands()
    keeper_hold_elapsed += delta
    if keeper_hold_elapsed >= KEEPER_HOLD_MIN_TIME:
        _release_keeper_ball()

func _release_keeper_ball() -> void:
    if not is_instance_valid(keeper_ball_carrier) or not is_instance_valid(ball):
        _clear_keeper_possession()
        return
    var carrier := keeper_ball_carrier
    var carrier_is_home := false
    for entry in home_team:
        if entry.get("node") == carrier:
            carrier_is_home = true
            break
    var roster: Array[Dictionary] = home_team if carrier_is_home else away_team
    var attack_sign := home_attack_sign if carrier_is_home else -home_attack_sign
    var receiver: CharacterBody3D
    var best_score := INF
    for entry in roster:
        var teammate := entry.get("node") as CharacterBody3D
        if not is_instance_valid(teammate) or teammate == carrier:
            continue
        var distance := carrier.global_position.distance_to(teammate.global_position)
        if distance < 3.0 or distance > 16.0:
            continue
        var progress := (teammate.global_position.z - carrier.global_position.z) * attack_sign
        var score := distance - clampf(progress, -4.0, 8.0) * 0.25
        if score < best_score:
            best_score = score
            receiver = teammate
    var direction := Vector3(0.0, 0.0, attack_sign)
    if is_instance_valid(receiver):
        direction = receiver.global_position - carrier.global_position
        direction.y = 0.0
        direction = direction.normalized() if direction.length_squared() > 0.01 else Vector3(0.0, 0.0, attack_sign)
    pending_keeper_throw = {
        "actor_id": carrier.get_instance_id(),
        "impulse": direction * 7.8 + Vector3.UP * 2.2,
        "home": carrier_is_home
    }
    # Keep the ball anchored in the keeper's hands until the authored throw
    # reaches its release marker; the gameplay impulse is applied on that tick.
    var animation := carrier.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
    if is_instance_valid(animation):
        animation.play_action(
            TarkamAnimationDriver.Motion.KEEPER_THROW,
            KEEPER_THROW_DURATION,
            KEEPER_THROW_RELEASE_MARKER
        )
    else:
        _complete_keeper_ball_release()


func _complete_keeper_ball_release() -> void:
    if pending_keeper_throw.is_empty():
        return
    if not is_instance_valid(keeper_ball_carrier) or not is_instance_valid(ball):
        _clear_keeper_possession()
        return
    var release: Dictionary = pending_keeper_throw
    var impulse: Vector3 = release.get("impulse", Vector3.ZERO)
    pending_keeper_throw.clear()
    keeper_ball_carrier = null
    keeper_hold_elapsed = 0.0
    ball.freeze = false
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.apply_central_impulse(impulse)
    ball.sleeping = false
    # Catch ownership already records the defending team's last touch.
    if is_instance_valid(audio_manager):
        audio_manager.play_cue("kick")
    game_message = "KIPER MELEMPAR BOLA"

func _resolve_pending_ai_contacts(delta: float) -> void:
    for actor_id_value in pending_ai_contacts.keys():
        var actor_id := int(actor_id_value)
        var pending: Dictionary = pending_ai_contacts[actor_id]
        if bool(pending.get("marker_fired", false)):
            _apply_pending_ai_contact(actor_id, pending)
            continue
        var remaining := maxf(0.0, float(pending.get("time_left", 0.0)) - delta)
        if remaining <= 0.0:
            _apply_pending_ai_contact(actor_id, pending)
        else:
            pending["time_left"] = remaining
            pending_ai_contacts[actor_id] = pending


func _on_pass():
    if keeper_ball_carrier != null:
        game_message = "BOLA SEDANG DIPEGANG KIPER"
        return
    if pending_ball_contact_time > 0.0:
        game_message = "TUNGGU TENDANGAN SEBELUMNYA"
        return
    if not is_instance_valid(player) or not is_instance_valid(ball) or player.global_position.distance_to(ball.global_position) > 2.15:
        game_message = "DEKATI BOLA UNTUK UMPAN"
        return
    var best_receiver: CharacterBody3D
    var best_score := -INF
    var fallback_receiver: CharacterBody3D
    var fallback_distance := INF
    for entry in home_team:
        var teammate: CharacterBody3D = entry["node"]
        if teammate == player:
            continue
        var separation := player.global_position.distance_to(teammate.global_position)
        if separation < fallback_distance:
            fallback_distance = separation
            fallback_receiver = teammate
        if teammate.get_meta("keeper", false) or separation < 2.0 or separation > 12.0:
            continue
        var forward_progress := (teammate.global_position.z - player.global_position.z) * home_attack_sign
        var lateral_offset := absf(player.global_position.x - teammate.global_position.x)
        var pass_score := forward_progress * 1.35 - lateral_offset * 0.42 - separation * 0.12
        if forward_progress > 0.6 and pass_score > best_score:
            best_score = pass_score
            best_receiver = teammate
    if best_receiver == null:
        best_receiver = fallback_receiver
    if best_receiver == null:
        return
    var target := best_receiver.global_position - ball.global_position
    target.y = 0
    if target.length_squared() < 0.01:
        target = -player.global_transform.basis.z
    var pass_impulse := target.normalized() * 7.2 + Vector3.UP * 0.85
    if not _queue_ball_contact(pass_impulse, 0.18, "UMPAN", TarkamAnimationDriver.Motion.PASS):
        return
    match_stats["passes"] = int(match_stats.get("passes", 0)) + 1
    audio_manager.play_cue("kick")
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.PASS, 0.42, 0.18)
    _announce_commentary("pass")

func _reset_match_stats() -> void:
    match_stats = {"shots": 0, "passes": 0, "tackles": 0, "skills": 0}

func update_score():
    if is_instance_valid(hud):
        hud.text = "%s  %d  -  %d  MERAH" % [active_team_name, home_score, away_score]

func _find_camera_ball_carrier() -> CharacterBody3D:
    if not is_instance_valid(ball):
        return null
    var closest: CharacterBody3D
    var closest_distance := 1.65
    for roster in [home_team, away_team]:
        for entry in roster:
            var actor: CharacterBody3D = entry.get("node") as CharacterBody3D
            if not is_instance_valid(actor):
                continue
            var distance_to_ball := actor.global_position.distance_to(ball.global_position)
            if distance_to_ball < closest_distance:
                closest_distance = distance_to_ball
                closest = actor
    return closest

func update_camera(delta: float = 0.016) -> void:
    if not is_instance_valid(player) or not is_instance_valid(camera):
        return

    # The camera belongs to the selected footballer. Never switch its anchor
    # to whichever AI happens to be nearest the ball: that caused sudden pans
    # and made the joystick direction feel unrelated to the controlled player.
    var anchor_focus := player.global_position + Vector3(0.0, 0.85, 0.0)
    var focus_position := anchor_focus
    var ball_framing_extra := 0.0
    if is_instance_valid(ball):
        var ball_focus := ball.global_position + Vector3(0.0, 0.25, 0.0)
        var predicted_ball := ball_focus + Vector3(ball.linear_velocity.x, 0.0, ball.linear_velocity.z) * 0.22
        predicted_ball.y = ball_focus.y
        var ball_offset := predicted_ball - anchor_focus
        var horizontal_ball_distance := Vector2(ball_offset.x, ball_offset.z).length()
        # Frame both the controlled player and the ball. The previous 24% ball
        # bias left the ball outside the mobile viewport during kick-off and
        # long runs, making it appear to be missing.
        var ball_focus_weight := clampf(0.42 + horizontal_ball_distance * 0.012, 0.42, 0.55)
        focus_position = anchor_focus.lerp(predicted_ball, ball_focus_weight)
        # Widen smoothly only when the two gameplay subjects separate; preserve
        # the player's manual zoom setting and avoid sudden camera jumps.
        ball_framing_extra = clampf((horizontal_ball_distance - 3.0) * 0.20, 0.0, 3.0)

    # Contextual zoom keeps the player readable while tightening the view
    # during a controlled attack near goal. Defensive pressure widens it slightly.
    # camera_distance remains the user's manual zoom preference; this multiplier
    # only adds a smooth gameplay context adjustment on top of that preference.
    var context_zoom_target := 1.0
    if is_instance_valid(ball):
        var ball_distance := player.global_position.distance_to(ball.global_position)
        var attack_progress := player.global_position.z * home_attack_sign
        if ball_last_touch_home and ball_distance < 2.4 and attack_progress > 8.0:
            var approach := clampf((attack_progress - 8.0) / 10.0, 0.0, 1.0)
            context_zoom_target = lerpf(1.0, 0.84, approach)
        elif not ball_last_touch_home and ball.global_position.z * home_attack_sign < -8.0:
            context_zoom_target = 1.07
    var zoom_smooth := 1.0 - exp(-2.8 * maxf(delta, 0.0))
    camera_context_zoom = lerpf(camera_context_zoom, context_zoom_target, zoom_smooth)
    var effective_camera_distance := camera_distance * camera_context_zoom + ball_framing_extra
    var horizontal := cos(camera_pitch) * effective_camera_distance
    var offset := Vector3(sin(camera_yaw) * horizontal, sin(camera_pitch) * effective_camera_distance, cos(camera_yaw) * horizontal)
    var desired_position := focus_position + offset
    var smooth := 1.0 - exp(-5.5 * maxf(delta, 0.0))
    # Smooth orientation as well as position. An immediate look_at each frame
    # makes the horizon twitch when the player or ball changes direction quickly.
    var desired_transform := Transform3D(Basis(), desired_position)
    desired_transform = desired_transform.looking_at(focus_position, Vector3.UP)
    camera.global_transform = camera.global_transform.interpolate_with(desired_transform, smooth)

func _control_contains_viewport_point(control: Control, viewport_position: Vector2) -> bool:
    if not is_instance_valid(control) or not control.is_visible_in_tree():
        return false
    # InputEventScreenTouch.position is viewport-relative. Control.global_rect
    # is canvas-relative, so use the full CanvasLayer transform for hit testing.
    var local_position := control.get_global_transform_with_canvas().affine_inverse() * viewport_position
    return Rect2(Vector2.ZERO, control.size).has_point(local_position)

func _is_hud_control_at(screen_position: Vector2) -> bool:
    # _input runs before GUI dispatch. Do not let a camera gesture steal taps
    # intended for visible buttons (notably PAUSE and portrait GANTI).
    for control in hud_buttons.values():
        if _control_contains_viewport_point(control, screen_position):
            return true
    for control in [pause_button, halftime_button, skill_select, pause_panel, result_panel]:
        if _control_contains_viewport_point(control, screen_position):
            return true
    return false

func _get_hud_button_at(screen_position: Vector2) -> String:
    if not match_controls_enabled:
        return ""
    for caption in hud_buttons:
        var button: Button = hud_buttons[caption]
        if is_instance_valid(button) and button.visible and not button.disabled and _control_contains_viewport_point(button, screen_position):
            return str(caption)
    return ""

func _begin_hud_touch(caption: String, finger: int) -> void:
    if hud_touch_owners.has(finger):
        return
    hud_touch_owners[finger] = caption
    var active_count := int(hud_button_touch_counts.get(caption, 0))
    hud_button_touch_counts[caption] = active_count + 1
    if active_count == 0:
        var button: Button = hud_buttons.get(caption)
        if is_instance_valid(button):
            button.modulate = Color(1.16, 1.16, 1.16, 1.0)
        var action: Dictionary = hud_button_actions.get(caption, {})
        var down: Callable = action.get("down", Callable())
        if down.is_valid():
            down.call()

func _end_hud_touch(finger: int) -> void:
    if not hud_touch_owners.has(finger):
        return
    var caption := str(hud_touch_owners[finger])
    hud_touch_owners.erase(finger)
    var active_count := maxi(0, int(hud_button_touch_counts.get(caption, 0)) - 1)
    hud_button_touch_counts[caption] = active_count
    if active_count == 0:
        var button: Button = hud_buttons.get(caption)
        if is_instance_valid(button):
            button.modulate = Color.WHITE
        var action: Dictionary = hud_button_actions.get(caption, {})
        var up: Callable = action.get("up", Callable())
        if up.is_valid():
            up.call()

func _release_all_hud_touches() -> void:
    var active_fingers: Array = hud_touch_owners.keys()
    for finger in active_fingers:
        _end_hud_touch(int(finger))

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            # Raw screen touches are tracked independently by finger ID. This
            # lets a joystick finger and an action-button finger stay active.
            var caption := _get_hud_button_at(event.position)
            if not caption.is_empty():
                _begin_hud_touch(caption, event.index)
                get_viewport().set_input_as_handled()
                return
            if match_controls_enabled and is_instance_valid(joystick) and _control_contains_viewport_point(joystick, event.position):
                joystick.handle_viewport_touch(event)
                get_viewport().set_input_as_handled()
                return
        elif hud_touch_owners.has(event.index):
            _end_hud_touch(event.index)
            get_viewport().set_input_as_handled()
            return
        elif is_instance_valid(joystick) and joystick.finger_id == event.index:
            joystick.handle_viewport_touch(event)
            get_viewport().set_input_as_handled()
            return

        var viewport_size := get_viewport().get_visible_rect().size
        # Camera orbit is restricted to the open upper-right area, excluding
        # every visible HUD control so UI taps are never consumed as gestures.
        if event.pressed and match_controls_enabled and camera_touch_index == -1 and event.position.x > viewport_size.x * 0.48 and event.position.y < viewport_size.y * 0.62 and not _is_hud_control_at(event.position):
            camera_dragging = true
            camera_touch_index = event.index
            camera_last_pointer = event.position
        elif not event.pressed and event.index == camera_touch_index:
            camera_dragging = false
            camera_touch_index = -1
    elif event is InputEventScreenDrag:
        if hud_touch_owners.has(event.index):
            var caption := str(hud_touch_owners[event.index])
            var button: Button = hud_buttons.get(caption)
            if not is_instance_valid(button) or not _control_contains_viewport_point(button, event.position):
                _end_hud_touch(event.index)
            get_viewport().set_input_as_handled()
            return
        if is_instance_valid(joystick) and joystick.finger_id == event.index:
            joystick.handle_viewport_drag(event)
            get_viewport().set_input_as_handled()
            return
        if camera_dragging and event.index == camera_touch_index:
            _orbit_camera(event.relative)
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_RIGHT:
            camera_dragging = event.pressed
            camera_last_pointer = event.position
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            camera_distance = clampf(camera_distance - 1.0, 8.0, 15.0)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            camera_distance = clampf(camera_distance + 1.0, 8.0, 15.0)
    elif event is InputEventMouseMotion and camera_dragging:
        _orbit_camera(event.relative)
    elif event is InputEventMagnifyGesture:
        camera_distance = clampf(camera_distance / event.factor, 8.0, 15.0)

func _orbit_camera(delta_pointer: Vector2) -> void:
    camera_yaw -= delta_pointer.x * 0.006
    camera_pitch = clampf(camera_pitch + delta_pointer.y * 0.004, deg_to_rad(16.0), deg_to_rad(48.0))

func move_ai(team: Array[Dictionary], is_home_team: bool, delta: float):
    var closest: CharacterBody3D
    var best_arrival_time := INF
    var team_key := 1 if is_home_team else 0
    var ball_prediction: Dictionary = BALL_INTERCEPT_SCRIPT.predict_landing_position(ball.global_position, ball.linear_velocity)
    var ball_focus_position: Vector3 = ball_prediction["position"] if bool(ball_prediction.get("airborne", false)) else ball.global_position
    var intercept_base_speed := 3.1 if is_home_team else 2.8
    if not is_home_team and match_config != null:
        intercept_base_speed *= [0.88, 1.0, 1.18][clampi(match_config.difficulty - 1, 0, 2)]
    for entry in team:
        var candidate: CharacterBody3D = entry["node"]
        if candidate == player or candidate.get_meta("keeper", false):
            continue
        if float(candidate.get_meta("fall_time", 0.0)) > 0.25:
            continue
        var to_focus := ball_focus_position - candidate.global_position
        to_focus.y = 0.0
        var candidate_arrival_time := AI_INTERCEPT_SELECTION_SCRIPT.estimate_arrival_time(
            to_focus.length(), candidate.velocity, to_focus, intercept_base_speed
        )
        if candidate_arrival_time < best_arrival_time:
            best_arrival_time = candidate_arrival_time
            closest = candidate

    # Keep the current chaser unless another teammate can arrive meaningfully sooner.
    # A short time margin prevents role oscillation while still allowing a better
    # positioned or already-moving player to take over the loose-ball contest.
    var previous_chaser_id := int(ai_chaser_ids.get(team_key, 0))
    if previous_chaser_id != 0:
        for entry in team:
            var previous_chaser: CharacterBody3D = entry["node"]
            if previous_chaser.get_instance_id() != previous_chaser_id:
                continue
            if previous_chaser != player and not previous_chaser.get_meta("keeper", false) and float(previous_chaser.get_meta("fall_time", 0.0)) <= 0.25:
                var previous_to_focus := ball_focus_position - previous_chaser.global_position
                previous_to_focus.y = 0.0
                var previous_arrival_time := AI_INTERCEPT_SELECTION_SCRIPT.estimate_arrival_time(
                    previous_to_focus.length(), previous_chaser.velocity, previous_to_focus, intercept_base_speed
                )
                if AI_INTERCEPT_SELECTION_SCRIPT.should_keep_current_chaser(previous_arrival_time, best_arrival_time):
                    closest = previous_chaser
            break
    # When the controlled home player already has the ball, nearby teammates
    # should open passing lanes instead of crowding the same ball carrier.
    var controlled_player_has_ball := is_home_team and ball_last_touch_home and is_instance_valid(player) and player.global_position.distance_to(ball.global_position) <= 1.15
    if controlled_player_has_ball:
        closest = null
    if is_instance_valid(closest):
        ai_chaser_ids[team_key] = closest.get_instance_id()
    else:
        ai_chaser_ids.erase(team_key)

    # Assign non-chasing teammates distinct, balanced lanes around the same
    # landing focus. This prevents every runner from converging on one rebound.
    var support_candidates: Array[Dictionary] = []
    for support_entry in team:
        var support_bot: CharacterBody3D = support_entry["node"]
        if support_bot == player or support_bot == closest or support_bot.get_meta("keeper", false):
            continue
        if float(support_bot.get_meta("fall_time", 0.0)) > 0.25:
            continue
        support_candidates.append(support_entry)
    support_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        var a_home: Vector3 = a["home"]
        var b_home: Vector3 = b["home"]
        return a_home.x < b_home.x
    )
    var support_lane_offsets: Dictionary = {}
    for support_index in range(support_candidates.size()):
        var support_bot: CharacterBody3D = support_candidates[support_index]["node"]
        support_lane_offsets[support_bot.get_instance_id()] = SECOND_BALL_SUPPORT_SCRIPT.get_lane_offset(
            support_index, support_candidates.size()
        )

    var assigned_marks: Dictionary = {}
    for entry in team:
        var bot: CharacterBody3D = entry["node"]
        if bot == player:
            continue
        var fall_time := float(bot.get_meta("fall_time", 0.0))
        if fall_time > 0.0:
            fall_time = maxf(0.0, fall_time - delta)
            bot.set_meta("fall_time", fall_time)
            bot.velocity.x = move_toward(bot.velocity.x, 0.0, 14.0 * delta)
            bot.velocity.z = move_toward(bot.velocity.z, 0.0, 14.0 * delta)
            if bot.is_on_floor():
                bot.velocity.y = 0.0
            bot.move_and_slide()
            _clamp_actor_to_pitch(bot)
            if fall_time <= 0.0:
                var recovery_animation := bot.get_node_or_null("AnimationDriver")
                if recovery_animation != null and recovery_animation.has_method("play_action"):
                    recovery_animation.play_action(TarkamAnimationDriver.Motion.RECOVER, 0.48)
            continue
        var home: Vector3 = entry["home"]
        var team_attack_sign := home_attack_sign if is_home_team else -home_attack_sign
        var player_role := str(bot.get_meta("position_name", "MF"))
        var target = home
        if bot.get_meta("keeper", false):
            if bot == keeper_ball_carrier:
                # Once possession is secured, settle in place instead of continuing
                # to track the now-frozen ball and drifting during the distribution hold.
                target = bot.global_position
            else:
                var own_goal_z: float = home.z
                var predicted_ball_x: float = ball.global_position.x
                var moving_toward_goal := ball.linear_velocity.z * -team_attack_sign > 0.35
                if moving_toward_goal:
                    var time_to_goal := (own_goal_z - ball.global_position.z) / ball.linear_velocity.z
                    if time_to_goal > 0.0 and time_to_goal < 1.8:
                        predicted_ball_x += ball.linear_velocity.x * time_to_goal
                # Shade toward the projected shot lane while retaining a central goal position.
                var shot_lane_x := clampf(predicted_ball_x, -3.1, 3.1)
                target.x = lerpf(clampf(ball.global_position.x, -2.7, 2.7), shot_lane_x, 0.72)
                target.z = home.z
        elif bot == closest:
            # When a delivery is airborne, converge on its predicted landing zone
            # so the first receiver can contest the drop and teammates can attack
            # the loose second ball. Ground-ball pursuit retains the short lead.
            if bool(ball_prediction.get("airborne", false)):
                target = ball_focus_position
            else:
                var intercept_time := clampf(bot.global_position.distance_to(ball.global_position) / 4.2, 0.0, 0.62)
                target = ball.global_position + ball.linear_velocity * intercept_time
                target.y = _pitch_ground_y(target.x, target.z) + 0.02
            target.x = clampf(target.x, -10.0, 10.0)
            target.z = clampf(target.z, -19.0, 19.0)
        elif ball_last_touch_home == is_home_team:
            # Teammates without the ball create forward and diagonal passing options.
            # The attack direction follows the active half; teams exchange ends at halftime.
            var attack_sign := home_attack_sign if is_home_team else -home_attack_sign
            # Preserve each player's natural lane while shifting the support shape
            # toward the ball; stagger depth so runners do not form one flat line.
            var ball_side_shift := clampf(ball_focus_position.x * 0.22, -1.8, 1.8)
            var role_depth_scale := TEAM_TACTICAL_ROLES_SCRIPT.attack_depth_scale(player_role)
            var role_lane_scale := TEAM_TACTICAL_ROLES_SCRIPT.attack_lane_scale(player_role)
            var aerial_lane_offset := float(support_lane_offsets.get(bot.get_instance_id(), 0.0)) if bool(ball_prediction.get("airborne", false)) else 0.0
            # Keep the player's formation lane as the anchor. The previous
            # ball-centred support target pulled every non-chaser into a narrow
            # cluster around the carrier, even when their role was CB or FB.
            var home_lane := home.x * maxf(role_lane_scale, 0.72)
            var support_lane := clampf(home_lane + ball_side_shift * 0.32 + aerial_lane_offset, -8.8, 8.8)
            var role_depth := clampf((-home.z * attack_sign - 2.0) * 0.11, 0.0, 1.35)
            var support_depth := (2.0 + role_depth + clampf(absf(home.x) * 0.08, 0.0, 0.5)) * role_depth_scale
            # Move forward from the home slot by a role-specific amount rather
            # than relocating the whole line beside the ball.
            target = home + Vector3(
                (support_lane - home.x) * 0.55,
                0.0,
                attack_sign * support_depth + clampf(ball_focus_position.z - home.z, -2.0, 2.0) * 0.16
            )
            # Strikers remain the primary depth runners and seek the open channel.
            if player_role in ["ST", "FW", "CF", "LW", "RW"] and ball_focus_position.z * attack_sign > 5.0:
                var opposing_roster: Array[Dictionary] = away_team if is_home_team else home_team
                var opponent_positions: Array[Vector3] = []
                var last_defender_progress := 0.0
                for opponent_entry in opposing_roster:
                    var opponent_actor: CharacterBody3D = opponent_entry["node"]
                    if opponent_actor.get_meta("keeper", false) or float(opponent_actor.get_meta("fall_time", 0.0)) > 0.25:
                        continue
                    opponent_positions.append(opponent_actor.global_position)
                    last_defender_progress = maxf(last_defender_progress, opponent_actor.global_position.z * attack_sign)
                var ball_progress := ball_focus_position.z * attack_sign
                var striker_progress := TEAM_TACTICAL_ROLES_SCRIPT.striker_run_progress(ball_progress, last_defender_progress)
                target.z = striker_progress * attack_sign
                target.x += TEAM_TACTICAL_ROLES_SCRIPT.choose_open_channel(
                    ball_focus_position.x, striker_progress, attack_sign, opponent_positions
                )
            target.x = clampf(target.x, -9.2, 9.2)
            target.z = clampf(target.z, -18.5, 18.5)
        else:
            # After possession is lost, the closest player counter-presses while
            # teammates take distinct goal-side marks and close the passing lanes.
            var defending_half := ball_focus_position.z * (home_attack_sign if is_home_team else -home_attack_sign) < 0.0
            if defending_half:
                var opponents: Array[Dictionary] = away_team if is_home_team else home_team
                var marked_opponent: CharacterBody3D
                var mark_score := INF
                var own_goal := Vector3(0, 0, -team_attack_sign * 20.5)
                for opponent_entry in opponents:
                    var opponent: CharacterBody3D = opponent_entry["node"]
                    if opponent == bot or opponent.get_meta("keeper", false) or float(opponent.get_meta("fall_time", 0.0)) > 0.25:
                        continue
                    var distance_to_lane := opponent.global_position.distance_to(home)
                    var distance_to_ball := opponent.global_position.distance_to(ball_focus_position)
                    # Prefer nearby threats, but penalize an opponent already assigned
                    # to another defender so the back line spreads its coverage.
                    var score := distance_to_lane * 0.62 + distance_to_ball * 0.38
                    if assigned_marks.has(opponent.get_instance_id()):
                        score += 5.0
                    if score < mark_score:
                        mark_score = score
                        marked_opponent = opponent
                if marked_opponent != null:
                    assigned_marks[marked_opponent.get_instance_id()] = bot.get_instance_id()
                    var goal_side := own_goal - marked_opponent.global_position
                    goal_side.y = 0.0
                    if goal_side.length_squared() > 0.01:
                        goal_side = goal_side.normalized()
                    var cover_distance := TEAM_TACTICAL_ROLES_SCRIPT.defensive_cover_distance(player_role)
                    var defensive_lane_scale := TEAM_TACTICAL_ROLES_SCRIPT.defensive_shift_scale(player_role)
                    var goal_cover := marked_opponent.global_position + goal_side * cover_distance
                    goal_cover.x += home.x * defensive_lane_scale
                    var passing_lane_cover := ball_focus_position.lerp(marked_opponent.global_position, 0.58)
                    target = goal_cover.lerp(passing_lane_cover, 0.38)
                    target.x = clampf(target.x, -8.5, 8.5)
                    target.z = clampf(target.z, -18.5, 18.5)
            else:
                # When the ball is away, keep a compact shape and shift toward its side.
                target = home + Vector3(0, 0, clampf(ball_focus_position.z - home.z, -3.0, 3.0) * 0.25)

        var bite_time := maxf(0.0, float(bot.get_meta("skill_bite_time", 0.0)) - delta)
        if bite_time > 0.0:
            bot.set_meta("skill_bite_time", bite_time)
            var bite_target: Vector3 = bot.get_meta("skill_bite_target", target)
            target = bite_target
        else:
            bot.set_meta("skill_bite_time", 0.0)
        var direction: Vector3 = target - bot.global_position
        direction.y = 0
        var ai_sprinting := bot == closest and bot.global_position.distance_to(ball_focus_position) > 5.5
        var current_ai_velocity := Vector3(bot.velocity.x, 0.0, bot.velocity.z)
        ai_sprinting = ai_sprinting and STAMINA_SYSTEM_SCRIPT.can_sprint(_get_actor_stamina(bot))
        var ai_moving := direction.length_squared() > 0.64 or current_ai_velocity.length_squared() > 0.25
        _update_actor_stamina(
            bot, delta, ai_sprinting, ai_moving,
            bot.global_position.distance_to(ball.global_position) < 1.65
        )
        if direction.length() > 0.8:
            direction = direction.normalized()
            var opponent_scale := 1.0
            if not is_home_team and match_config != null:
                opponent_scale = [0.88, 1.0, 1.18][clampi(match_config.difficulty - 1, 0, 2)]
            # AI should move with a measured football pace, not sprint constantly.
            var ai_speed := (2.65 if is_home_team else 2.5) * opponent_scale
            if ai_sprinting:
                ai_speed *= 1.12
            var desired_ai_velocity: Vector3 = direction * ai_speed
            current_ai_velocity = _accelerate_horizontal(
                current_ai_velocity, desired_ai_velocity, delta,
                12.5, 10.5, 18.0, 17.0, ai_sprinting
            )
        else:
            current_ai_velocity = _accelerate_horizontal(
                current_ai_velocity, Vector3.ZERO, delta,
                12.5, 10.5, 18.0, 17.0, false
            )
        bot.velocity.x = current_ai_velocity.x
        bot.velocity.z = current_ai_velocity.z
        if current_ai_velocity.length_squared() > 0.04:
            var ai_turn_rate := 7.5 if ai_sprinting else 9.5
            bot.rotation.y = lerp_angle(bot.rotation.y, atan2(-current_ai_velocity.x, -current_ai_velocity.z), minf(delta * ai_turn_rate, 1.0))
        if bot.is_on_floor():
            bot.velocity.y = 0.0
        else:
            bot.velocity.y = maxf(bot.velocity.y - 24.0 * delta, -18.0)
        bot.move_and_slide()
        _clamp_actor_to_pitch(bot)
        if bot.is_on_floor() and bot.global_position.y < 0.02:
            bot.global_position.y = 0.02
        var bot_id := bot.get_instance_id()
        var bot_animation := bot.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
        var tackle_timer := maxf(0.0, float(ai_tackle_cooldowns.get(bot_id, 0.0)) - delta)
        ai_tackle_cooldowns[bot_id] = tackle_timer
        # A controlled, close-range tackle: only challenge a reachable ground ball.
        # The cooldown prevents repeated magnet-like kicks from the same defender.
        var tackle_distance := bot.global_position.distance_to(ball.global_position)
        var facing_ball := -bot.global_transform.basis.z
        var to_ball := ball.global_position - bot.global_position
        to_ball.y = 0.0
        var can_challenge: bool = bot == closest and not bot.get_meta("keeper", false) and ball_last_touch_home != is_home_team and tackle_timer <= 0.0 and tackle_distance < 1.0 and ball.global_position.y < 0.60 and ball.linear_velocity.length() < 3.6 and to_ball.length_squared() > 0.01 and facing_ball.dot(to_ball.normalized()) > 0.20
        if can_challenge:
            var clearance_direction := Vector3(0, 0, home_attack_sign if is_home_team else -home_attack_sign)
            var side_pressure := signf(bot.global_position.x - ball.global_position.x) * 0.18
            clearance_direction.x = side_pressure
            var tackle_impulse := clearance_direction.normalized() * 3.2 + Vector3.UP * 0.28
            if _queue_ai_contact(bot, bot_animation, tackle_impulse, TarkamAnimationDriver.Motion.TACKLE, 0.42, 0.16, is_home_team):
                bot.velocity.x -= clearance_direction.x * 1.0
                bot.velocity.z += clearance_direction.z * 0.65
                ai_tackle_cooldowns[bot_id] = 1.15
        var kick_cooldown := maxf(0.0, float(ai_kick_cooldowns.get(bot_id, 0.0)) - delta)
        ai_kick_cooldowns[bot_id] = kick_cooldown
        if bot == closest and kick_cooldown <= 0.0 and bot.global_position.distance_to(ball.global_position) < 1.45 and ball.linear_velocity.length() < 2.0:
            # Choose a forward receiver using progress, passing distance and available space.
            var best_receiver: CharacterBody3D
            var best_receiver_score := -INF
            var opposing_team: Array[Dictionary] = away_team if is_home_team else home_team
            for teammate_entry in team:
                var teammate: CharacterBody3D = teammate_entry["node"]
                if teammate == bot or teammate.get_meta("keeper", false) or float(teammate.get_meta("fall_time", 0.0)) > 0.25 or teammate.global_position.y < -0.1:
                    continue
                var separation := teammate.global_position.distance_to(bot.global_position)
                var forward_progress := (teammate.global_position.z - bot.global_position.z) * team_attack_sign
                if separation < 2.5 or separation > 10.5 or forward_progress < 0.8:
                    continue
                var nearest_marker := INF
                for opponent_entry in opposing_team:
                    var marker: CharacterBody3D = opponent_entry["node"]
                    if marker.get_meta("keeper", false) or float(marker.get_meta("fall_time", 0.0)) > 0.25:
                        continue
                    nearest_marker = minf(nearest_marker, marker.global_position.distance_to(teammate.global_position))
                var available_space := clampf(nearest_marker, 0.0, 5.0)
                var receiver_score := forward_progress - separation * 0.18 + available_space * 0.42
                if receiver_score > best_receiver_score:
                    best_receiver_score = receiver_score
                    best_receiver = teammate
            var nearest_pressure := INF
            for opponent_entry in opposing_team:
                var marker: CharacterBody3D = opponent_entry["node"]
                if marker.get_meta("keeper", false) or float(marker.get_meta("fall_time", 0.0)) > 0.25:
                    continue
                nearest_pressure = minf(nearest_pressure, marker.global_position.distance_to(bot.global_position))
            var is_pressured := nearest_pressure < 3.0
            var attack_direction := Vector3.ZERO
            var is_pass := best_receiver != null and (is_pressured or int(bot_id % 3) == 0)
            if is_pass:
                attack_direction = best_receiver.global_position - ball.global_position
            else:
                var goal_z := team_attack_sign * 20.5
                attack_direction = Vector3(0, 0, goal_z) - ball.global_position
            attack_direction.y = 0
            if attack_direction.length_squared() > 0.01:
                var kick_power := 5.2 if is_pass else (5.0 if is_home_team else 5.5)
                var kick_action := TarkamAnimationDriver.Motion.PASS if is_pass else TarkamAnimationDriver.Motion.SHOOT
                var kick_duration := 0.48 if is_pass else 0.62
                var kick_contact_time := 0.20 if is_pass else 0.24
                var kick_impulse := attack_direction.normalized() * kick_power + Vector3.UP * (0.65 if is_pass else 1.0)
                if _queue_ai_contact(bot, bot_animation, kick_impulse, kick_action, kick_duration, kick_contact_time, is_home_team):
                    ai_kick_cooldowns[bot_id] = 0.9
        # Route AI locomotion through its AnimationDriver as well as player actions.
        # Directly calling BodyVisual.set_locomotion() was overwritten on the next
        # AnimationDriver frame, whose cached movement_speed remained zero.
        var locomotion_animation := bot.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
        if locomotion_animation != null:
            var bot_speed := Vector2(bot.velocity.x, bot.velocity.z).length()
            var bot_was_dribbling := locomotion_animation.motion == TarkamAnimationDriver.Motion.DRIBBLE
            var bot_ball_distance := 1.95 if bot_was_dribbling else 1.65
            var bot_has_ball := bot.global_position.distance_to(ball.global_position) < bot_ball_distance
            locomotion_animation.set_motion_from_speed(bot_speed, bot_has_ball, ai_sprinting)
        var bot_visual = bot.get_node_or_null("BodyVisual")
        if bot.get_meta("keeper", false):
            var keeper_id := bot.get_instance_id()
            var cooldown := maxf(0.0, float(keeper_save_cooldowns.get(keeper_id, 0.0)) - delta)
            keeper_save_cooldowns[keeper_id] = cooldown
            if cooldown <= 0.0 and bot_visual != null:
                bot_visual.rotation.z = move_toward(bot_visual.rotation.z, 0.0, delta * 2.0)
            var ball_to_keeper := bot.global_position.distance_to(ball.global_position)
            var ball_heading_to_goal := ball.linear_velocity.z * -team_attack_sign > 0.5
            var time_to_goal := INF
            var projected_shot_x := ball.global_position.x
            if ball_heading_to_goal:
                time_to_goal = (home.z - ball.global_position.z) / ball.linear_velocity.z
                if time_to_goal > 0.0 and time_to_goal < 1.8:
                    projected_shot_x += ball.linear_velocity.x * time_to_goal
            var shot_inside_frame := absf(projected_shot_x) <= 4.0
            var save_threat := ball_heading_to_goal and time_to_goal > 0.0 and time_to_goal < 1.15 and shot_inside_frame
            if cooldown <= 0.0 and ball_to_keeper < 4.2 and ball.linear_velocity.length() > 2.0 and save_threat:
                var dive_side := signf(projected_shot_x - bot.global_position.x)
                if is_zero_approx(dive_side):
                    dive_side = 1.0 if int(keeper_id % 2) == 0 else -1.0
                var clear_direction := Vector3(ball.global_position.x - bot.global_position.x, 0, team_attack_sign).normalized()
                if clear_direction.length_squared() < 0.01:
                    clear_direction = Vector3(0, 0, team_attack_sign)
                var save_contact_time := 0.18
                var save_motion := TarkamAnimationDriver.Motion.KEEPER_DIVE
                if ball.global_position.y >= 1.35:
                    # High shots are parried across the keeper's body, not caught.
                    var world_dive := Vector3(dive_side, 0.0, 0.0)
                    var local_dive_side := world_dive.dot(bot.global_transform.basis.x)
                    save_motion = (
                        TarkamAnimationDriver.Motion.KEEPER_PARRY_RIGHT
                        if local_dive_side >= 0.0
                        else TarkamAnimationDriver.Motion.KEEPER_PARRY_LEFT
                    )
                    save_contact_time = 0.28
                elif KEEPER_SAVE_DECISION_SCRIPT.can_secure_at_contact(
                        ball.global_position, ball.linear_velocity, bot.global_position, save_contact_time
                    ):
                    save_motion = TarkamAnimationDriver.Motion.KEEPER_CATCH
                var save_duration := 0.62 if save_motion == TarkamAnimationDriver.Motion.KEEPER_CATCH else 0.78
                var desired_ball_velocity := clear_direction * 7.0 + Vector3.UP * 1.8
                var save_impulse := (desired_ball_velocity - ball.linear_velocity) * ball.mass
                var keeper_animation := bot.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
                if _queue_ai_contact(bot, keeper_animation, save_impulse, save_motion, save_duration, save_contact_time, is_home_team, save_motion == TarkamAnimationDriver.Motion.KEEPER_CATCH):
                    bot.velocity.x += dive_side * 3.8
                    bot.velocity.y = 1.7
                    # Preserve the keeper's immediate physical dive; the ball deflection
                    # itself is synchronized to the authored catch/dive contact marker.
                    bot.move_and_slide()
                    keeper_save_cooldowns[keeper_id] = 1.25

func check_goal():
    if restart_countdown > 0.0 or ball.freeze or keeper_ball_carrier != null:
        return
    var position := ball.global_position
    if MATCH_GEOMETRY_SCRIPT.has_fully_crossed_goal_line(position):
        if MATCH_GEOMETRY_SCRIPT.is_inside_goal_frame(position):
            var home_scored := position.z * home_attack_sign > 0.0
            if home_scored:
                home_score += 1
                match_flow.register_goal(true)
            else:
                away_score += 1
                match_flow.register_goal(false)
            audio_manager.play_cue("goal")
            _announce_commentary("goal", true)
            update_score()
            game_message = "GOL!"
            _reset_for_kickoff(not home_scored)
        else:
            var restart := RESTART_RULES_SCRIPT.resolve_goal_restart(position, home_attack_sign, ball_last_touch_home)
            _start_restart(str(restart["kind"]), bool(restart["awarded_home"]), restart["position"])
        return
    if MATCH_GEOMETRY_SCRIPT.has_fully_crossed_touchline(position):
        var restart := RESTART_RULES_SCRIPT.resolve_throw_in(position, ball_last_touch_home)
        _start_restart(str(restart["kind"]), bool(restart["awarded_home"]), restart["position"])

func reset_ball():
    _reset_ball_to(Vector3(0, 0.20, 0))

func _switch_ends_for_second_half() -> void:
    if home_attack_sign > 0.0:
        return
    for roster in [home_team, away_team]:
        for entry in roster:
            var actor: CharacterBody3D = entry["node"]
            var home_position: Vector3 = entry["home"]
            home_position.z = -home_position.z
            home_position = _grounded_pitch_position(home_position)
            entry["home"] = home_position
            var actor_position := actor.global_position
            actor_position.z = -actor_position.z
            actor.global_position = _grounded_pitch_position(actor_position)
            actor.rotation.y = wrapf(actor.rotation.y + PI, -PI, PI)
    home_attack_sign = 1.0

func _restore_first_half_ends() -> void:
    if home_attack_sign < 0.0:
        return
    for roster in [home_team, away_team]:
        for entry in roster:
            var actor: CharacterBody3D = entry["node"]
            var home_position: Vector3 = entry["home"]
            home_position.z = -home_position.z
            home_position = _grounded_pitch_position(home_position)
            entry["home"] = home_position
            var actor_position := actor.global_position
            actor_position.z = -actor_position.z
            actor.global_position = _grounded_pitch_position(actor_position)
            actor.rotation.y = wrapf(actor.rotation.y + PI, -PI, PI)
    home_attack_sign = -1.0

func _reset_team_runtime_state() -> void:
    _clear_keeper_possession()
    for roster in [home_team, away_team]:
        for entry in roster:
            var actor: CharacterBody3D = entry["node"]
            if not is_instance_valid(actor):
                continue
            actor.velocity = Vector3.ZERO
            actor.set_meta("fall_time", 0.0)
            actor.set_meta("skill_bite_time", 0.0)
            actor.set_meta("skill_bite_target", actor.global_position)
            var animation := actor.get_node_or_null("AnimationDriver")
            if animation != null and animation.has_method("reset_motion"):
                animation.call("reset_motion")
            var skills := actor.get_node_or_null("SkillController")
            if skills != null and skills.has_method("reset_state"):
                skills.call("reset_state")
    ai_kick_cooldowns.clear()
    ai_tackle_cooldowns.clear()
    keeper_save_cooldowns.clear()
    ai_chaser_ids.clear()
    pending_ai_contacts.clear()
    pending_player_tackle.clear()
    tackle_cooldown = 0.0
    header_cooldown = 0.0
    pending_ball_contact_time = 0.0
    pending_ball_impulse = Vector3.ZERO
    pending_ball_contact_label = ""
    pending_ball_contact_actor_id = 0
    pending_ball_contact_action = TarkamAnimationDriver.Motion.PASS
    pending_ball_contact_marker_fired = false
    pending_ai_contacts.clear()
    pending_player_tackle.clear()
    dribble_touch_time = 0.0
    shot_charge_active = false
    shot_charge_time = 0.0
    move_axis = Vector2.ZERO
    manual_steering_grace = 0.0
    _clear_control_holds()

func _reset_for_kickoff(awarded_home: bool = true) -> void:
    _reset_team_runtime_state()
    for entry in home_team:
        var actor: CharacterBody3D = entry["node"]
        actor.global_position = entry["home"]
        actor.velocity = Vector3.ZERO
    for entry in away_team:
        var actor: CharacterBody3D = entry["node"]
        actor.global_position = entry["home"]
        actor.velocity = Vector3.ZERO
    ai_kick_cooldowns.clear()
    keeper_save_cooldowns.clear()
    move_axis = Vector2.ZERO
    _clear_control_holds()
    _start_restart("KICK OFF", awarded_home, Vector3(0, 0.20, 0))

func _start_restart(kind: String, awarded_home: bool, location: Vector3) -> void:
    _clear_keeper_possession()
    # Never carry a delayed kick across a goal, throw-in, corner, or kickoff.
    pending_ball_contact_time = 0.0
    pending_ball_impulse = Vector3.ZERO
    pending_ball_contact_label = ""
    pending_ball_contact_actor_id = 0
    pending_ball_contact_action = TarkamAnimationDriver.Motion.PASS
    pending_ball_contact_marker_fired = false
    pending_ai_contacts.clear()
    pending_player_tackle.clear()
    restart_delivery_pending = false
    restart_type = kind
    restart_team_home = awarded_home
    if audio_manager != null:
        audio_manager.play_restart_cue(kind)
    var commentary_event := "throw_in"
    match kind:
        "TENDANGAN SUDUT":
            commentary_event = "corner"
        "TENDANGAN GAWANG":
            commentary_event = "goal_kick"
        "LEMPARAN KE DALAM":
            commentary_event = "throw_in"
        "KICK OFF":
            commentary_event = "kickoff"
    _announce_commentary(commentary_event)
    restart_countdown = 2.6
    _set_match_controls_enabled(false)
    if match_flow != null:
        match_flow.clock_running = false
    restart_taker = null
    move_axis = Vector2.ZERO
    _clear_control_holds()
    var restart_team: Array[Dictionary] = home_team if awarded_home else away_team
    var nearest_distance := INF
    for entry in restart_team:
        var actor: CharacterBody3D = entry["node"]
        actor.velocity = Vector3.ZERO
        if actor.get_meta("keeper", false):
            continue
        var distance := actor.global_position.distance_to(location)
        if distance < nearest_distance:
            nearest_distance = distance
            restart_taker = actor
    var defending_team: Array[Dictionary] = away_team if awarded_home else home_team
    for entry in defending_team:
        var opponent: CharacterBody3D = entry["node"]
        opponent.velocity = Vector3.ZERO
    if is_instance_valid(restart_taker):
        var restart_attack_sign := home_attack_sign if awarded_home else -home_attack_sign
        var own_side_offset := Vector3(0, 0, -restart_attack_sign * 1.15)
        restart_taker.global_position = _grounded_pitch_position(location + own_side_offset)
        var facing_direction := Vector3(0.0, 0.0, restart_attack_sign)
        if kind == "LEMPARAN KE DALAM":
            facing_direction = Vector3(-signf(location.x) * 0.55, 0.0, restart_attack_sign * 0.83)
        elif kind == "TENDANGAN SUDUT":
            # Aim diagonally into the pitch rather than straight down the touchline.
            facing_direction = Vector3(-signf(location.x) * 0.62, 0.0, restart_attack_sign * 0.78)
        facing_direction = facing_direction.normalized()
        restart_taker.rotation.y = atan2(-facing_direction.x, -facing_direction.z)
        if awarded_home:
            player = restart_taker
            player_animation = player.get_node("AnimationDriver") as TarkamAnimationDriver
            player_skills = player.get_node("SkillController") as TarkamSkillController
    ball.freeze = true
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    var ball_location := location
    if ball_location.y <= 0.30:
        ball_location.y = village_environment.get_pitch_surface_height(ball_location.x, ball_location.z) + 0.12
    ball.global_position = ball_location
    ball_last_touch_home = awarded_home
    game_message = "%s • %s • 3" % [kind, "BIRU" if awarded_home else "MERAH"]

func _finish_restart() -> void:
    var completed_type := restart_type
    var completed_team_home := restart_team_home
    var completed_taker := restart_taker
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    if completed_type == "LEMPARAN KE DALAM":
        _start_throw_in_delivery(completed_taker, completed_team_home)
    elif completed_type in ["TENDANGAN SUDUT", "TENDANGAN GAWANG"]:
        _start_kick_restart_delivery(completed_taker, completed_team_home, completed_type)
    else:
        ball.freeze = false
        if match_flow != null:
            match_flow.complete_restart()
        if not completed_team_home and is_instance_valid(completed_taker):
            ai_kick_cooldowns[completed_taker.get_instance_id()] = 0.0
    game_message = "MULAI LAGI • %s" % ("BIRU" if completed_team_home else "MERAH")
    restart_type = ""
    restart_taker = null
    _set_match_controls_enabled(true)

func _start_throw_in_delivery(taker: CharacterBody3D, awarded_home: bool) -> void:
    if not is_instance_valid(taker) or not is_instance_valid(ball):
        return
    var attack_sign := home_attack_sign if awarded_home else -home_attack_sign
    var inward_sign := -signf(ball.global_position.x)
    var desired_velocity := Vector3(inward_sign * 5.5, 4.0, attack_sign * 6.5)
    var impulse := (desired_velocity - ball.linear_velocity) * ball.mass
    var animation := taker.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
    restart_delivery_pending = true
    if awarded_home:
        pending_ball_impulse = impulse
        pending_ball_contact_time = 0.70
        pending_ball_contact_label = "LEMPARAN KE DALAM"
        pending_ball_contact_action = TarkamAnimationDriver.Motion.THROW_IN
        pending_ball_contact_actor_id = taker.get_instance_id()
        pending_ball_contact_marker_fired = false
        if animation != null:
            animation.play_action(TarkamAnimationDriver.Motion.THROW_IN, 1.05, 0.62)
        else:
            _apply_pending_ball_contact()
    else:
        _queue_ai_contact(
            taker,
            animation,
            impulse,
            TarkamAnimationDriver.Motion.THROW_IN,
            1.05,
            0.62,
            false
        )

func _start_kick_restart_delivery(taker: CharacterBody3D, awarded_home: bool, kind: String) -> void:
    if not is_instance_valid(taker) or not is_instance_valid(ball):
        ball.freeze = false
        if match_flow != null:
            match_flow.complete_restart()
        return
    var attack_sign := home_attack_sign if awarded_home else -home_attack_sign
    var target_velocity := Vector3.ZERO
    var action := TarkamAnimationDriver.Motion.PASS
    var duration := 0.82
    var contact_time := 0.43
    if kind == "TENDANGAN SUDUT":
        var inward_sign := -signf(ball.global_position.x)
        target_velocity = Vector3(inward_sign * 7.0, 3.8, attack_sign * 8.5)
        action = TarkamAnimationDriver.Motion.PASS
        game_message = "TENDANGAN SUDUT"
    else:
        target_velocity = Vector3(0.0, 2.2, attack_sign * 13.0)
        action = TarkamAnimationDriver.Motion.SHOOT
        duration = 1.0
        contact_time = 0.54
        game_message = "TENDANGAN GAWANG"
    var impulse := (target_velocity - ball.linear_velocity) * ball.mass
    var animation := taker.get_node_or_null("AnimationDriver") as TarkamAnimationDriver
    restart_delivery_pending = true
    if awarded_home:
        pending_ball_impulse = impulse
        pending_ball_contact_time = duration
        pending_ball_contact_label = game_message
        pending_ball_contact_action = action
        pending_ball_contact_actor_id = taker.get_instance_id()
        pending_ball_contact_marker_fired = false
        if animation != null:
            animation.play_action(action, duration, contact_time)
        else:
            _apply_pending_ball_contact()
    else:
        _queue_ai_contact(taker, animation, impulse, action, duration, contact_time, false)

func _reset_ball_to(position: Vector3) -> void:
    _clear_keeper_possession()
    ball.freeze = false
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    var ball_position := position
    if ball_position.y <= 0.30:
        ball_position.y = village_environment.get_pitch_surface_height(ball_position.x, ball_position.z) + 0.12
    ball.global_position = ball_position

func _on_match_requested(config: MatchConfig) -> void:
    if match_start_pending:
        return
    match_start_pending = true
    audio_manager.stop_menu_music()
    match_config = config
    var menu_manager = get_node_or_null("MenuLayer/MenuManager")
    if menu_manager != null:
        menu_manager.visible = false
    _show_match_transition("MENYIAPKAN PERTANDINGAN", "FORMASI  •  LAPANGAN  •  BOLA")
    await get_tree().process_frame
    if not is_inside_tree():
        match_start_pending = false
        return
    _restore_first_half_ends()
    home_attack_sign = -1.0
    if menu_manager != null and menu_manager.team != null:
        _apply_team_appearance(menu_manager.team)
        active_team_name = str(menu_manager.team.team_name).to_upper()
    home_score = 0
    away_score = 0
    _reset_match_stats()
    _reset_team_runtime_state()
    update_score()
    for entry in home_team:
        var home_actor: CharacterBody3D = entry["node"]
        home_actor.global_position = entry["home"]
        home_actor.velocity = Vector3.ZERO
    # Controlled player is the fifth home roster member; preserve its selected formation slot.
    for entry in away_team:
        var away_actor: CharacterBody3D = entry["node"]
        away_actor.global_position = entry["home"]
        away_actor.velocity = Vector3.ZERO
    _reset_ball_to(Vector3(0, 0.20, 0))
    match_flow.half_duration_minutes = config.half_minutes
    match_flow.start_match()
    audio_manager.start_ambience()
    audio_manager.play_cue("whistle")
    set_physics_process(true)
    _start_restart("KICK OFF", true, Vector3(0, 0.20, 0))
    _hide_match_transition()

func _apply_team_appearance(team_data: TeamData) -> void:
    var formation_positions: Array[Vector3] = []
    match team_data.formation_id:
        "1-1-2":
            formation_positions = [Vector3(0, 0.0, 16), Vector3(0, 0.0, 10), Vector3(-4.5, 0.0, 5), Vector3(4.5, 0.0, 5), Vector3(0, 0.0, 1)]
        "1-3":
            formation_positions = [Vector3(0, 0.0, 16), Vector3(-6.0, 0.0, 9), Vector3(0, 0.0, 9), Vector3(6.0, 0.0, 9), Vector3(0, 0.0, 3)]
        _:
            formation_positions = [Vector3(0, 0.0, 16), Vector3(-5.0, 0.0, 10), Vector3(5.0, 0.0, 10), Vector3(0, 0.0, 5), Vector3(0, 0.0, 1)]
    for i in range(formation_positions.size()):
        formation_positions[i] = _grounded_pitch_position(formation_positions[i])
    var actors: Array[CharacterBody3D] = []
    var controlled_player_is_listed := false
    for entry in home_team:
        var actor: CharacterBody3D = entry["node"]
        actors.append(actor)
        if actor == player:
            controlled_player_is_listed = true
    if not controlled_player_is_listed:
        actors.append(player)
    # The single goalkeeper always occupies the keeper slot, regardless of roster order.
    # Remaining four players fill the outfield slots in their saved roster order.
    var profile_home_positions: Dictionary = {}
    var goalkeeper_index := -1
    for i in range(team_data.players.size()):
        if team_data.players[i] != null and team_data.players[i].position_name == "GK":
            goalkeeper_index = i
            break
    if goalkeeper_index >= 0 and not formation_positions.is_empty():
        profile_home_positions[goalkeeper_index] = formation_positions[0]
    var next_field_slot := 1
    for i in range(team_data.players.size()):
        if i == goalkeeper_index:
            continue
        if next_field_slot < formation_positions.size():
            profile_home_positions[i] = formation_positions[next_field_slot]
            next_field_slot += 1
    for i in range(mini(actors.size(), team_data.players.size())):
        var actor := actors[i]
        if i < home_team.size() and profile_home_positions.has(i):
            home_team[i]["home"] = profile_home_positions[i]
        var profile: PlayerProfile = team_data.players[i]
        actor.set_meta("player_name", profile.player_name)
        actor.set_meta("jersey_number", profile.jersey_number)
        actor.set_meta("position_name", profile.position_name)
        actor.set_meta("keeper", profile.position_name == "GK")
        var youth_age_group := clampi(int(profile.age_group), PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN)
        var age_scale := 0.78 if youth_age_group == PlayerProfile.AgeGroup.CHILD else 0.91
        var youth_body_variant := 5 if youth_age_group == PlayerProfile.AgeGroup.CHILD else 2 + clampi(int(profile.body_variant), 0, 1)
        actor.set_meta("age_group", youth_age_group)
        actor.set_meta("body_variant", youth_body_variant)
        var body_visual := actor.get_node_or_null("BodyVisual") as TarkamPlayerVisual
        var collision := actor.get_node_or_null("PlayerCollision") as CollisionShape3D
        if body_visual != null:
            # Preserve the saved face preference while offsetting by roster slot.
            # Default-valued profiles therefore do not all request the same face.
            var roster_face_variant := posmod(profile.face_variant + i, 6)
            body_visual.set_appearance(youth_age_group, team_data.primary_color, team_data.secondary_color, profile.skin_tone, profile.hair_style, youth_body_variant, roster_face_variant)
        if collision != null and collision.shape is CapsuleShape3D:
            var capsule_shape := collision.shape as CapsuleShape3D
            capsule_shape.height = 1.7 * age_scale
            capsule_shape.radius = 0.30 * age_scale
            collision.position.y = 0.85 * age_scale
        var old_tag := actor.get_node_or_null("NameTag")
        if old_tag != null:
            old_tag.queue_free()
        # Player names and jersey numbers stay in the roster/HUD; floating
        # labels above every character clutter the match camera and look like debug values.

func _on_match_phase_changed(phase: String) -> void:
    if phase == "FIRST_HALF":
        game_message = "KICK OFF"
        _announce_commentary("kickoff", true)
    elif phase == "HALF_TIME":
        audio_manager.play_cue("whistle")
        _announce_commentary("halftime", true)
        move_axis = Vector2.ZERO
        _clear_control_holds()
        set_physics_process(false)
        _set_match_controls_enabled(false)
        halftime_button.visible = true
        game_message = "ISTIRAHAT BABAK PERTAMA"
    elif phase == "SECOND_HALF":
        halftime_button.visible = false
        _announce_commentary("second_half", true)
        _switch_ends_for_second_half()
        set_physics_process(true)
        _reset_for_kickoff(false)
        game_message = "BABAK KEDUA"
    elif phase == "FULL_TIME":
        audio_manager.play_cue("whistle")
        _announce_commentary("full_time", true)
        move_axis = Vector2.ZERO
        _clear_control_holds()
        set_physics_process(false)
        _set_match_controls_enabled(false)
        halftime_button.visible = false
        game_message = "PERTANDINGAN SELESAI"
        var outcome := "KAMU MENANG!"
        if home_score < away_score:
            outcome = "KALAH • COBA LAGI"
        elif home_score == away_score:
            outcome = "HASIL IMBANG"
        if is_instance_valid(hud):
            hud.text = "HASIL AKHIR  •  %s %d - %d MERAH" % [active_team_name, home_score, away_score]
        if is_instance_valid(result_panel):
            result_label.text = "%s\n%s %d - %d MERAH\nTEMBAKAN %d  •  UMPAN %d\nTEKEL %d  •  SKILL %d" % [outcome, active_team_name, home_score, away_score, int(match_stats.get("shots", 0)), int(match_stats.get("passes", 0)), int(match_stats.get("tackles", 0)), int(match_stats.get("skills", 0))]
            result_panel.visible = true

func _notification(what: int) -> void:
    if what not in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
        return
    move_axis = Vector2.ZERO
    _clear_control_holds()
    camera_dragging = false
    camera_touch_index = -1
    if is_instance_valid(match_flow) and match_flow.phase in [TarkamMatchFlowController.Phase.FIRST_HALF, TarkamMatchFlowController.Phase.SECOND_HALF]:
        _toggle_pause()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event.is_action_pressed("ui_cancel"):
        return
    if match_flow.phase in [TarkamMatchFlowController.Phase.FIRST_HALF, TarkamMatchFlowController.Phase.SECOND_HALF]:
        _toggle_pause()
    elif match_flow.phase == TarkamMatchFlowController.Phase.PAUSED:
        _resume_match()
    else:
        return
    get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
    if match_flow.phase not in [TarkamMatchFlowController.Phase.FIRST_HALF, TarkamMatchFlowController.Phase.SECOND_HALF]:
        return
    match_flow.pause_match()
    move_axis = Vector2.ZERO
    _clear_control_holds()
    paused_ball_linear_velocity = ball.linear_velocity
    paused_ball_angular_velocity = ball.angular_velocity
    ball_frozen_before_pause = ball.freeze
    ball.freeze = true
    set_physics_process(false)
    _set_match_controls_enabled(false)
    pause_panel.visible = true

func _restart_match() -> void:
    _restore_first_half_ends()
    home_attack_sign = -1.0
    home_score = 0
    away_score = 0
    _reset_match_stats()
    _reset_team_runtime_state()
    update_score()
    var current_is_in_team := false
    for entry in home_team:
        var actor: CharacterBody3D = entry["node"]
        actor.global_position = entry["home"]
        actor.velocity = Vector3.ZERO
        if actor == player:
            current_is_in_team = true
    if not current_is_in_team:
        player.global_position = _grounded_pitch_position(Vector3(0, 0, 8))
        player.velocity = Vector3.ZERO
    for entry in away_team:
        var opponent: CharacterBody3D = entry["node"]
        opponent.global_position = entry["home"]
        opponent.velocity = Vector3.ZERO
    _reset_ball_to(Vector3(0, 0.20, 0))
    result_panel.visible = false
    match_flow.start_match()
    set_physics_process(true)
    _start_restart("KICK OFF", true, Vector3(0, 0.20, 0))

func _return_to_menu() -> void:
    _restore_first_half_ends()
    home_attack_sign = -1.0
    audio_manager.stop_ambience()
    audio_manager.start_menu_music()
    set_physics_process(false)
    _reset_team_runtime_state()
    match_flow.clock_running = false
    match_flow.phase = TarkamMatchFlowController.Phase.PRE_MATCH
    restart_countdown = 0.0
    restart_type = ""
    restart_taker = null
    pending_ball_contact_time = 0.0
    pending_ball_impulse = Vector3.ZERO
    pending_ball_contact_label = ""
    pending_ball_contact_actor_id = 0
    pending_ball_contact_action = TarkamAnimationDriver.Motion.PASS
    pending_ball_contact_marker_fired = false
    pending_ai_contacts.clear()
    pending_player_tackle.clear()
    if is_instance_valid(ball):
        ball.freeze = false
        ball.linear_velocity = Vector3.ZERO
        ball.angular_velocity = Vector3.ZERO
    # The default controlled player remains the fifth roster member
    # when returning to the menu; do not remove it from the lineup.
    player = default_player
    player_animation = player.get_node("AnimationDriver") as TarkamAnimationDriver
    player_skills = player.get_node("SkillController") as TarkamSkillController
    move_axis = Vector2.ZERO
    _clear_control_holds()
    camera_dragging = false
    camera_touch_index = -1
    _set_match_controls_enabled(false)
    if is_instance_valid(pause_panel):
        pause_panel.visible = false
    if is_instance_valid(result_panel):
        result_panel.visible = false
    if is_instance_valid(halftime_button):
        halftime_button.visible = false
    var menu_manager = get_node_or_null("MenuLayer/MenuManager")
    if menu_manager != null:
        menu_manager.show_home()
        menu_manager.visible = true

func _resume_match() -> void:
    if match_flow.phase == TarkamMatchFlowController.Phase.PAUSED:
        # A restart countdown pauses match time; resuming gameplay must not
        # restart the clock until _finish_restart() completes the countdown.
        match_flow.resume_match(restart_countdown <= 0.0)
        ball.freeze = ball_frozen_before_pause
        if not ball.freeze:
            ball.linear_velocity = paused_ball_linear_velocity
            ball.angular_velocity = paused_ball_angular_velocity
        set_physics_process(true)
        _set_match_controls_enabled(restart_countdown <= 0.0)
    pause_panel.visible = false

func _begin_second_half() -> void:
    match_flow.begin_second_half()

func _announce_commentary(event_name: String, urgent: bool = false) -> void:
    if not is_instance_valid(commentary_manager):
        return
    var line := commentary_manager.announce_event(event_name, urgent)
    if not line.is_empty() and is_instance_valid(commentary_label):
        commentary_label.text = line
        commentary_label.visible = true
        commentary_time_left = 3.8

func _process(delta: float) -> void:
    tackle_cooldown = maxf(0.0, tackle_cooldown - delta)
    if commentary_time_left > 0.0:
        commentary_time_left = maxf(0.0, commentary_time_left - delta)
        if commentary_time_left <= 0.0 and is_instance_valid(commentary_label):
            commentary_label.visible = false
    header_cooldown = maxf(0.0, header_cooldown - delta)
    if is_instance_valid(clock_label) and match_flow != null:
        clock_label.text = match_flow.get_clock_text()
    if restart_countdown > 0.0 and match_flow != null and match_flow.phase != TarkamMatchFlowController.Phase.PAUSED:
        restart_countdown = maxf(0.0, restart_countdown - delta)
        if restart_countdown > 0.0:
            game_message = "%s • %s • %d" % [restart_type, "BIRU" if restart_team_home else "MERAH", ceili(restart_countdown)]
        else:
            _finish_restart()
    if shot_charge_active:
        shot_charge_time = minf(SHOT_CHARGE_MAX, shot_charge_time + delta)
        if is_instance_valid(message_label):
            message_label.text = "POWER TEMBAKAN  %d%%" % roundi(shot_charge_time / SHOT_CHARGE_MAX * 100.0)
    elif is_instance_valid(message_label):
        message_label.text = game_message
    update_camera(delta)

func _try_player_header() -> void:
    if keeper_ball_carrier != null or header_cooldown > 0.0 or not is_instance_valid(player) or not is_instance_valid(ball):
        return
    if ball.global_position.y < 1.35 or ball.global_position.y > 2.75:
        return
    var head_position := player.global_position + Vector3.UP * 1.68
    if head_position.distance_to(ball.global_position) > 1.05:
        return
    if ball.linear_velocity.length() < 0.65:
        return
    header_cooldown = 0.85
    var attack_direction := Vector3(0, 0, home_attack_sign)
    ball.apply_central_impulse(attack_direction * 4.8 + Vector3.UP * 1.35)
    ball_last_touch_home = true
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.HEADER, 0.58)

func _clamp_actor_to_pitch(actor: CharacterBody3D) -> void:
    if not is_instance_valid(actor):
        return
    var position := actor.global_position
    var clamped_x := clampf(position.x, -11.55, 11.55)
    var clamped_z := clampf(position.z, -20.55, 20.55)
    if not is_equal_approx(position.x, clamped_x):
        actor.velocity.x = 0.0
    if not is_equal_approx(position.z, clamped_z):
        actor.velocity.z = 0.0
    position.x = clamped_x
    position.z = clamped_z
    # This game has no jump mechanic; recover immediately if a player drops below the pitch.
    var ground_y := _pitch_ground_y(clamped_x, clamped_z)
    if position.y < ground_y:
        # Recover slightly above the surface so gravity can establish a real floor contact.
        position.y = ground_y + 0.04
        actor.velocity.y = 0.0
    actor.global_position = position

func _get_actor_stamina(actor: CharacterBody3D) -> float:
    if not is_instance_valid(actor):
        return 0.0
    if not actor.has_meta("tarkam_stamina"):
        actor.set_meta("tarkam_stamina", STAMINA_SYSTEM_SCRIPT.MAX_STAMINA)
    return clampf(
        float(actor.get_meta("tarkam_stamina", STAMINA_SYSTEM_SCRIPT.MAX_STAMINA)),
        0.0,
        STAMINA_SYSTEM_SCRIPT.MAX_STAMINA
    )


func _update_actor_stamina(
        actor: CharacterBody3D,
        delta: float,
        sprint_active: bool,
        moving: bool,
        carrying_ball: bool = false
    ) -> float:
    if not is_instance_valid(actor):
        return 0.0
    var updated := STAMINA_SYSTEM_SCRIPT.advance(
        _get_actor_stamina(actor), delta, sprint_active, moving, carrying_ball
    )
    actor.set_meta("tarkam_stamina", updated)
    return updated


func _accelerate_horizontal(
        current: Vector3,
        desired: Vector3,
        delta: float,
        normal_acceleration: float,
        sprint_acceleration: float,
        braking_rate: float,
        reversing_rate: float,
        sprint_active: bool = false
    ) -> Vector3:
    var has_input := desired.length_squared() > 0.0025
    var reversing := has_input and current.length_squared() > 0.25 and current.normalized().dot(desired.normalized()) < -0.15
    var rate := sprint_acceleration if sprint_active else normal_acceleration
    if not has_input:
        rate = braking_rate
    elif reversing:
        rate = reversing_rate
    return current.move_toward(desired, rate * delta)


func _physics_process(_delta):
    if not is_instance_valid(player) or restart_countdown > 0.0:
        return
    if move_axis.length_squared() > 0.04:
        manual_steering_grace = MANUAL_STEERING_GRACE_DURATION
    else:
        manual_steering_grace = maxf(0.0, manual_steering_grace - _delta)
    _update_auto_player_switch(_delta)

    var camera_right := camera.global_transform.basis.x
    var camera_back := camera.global_transform.basis.z
    camera_right.y = 0.0
    camera_back.y = 0.0
    camera_right = camera_right.normalized()
    camera_back = camera_back.normalized()
    var direction := camera_right * move_axis.x + camera_back * move_axis.y
    if pressure_mode:
        var to_ball := ball.global_position - player.global_position
        to_ball.y = 0.0
        if to_ball.length_squared() > 0.01:
            var assisted_direction := to_ball.normalized()
            direction = (direction * 0.65 + assisted_direction * (0.8 if move_axis.length() < 0.15 else 0.35)).normalized()
    if direction.length() > 1:
        direction = direction.normalized()

    var ball_distance := player.global_position.distance_to(ball.global_position)
    var was_dribbling := is_instance_valid(player_animation) and player_animation.motion == TarkamAnimationDriver.Motion.DRIBBLE
    var ball_control_distance := 1.85 if was_dribbling else 1.55
    var has_ball_control := ball_distance < ball_control_distance
    # Sprint is a short burst. Stamina is tracked per footballer so switching
    # players does not magically restore energy; carrying the ball costs more.
    var current_horizontal := Vector3(player.velocity.x, 0.0, player.velocity.z)
    var has_input := direction.length_squared() > 0.0025
    var player_sprinting := sprinting and has_input and STAMINA_SYSTEM_SCRIPT.can_sprint(_get_actor_stamina(player))
    var player_stamina := _update_actor_stamina(
        player, _delta, player_sprinting, has_input or current_horizontal.length_squared() > 0.25,
        has_ball_control
    )
    var player_speed := 4.2 if not player_sprinting else 6.0
    if has_ball_control:
        player_speed = 3.6 if not player_sprinting else 4.9
    var desired_velocity: Vector3 = direction * player_speed
    current_horizontal = _accelerate_horizontal(
        current_horizontal, desired_velocity, _delta,
        15.0, 11.5, 21.0, 19.0, player_sprinting
    )
    if is_instance_valid(stamina_label):
        stamina_label.text = "TENAGA %d%%" % roundi(player_stamina)
        var stamina_color := Color("#a8d6a0")
        if player_stamina < 25.0:
            stamina_color = Color("#e98262")
        elif player_stamina < 50.0:
            stamina_color = Color("#f0c66d")
        stamina_label.add_theme_color_override("font_color", stamina_color)
    player.velocity.x = current_horizontal.x
    player.velocity.z = current_horizontal.z
    if player.is_on_floor():
        player.velocity.y = 0.0
    else:
        player.velocity.y = maxf(player.velocity.y - 24.0 * _delta, -18.0)
    player.move_and_slide()
    _clamp_actor_to_pitch(player)
    # Keep the root grounded; only deliberate skill/action poses may lift the visual slightly.
    if player.is_on_floor() and player.global_position.y < 0.02:
        player.global_position.y = 0.02
    _resolve_ball_contact(_delta)
    _resolve_pending_player_tackle(_delta)
    _resolve_pending_ai_contacts(_delta)
    _update_dribble(_delta)
    _try_player_header()
    _refresh_control_mode()
    var actual_speed := Vector2(player.velocity.x, player.velocity.z).length()
    if pressure_mode:
        _face_ball()
    else:
        # Face the current stick direction immediately as a target, while the
        # body rotation itself remains smoothly interpolated. Momentum still
        # controls translation, but must not make a 180-degree input reversal
        # look like backward walking during the braking phase.
        var facing_direction := direction if has_input else current_horizontal
        if facing_direction.length_squared() > 0.04:
            var target_angle := atan2(-facing_direction.x, -facing_direction.z)
            var turn_rate := 9.0 if player_sprinting else 11.0
            player.rotation.y = lerp_angle(player.rotation.y, target_angle, minf(_delta * turn_rate, 1.0))
    if is_instance_valid(player_animation):
        player_animation.set_motion_from_speed(actual_speed, has_ball_control, player_sprinting)

    move_ai(home_team, true, _delta)
    move_ai(away_team, false, _delta)
    _update_keeper_possession(_delta)
    check_goal()
