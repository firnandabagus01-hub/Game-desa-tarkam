extends Node3D

const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
const MATCH_FLOW_SCRIPT = preload("res://scripts/tarkam/gameplay/match_flow_controller.gd")
const SKILL_SCRIPT = preload("res://scripts/tarkam/gameplay/skill_controller.gd")
const ANIMATION_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")
const SKILL_CATALOG_SCRIPT = preload("res://scripts/tarkam/gameplay/skill_catalog.gd")
const PLAYER_VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const VILLAGE_ENVIRONMENT_SCRIPT = preload("res://scripts/tarkam/world/village_environment.gd")

var player: CharacterBody3D
var default_player: CharacterBody3D
var ball: RigidBody3D
var camera: Camera3D
var joystick: Control
var hud: Label
var clock_label: Label
var message_label: Label
var halftime_button: Button
var match_flow: TarkamMatchFlowController
var player_skills: TarkamSkillController
var player_animation: TarkamAnimationDriver
var skill_select: OptionButton
var pause_panel: PanelContainer
var pause_button: Button
var result_panel: PanelContainer
var result_label: Label
var move_axis := Vector2.ZERO
var sprinting := false
var home_score := 0
var away_score := 0
var home_team: Array[Dictionary] = []
var away_team: Array[Dictionary] = []
var keeper_save_cooldowns: Dictionary = {}
var game_message := "TARKAM SORE"
var active_team_name := "BIRU"
var match_config: MatchConfig

func _ready():
    match_flow = MATCH_FLOW_SCRIPT.new()
    add_child(match_flow)
    match_flow.phase_changed.connect(_on_match_phase_changed)
    var village_environment := Node3D.new()
    village_environment.set_script(VILLAGE_ENVIRONMENT_SCRIPT)
    add_child(village_environment)
    make_player()
    default_player = player
    make_ball()
    player_animation = ANIMATION_SCRIPT.new()
    player_animation.name = "AnimationDriver"
    player.add_child(player_animation)
    player_animation.set_visual(player.get_node("BodyVisual") as Node3D)
    player_skills = SKILL_SCRIPT.new()
    player_skills.name = "SkillController"
    player.add_child(player_skills)
    player_skills.configure(player, ball, player_animation)
    make_teams()
    make_camera()
    make_hud()
    update_score()
    var menu_manager = get_node_or_null("MenuLayer/MenuManager")
    if menu_manager != null:
        menu_manager.match_requested.connect(_on_match_requested)
    set_physics_process(false)

func material(color: Color, roughness := 0.9) -> StandardMaterial3D:
    var m = StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func make_environment():
    var world = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.82, 0.48, 0.29)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.85, 0.72, 0.58)
    env.ambient_light_energy = 0.7
    world.environment = env
    add_child(world)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-38, -28, 0)
    sun.light_color = Color(1.0, 0.78, 0.55)
    sun.light_energy = 1.25
    add_child(sun)

