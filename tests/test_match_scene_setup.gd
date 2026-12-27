extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")
const MATCH_CONFIG = preload("res://scripts/tarkam/data/match_config.gd")
const TEAM_DATA = preload("res://scripts/tarkam/data/team_data.gd")
const PLAYER_PROFILE = preload("res://scripts/tarkam/data/player_profile.gd")
const MATCH_FLOW = preload("res://scripts/tarkam/gameplay/match_flow_controller.gd")
var active_game: Variant

func _initialize() -> void:
    call_deferred("_run_contract")

func _on_test_timeout() -> void:
    push_error("TEST FAILED: match scene contract timed out")
    quit(1)

func _send_touch(position: Vector2, finger: int, pressed: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.index = finger
    event.pressed = pressed
    event.position = position
    root.push_input(event, true)

func _send_drag(position: Vector2, finger: int) -> void:
    var event := InputEventScreenDrag.new()
    event.index = finger
    event.position = position
    root.push_input(event, true)

func _viewport_center(control: Control) -> Vector2:
    return control.get_global_transform_with_canvas() * (control.size * 0.5)

func _tap_button(caption: String, finger: int) -> void:
    var button: Control = active_game.hud_buttons[caption]
    var center := _viewport_center(button)
    _send_touch(center, finger, true)
    _send_touch(center, finger, false)

func _run_contract() -> void:
    create_timer(30.0).timeout.connect(_on_test_timeout)
    var game: Variant = MAIN_SCENE.instantiate()
    active_game = game
    root.add_child(game)
    var pitch_collider: CollisionShape3D = game.village_environment.get_node_or_null("PitchCollision/PitchHeightmapShape")
    if pitch_collider == null or not (pitch_collider.shape is HeightMapShape3D):
        push_error("TEST FAILED: pitch collision must use a heightmap for reliable player floor contact")
        game.free()
        quit(1)
        return
    var pitch_heightmap := pitch_collider.shape as HeightMapShape3D
    if pitch_heightmap.map_width != 49 or pitch_heightmap.map_depth != 85 or pitch_heightmap.map_data.size() != 49 * 85:
        push_error("TEST FAILED: pitch heightmap dimensions or sampled surface data are incomplete")
        game.free()
        quit(1)
        return
    var menu_manager: Variant = game.get_node_or_null("MenuLayer/MenuManager")
    if menu_manager == null:
        push_error("TEST FAILED: main menu manager is missing")
        game.free()
        quit(1)
        return
    # Use an isolated deterministic roster; the save-manager test may leave
    # an intentionally partial active team in the test user's data directory.
    var team: Variant = TEAM_DATA.new()
    team.team_name = "Audit Test FC"
    var test_roster_roles := ["CB", "FB", "CM", "ST", "GK"]
    for i in range(5):
        var profile: Variant = PLAYER_PROFILE.new()
        profile.player_name = "Test Player %d" % (i + 1)
        profile.jersey_number = i + 1
        profile.age_group = PLAYER_PROFILE.AgeGroup.ADULT
        profile.position_name = test_roster_roles[i]
        team.players.append(profile)
    menu_manager.team = team
    menu_manager.show_tutorial()
    if menu_manager.page.get_child_count() < 7:
        push_error("TEST FAILED: tutorial page did not render its control/rules sections")
        game.free()
        quit(1)
        return
    menu_manager.show_home()
    var tutorial_link_found := false
    for child in menu_manager.page.find_children("*", "Button", true, false):
        if child is Button and child.text == "CARA BERMAIN":
            tutorial_link_found = true
            break
    if not tutorial_link_found:
        push_error("TEST FAILED: tutorial page is not reachable from the home menu")
        game.free()
        quit(1)
        return
    var config: Variant = MATCH_CONFIG.new()
    game._on_match_requested(config)
    if not game.transition_overlay.visible:
        push_error("TEST FAILED: match preparation transition was not shown")
        game.free()
        quit(1)
        return
    await process_frame
    await process_frame
    if not game.hud_buttons["TEMBAK"].disabled or game.joystick.mouse_filter != Control.MOUSE_FILTER_IGNORE or game.match_controls_enabled:
        push_error("TEST FAILED: match controls were active during kickoff restart countdown")
        game.free()
        quit(1)
        return

    # Releasing the joystick must not silently transfer the camera/control
    # target while the manual-steering grace period is still active.
    var selected_before_grace: CharacterBody3D = game.player
    var saved_grace: float = game.manual_steering_grace
    var saved_axis: Vector2 = game.move_axis
    var saved_priority: float = game.manual_switch_priority
    var saved_cooldown: float = game.auto_switch_cooldown
    game.move_axis = Vector2.ZERO
    game.manual_steering_grace = 1.0
    game.manual_switch_priority = 0.0
    game.auto_switch_cooldown = 0.0
    game._update_auto_player_switch(0.016)
    if game.player != selected_before_grace:
        push_error("TEST FAILED: automatic player switching interrupted recent manual steering")
        game.free()
        quit(1)
        return
    game.manual_steering_grace = saved_grace
    game.move_axis = saved_axis
    game.manual_switch_priority = saved_priority
    game.auto_switch_cooldown = saved_cooldown

    # Every live roster member must use the production CC0 retarget path,
    # not just the isolated player-visual regression fixture.
    var retargeted_player_count := 0
    for roster in [game.home_team, game.away_team]:
        for roster_entry in roster:
            var roster_actor: CharacterBody3D = roster_entry["node"]
            var body_visual := roster_actor.get_node_or_null("BodyVisual") as TarkamPlayerVisual
            if body_visual == null or not body_visual.rigged_model_active:
                push_error("TEST FAILED: roster actor has no active rigged BodyVisual")
                game.free()
                quit(1)
                return
            if not is_instance_valid(body_visual.kinemiq_retarget_modifier) or not is_instance_valid(body_visual.rigged_skeleton):
                push_error("TEST FAILED: roster actor is missing KinemIQ RetargetModifier3D")
                game.free()
                quit(1)
                return
            if body_visual.rigged_skeleton.get_parent() != body_visual.kinemiq_retarget_modifier:
                push_error("TEST FAILED: roster target skeleton is not attached to its retarget modifier")
                game.free()
                quit(1)
                return
            retargeted_player_count += 1
    if retargeted_player_count != game.home_team.size() + game.away_team.size():
        push_error("TEST FAILED: not all match roster players use the retarget runtime")
        game.free()
        quit(1)
        return
    for roster in [game.home_team, game.away_team]:
        for roster_entry in roster:
            var youth_actor: CharacterBody3D = roster_entry["node"]
            var youth_visual := youth_actor.get_node("BodyVisual") as TarkamPlayerVisual
            if not youth_visual.rigged_grab3d_body or youth_visual.body_variant_index < 2 or int(youth_actor.get_meta("age_group", 2)) > PLAYER_PROFILE.AgeGroup.TEEN:
                push_error("TEST FAILED: match roster contains an adult/fallback body instead of a child or teen model")
                game.free()
                quit(1)
                return
            var floating_debug_label_found := youth_actor.get_node_or_null("NameTag") != null
            for label_node in youth_actor.find_children("*", "Label3D", true, false):
                # ControlCursor is the intentional small PES-style selection
                # marker; only reject player identity/number labels floating
                # independently above the pitch.
                var label_name := str(label_node.name).to_lower()
                if label_name in ["nametag", "playername", "playernumber", "jerseynumber"]:
                    floating_debug_label_found = true
                    break
            if floating_debug_label_found:
                push_error("TEST FAILED: floating player name/number debug labels must not appear over the pitch")
                game.free()
                quit(1)
                return

    var selected_before_steering: CharacterBody3D = game.player
    game.manual_switch_priority = 0.0
    game.auto_switch_cooldown = 0.0
    game.move_axis = Vector2(1.0, 0.0)
    game._update_auto_player_switch(0.2)
    if game.player != selected_before_steering:
        push_error("TEST FAILED: automatic interception switched the controlled player during active joystick steering")
        game.free()
        quit(1)
        return
    game.move_axis = Vector2.ZERO
    game.manual_steering_grace = game.MANUAL_STEERING_GRACE_DURATION
    game._update_auto_player_switch(0.2)
    if game.player != selected_before_steering:
        push_error("TEST FAILED: auto-switch must not take over immediately after joystick release while the player is still completing a run")
        game.free()
        quit(1)
        return
    game.manual_steering_grace = 0.0

    var goalkeeper_index := -1
    var goalkeeper_count := 0
    for i in range(game.home_team.size()):
        var actor: CharacterBody3D = game.home_team[i]["node"]
        if actor.get_meta("keeper", false):
            goalkeeper_index = i
            goalkeeper_count += 1
    if goalkeeper_count != 1 or goalkeeper_index != 4:
        push_error("TEST FAILED: saved goalkeeper role was not applied to the correct actor")
        game.free()
        quit(1)
        return
    var expected_home_roles := ["CB", "FB", "CM", "ST", "GK"]
    var expected_away_roles := ["GK", "CB", "FB", "CM", "ST"]
    for i in range(expected_home_roles.size()):
        if str(game.home_team[i]["node"].get_meta("position_name", "")) != expected_home_roles[i]:
            push_error("TEST FAILED: home lineup role assignment does not match the tactical formation at slot %d; expected=%s actual=%s" % [i, expected_home_roles[i], str(game.home_team[i]["node"].get_meta("position_name", ""))])
            game.free()
            quit(1)
            return
        if str(game.away_team[i]["node"].get_meta("position_name", "")) != expected_away_roles[i]:
            push_error("TEST FAILED: away lineup role assignment does not match the tactical formation")
            game.free()
            quit(1)
            return

    var ball_shape := game.ball.get_node("BallCollision").shape as SphereShape3D
    var ball_visual := game.ball.get_node_or_null("BallVisual") as MeshInstance3D
    var ball_mesh := ball_visual.mesh as SphereMesh if ball_visual != null else null
    if ball_shape == null or absf(ball_shape.radius - 0.12) > 0.001 or ball_mesh == null or absf(ball_mesh.radius - 0.14) > 0.001 or ball_visual.get_child_count() < 6 or not ball_visual.visible or absf(game.ball.mass - 0.43) > 0.001 or not game.ball.continuous_cd:
        push_error("TEST FAILED: football mobile visibility, physical size, mass or continuous collision configuration is incorrect")
        game.free()
        quit(1)
        return
    var ball_surface_y: float = game.village_environment.get_pitch_surface_height(game.ball.global_position.x, game.ball.global_position.z)
    if absf(game.ball.global_position.y - (ball_surface_y + 0.12)) > 0.015:
        push_error("TEST FAILED: football must rest on top of the uneven village pitch, not sink into or float above the ground")
        game.free()
        quit(1)
        return
    var player_shape := game.home_team[0]["node"].get_node("PlayerCollision").shape as CapsuleShape3D
    if player_shape == null or absf(player_shape.radius - (0.30 * 0.91)) > 0.01:
        push_error("TEST FAILED: player collision capsule is wider than the humanoid body")
        game.free()
        quit(1)
        return
    for roster in [game.home_team, game.away_team]:
        for entry in roster:
            var scaled_actor: CharacterBody3D = entry["node"]
            var scaled_shape := scaled_actor.get_node("PlayerCollision").shape as CapsuleShape3D
            var actor_age := int(scaled_actor.get_meta("age_group", PlayerProfile.AgeGroup.TEEN))
            var expected_scale := 0.78 if actor_age == PlayerProfile.AgeGroup.CHILD else 0.91
            if scaled_shape == null or absf(scaled_shape.radius - 0.30 * expected_scale) > 0.005:
                push_error("TEST FAILED: youth player collision size does not match the child/teen body scale")
                game.free()
                quit(1)
                return
    if game.camera_distance < 8.0 or game.camera_distance > 15.0 or absf(game.camera_distance - 10.5) > 0.01:
        push_error("TEST FAILED: camera baseline is not the tightened gameplay distance")
        game.free()
        quit(1)
        return
    if (game.ball.collision_mask & 2) == 0 or not game.camera.current:
        push_error("TEST FAILED: ball-player collision or gameplay camera is not active")
        game.free()
        quit(1)
        return
    if int(ProjectSettings.get_setting("display/window/handheld/orientation", -1)) != 0:
        push_error("TEST FAILED: Android game orientation is not landscape")
        game.free()
        quit(1)
        return

    var fall_probe := CharacterBody3D.new()
    game.add_child(fall_probe)
    fall_probe.global_position = Vector3(50.0, -1.0, 50.0)
    fall_probe.velocity = Vector3(4.0, -2.0, 4.0)
    game._clamp_actor_to_pitch(fall_probe)
    var recovered_ground_y: float = game.village_environment.get_pitch_surface_height(-11.55, -20.55) + 0.04
    if absf(fall_probe.global_position.x) > 11.56 or absf(fall_probe.global_position.z) > 20.56 or absf(fall_probe.global_position.y - recovered_ground_y) > 0.01 or fall_probe.velocity.length() > 0.01:
        push_error("TEST FAILED: below-pitch or out-of-bounds recovery did not reset player safely")
        game.free()
        quit(1)
        return
    fall_probe.queue_free()

    var goalkeeper_entry: Dictionary = game.home_team[goalkeeper_index]
    var goalkeeper: CharacterBody3D = goalkeeper_entry["node"]
    if absf(goalkeeper.global_position.z - 16.0) > 0.01 or goalkeeper.global_position.distance_to(goalkeeper_entry["home"]) > 0.01:
        push_error("TEST FAILED: goalkeeper did not occupy the keeper formation slot")
        game.free()
        quit(1)
        return
    for entry in game.home_team:
        var home_actor: CharacterBody3D = entry["node"]
        if home_actor != game.restart_taker and home_actor.global_position.distance_to(entry["home"]) > 0.01:
            push_error("TEST FAILED: home player spawn does not match selected formation")
            game.free()
            quit(1)
            return
    for entry in game.away_team:
        var away_actor: CharacterBody3D = entry["node"]
        if away_actor.global_position.distance_to(entry["home"]) > 0.01:
            push_error("TEST FAILED: away player spawn does not match opponent formation")
            game.free()
            quit(1)
            return

    # Every roster root must begin just above the same uneven surface used by
    # the pitch mesh/collision; fixed world-space Y causes visible foot sinking.
    for roster in [game.home_team, game.away_team]:
        for entry in roster:
            var grounded_actor: CharacterBody3D = entry["node"]
            var ground_y: float = game.village_environment.get_pitch_surface_height(
                grounded_actor.global_position.x, grounded_actor.global_position.z
            )
            if absf(grounded_actor.global_position.y - (ground_y + 0.04)) > 0.015:
                push_error("TEST FAILED: roster player spawn is not aligned to the uneven pitch surface; actor=%s position=%s expected_y=%.4f ground_y=%.4f" % [grounded_actor.name, str(grounded_actor.global_position), ground_y + 0.04, ground_y])
                game.free()
                quit(1)
                return

    if not game.ball.contact_monitor or game.ball.max_contacts_reported < 1:
        push_error("TEST FAILED: ball contact monitoring is not enabled")
        game.free()
        quit(1)
        return
    game.ball_last_touch_home = false
    game._on_ball_body_entered(game.home_team[0]["node"])
    if not game.ball_last_touch_home:
        push_error("TEST FAILED: physical home-player contact did not update last touch")
        game.free()
        quit(1)
        return
    game._on_ball_body_entered(game.away_team[0]["node"])
    if game.ball_last_touch_home:
        push_error("TEST FAILED: physical away-player contact did not update last touch")
        game.free()
        quit(1)
        return

    game._layout_hud()
    # Let the kickoff setup finish so the live AI physics path is enabled.
    game.restart_countdown = 0.0
    game._finish_restart()
    # Exercise the real physics floor contact after kickoff, not only spawn math.
    for _frame in range(45):
        await physics_frame
    for roster in [game.home_team, game.away_team]:
        for entry in roster:
            var physics_actor: CharacterBody3D = entry["node"]
            var physics_ground_y: float = game.village_environment.get_pitch_surface_height(
                physics_actor.global_position.x, physics_actor.global_position.z
            )
            if not physics_actor.is_on_floor() or physics_actor.global_position.y < physics_ground_y - 0.025:
                push_error("TEST FAILED: player lost pitch floor contact or fell through the uneven pitch during live physics; actor=%s floor=%s position=%s ground_y=%.4f" % [physics_actor.name, str(physics_actor.is_on_floor()), str(physics_actor.global_position), physics_ground_y])
                game.free()
                quit(1)
                return
    if game.hud_buttons["TEMBAK"].disabled or game.joystick.mouse_filter != Control.MOUSE_FILTER_STOP or not game.match_controls_enabled:
        push_error("TEST FAILED: match controls did not reactivate after restart countdown")
        game.free()
        quit(1)
        return
    game.ball.freeze = true
    var previous_controlled_player: CharacterBody3D = game.player
    game._switch_player()
    if game.player == previous_controlled_player or game.player.get_meta("keeper", false) or game.player.get_node_or_null("AnimationDriver") == null or game.player.get_node_or_null("SkillController") == null:
        push_error("TEST FAILED: player switch did not select a valid outfield teammate")
        game.free()
        quit(1)
        return
    if game.player.get_node_or_null("ControlCursor") == null or game.manual_switch_priority <= 0.0:
        push_error("TEST FAILED: manual player switching did not retain a visible cursor and priority window")
        game.free()
        quit(1)
        return

    # Force a clear interception advantage and verify automatic control transfer.
    var saved_controlled_player: CharacterBody3D = game.player
    var saved_ball_position: Vector3 = game.ball.global_position
    var saved_ball_velocity: Vector3 = game.ball.linear_velocity
    var saved_ball_frozen: bool = game.ball.freeze
    var saved_last_touch: bool = game.ball_last_touch_home
    var saved_home_positions: Array[Vector3] = []
    var nearest_candidate: CharacterBody3D
    for i in range(game.home_team.size()):
        var entry: Dictionary = game.home_team[i]
        var actor: CharacterBody3D = entry["node"]
        saved_home_positions.append(actor.global_position)
        if actor != saved_controlled_player and not actor.get_meta("keeper", false) and nearest_candidate == null:
            nearest_candidate = actor
    if nearest_candidate == null:
        push_error("TEST FAILED: no eligible automatic-switch candidate exists")
        game.free()
        quit(1)
        return
    game.ball.freeze = false
    game.ball.sleeping = false
    game.ball.global_position = Vector3.ZERO
    game.ball.linear_velocity = Vector3.ZERO
    for i in range(game.home_team.size()):
        var actor: CharacterBody3D = game.home_team[i]["node"]
        if actor == saved_controlled_player:
            actor.global_position = Vector3(-9.0, 0.08, 0.0)
        elif actor == nearest_candidate:
            actor.global_position = Vector3(0.5, 0.08, 0.5)
        elif actor.get_meta("keeper", false):
            actor.global_position = Vector3(0.0, 0.08, 16.0)
        else:
            actor.global_position = Vector3(8.0 + float(i), 0.08, 8.0)
        actor.velocity = Vector3.ZERO
        actor.set_meta("fall_time", 0.0)
    game.ball_last_touch_home = false
    game.manual_switch_priority = 0.0
    game.auto_switch_cooldown = 0.0
    game._update_auto_player_switch(0.016)
    if game.player != nearest_candidate or game.player.get_node_or_null("ControlCursor") == null:
        push_error("TEST FAILED: automatic switching did not select the nearest eligible interception player and move the cursor")
        game.free()
        quit(1)
        return
    for i in range(game.home_team.size()):
        var actor: CharacterBody3D = game.home_team[i]["node"]
        actor.global_position = saved_home_positions[i]
        actor.velocity = Vector3.ZERO
    game._set_controlled_player(saved_controlled_player)
    game.manual_switch_priority = 0.0
    game.ball.global_position = saved_ball_position
    game.ball.linear_velocity = saved_ball_velocity
    game.ball.freeze = saved_ball_frozen
    game.ball_last_touch_home = saved_last_touch

    # Keeper threat contract: both teams must read shots moving toward their own goal,
    # clear the ball away, and correctly update the last-touch team.
    game.set_physics_process(false)
    game.ball.freeze = false
    var home_keeper: CharacterBody3D = goalkeeper_entry["node"]
    game.ball.freeze = false
    game.ball.sleeping = false
    game.ball.global_position = Vector3(home_keeper.global_position.x, 1.70, float(goalkeeper_entry["home"].z) - 2.0)
    game.ball.linear_velocity = Vector3(0.0, 0.0, 5.0)
    game.ball.sleeping = false
    var home_keeper_y_before := home_keeper.global_position.y
    game.move_ai(game.home_team, true, 0.016)
    if home_keeper.global_position.y <= home_keeper_y_before + 0.01:
        push_error("TEST FAILED: home goalkeeper save animation did not produce a physical dive")
        game.free()
        quit(1)
        return
    # Keeper contact is intentionally synchronized to the authored animation marker.
    # Assert the save was queued, then deliver that marker rather than expecting an
    # immediate ball impulse before the catch/dive reaches its contact frame.
    var home_save_id := home_keeper.get_instance_id()
    if not game.pending_ai_contacts.has(home_save_id):
        push_error("TEST FAILED: home goalkeeper did not queue a save contact")
        game.free()
        quit(1)
        return
    var home_save: Dictionary = game.pending_ai_contacts[home_save_id]
    if int(home_save.get("action", -1)) not in [
        TarkamAnimationDriver.Motion.KEEPER_CATCH,
        TarkamAnimationDriver.Motion.KEEPER_DIVE,
        TarkamAnimationDriver.Motion.KEEPER_PARRY_LEFT,
        TarkamAnimationDriver.Motion.KEEPER_PARRY_RIGHT
    ]:
        push_error("TEST FAILED: home goalkeeper queued an invalid save animation")
        game.free()
        quit(1)
        return
    game._on_animation_action_contact(int(home_save["action"]), home_keeper)
    game._apply_pending_ai_contact(home_save_id, game.pending_ai_contacts[home_save_id])
    # RigidBody3D commits central impulses on the next physics tick.
    await physics_frame
    if game.ball.linear_velocity.z > -5.0 or not game.ball_last_touch_home:
        push_error("TEST FAILED: home goalkeeper did not clear a shot toward its goal at the save contact marker; velocity=%s mass=%.3f impulse=%s action=%d last_touch_home=%s freeze=%s sleeping=%s" % [game.ball.linear_velocity, game.ball.mass, home_save.get("impulse", Vector3.ZERO), int(home_save.get("action", -1)), game.ball_last_touch_home, game.ball.freeze, game.ball.sleeping])
        game.free()
        quit(1)
        return

    var away_keeper_entry: Dictionary = game.away_team[0]
    var away_keeper: CharacterBody3D = away_keeper_entry["node"]
    game.ball.freeze = false
    game.ball.sleeping = false
    game.ball.global_position = Vector3(away_keeper.global_position.x, 1.70, float(away_keeper_entry["home"].z) + 2.0)
    game.ball.linear_velocity = Vector3(0.0, 0.0, -5.0)
    game.ball.sleeping = false
    game.move_ai(game.away_team, false, 0.016)
    var away_save_id := away_keeper.get_instance_id()
    if not game.pending_ai_contacts.has(away_save_id):
        push_error("TEST FAILED: away goalkeeper did not queue a save contact")
        game.free()
        quit(1)
        return
    var away_save: Dictionary = game.pending_ai_contacts[away_save_id]
    if int(away_save.get("action", -1)) not in [
        TarkamAnimationDriver.Motion.KEEPER_CATCH,
        TarkamAnimationDriver.Motion.KEEPER_DIVE,
        TarkamAnimationDriver.Motion.KEEPER_PARRY_LEFT,
        TarkamAnimationDriver.Motion.KEEPER_PARRY_RIGHT
    ]:
        push_error("TEST FAILED: away goalkeeper queued an invalid save animation")
        game.free()
        quit(1)
        return
    game._on_animation_action_contact(int(away_save["action"]), away_keeper)
    game._apply_pending_ai_contact(away_save_id, game.pending_ai_contacts[away_save_id])
    # Match the home-side assertion after the physics server applies the impulse.
    await physics_frame
    if game.ball.linear_velocity.z < 5.0 or game.ball_last_touch_home:
        push_error("TEST FAILED: away goalkeeper did not clear a shot toward its goal at the save contact marker; velocity=%s mass=%.3f impulse=%s action=%d last_touch_home=%s" % [game.ball.linear_velocity, game.ball.mass, away_save.get("impulse", Vector3.ZERO), int(away_save.get("action", -1)), game.ball_last_touch_home])
        game.free()
        quit(1)
        return
    # Low, reachable shots must be caught and secured rather than merely deflected.
    var home_keeper_id := home_keeper.get_instance_id()
    game.pending_ai_contacts.clear()
    game.keeper_save_cooldowns[home_keeper_id] = 0.0
    game.ball.freeze = false
    game.ball.sleeping = false
    game.ball.global_position = Vector3(home_keeper.global_position.x, 0.90, home_keeper.global_position.z - 0.90)
    game.ball.linear_velocity = Vector3(0.0, 0.0, 2.4)
    game.move_ai(game.home_team, true, 0.016)
    if not game.pending_ai_contacts.has(home_keeper_id):
        push_error("TEST FAILED: home goalkeeper did not react to a reachable low shot")
        game.free()
        quit(1)
        return
    var catch_contact: Dictionary = game.pending_ai_contacts[home_keeper_id]
    if int(catch_contact.get("action", -1)) != TarkamAnimationDriver.Motion.KEEPER_CATCH or not bool(catch_contact.get("capture_ball", false)):
        push_error("TEST FAILED: goalkeeper did not choose a secure catch for a reachable low-speed shot")
        game.free()
        quit(1)
        return
    game._on_animation_action_contact(int(catch_contact["action"]), home_keeper)
    game._apply_pending_ai_contact(home_keeper_id, game.pending_ai_contacts[home_keeper_id])
    if game.keeper_ball_carrier != home_keeper or not game.ball.freeze:
        push_error("TEST FAILED: goalkeeper catch did not secure possession and freeze the ball")
        game.free()
        quit(1)
        return
    game._clear_keeper_possession()

    # A low shot outside safe hand reach must use a physical dive/deflection.
    game.pending_ai_contacts.clear()
    game.keeper_save_cooldowns[home_keeper_id] = 0.0
    game.ball.freeze = false
    game.ball.sleeping = false
    game.ball.global_position = Vector3(home_keeper.global_position.x, 0.90, home_keeper.global_position.z - 3.0)
    game.ball.linear_velocity = Vector3(0.0, 0.0, 5.0)
    game.move_ai(game.home_team, true, 0.016)
    if not game.pending_ai_contacts.has(home_keeper_id):
        push_error("TEST FAILED: goalkeeper did not react to a low shot outside catch reach")
        game.free()
        quit(1)
        return
    var dive_contact: Dictionary = game.pending_ai_contacts[home_keeper_id]
    if int(dive_contact.get("action", -1)) != TarkamAnimationDriver.Motion.KEEPER_DIVE or bool(dive_contact.get("capture_ball", false)):
        push_error("TEST FAILED: goalkeeper attempted an unsafe catch instead of a dive")
        game.free()
        quit(1)
        return
    game._on_animation_action_contact(int(dive_contact["action"]), home_keeper)
    game._apply_pending_ai_contact(home_keeper_id, game.pending_ai_contacts[home_keeper_id])
    if game.ball.linear_velocity.z >= 0.0 or not game.ball_last_touch_home:
        push_error("TEST FAILED: goalkeeper dive did not clear an unsafe low shot away from its goal")
        game.free()
        quit(1)
        return
    game.set_physics_process(true)

    # A controlled player with the ball should make teammates spread out;
    # when possession is lost, one home AI should take the defensive chase.
    game.ball_last_touch_home = true
    game.player.global_position = game.ball.global_position + Vector3(0.0, -0.12, 0.55)
    game.ai_chaser_ids.erase(1)
    await physics_frame
    if game.ai_chaser_ids.has(1):
        push_error("TEST FAILED: home AI crowded the controlled player who already had the ball")
        game.free()
        quit(1)
        return
    game.player.global_position = Vector3(8.0, 0.08, 8.0)
    game.ball_last_touch_home = false
    await physics_frame
    if not game.ai_chaser_ids.has(1):
        push_error("TEST FAILED: defending home AI did not assign a ball chaser")
        game.free()
        quit(1)
        return

    # Verify an AI-controlled player can kick a slow ball when it is the sole chaser.
    var ai_kicker: CharacterBody3D
    for entry in game.home_team:
        var candidate: CharacterBody3D = entry["node"]
        if candidate != game.player and not candidate.get_meta("keeper", false):
            ai_kicker = candidate
            break
    if ai_kicker == null:
        push_error("TEST FAILED: no AI outfield player available for kick test")
        game.free()
        quit(1)
        return
    for entry in game.home_team:
        var other_home_actor: CharacterBody3D = entry["node"]
        if other_home_actor != ai_kicker:
            other_home_actor.global_position = Vector3(10.0, 0.08, 10.0)
    for entry in game.away_team:
        var other_away_actor: CharacterBody3D = entry["node"]
        other_away_actor.global_position = Vector3(-10.0, 0.08, 10.0)
    game.player.global_position = Vector3(10.0, 0.08, 10.0)
    game.ball.global_position = Vector3(0.0, 0.20, 0.0)
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    game.ball.freeze = false
    game.ball.sleeping = false
    ai_kicker.global_position = Vector3(0.0, 0.08, 0.50)
    ai_kicker.velocity = Vector3.ZERO
    ai_kicker.set_meta("fall_time", 0.0)
    ai_kicker.rotation.y = 0.0
    var ai_kicker_id := ai_kicker.get_instance_id()
    game.ai_kick_cooldowns[ai_kicker_id] = 0.0
    game.ai_chaser_ids.erase(1)
    game.pending_ai_contacts.clear()
    game.pending_ball_contact_time = 0.0
    game.ball_last_touch_home = true
    await physics_frame
    # AI kicks are committed on the authored animation contact marker, not on queue time.
    await create_timer(0.28).timeout
    if game.ball.linear_velocity.length() < 2.0 or float(game.ai_kick_cooldowns.get(ai_kicker_id, 0.0)) <= 0.0:
        push_error("TEST FAILED: AI chaser did not execute a pass or shot; chaser=%s kicker=%s distance=%.3f cooldown=%.3f pending=%s velocity=%s" % [game.ai_chaser_ids.get(1, 0), ai_kicker_id, ai_kicker.global_position.distance_to(game.ball.global_position), float(game.ai_kick_cooldowns.get(ai_kicker_id, 0.0)), game.pending_ai_contacts.keys(), game.ball.linear_velocity])
        game.free()
        quit(1)
        return

    # With a forward teammate and nearby pressure, the same AI must choose a pass.
    # Use the controlled player as the receiver so AI movement cannot alter the test lane.
    var ai_receiver: CharacterBody3D = game.player
    var pressure_defender: CharacterBody3D
    for entry in game.away_team:
        var candidate_defender: CharacterBody3D = entry["node"]
        if not candidate_defender.get_meta("keeper", false):
            pressure_defender = candidate_defender
            break
    if ai_receiver == null or pressure_defender == null:
        push_error("TEST FAILED: AI pass scenario could not find a receiver and defender")
        game.free()
        quit(1)
        return
    for entry in game.home_team:
        var support_actor: CharacterBody3D = entry["node"]
        if support_actor != ai_kicker and support_actor != ai_receiver:
            support_actor.global_position = Vector3(10.0, 0.08, 10.0)
            support_actor.velocity = Vector3.ZERO
    for entry in game.away_team:
        var defending_actor: CharacterBody3D = entry["node"]
        if defending_actor != pressure_defender:
            defending_actor.global_position = Vector3(-10.0, 0.08, 10.0)
            defending_actor.velocity = Vector3.ZERO
    game.player.global_position = Vector3(4.0, 0.08, -5.0)
    ai_kicker.global_position = Vector3(0.0, 0.08, 0.50)
    ai_kicker.velocity = Vector3.ZERO
    ai_kicker.rotation.y = 0.0
    ai_receiver.global_position = Vector3(4.0, 0.08, -5.0)
    ai_receiver.velocity = Vector3.ZERO
    pressure_defender.global_position = Vector3(0.0, 0.08, 2.0)
    pressure_defender.velocity = Vector3.ZERO
    game.ball.global_position = Vector3(0.0, 0.20, 0.0)
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    game.ball.freeze = false
    game.ai_kick_cooldowns[ai_kicker_id] = 0.0
    game.ai_chaser_ids.erase(1)
    game.ball_last_touch_home = true
    await physics_frame
    await create_timer(0.28).timeout
    if game.ball.linear_velocity.x <= 0.1 or game.ball.linear_velocity.z >= -0.1:
        push_error("TEST FAILED: pressured AI did not pass toward its forward teammate")
        game.free()
        quit(1)
        return

    # Verify restart ownership at both ends and along the touchline.
    game.home_score = 0
    game.away_score = 0
    game.restart_countdown = 0.0
    game.ball.freeze = false
    game.ball.global_position = Vector3(4.0, 0.50, 21.12)
    game.ball_last_touch_home = true
    game.check_goal()
    if game.restart_type != "TENDANGAN SUDUT" or game.restart_team_home:
        push_error("TEST FAILED: home-end last touch by home did not award an away corner")
        game.free()
        quit(1)
        return

    game.restart_countdown = 0.0
    game.ball.freeze = false
    game.ball.global_position = Vector3(4.0, 0.50, 21.12)
    game.ball_last_touch_home = false
    game.check_goal()
    if game.restart_type != "TENDANGAN GAWANG" or not game.restart_team_home:
        push_error("TEST FAILED: home-end last touch by away did not award a home goal kick")
        game.free()
        quit(1)
        return

    game.restart_countdown = 0.0
    game.ball.freeze = false
    game.ball.global_position = Vector3(4.0, 0.50, -21.12)
    game.ball_last_touch_home = true
    game.check_goal()
    if game.restart_type != "TENDANGAN GAWANG" or game.restart_team_home:
        push_error("TEST FAILED: away-end last touch by home did not award an away goal kick")
        game.free()
        quit(1)
        return

    game.restart_countdown = 0.0
    game.ball.freeze = false
    game.ball.global_position = Vector3(4.0, 0.50, -21.12)
    game.ball_last_touch_home = false
    game.check_goal()
    if game.restart_type != "TENDANGAN SUDUT" or not game.restart_team_home:
        push_error("TEST FAILED: away-end last touch by away did not award a home corner")
        game.free()
        quit(1)
        return

    game.restart_countdown = 0.0
    game.ball.freeze = false
    game.ball.global_position = Vector3(12.12, 0.20, 3.0)
    game.ball_last_touch_home = true
    game.check_goal()
    if game.restart_type != "LEMPARAN KE DALAM" or game.restart_team_home:
        push_error("TEST FAILED: touchline last touch by home did not award an away throw-in")
        game.free()
        quit(1)
        return

    game.restart_countdown = 0.0
    game.ball.freeze = false
    game.ball.global_position = Vector3(0.0, 0.50, -21.12)
    game.ball_last_touch_home = false
    game.check_goal()
    if game.home_score != 1 or game.away_score != 0:
        push_error("TEST FAILED: a valid home goal did not update the score")
        game.free()
        quit(1)
        return

    # A goal starts a new kickoff countdown; finish that restart before
    # exercising live HUD input so the controls are in an active phase.
    game.restart_countdown = 0.0
    game._finish_restart()
    if not game.match_controls_enabled:
        push_error("TEST FAILED: controls did not reactivate after the post-goal kickoff")
        game.free()
        quit(1)
        return

    game.ball_last_touch_home = true
    game._refresh_control_mode(true)
    var attacking_buttons := ["UMPAN", "TEMBAK", "TEROBOS", "SKILL", "LAMBUNG"]
    var defending_buttons := ["TEKEL", "PRESS", "SAPU", "SLIDE"]
    for button_name in game.hud_buttons:
        var button: Button = game.hud_buttons[button_name]
        if button.get_signal_connection_list("button_down").is_empty():
            push_error("TEST FAILED: action button has no desktop press handler: " + str(button_name))
            game.free()
            quit(1)
            return
        if not game.hud_button_actions.has(button_name):
            push_error("TEST FAILED: gameplay button has no raw-touch action mapping: " + str(button_name))
            game.free()
            quit(1)
            return
        var action: Dictionary = game.hud_button_actions[button_name]
        if not action.get("down", Callable()).is_valid():
            push_error("TEST FAILED: gameplay button has no raw-touch press callback: " + str(button_name))
            game.free()
            quit(1)
            return
    for hold_name in ["SPRINT", "PRESS"]:
        if game.hud_buttons[hold_name].get_signal_connection_list("button_up").is_empty():
            push_error("TEST FAILED: hold control has no release handler: " + hold_name)
            game.free()
            quit(1)
            return
    if not game.hud_buttons["GANTI"].visible or not game.hud_buttons["SPRINT"].visible:
        push_error("TEST FAILED: player switch and sprint must remain visible in attack mode")
        game.free()
        quit(1)
        return
    for button_name in attacking_buttons:
        if not game.hud_buttons[button_name].visible:
            push_error("TEST FAILED: attacking action is hidden: " + button_name)
            game.free()
            quit(1)
            return
    for button_name in defending_buttons:
        if game.hud_buttons[button_name].visible:
            push_error("TEST FAILED: defending action overlaps attack mode: " + button_name)
            game.free()
            quit(1)
            return
    for i in range(attacking_buttons.size()):
        for j in range(i + 1, attacking_buttons.size()):
            var first_rect: Rect2 = game.hud_buttons[attacking_buttons[i]].get_global_rect()
            var second_rect: Rect2 = game.hud_buttons[attacking_buttons[j]].get_global_rect()
            if first_rect.intersects(second_rect):
                push_error("TEST FAILED: attacking action buttons overlap")
                game.free()
                quit(1)
                return
    for button_name in attacking_buttons:
        if game.hud_buttons["GANTI"].get_global_rect().intersects(game.hud_buttons[button_name].get_global_rect()):
            push_error("TEST FAILED: player switch overlaps an attacking action")
            game.free()
            quit(1)
            return

    game.ball_last_touch_home = false
    game._refresh_control_mode(true)
    if not game.hud_buttons["GANTI"].visible or not game.hud_buttons["SPRINT"].visible:
        push_error("TEST FAILED: player switch and sprint must remain visible in defense mode")
        game.free()
        quit(1)
        return
    for button_name in defending_buttons:
        if not game.hud_buttons[button_name].visible:
            push_error("TEST FAILED: defending action is hidden: " + button_name)
            game.free()
            quit(1)
            return
    for button_name in attacking_buttons:
        if game.hud_buttons[button_name].visible:
            push_error("TEST FAILED: attacking action overlaps defense mode: " + button_name)
            game.free()
            quit(1)
            return
    for i in range(defending_buttons.size()):
        for j in range(i + 1, defending_buttons.size()):
            var defense_first_rect: Rect2 = game.hud_buttons[defending_buttons[i]].get_global_rect()
            var defense_second_rect: Rect2 = game.hud_buttons[defending_buttons[j]].get_global_rect()
            if defense_first_rect.intersects(defense_second_rect):
                push_error("TEST FAILED: defending action buttons overlap")
                game.free()
                quit(1)
                return
    for button_name in defending_buttons:
        if game.hud_buttons["GANTI"].get_global_rect().intersects(game.hud_buttons[button_name].get_global_rect()):
            push_error("TEST FAILED: player switch overlaps a defending action")
            game.free()
            quit(1)
            return

    # Send real viewport touch events to the HUD; do not emit button signals directly.
    # Keep the joystick held while a second finger presses SPRINT to verify true multitouch.
    var joystick_center: Vector2 = _viewport_center(game.joystick)
    var joystick_touch_point: Vector2 = game.joystick.get_global_transform_with_canvas() * (game.joystick.size * 0.5 + Vector2(0, -game.joystick.radius))
    var joystick_hit: bool = game._control_contains_viewport_point(game.joystick, joystick_touch_point)
    _send_touch(joystick_touch_point, 40, true)
    if game.move_axis.y >= -0.99:
        push_error("TEST FAILED: main touch router did not move joystick upward; finger=%d axis=%s viewport=%s hit=%s" % [game.joystick.finger_id, game.move_axis, joystick_touch_point, joystick_hit])
        game.free()
        quit(1)
        return
    var directions := [
        Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
        Vector2(-1, -1).normalized(), Vector2(1, -1).normalized(),
        Vector2(-1, 1).normalized(), Vector2(1, 1).normalized()
    ]
    for direction in directions:
        var local_drag: Vector2 = game.joystick.size * 0.5 + direction * game.joystick.radius
        var viewport_drag: Vector2 = game.joystick.get_global_transform_with_canvas() * local_drag
        _send_drag(viewport_drag, 40)
        if game.move_axis.dot(direction) < 0.99:
            push_error("TEST FAILED: main joystick router lost 8-way direction; expected=%s actual=%s" % [direction, game.move_axis])
            game.free()
            quit(1)
            return
    var upward_drag: Vector2 = game.joystick.get_global_transform_with_canvas() * (game.joystick.size * 0.5 + Vector2(0, -game.joystick.radius))
    _send_drag(upward_drag, 40)
    if game.move_axis.y >= -0.99:
        push_error("TEST FAILED: joystick did not return to upward direction before multitouch test")
        game.free()
        quit(1)
        return
    var sprint_center: Vector2 = _viewport_center(game.hud_buttons["SPRINT"])
    var sprint_hit: String = game._get_hud_button_at(sprint_center)
    _send_touch(sprint_center, 41, true)
    var press_center: Vector2 = _viewport_center(game.hud_buttons["PRESS"])
    var press_hit: String = game._get_hud_button_at(press_center)
    _send_touch(press_center, 42, true)
    if not game.sprint_button_down or not game.pressure_mode or not game.sprinting or game.move_axis.y >= -0.99:
        push_error("TEST FAILED: joystick, SPRINT and PRESS did not stay active across three touch pointers; hits=%s/%s owners=%s states=%s/%s/%s axis=%s" % [sprint_hit, press_hit, game.hud_touch_owners, game.sprint_button_down, game.pressure_mode, game.sprinting, game.move_axis])
        game.free()
        quit(1)
        return
    _send_touch(sprint_center, 41, false)
    if game.sprint_button_down or not game.pressure_mode or not game.sprinting or game.move_axis.y >= -0.99:
        push_error("TEST FAILED: releasing SPRINT incorrectly released still-held PRESS or joystick")
        game.free()
        quit(1)
        return
    _send_touch(press_center, 42, false)
    if game.pressure_mode or game.sprinting or game.move_axis.y >= -0.99:
        push_error("TEST FAILED: PRESS release did not preserve only joystick movement")
        game.free()
        quit(1)
        return
    _send_touch(joystick_center, 40, false)
    if game.move_axis != Vector2.ZERO:
        push_error("TEST FAILED: joystick release did not clear movement after multitouch")
        game.free()
        quit(1)
        return
    _send_touch(press_center, 43, true)
    game.ball_last_touch_home = not game.control_mode_home
    game._refresh_control_mode(true)
    if game.pressure_mode or game.sprint_button_down or game.sprinting:
        push_error("TEST FAILED: possession change left a hidden hold control active")
        game.free()
        quit(1)
        return
    game.ball_last_touch_home = false
    game._refresh_control_mode(true)
    var player_before_switch: CharacterBody3D = game.player
    var ganti_center: Vector2 = _viewport_center(game.hud_buttons["GANTI"])
    _send_touch(press_center, 43, false)
    _send_touch(ganti_center, 44, true)
    _send_touch(ganti_center, 44, false)
    if game.player == player_before_switch:
        push_error("TEST FAILED: GANTI button did not switch the controlled player")
        game.free()
        quit(1)
        return

    # Touches on HUD controls must not be interpreted as camera-orbit gestures.
    var pause_center: Vector2 = _viewport_center(game.pause_button)
    _send_touch(pause_center, 51, true)
    if game.camera_dragging or game.camera_touch_index != -1:
        push_error("TEST FAILED: PAUSE button touch was stolen by camera orbit")
        game.free()
        quit(1)
        return
    _send_touch(pause_center, 51, false)
    var switch_center: Vector2 = _viewport_center(game.hud_buttons["GANTI"])
    _send_touch(switch_center, 52, true)
    if game.camera_dragging or game.camera_touch_index != -1:
        push_error("TEST FAILED: GANTI button touch was stolen by camera orbit")
        game.free()
        quit(1)
        return
    _send_touch(switch_center, 52, false)

    # Verify each attack action through the same viewport/finger router used by Android.
    game.ball_last_touch_home = true
    game._refresh_control_mode(true)
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""
    game.ball.freeze = false
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    game.ball.global_position = game.player.global_position + Vector3(0, 0.2, 0.8)

    var passes_before := int(game.match_stats.get("passes", 0))
    _tap_button("UMPAN", 61)
    if int(game.match_stats.get("passes", 0)) != passes_before + 1 or game.pending_ball_contact_label != "UMPAN":
        push_error("TEST FAILED: UMPAN touch did not queue a pass")
        game.free()
        quit(1)
        return
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""

    var shots_before := int(game.match_stats.get("shots", 0))
    _tap_button("TEMBAK", 62)
    if int(game.match_stats.get("shots", 0)) != shots_before + 1 or game.pending_ball_contact_label != "TEMBAKAN":
        push_error("TEST FAILED: TEMBAK touch did not queue a shot")
        game.free()
        quit(1)
        return
    # The authored animation marker fires at 0.20 s; the queued 0.08 s
    # safety fallback keeps the pending contact alive until 0.28 s.
    if not is_equal_approx(game.pending_ball_contact_time, 0.28):
        push_error("TEST FAILED: TEMBAK safety fallback window changed unexpectedly")
        game.free()
        quit(1)
        return
    if not is_equal_approx(game.player_animation.action_contact_time, 0.20):
        push_error("TEST FAILED: TEMBAK authored contact marker moved away from 0.20 s")
        game.free()
        quit(1)
        return
    if not is_equal_approx(game.player_animation.action_duration, 0.50):
        push_error("TEST FAILED: TEMBAK animation contact peak is not synchronized to the queued impulse")
        game.free()
        quit(1)
        return
    if not is_equal_approx(0.20 / game.player_animation.action_duration, 0.40):
        push_error("TEST FAILED: TEMBAK contact timing does not match the strike animation peak")
        game.free()
        quit(1)
        return
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""

    # Pausing/focus loss while TEMBAK is held must cancel the charge rather
    # than let the synthetic touch-up release launch a shot in the background.
    var cancelled_shots_before := int(game.match_stats.get("shots", 0))
    var shot_hold_center: Vector2 = _viewport_center(game.hud_buttons["TEMBAK"])
    _send_touch(shot_hold_center, 69, true)
    if not game.shot_charge_active:
        push_error("TEST FAILED: holding TEMBAK did not begin shot charge")
        game.free()
        quit(1)
        return
    game._clear_control_holds()
    if game.shot_charge_active or game.shot_charge_time != 0.0 or game.pending_ball_contact_time > 0.0 or int(game.match_stats.get("shots", 0)) != cancelled_shots_before:
        push_error("TEST FAILED: clearing held controls fired or retained a cancelled shot")
        game.free()
        quit(1)
        return
    _send_touch(shot_hold_center, 69, false)
    if game.pending_ball_contact_time > 0.0 or int(game.match_stats.get("shots", 0)) != cancelled_shots_before:
        push_error("TEST FAILED: releasing a cancelled TEMBAK pointer queued a shot")
        game.free()
        quit(1)
        return

    passes_before = int(game.match_stats.get("passes", 0))
    _tap_button("TEROBOS", 63)
    if int(game.match_stats.get("passes", 0)) != passes_before + 1 or game.pending_ball_contact_label != "TEROBOSAN":
        push_error("TEST FAILED: TEROBOS touch did not queue a through pass")
        game.free()
        quit(1)
        return
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""

    var long_receiver: CharacterBody3D
    var long_receiver_home := Vector3.ZERO
    for entry in game.home_team:
        var teammate: CharacterBody3D = entry["node"]
        if teammate != game.player and not teammate.get_meta("keeper", false):
            long_receiver = teammate
            long_receiver_home = teammate.global_position
            teammate.global_position = game.player.global_position + Vector3(0, 0, 8.0 * game.home_attack_sign)
            break
    if long_receiver == null:
        push_error("TEST FAILED: no field teammate available for LAMBUNG action test")
        game.free()
        quit(1)
        return
    passes_before = int(game.match_stats.get("passes", 0))
    _tap_button("LAMBUNG", 64)
    if int(game.match_stats.get("passes", 0)) != passes_before + 1 or game.pending_ball_contact_label != "UMPAN LAMBUNG":
        push_error("TEST FAILED: LAMBUNG touch did not queue a lofted pass")
        game.free()
        quit(1)
        return
    long_receiver.global_position = long_receiver_home
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""

    game.player_skills.active_skill = ""
    game.player_skills.cooldown_time = 0.0
    game.skill_select.select(0)
    var skills_before := int(game.match_stats.get("skills", 0))
    _tap_button("SKILL", 65)
    if int(game.match_stats.get("skills", 0)) != skills_before + 1 or game.player_skills.active_skill.is_empty():
        push_error("TEST FAILED: SKILL touch did not start the selected skill")
        game.free()
        quit(1)
        return
    game.player_skills.active_skill = ""
    game.player_skills.cooldown_time = 0.0

    # Verify defensive actions use the same touch path and affect the match.
    game.ball_last_touch_home = false
    # Reset the controlled actor to a grounded central test lane; earlier AI
    # scenarios deliberately move players near the touchline.
    game.player.global_position = Vector3(0.0, 0.08, 0.0)
    game.player.velocity = Vector3.ZERO
    game.player.rotation.y = 0.0
    game.player.set_meta("fall_time", 0.0)
    if is_instance_valid(game.player_animation):
        game.player_animation.reset_motion()
    # Keep the manually selected actor stable while marker-driven tackle tests run.
    game.manual_switch_priority = 1.6
    game._refresh_control_mode(true)
    # Use an outfield opponent: the goalkeeper is not a valid tackle target
    # for this field-player contact contract.
    var test_opponent: CharacterBody3D = game.away_team[1]["node"]
    var opponent_home := test_opponent.global_position
    test_opponent.global_position = game.player.global_position + Vector3(0.55, 0.0, 0.0)
    game.ball.global_position = game.player.global_position + Vector3(0.0, 0.2, 4.0)
    game.tackle_cooldown = 0.0
    var unreachable_tackles_before := int(game.match_stats.get("tackles", 0))
    game._execute_tackle(false)
    if int(game.match_stats.get("tackles", 0)) != unreachable_tackles_before or game.tackle_cooldown > 0.0:
        push_error("TEST FAILED: tackle succeeded while the ball was outside player reach")
        game.free()
        quit(1)
        return
    var tackle_visual := game.player.get_node_or_null("BodyVisual") as TarkamPlayerVisual
    if tackle_visual == null:
        push_error("TEST FAILED: production player visual missing for animated tackle contact")
        game.free()
        quit(1)
        return
    var tackle_feet: Dictionary = tackle_visual.get_foot_contact_positions()
    if tackle_feet.is_empty():
        push_error("TEST FAILED: animated foot positions unavailable for tackle contact")
        game.free()
        quit(1)
        return
    var tackle_foot: Vector3 = tackle_feet.get("left", tackle_feet.values()[0])
    game.ball.freeze = false
    game.ball.sleeping = false
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    game.ball.global_position = tackle_foot + Vector3(0.0, 0.12, 0.0)
    game.ball_last_touch_home = false
    game._refresh_control_mode(true)
    if not game.hud_buttons["TEKEL"].visible:
        push_error("TEST FAILED: TEKEL control was hidden while the match was in defensive mode")
        game.free()
        quit(1)
        return
    var tackles_before := int(game.match_stats.get("tackles", 0))
    _tap_button("TEKEL", 66)
    # Align the ball immediately before the authored 0.20 s contact marker so
    # the larger youth foot sweep is tested at the actual contact frame.
    await create_timer(0.18).timeout
    var active_tackle_feet: Dictionary = tackle_visual.get_foot_contact_positions()
    var active_tackle_foot: Vector3 = active_tackle_feet.get("left", active_tackle_feet.values()[0])
    game.ball.global_position = active_tackle_foot + Vector3(0.0, 0.12, 0.0)
    await create_timer(0.06).timeout
    if int(game.match_stats.get("tackles", 0)) != tackles_before + 1:
        push_error("TEST FAILED: TEKEL touch did not execute a tackle")
        game.free()
        quit(1)
        return
    if float(test_opponent.get_meta("fall_time", 0.0)) <= 0.0:
        push_error("TEST FAILED: TEKEL did not put the contacted opponent into a fall state")
        game.free()
        quit(1)
        return
    if game.game_message != "TEKEL BERHASIL":
        var post_tackle_feet: Dictionary = tackle_visual.get_foot_contact_positions()
        var nearest_tackle_foot_distance := INF
        for foot_value in post_tackle_feet.values():
            if foot_value is Vector3:
                var foot_position: Vector3 = foot_value
                nearest_tackle_foot_distance = minf(nearest_tackle_foot_distance, foot_position.distance_to(game.ball.global_position))
        push_error("TEST FAILED: TEKEL did not register actual animated-foot ball contact; message=%s nearest_foot=%.3f ball=%s" % [game.game_message, nearest_tackle_foot_distance, game.ball.global_position])
        game.free()
        quit(1)
        return

    # Reset the same outfield target before SLIDE so the second assertion proves
    # a fresh sliding tackle, not a repeated hit on the already-fallen opponent.
    test_opponent.global_position = game.player.global_position + Vector3(0.55, 0.0, 0.0)
    test_opponent.velocity = Vector3.ZERO
    test_opponent.set_meta("fall_time", 0.0)
    var slide_target_animation := test_opponent.get_node_or_null("AnimationDriver")
    if slide_target_animation != null and slide_target_animation.has_method("reset_motion"):
        slide_target_animation.call("reset_motion")
    game.player.velocity = Vector3.ZERO
    if is_instance_valid(game.player_animation):
        game.player_animation.reset_motion()
    game.tackle_cooldown = 0.0
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    # Start the slide with the ball inside both the player and opponent
    # reach envelopes. The animated-foot alignment below then verifies the
    # actual slide contact independently of the initial carrier-distance gate.
    tackle_feet = tackle_visual.get_foot_contact_positions()
    tackle_foot = tackle_feet.get("left", tackle_feet.values()[0])
    game.ball.global_position = test_opponent.global_position + Vector3(0.0, 0.12, 0.0)
    game.ball.sleeping = false
    game.ball_last_touch_home = false
    game._refresh_control_mode(true)
    if not game.hud_buttons["SLIDE"].visible:
        push_error("TEST FAILED: SLIDE control was hidden while the match was in defensive mode")
        game.free()
        quit(1)
        return
    tackles_before = int(game.match_stats.get("tackles", 0))
    _tap_button("SLIDE", 67)
    # Re-align close to the authored 0.28 s slide marker so the ball remains
    # inside the live foot-contact window when the animation emits contact.
    await create_timer(0.26).timeout
    var active_slide_feet: Dictionary = tackle_visual.get_foot_contact_positions()
    var active_slide_foot: Vector3 = active_slide_feet.get("left", active_slide_feet.values()[0])
    if active_slide_feet.has("right"):
        var active_slide_right_foot: Vector3 = active_slide_feet["right"]
        active_slide_foot = active_slide_foot.lerp(active_slide_right_foot, 0.5)
    game.ball.global_position = active_slide_foot + Vector3(0.0, 0.12, 0.0)
    # The slide contact marker is authored at 0.28 s; the production safety
    # fallback allows another 0.08 s if the animation signal is unavailable.
    # Wait beyond that full window before asserting the tackle was applied.
    await create_timer(0.42).timeout
    if int(game.match_stats.get("tackles", 0)) != tackles_before + 1:
        push_error("TEST FAILED: SLIDE touch did not execute a sliding tackle")
        game.free()
        quit(1)
        return
    if float(test_opponent.get_meta("fall_time", 0.0)) <= 0.0:
        push_error("TEST FAILED: SLIDE did not put the fresh target into a fall state")
        game.free()
        quit(1)
        return
    if game.game_message != "SLIDE TACKLE BERHASIL":
        var final_slide_feet: Dictionary = tackle_visual.get_foot_contact_positions()
        var nearest_slide_foot_distance := INF
        for foot_value in final_slide_feet.values():
            if foot_value is Vector3:
                var slide_foot_position: Vector3 = foot_value
                nearest_slide_foot_distance = minf(nearest_slide_foot_distance, slide_foot_position.distance_to(game.ball.global_position))
        push_error("TEST FAILED: SLIDE did not register actual animated-foot ball contact; message=%s nearest_foot=%.3f ball=%s" % [game.game_message, nearest_slide_foot_distance, game.ball.global_position])
        game.free()
        quit(1)
        return
    game.ball_last_touch_home = false
    game._refresh_control_mode(true)
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""
    # Earlier slide-contact physics can leave the ball outside the controlled
    # player's clearance radius or enqueue an AI contact. Isolate this touch
    # test with a reachable, stationary ball and an empty AI contact queue.
    game.pending_ai_contacts.clear()
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    game.ball.global_position = game.player.global_position + Vector3(0.0, 0.2, 0.0)
    if not game.hud_buttons["SAPU"].visible:
        push_error("TEST FAILED: SAPU control was hidden while the match was in defensive mode")
        game.free()
        quit(1)
        return
    _tap_button("SAPU", 68)
    if game.pending_ball_contact_time <= 0.0 or game.pending_ball_contact_label != "BOLA DISAPU JAUH":
        push_error("TEST FAILED: SAPU touch did not queue a clearance")
        game.free()
        quit(1)
        return
    test_opponent.global_position = opponent_home
    test_opponent.velocity = Vector3.ZERO
    game.pending_ball_contact_time = 0.0
    game.pending_ball_impulse = Vector3.ZERO
    game.pending_ball_contact_label = ""

    var viewport_size: Vector2 = game.get_viewport().get_visible_rect().size
    var open_camera_point := Vector2(viewport_size.x * 0.76, viewport_size.y * 0.30)
    if game._is_hud_control_at(open_camera_point):
        open_camera_point = Vector2(viewport_size.x * 0.58, viewport_size.y * 0.30)
    var camera_touch := InputEventScreenTouch.new()
    camera_touch.index = 33
    camera_touch.pressed = true
    camera_touch.position = open_camera_point
    game._input(camera_touch)
    if not game.camera_dragging or game.camera_touch_index != 33:
        push_error("TEST FAILED: open camera area did not start camera orbit")
        game.free()
        quit(1)
        return
    camera_touch.pressed = false
    game._input(camera_touch)
    if game.camera_dragging or game.camera_touch_index != -1:
        push_error("TEST FAILED: camera orbit touch release did not clear pointer ownership")
        game.free()
        quit(1)
        return

    game.move_axis = Vector2(0.8, -0.6)
    game.sprinting = true
    game.pressure_mode = true
    game.camera_dragging = true
    game.camera_touch_index = 2
    game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    if game.match_flow.phase != MATCH_FLOW.Phase.PAUSED or game.move_axis != Vector2.ZERO or game.sprinting or game.pressure_mode or game.camera_dragging or game.camera_touch_index != -1:
        push_error("TEST FAILED: Android focus loss did not pause and clear held inputs")
        game.free()
        quit(1)
        return
    var back_event := InputEventAction.new()
    back_event.action = "ui_cancel"
    back_event.pressed = true
    game._unhandled_key_input(back_event)
    if game.match_flow.phase != MATCH_FLOW.Phase.FIRST_HALF:
        push_error("TEST FAILED: Back key did not resume a paused match")
        game.free()
        quit(1)
        return

    game.match_flow.elapsed_seconds = float(game.match_flow.half_duration_minutes) * 60.0
    game.match_flow._process(0.01)
    if game.match_flow.phase != MATCH_FLOW.Phase.HALF_TIME:
        push_error("TEST FAILED: match flow did not enter halftime at the configured duration")
        game.free()
        quit(1)
        return
    var first_half_home_z: float = goalkeeper_entry["home"].z
    game.match_flow.begin_second_half()
    if game.home_attack_sign != 1.0 or absf(goalkeeper_entry["home"].z + first_half_home_z) > 0.01:
        push_error("TEST FAILED: second half did not switch attacking ends and formation")
        game.free()
        quit(1)
        return

    game._restore_first_half_ends()
    if game.home_attack_sign != -1.0 or absf(goalkeeper_entry["home"].z - first_half_home_z) > 0.01:
        push_error("TEST FAILED: restoring first-half sides did not restore formation")
        game.free()
        quit(1)
        return

    game._restart_match()
    if game.home_score != 0 or game.away_score != 0 or game.match_flow.phase != MATCH_FLOW.Phase.FIRST_HALF or game.restart_type != "KICK OFF":
        push_error("TEST FAILED: rematch did not reset score and kickoff state")
        game.free()
        quit(1)
        return
    game.restart_countdown = 0.0
    game._finish_restart()
    game.match_flow.elapsed_seconds = float(game.match_flow.half_duration_minutes) * 60.0
    game.match_flow._process(0.01)
    if game.match_flow.phase != MATCH_FLOW.Phase.HALF_TIME:
        push_error("TEST FAILED: rematch did not reach halftime")
        game.free()
        quit(1)
        return
    game.match_flow.begin_second_half()
    game.restart_countdown = 0.0
    game._finish_restart()
    game.match_flow.elapsed_seconds = float(game.match_flow.half_duration_minutes) * 120.0
    game.match_flow._process(0.01)
    if game.match_flow.phase != MATCH_FLOW.Phase.FULL_TIME or not game.result_panel.visible:
        push_error("TEST FAILED: full-time did not open the result panel")
        game.free()
        quit(1)
        return

    game._return_to_menu()
    if not menu_manager.visible or game.is_physics_processing() or game.match_flow.phase != MATCH_FLOW.Phase.PRE_MATCH or game.move_axis != Vector2.ZERO:
        push_error("TEST FAILED: return-to-menu did not stop match and restore main menu")
        game.free()
        quit(1)
        return

    # Dribbling must only tap a ball already in front; it must never pull
    # a ball from behind or from a wide lateral position toward the player.
    game.player.global_position = Vector3(0.0, 0.08, 0.0)
    game.player.global_rotation = Vector3.ZERO
    game.player.velocity = Vector3(0.0, 0.0, -4.0)
    if is_instance_valid(game.player_animation):
        game.player_animation.reset_motion()
    # Let the skeleton/body visual inherit the teleported root transform before
    # sampling world-space foot positions for the ball-contact contract.
    await process_frame
    await physics_frame
    var dribble_visual := game.player.get_node_or_null("BodyVisual") as TarkamPlayerVisual
    if dribble_visual == null:
        push_error("TEST FAILED: production player visual missing for foot-contact dribble")
        game.free()
        quit(1)
        return
    game.player.force_update_transform()
    dribble_visual.force_update_transform()
    var dribble_feet: Dictionary = dribble_visual.get_foot_contact_positions()
    if dribble_feet.is_empty():
        push_error("TEST FAILED: animated foot contact positions unavailable")
        game.free()
        quit(1)
        return
    var dribble_foot: Vector3 = dribble_feet.values()[0]
    var best_forward_foot_score := -INF
    for foot_value in dribble_feet.values():
        if foot_value is Vector3:
            var candidate_foot: Vector3 = foot_value
            var forward_foot_score: float = (candidate_foot - game.player.global_position).dot(Vector3(0.0, 0.0, -1.0))
            if forward_foot_score > best_forward_foot_score:
                best_forward_foot_score = forward_foot_score
                dribble_foot = candidate_foot
    if game.player.global_position.distance_to(dribble_foot) > 1.6:
        push_error("TEST FAILED: retargeted foot positions did not follow the controlled player root after repositioning")
        game.free()
        quit(1)
        return
    var ball_at_toe := dribble_foot + Vector3(0.0, 0.18, -0.22)
    # The foot-contact probe intentionally places the ball inside the player
    # capsule. Exclude player-body collisions so rigid-body depenetration cannot
    # dominate the small deterministic toe impulse being tested.
    var original_ball_collision_mask: int = game.ball.collision_mask
    game.ball.collision_mask = 1
    # Earlier player-switch coverage freezes the ball; unfreeze it so the
    # impulse contract measures physical response rather than a frozen body.
    game.ball.freeze = false
    game.ball.sleeping = false
    # The preceding full-match lifecycle scenarios may leave a skill/contact
    # guard active. Clear transient action state so this physics contract tests
    # the dribble lane and impulse in isolation.
    game._clear_keeper_possession()
    game.pending_ai_contacts.clear()
    game.pending_player_tackle.clear()
    game.pending_ball_contact_time = 0.0
    game.pending_ball_contact_actor_id = 0
    game.pending_ball_impulse = Vector3.ZERO
    game.player_skills.active_skill = ""
    game.player_skills.cooldown_time = 0.0
    game.ball.linear_velocity = Vector3.ZERO
    game.ball.angular_velocity = Vector3.ZERO
    game.dribble_touch_time = 0.0
    game.ball.global_position = ball_at_toe
    game._update_dribble(0.016)
    # RigidBody3D applies queued impulses on the next physics tick; wait before asserting velocity.
    await physics_frame
    if game.ball.linear_velocity.z >= -0.01 or absf(game.ball.linear_velocity.x) > 0.01:
        push_error("TEST FAILED: forward dribble did not produce a forward-only foot tap; ball_velocity=%s player_velocity=%s player_position=%s player_ball_distance=%.3f ball=%s foot=%s freeze=%s sleeping=%s keeper=%s pending=%s skill=%s dribble_timer=%.3f" % [game.ball.linear_velocity, game.player.velocity, game.player.global_position, game.player.global_position.distance_to(game.ball.global_position), game.ball.global_position, dribble_foot, game.ball.freeze, game.ball.sleeping, game.keeper_ball_carrier, game.pending_ball_contact_time, game.player_skills.active_skill, game.dribble_touch_time])
        game.free()
        quit(1)
        return
    game.ball.linear_velocity = Vector3.ZERO
    game.dribble_touch_time = 0.0
    game.ball.global_position = game.player.global_position + Vector3(0.0, 0.2, 0.85)
    game._update_dribble(0.016)
    if game.ball.linear_velocity.length() > 0.01:
        push_error("TEST FAILED: dribble pulled a ball from behind the player")
        game.free()
        quit(1)
        return
    game.ball.linear_velocity = Vector3(0.0, 0.0, -8.0)
    game.dribble_touch_time = 0.0
    game.ball.global_position = game.player.global_position + Vector3(0.0, 0.2, -0.85)
    game._update_dribble(0.016)
    if game.ball.linear_velocity.z < -8.01:
        push_error("TEST FAILED: dribble added excessive impulse to a ball already moving faster than its target")
        game.free()
        quit(1)
        return
    game.ball.linear_velocity = Vector3.ZERO
    game.dribble_touch_time = 0.0
    game.ball.global_position = dribble_foot + Vector3(0.8, 0.18, 0.0)
    game._update_dribble(0.016)
    if game.ball.linear_velocity.length() > 0.01:
        push_error("TEST FAILED: dribble pulled a ball from outside the forward touch lane")
        game.free()
        quit(1)
        return
    game.ball.collision_mask = original_ball_collision_mask

    game.free()
    await process_frame
    print("PASS: roster, physics, dribble touch lane, AI, rules/restarts, HUD, Android lifecycle, halftime, rematch and menu.")
    quit(0)