func make_field():
    var ground = StaticBody3D.new()
    ground.position.y = -0.2
    add_child(ground)

    var mesh_node = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = Vector3(24, 0.4, 42)
    mesh_node.mesh = mesh
    mesh_node.material_override = material(Color(0.20, 0.40, 0.16))
    ground.add_child(mesh_node)

    var shape = CollisionShape3D.new()
    var box = BoxShape3D.new()
    box.size = mesh.size
    shape.shape = box
    ground.add_child(shape)

    var stripe_colors = [
        Color(0.24, 0.46, 0.19),
        Color(0.19, 0.38, 0.15)
    ]
    for i in range(6):
        var stripe = MeshInstance3D.new()
        var sm = BoxMesh.new()
        sm.size = Vector3(23.8, 0.012, 7.0)
        stripe.mesh = sm
        stripe.position = Vector3(0, 0.012, -17.5 + i * 7.0)
        stripe.material_override = material(stripe_colors[i % 2])
        add_child(stripe)

    add_line(Vector3(0, 0.04, 0), Vector3(23.5, 0.04, 0.10), Color.WHITE)
    add_line(Vector3(0, 0.04, -20), Vector3(23.5, 0.04, 0.10), Color.WHITE)
    add_line(Vector3(0, 0.04, 20), Vector3(23.5, 0.04, 0.10), Color.WHITE)
    add_line(Vector3(-11.75, 0.04, 0), Vector3(0.10, 0.04, 40), Color.WHITE)
    add_line(Vector3(11.75, 0.04, 0), Vector3(0.10, 0.04, 40), Color.WHITE)

    add_line(Vector3(0, 0.05, 0), Vector3(23.5, 0.05, 0.10), Color.WHITE)
    add_line(Vector3(0, 0.05, -13), Vector3(12, 0.05, 0.08), Color.WHITE)
    add_line(Vector3(0, 0.05, 13), Vector3(12, 0.05, 0.08), Color.WHITE)
    add_line(Vector3(-6, 0.05, -16.5), Vector3(0.08, 0.05, 7), Color.WHITE)
    add_line(Vector3(6, 0.05, -16.5), Vector3(0.08, 0.05, 7), Color.WHITE)
    add_line(Vector3(-6, 0.05, 16.5), Vector3(0.08, 0.05, 7), Color.WHITE)
    add_line(Vector3(6, 0.05, 16.5), Vector3(0.08, 0.05, 7), Color.WHITE)

    for i in range(32):
        var a = TAU * float(i) / 32.0
        var p1 = Vector3(cos(a) * 3, 0.05, sin(a) * 3)
        var p2 = Vector3(cos(a + 0.20) * 3, 0.05, sin(a + 0.20) * 3)
        add_line((p1 + p2) * 0.5, Vector3(0.08, 0.04, (p2 - p1).length()), Color.WHITE)

func add_line(pos: Vector3, dimensions: Vector3, tint: Color):
    var node = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = dimensions
    node.mesh = mesh
    node.position = pos
    node.material_override = material(tint)
    add_child(node)

func make_goals():
    make_goal(0, -20.5, -1)
    make_goal(0, 20.5, 1)

func make_goal(x: float, z: float, direction: int):
    var frame_mat = material(Color(0.92, 0.92, 0.82))
    var frame = Node3D.new()
    frame.position = Vector3(x, 0, z)
    add_child(frame)

    for px in [-3.5, 3.5]:
        var post = MeshInstance3D.new()
        var pm = BoxMesh.new()
        pm.size = Vector3(0.18, 2.6, 0.18)
        post.mesh = pm
        post.position = Vector3(px, 1.3, 0)
        post.material_override = frame_mat
        frame.add_child(post)

    var cross = MeshInstance3D.new()
    var cm = BoxMesh.new()
    cm.size = Vector3(7.1, 0.18, 0.18)
    cross.mesh = cm
    cross.position = Vector3(0, 2.6, 0)
    cross.material_override = frame_mat
    frame.add_child(cross)

    for y in [0.35, 0.9, 1.45, 2.0, 2.55]:
        var net_line = MeshInstance3D.new()
        var nm = BoxMesh.new()
        nm.size = Vector3(7, 0.025, 0.025)
        net_line.mesh = nm
        net_line.position = Vector3(0, y, direction * 1.8)
        net_line.material_override = material(Color(0.85, 0.85, 0.75, 0.7))
        frame.add_child(net_line)

    for px in [-3.5, -1.75, 0, 1.75, 3.5]:
        var net_line = MeshInstance3D.new()
        var nm = BoxMesh.new()
        nm.size = Vector3(0.025, 2.6, 0.025)
        net_line.mesh = nm
        net_line.position = Vector3(px, 1.3, direction * 1.8)
        net_line.material_override = material(Color(0.85, 0.85, 0.75, 0.7))
        frame.add_child(net_line)

func make_character(tint: Color, at: Vector3, is_keeper := false) -> CharacterBody3D:
    var body = CharacterBody3D.new()
    body.position = at
    body.set_meta("keeper", is_keeper)
    add_child(body)

    var visual := Node3D.new()
    visual.name = "BodyVisual"
    visual.set_script(PLAYER_VISUAL_SCRIPT)
    visual.configure(2, tint)
    body.add_child(visual)

    var collision = CollisionShape3D.new()
    var shape = CapsuleShape3D.new()
    shape.radius = 0.30
    shape.height = 1.75
    collision.shape = shape
    collision.name = "PlayerCollision"
    collision.position.y = 0.87
    body.add_child(collision)
    return body

func make_player():
    player = make_character(Color(0.08, 0.28, 0.92), Vector3(0, 0, 8))

func make_ball():
    ball = RigidBody3D.new()
    ball.position = Vector3(0, 0.45, 5)
    ball.mass = 0.45
    ball.linear_damp = 0.5
    ball.angular_damp = 0.5
    add_child(ball)

    var visual = MeshInstance3D.new()
    var sphere = SphereMesh.new()
    sphere.radius = 0.28
    sphere.height = 0.56
    visual.mesh = sphere
    visual.material_override = material(Color.WHITE)
    ball.add_child(visual)

    var collision = CollisionShape3D.new()
    var shape = SphereShape3D.new()
    shape.radius = 0.28
    collision.shape = shape
    ball.add_child(collision)

func make_teams():
    var blue = Color(0.08, 0.28, 0.92)
    var red = Color(0.88, 0.12, 0.09)

    var home_positions = [
        Vector3(0, 0, 16),
        Vector3(-5, 0, 9),
        Vector3(5, 0, 9),
        Vector3(-3, 0, 1)
    ]
    for i in range(home_positions.size()):
        var keeper = i == 0
        var p = make_character(blue, home_positions[i], keeper)
        _attach_player_components(p)
        home_team.append({"node": p, "home": home_positions[i]})

    var away_positions = [
        Vector3(0, 0, -17),
        Vector3(-5, 0, -10),
        Vector3(5, 0, -10),
        Vector3(-3, 0, -3),
        Vector3(3, 0, -3)
    ]
    for i in range(away_positions.size()):
        var keeper = i == 0
        var p = make_character(red, away_positions[i], keeper)
        away_team.append({"node": p, "home": away_positions[i]})

func _attach_player_components(actor: CharacterBody3D) -> void:
    if actor.get_node_or_null("AnimationDriver") == null:
        var animation: TarkamAnimationDriver = ANIMATION_SCRIPT.new()
        animation.name = "AnimationDriver"
        actor.add_child(animation)
        animation.set_visual(actor.get_node("BodyVisual") as Node3D)
    if actor.get_node_or_null("SkillController") == null:
        var skills: TarkamSkillController = SKILL_SCRIPT.new()
        skills.name = "SkillController"
        actor.add_child(skills)
        skills.configure(actor, ball, actor.get_node("AnimationDriver") as Node)

func _switch_player() -> void:
    var player_is_listed := false
    for entry in home_team:
        if entry["node"] == player:
            player_is_listed = true
            break
    if not player_is_listed:
        home_team.append({"node": player, "home": player.global_position})
    var candidate: CharacterBody3D
    var nearest := INF
    for entry in home_team:
        var actor: CharacterBody3D = entry["node"]
        if actor == player or actor.get_meta("keeper", false):
            continue
        var distance := actor.global_position.distance_to(ball.global_position)
        if distance < nearest:
            nearest = distance
            candidate = actor
    if candidate == null:
        return
    player = candidate
    player_animation = player.get_node("AnimationDriver") as TarkamAnimationDriver
    player_skills = player.get_node("SkillController") as TarkamSkillController
    game_message = "PEMAIN DIKENDALIKAN: %s" % str(player.get_meta("player_name", "Pemain"))

func make_camera():
    camera = Camera3D.new()
    camera.position = Vector3(0, 5, 11)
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

    var title = Label.new()
    title.text = "TARKAM SORE"
    title.position = Vector2(20, 55)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(title)

    clock_label = Label.new()
    clock_label.position = Vector2(20, 85)
    clock_label.text = "00:00"
    clock_label.add_theme_font_size_override("font_size", 22)
    clock_label.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(clock_label)

    message_label = Label.new()
    message_label.position = Vector2(470, 24)
    message_label.size = Vector2(340, 42)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 22)
    message_label.add_theme_color_override("font_color", Color("#ffcf8b"))
    layer.add_child(message_label)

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

    add_button(layer, "OPER", Vector2(870, 520), Vector2(115, 70), _on_pass)
    add_button(layer, "TENDANG", Vector2(1000, 520), Vector2(150, 85), _on_shoot)
    add_button(layer, "SPRINT", Vector2(870, 605), Vector2(115, 65), _on_sprint_down, _on_sprint_up)
    add_button(layer, "TEKEL", Vector2(1000, 605), Vector2(125, 65), _on_tackle)

    skill_select = OptionButton.new()
    skill_select.position = Vector2(870, 105)
    skill_select.size = Vector2(260, 48)
    for skill in SKILL_CATALOG_SCRIPT.all_skills():
        skill_select.add_item(str(skill["name"]))
    layer.add_child(skill_select)
    add_button(layer, "AKSI SKILL", Vector2(870, 160), Vector2(170, 60), _on_skill_pressed)
    add_button(layer, "GANTI PEMAIN", Vector2(1135, 605), Vector2(125, 65), _switch_player)

func add_button(layer: CanvasLayer, caption: String, pos: Vector2, dimensions: Vector2, down: Callable, up: Callable = Callable()):
    var b = Button.new()
    b.text = caption
    b.position = pos
    b.size = dimensions
    b.add_theme_font_size_override("font_size", 19)
    layer.add_child(b)
    b.button_down.connect(down)
    if up.is_valid():
        b.button_up.connect(up)

func _on_joystick_moved(value: Vector2):
    move_axis = value

func _on_sprint_down():
    sprinting = true

func _on_sprint_up():
    sprinting = false

func _on_shoot():
    if player.global_position.distance_to(ball.global_position) > 3.0:
        return
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.SHOOT, 0.62)
    var target = Vector3(0, 0, -20) - ball.global_position
    target.y = 0
    ball.apply_central_impulse(target.normalized() * 10.0 + Vector3.UP * 2.5)

func _update_dribble() -> void:
    if not is_instance_valid(player) or not is_instance_valid(ball):
        return
    if not is_instance_valid(player_skills) or not player_skills.active_skill.is_empty():
        return
    var speed := Vector2(player.velocity.x, player.velocity.z).length()
    if speed < 0.25 or player.global_position.distance_to(ball.global_position) > 1.55:
        return
    var forward := -player.global_transform.basis.z
    var target := player.global_position + forward * 0.82 + Vector3.UP * 0.30
    var correction := (target - ball.global_position) * 22.0 - ball.linear_velocity * 4.5
    ball.apply_central_force(correction)

func _on_tackle() -> void:
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.TACKLE, 0.55)
    var opponent: CharacterBody3D
    var nearest := 2.4
    for entry in away_team:
        var actor: CharacterBody3D = entry["node"]
        var distance := actor.global_position.distance_to(player.global_position)
        if distance < nearest:
            nearest = distance
            opponent = actor
    if opponent == null:
        return
    var clear_direction := player.global_position - opponent.global_position
    clear_direction.y = 0
    if clear_direction.length_squared() < 0.01:
        clear_direction = -player.global_transform.basis.z
    clear_direction = clear_direction.normalized()
    opponent.velocity += clear_direction * 2.5
    if ball.global_position.distance_to(opponent.global_position) < 2.8:
        ball.apply_central_impulse(clear_direction * 5.5 + Vector3.UP * 0.8)

func _on_skill_pressed() -> void:
    if not is_instance_valid(player_skills) or not is_instance_valid(skill_select):
        return
    var skills := SKILL_CATALOG_SCRIPT.all_skills()
    if skill_select.selected >= 0 and skill_select.selected < skills.size():
        player_skills.request_skill(str(skills[skill_select.selected]["id"]))

func _on_pass():
    if player.global_position.distance_to(ball.global_position) > 3.0:
        return
    if is_instance_valid(player_animation):
        player_animation.play_action(TarkamAnimationDriver.Motion.PASS, 0.42)
    var target = Vector3(0, 0, -1)
    var nearest_distance = 999.0
    for entry in home_team:
        var teammate: CharacterBody3D = entry["node"]
        if teammate == player:
            continue
        var d = player.global_position.distance_to(teammate.global_position)
        if d < nearest_distance:
            nearest_distance = d
            target = teammate.global_position - ball.global_position
    target.y = 0
    ball.apply_central_impulse(target.normalized() * 7.0 + Vector3.UP * 0.8)

func update_score():
    if is_instance_valid(hud):
        hud.text = "%s  %d  -  %d  MERAH" % [active_team_name, home_score, away_score]

func update_camera():
    if not is_instance_valid(player):
        return
    camera.global_position = player.global_position + Vector3(0, 5.5, 10)
    camera.look_at(player.global_position + Vector3(0, 0.7, -3), Vector3.UP)

func move_ai(team: Array[Dictionary], chasing_team: bool, delta: float):
    var closest: CharacterBody3D
    var best_distance := 999.0
    for entry in team:
        var candidate: CharacterBody3D = entry["node"]
        if candidate == player or candidate.get_meta("keeper", false):
            continue
        var d = candidate.global_position.distance_to(ball.global_position)
        if d < best_distance:
            best_distance = d
            closest = candidate

    for entry in team:
        var bot: CharacterBody3D = entry["node"]
        if bot == player:
            continue
        var home: Vector3 = entry["home"]
        var target = home
        if bot.get_meta("keeper", false):
            target.x = clampf(ball.global_position.x, -2.7, 2.7)
            target.z = home.z
        elif bot == closest:
            target = ball.global_position
        elif chasing_team:
            target = home + Vector3(0, 0, clamp(ball.global_position.z - home.z, -3.0, 3.0) * 0.25)

        var direction = target - bot.global_position
        direction.y = 0
        if direction.length() > 0.8:
            direction = direction.normalized()
            var opponent_scale := 1.0
            if not chasing_team and match_config != null:
                opponent_scale = [0.88, 1.0, 1.18][clampi(match_config.difficulty - 1, 0, 2)]
            var ai_speed := (3.1 if chasing_team else 2.8) * opponent_scale
            bot.velocity.x = move_toward(bot.velocity.x, direction.x * ai_speed, 12.0 * delta)
            bot.velocity.z = move_toward(bot.velocity.z, direction.z * ai_speed, 12.0 * delta)
        else:
            bot.velocity.x = move_toward(bot.velocity.x, 0.0, 12.0 * delta)
            bot.velocity.z = move_toward(bot.velocity.z, 0.0, 12.0 * delta)
        if Vector2(bot.velocity.x, bot.velocity.z).length() > 0.2:
            bot.rotation.y = lerp_angle(bot.rotation.y, atan2(-bot.velocity.x, -bot.velocity.z), minf(delta * 8.0, 1.0))
        bot.move_and_slide()
        if not chasing_team and bot == closest and bot.global_position.distance_to(ball.global_position) < 1.4 and ball.linear_velocity.length() < 2.0:
            var attack_direction := Vector3(0, 0, 20.5) - ball.global_position
            attack_direction.y = 0
            ball.apply_central_impulse(attack_direction.normalized() * 5.5 + Vector3.UP * 1.0)
        var bot_visual = bot.get_node_or_null("BodyVisual")
        if bot_visual != null and bot_visual.has_method("set_locomotion"):
            bot_visual.set_locomotion(Vector2(bot.velocity.x, bot.velocity.z).length())
        if bot.get_meta("keeper", false):
            var keeper_id := bot.get_instance_id()
            var cooldown := maxf(0.0, float(keeper_save_cooldowns.get(keeper_id, 0.0)) - delta)
            keeper_save_cooldowns[keeper_id] = cooldown
            if cooldown <= 0.0 and bot_visual != null:
                bot_visual.rotation.z = move_toward(bot_visual.rotation.z, 0.0, delta * 2.0)
            if cooldown <= 0.0 and bot.global_position.distance_to(ball.global_position) < 1.65 and ball.linear_velocity.length() > 1.0:
                var clear_direction := Vector3(ball.global_position.x - bot.global_position.x, 0, -signf(home.z)).normalized()
                ball.linear_velocity = clear_direction * 7.0 + Vector3.UP * 1.8
                keeper_save_cooldowns[keeper_id] = 1.15
                if bot_visual != null:
                    bot_visual.rotation.z = signf(ball.global_position.x - bot.global_position.x) * 0.45

func check_goal():
    var position := ball.global_position
    var goal_scored := false
    if absf(position.z) > 20.5:
        if absf(position.x) <= 3.5 and position.y <= 2.7:
            if position.z < 0:
                home_score += 1
                match_flow.register_goal(true)
            else:
                away_score += 1
                match_flow.register_goal(false)
            game_message = "GOL!"
            goal_scored = true
        else:
            game_message = "BOLA KELUAR • TENDANGAN GAWANG / TENDANGAN SUDUT"
            _reset_ball_to(Vector3(clampf(position.x, -11.5, 11.5), 0.45, signf(position.z) * 19.5))
        if goal_scored:
            reset_ball()
        update_score()
        return
    if absf(position.x) > 12.0:
        game_message = "BOLA KELUAR • LEMPARAN KE DALAM"
        _reset_ball_to(Vector3(signf(position.x) * 11.5, 0.45, clampf(position.z, -19.5, 19.5)))

func reset_ball():
    _reset_ball_to(Vector3(0, 0.45, 0), true)

func _reset_ball_to(position: Vector3, reset_player := false) -> void:
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.global_position = position
    if reset_player:
        player.global_position = Vector3(0, 0, 8)

func _on_match_requested(config: MatchConfig) -> void:
    match_config = config
    var menu_manager = get_node_or_null("MenuLayer/MenuManager")
    if menu_manager != null and menu_manager.team != null:
        _apply_team_appearance(menu_manager.team)
        active_team_name = str(menu_manager.team.team_name).to_upper()
    home_score = 0
    away_score = 0
    update_score()
    for entry in home_team:
        var home_actor: CharacterBody3D = entry["node"]
        home_actor.global_position = entry["home"]
        home_actor.velocity = Vector3.ZERO
    player.global_position = Vector3(0, 0, 8)
    player.velocity = Vector3.ZERO
    for entry in away_team:
        var away_actor: CharacterBody3D = entry["node"]
        away_actor.global_position = entry["home"]
        away_actor.velocity = Vector3.ZERO
    _reset_ball_to(Vector3(0, 0.45, 0))
    match_flow.half_duration_minutes = config.half_minutes
    match_flow.start_match()
    if menu_manager != null:
        menu_manager.visible = false
    set_physics_process(true)
    game_message = "KICK OFF"

func _apply_team_appearance(team_data: TeamData) -> void:
    var actors: Array[CharacterBody3D] = []
    for entry in home_team:
        actors.append(entry["node"])
    actors.append(player)
    for i in range(mini(actors.size(), team_data.players.size())):
        var actor := actors[i]
        var profile: PlayerProfile = team_data.players[i]
        actor.set_meta("player_name", profile.player_name)
        actor.set_meta("jersey_number", profile.jersey_number)
        var age_scale := profile.height_scale()
        var body_visual := actor.get_node_or_null("BodyVisual") as Node3D
        var collision := actor.get_node_or_null("PlayerCollision") as CollisionShape3D
        if body_visual != null and body_visual.has_method("set_appearance"):
            body_visual.set_appearance(int(profile.age_group), team_data.primary_color)
        if collision != null and collision.shape is CapsuleShape3D:
            var capsule_shape := collision.shape as CapsuleShape3D
            capsule_shape.height = 1.7 * age_scale
            capsule_shape.radius = 0.42 * age_scale
            collision.position.y = 0.85 * age_scale
        var old_tag := actor.get_node_or_null("NameTag")
        if old_tag != null:
            old_tag.queue_free()
        var name_tag := Label3D.new()
        name_tag.name = "NameTag"
        name_tag.text = "%s  #%02d" % [profile.player_name, profile.jersey_number]
        name_tag.position.y = 2.2 * age_scale
        name_tag.font_size = 30
        name_tag.outline_size = 5
        name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        actor.add_child(name_tag)

func _on_match_phase_changed(phase: String) -> void:
    if phase == "FIRST_HALF":
        game_message = "KICK OFF"
    elif phase == "HALF_TIME":
        set_physics_process(false)
        halftime_button.visible = true
        game_message = "ISTIRAHAT BABAK PERTAMA"
    elif phase == "SECOND_HALF":
        halftime_button.visible = false
        set_physics_process(true)
        game_message = "BABAK KEDUA"
    elif phase == "FULL_TIME":
        set_physics_process(false)
        halftime_button.visible = false
        game_message = "PERTANDINGAN SELESAI"
        if is_instance_valid(hud):
            hud.text = "HASIL AKHIR  •  %s %d - %d MERAH" % [active_team_name, home_score, away_score]
        if is_instance_valid(result_panel):
            result_label.text = "%s  %d  -  %d  MERAH" % [active_team_name, home_score, away_score]
            result_panel.visible = true

func _toggle_pause() -> void:
    if match_flow.phase not in [TarkamMatchFlowController.Phase.FIRST_HALF, TarkamMatchFlowController.Phase.SECOND_HALF]:
        return
    match_flow.pause_match()
    set_physics_process(false)
    pause_panel.visible = true

func _restart_match() -> void:
    home_score = 0
    away_score = 0
    update_score()
    var current_is_in_team := false
    for entry in home_team:
        var actor: CharacterBody3D = entry["node"]
        actor.global_position = entry["home"]
        actor.velocity = Vector3.ZERO
        if actor == player:
            current_is_in_team = true
    if not current_is_in_team:
        player.global_position = Vector3(0, 0, 8)
        player.velocity = Vector3.ZERO
    for entry in away_team:
        var opponent: CharacterBody3D = entry["node"]
        opponent.global_position = entry["home"]
        opponent.velocity = Vector3.ZERO
    _reset_ball_to(Vector3(0, 0.45, 0))
    result_panel.visible = false
    match_flow.start_match()
    set_physics_process(true)

func _return_to_menu() -> void:
    result_panel.visible = false
    set_physics_process(false)
    for i in range(home_team.size() - 1, -1, -1):
        if home_team[i]["node"] == default_player:
            home_team.remove_at(i)
    player = default_player
    player_animation = player.get_node("AnimationDriver") as TarkamAnimationDriver
    player_skills = player.get_node("SkillController") as TarkamSkillController
    move_axis = Vector2.ZERO
    sprinting = false
    var menu_manager = get_node_or_null("MenuLayer/MenuManager")
    if menu_manager != null:
        menu_manager.show_home()
        menu_manager.visible = true

func _resume_match() -> void:
    if match_flow.phase == TarkamMatchFlowController.Phase.PAUSED:
        match_flow.resume_match()
        set_physics_process(true)
    pause_panel.visible = false

func _begin_second_half() -> void:
    match_flow.begin_second_half()

func _process(_delta: float) -> void:
    if is_instance_valid(clock_label) and match_flow != null:
        clock_label.text = match_flow.get_clock_text()
    if is_instance_valid(message_label):
        message_label.text = game_message

func _physics_process(_delta):
    if not is_instance_valid(player):
        return

    var direction = Vector3(move_axis.x, 0, move_axis.y)
    if direction.length() > 1:
        direction = direction.normalized()

    var player_speed = 5.0 if not sprinting else 8.0
    var desired_velocity := direction * player_speed
    player.velocity.x = move_toward(player.velocity.x, desired_velocity.x, 18.0 * _delta)
    player.velocity.z = move_toward(player.velocity.z, desired_velocity.z, 18.0 * _delta)
    player.move_and_slide()
    _update_dribble()
    var actual_speed := Vector2(player.velocity.x, player.velocity.z).length()
    if actual_speed > 0.2:
        var target_angle := atan2(-player.velocity.x, -player.velocity.z)
        player.rotation.y = lerp_angle(player.rotation.y, target_angle, minf(_delta * 10.0, 1.0))
    if is_instance_valid(player_animation):
        player_animation.set_motion_from_speed(actual_speed, player.global_position.distance_to(ball.global_position) < 1.8, sprinting)

    move_ai(home_team, true, _delta)
    move_ai(away_team, false, _delta)
    update_camera()
    check_goal()
