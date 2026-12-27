extends Control
class_name TarkamMenuManager

signal match_requested(config: MatchConfig)
signal team_updated(team: TeamData)
signal audio_volume_changed(value: float)

const TEAM_SCRIPT = preload("res://scripts/tarkam/data/team_data.gd")
const PLAYER_SCRIPT = preload("res://scripts/tarkam/data/player_profile.gd")
const MATCH_SCRIPT = preload("res://scripts/tarkam/data/match_config.gd")
const SAVE_SCRIPT = preload("res://scripts/tarkam/core/save_manager.gd")
const SKILL_SCRIPT = preload("res://scripts/tarkam/gameplay/skill_catalog.gd")

var team: TeamData
var page: VBoxContainer
var status_label: Label
var team_name_input: LineEdit
var player_name_input: LineEdit
var age_select: OptionButton
var position_select: OptionButton
var number_select: SpinBox
var skin_select: OptionButton
var hair_select: OptionButton
var home_color: ColorPickerButton
var away_color: ColorPickerButton
var emblem_select: OptionButton
var formation_select: OptionButton
var half_select: OptionButton
var difficulty_select: OptionButton
var selected_half_minutes := 5
var selected_difficulty := 2
var selected_audio_volume := 0.65
var _menu_time := 0.0
var _menu_redraw_accumulator := 0.0

func _process(delta: float) -> void:
    _menu_time += delta
    _menu_redraw_accumulator += delta
    if _menu_redraw_accumulator >= 0.033:
        _menu_redraw_accumulator = 0.0
        queue_redraw()

func _ready() -> void:
    _load_or_create_team()
    _load_audio_setting()
    _build_shell()
    show_home()
    queue_redraw()

func _draw() -> void:
    # Original layered kampung-football illustration, designed as a cinematic menu backdrop.
    var viewport := get_rect().size
    if viewport.x < 2.0 or viewport.y < 2.0:
        viewport = Vector2(1280, 720)
    var scale_xy := Vector2(viewport.x / 1280.0, viewport.y / 720.0)
    var radius_scale := minf(scale_xy.x, scale_xy.y)

    # Dusky sky, sunset glow and horizon haze.
    for band in range(36):
        var t := float(band) / 35.0
        var shade := Color("#101a24").lerp(Color("#754334"), pow(t, 1.7) * 0.76)
        draw_rect(Rect2(0, viewport.y * band / 36.0, viewport.x, viewport.y / 36.0 + 2.0), shade)
    draw_circle(Vector2(1060, 205) * scale_xy, (190.0 + sin(_menu_time * 0.7) * 9.0) * radius_scale, Color(1.0, 0.49, 0.23, 0.10))
    draw_circle(Vector2(1060, 205) * scale_xy, (112.0 + sin(_menu_time * 1.1) * 5.0) * radius_scale, Color(1.0, 0.60, 0.31, 0.12))
    draw_circle(Vector2(1060, 205) * scale_xy, 52.0 * radius_scale, Color("#f6b36d", 0.16 + absf(sin(_menu_time * 1.2)) * 0.07))

    # Slow firefly-like dust drifting through the sunset.
    for mote in range(18):
        var drift := fposmod(_menu_time * (9.0 + float(mote % 4) * 2.0) + float(mote * 67), 760.0)
        var mote_x := 360.0 + float((mote * 79) % 850) + sin(_menu_time * 0.55 + float(mote)) * 8.0
        var mote_y := 170.0 + float((mote * 43) % 245) - drift * 0.12
        var mote_alpha := 0.16 + absf(sin(_menu_time * 1.7 + float(mote) * 0.8)) * 0.42
        draw_circle(Vector2(mote_x, mote_y) * scale_xy, (1.0 + float(mote % 3) * 0.45) * radius_scale, Color(1.0, 0.76, 0.48, mote_alpha))

    # Distant village roofs and warm house windows.
    draw_rect(Rect2(Vector2(0, 344) * scale_xy, Vector2(viewport.x, viewport.y * 0.18)), Color("#17242a", 0.88))
    for i in range(13):
        var x := 18.0 + float(i) * 101.0
        var w := 60.0 + float((i * 13) % 28)
        var h := 42.0 + float((i * 19) % 53)
        draw_colored_polygon(PackedVector2Array([
            Vector2(x - 8, 355 - h) * scale_xy, Vector2(x + w * 0.5, 325 - h) * scale_xy,
            Vector2(x + w + 8, 355 - h) * scale_xy, Vector2(x + w, 355) * scale_xy,
            Vector2(x, 355) * scale_xy
        ]), Color("#202d31"))
        draw_rect(Rect2(Vector2(x + 12, 355 - h * 0.55) * scale_xy, Vector2(9, 13) * scale_xy), Color("#f6ae60", 0.52))
        draw_rect(Rect2(Vector2(x + 34, 355 - h * 0.55) * scale_xy, Vector2(9, 13) * scale_xy), Color("#f6ae60", 0.38))
        draw_line(Vector2(x - 10, 355 - h) * scale_xy, Vector2(x + w * 0.5, 325 - h) * scale_xy, Color("#3b3734"), 3.0 * radius_scale, true)
        draw_line(Vector2(x + w * 0.5, 325 - h) * scale_xy, Vector2(x + w + 10, 355 - h) * scale_xy, Color("#3b3734"), 3.0 * radius_scale, true)

    # Banana and coconut tree silhouettes along the village edge.
    for tree_index in range(4):
        var tx := 690.0 + float(tree_index) * 150.0
        var trunk_top := 260.0 + float((tree_index * 17) % 38)
        draw_line(Vector2(tx, 375) * scale_xy, Vector2(tx + 8, trunk_top) * scale_xy, Color("#17241f"), 8.0 * radius_scale, true)
        for leaf in range(6):
            var angle := -2.9 + float(leaf) * 0.58
            var tip := Vector2(tx + cos(angle) * 78.0, trunk_top + sin(angle) * 50.0)
            var mid := Vector2(tx + cos(angle) * 39.0, trunk_top + sin(angle) * 24.0)
            var perpendicular := Vector2(-sin(angle), cos(angle)) * 12.0
            draw_colored_polygon(PackedVector2Array([
                Vector2(tx + 8, trunk_top) * scale_xy, (mid - perpendicular) * scale_xy,
                tip * scale_xy, (mid + perpendicular) * scale_xy
            ]), Color("#1b3329", 0.95))

    # A small warung with a hand-painted sign.
    draw_rect(Rect2(Vector2(1110, 300) * scale_xy, Vector2(150, 86) * scale_xy), Color("#20282a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1095, 305) * scale_xy, Vector2(1185, 264) * scale_xy, Vector2(1270, 305) * scale_xy
    ]), Color("#3d2927"))
    draw_rect(Rect2(Vector2(1140, 318) * scale_xy, Vector2(88, 22) * scale_xy), Color("#d28b4f"))
    draw_rect(Rect2(Vector2(1150, 324) * scale_xy, Vector2(68, 3) * scale_xy), Color("#402c27"))
    draw_rect(Rect2(Vector2(1160, 350) * scale_xy, Vector2(24, 36) * scale_xy), Color("#101a1c"))

    # Worn earth boundary, grass pitch bands and perspective field markings.
    draw_colored_polygon(PackedVector2Array([
        Vector2(390, 390) * scale_xy, Vector2(1280, 390) * scale_xy,
        Vector2(1280, 720) * scale_xy, Vector2(205, 720) * scale_xy
    ]), Color("#173a32", 0.97))
    for stripe in range(6):
        var left := 470.0 - float(stripe) * 36.0
        draw_colored_polygon(PackedVector2Array([
            Vector2(left, 405) * scale_xy, Vector2(left + 78, 405) * scale_xy,
            Vector2(left + 160, 720) * scale_xy, Vector2(left - 35, 720) * scale_xy
        ]), Color(0.36, 0.55, 0.35, 0.10))
    draw_colored_polygon(PackedVector2Array([
        Vector2(205, 720) * scale_xy, Vector2(270, 720) * scale_xy,
        Vector2(445, 390) * scale_xy, Vector2(390, 390) * scale_xy
    ]), Color("#70513a", 0.72))
    for i in range(7):
        var y := 420.0 + float(i) * 48.0
        draw_line(Vector2(410.0 - i * 24.0, y) * scale_xy, Vector2(1280, y) * scale_xy, Color(0.86, 0.91, 0.72, 0.18), 2.0 * radius_scale, true)
    draw_line(Vector2(410, 390) * scale_xy, Vector2(205, 720) * scale_xy, Color("#d9ddc4", 0.72), 2.0 * radius_scale, true)
    draw_line(Vector2(1280, 390) * scale_xy, Vector2(1280, 720) * scale_xy, Color("#d9ddc4", 0.72), 2.0 * radius_scale, true)
    draw_arc(Vector2(820, 610) * scale_xy, 115.0 * radius_scale, 3.15, 6.25, 40, Color(0.9, 0.95, 0.82, 0.42), 2.0 * radius_scale, true)

    # Handmade bamboo goal and loose net.
    draw_line(Vector2(620, 396) * scale_xy, Vector2(620, 326) * scale_xy, Color("#b58a54"), 5.0 * radius_scale, true)
    draw_line(Vector2(620, 326) * scale_xy, Vector2(748, 326) * scale_xy, Color("#b58a54"), 5.0 * radius_scale, true)
    draw_line(Vector2(748, 326) * scale_xy, Vector2(748, 396) * scale_xy, Color("#b58a54"), 5.0 * radius_scale, true)
    for net_line in range(1, 6):
        var nx := 620.0 + float(net_line) * 25.6
        draw_line(Vector2(nx, 328) * scale_xy, Vector2(nx, 394) * scale_xy, Color(0.88, 0.84, 0.69, 0.23), 1.0 * radius_scale, true)
    for net_line in range(1, 4):
        var ny := 326.0 + float(net_line) * 17.0
        draw_line(Vector2(622, ny) * scale_xy, Vector2(746, ny) * scale_xy, Color(0.88, 0.84, 0.69, 0.23), 1.0 * radius_scale, true)

    # Local sideline crowd with varied shirts and a few raised arms.
    for i in range(36):
        var x := 430.0 + float(i) * 23.0
        var y := 379.0 + float((i * 11) % 18)
        var shirt: Color = [Color("#293e59"), Color("#7b4636"), Color("#d09a56"), Color("#455c49")][i % 4]
        draw_circle(Vector2(x, y) * scale_xy, 5.0 * radius_scale, Color("#b98562"))
        draw_line(Vector2(x, y + 5) * scale_xy, Vector2(x - 2, y + 22) * scale_xy, shirt, 8.0 * radius_scale, true)
        if i % 7 == 0:
            draw_line(Vector2(x - 2, y + 8) * scale_xy, Vector2(x - 9, y - 5) * scale_xy, Color("#b98562"), 2.0 * radius_scale, true)
            draw_line(Vector2(x - 2, y + 8) * scale_xy, Vector2(x + 8, y - 8) * scale_xy, Color("#b98562"), 2.0 * radius_scale, true)

    # Floodlight poles and glowing lamps.
    for lamp_x in [500.0, 1210.0]:
        draw_line(Vector2(lamp_x, 360) * scale_xy, Vector2(lamp_x + 10, 110) * scale_xy, Color("#111b20"), 5.0 * radius_scale, true)
        draw_line(Vector2(lamp_x - 22, 112) * scale_xy, Vector2(lamp_x + 40, 112) * scale_xy, Color("#202a2d"), 8.0 * radius_scale, true)
        draw_circle(Vector2(lamp_x + 8, 114) * scale_xy, 13.0 * radius_scale, Color(1.0, 0.72, 0.42, 0.20))
        draw_circle(Vector2(lamp_x + 8, 114) * scale_xy, 5.0 * radius_scale, Color("#ffe0a4", 0.72))

    # Original anonymous player silhouette in a locally inspired kit, mid-stride.
    draw_circle(Vector2(1035, 220) * scale_xy, 36.0 * radius_scale, Color("#10151a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1000, 264) * scale_xy, Vector2(1068, 258) * scale_xy,
        Vector2(1096, 386) * scale_xy, Vector2(1043, 410) * scale_xy, Vector2(985, 370) * scale_xy
    ]), Color("#101820"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1005, 278) * scale_xy, Vector2(1062, 274) * scale_xy,
        Vector2(1078, 360) * scale_xy, Vector2(1012, 369) * scale_xy
    ]), Color("#d46a43"))
    draw_line(Vector2(1014, 287) * scale_xy, Vector2(1065, 340) * scale_xy, Color("#f2c18a", 0.78), 3.0 * radius_scale, true)
    draw_colored_polygon(PackedVector2Array([
        Vector2(1002, 365) * scale_xy, Vector2(1042, 400) * scale_xy,
        Vector2(978, 552) * scale_xy, Vector2(937, 543) * scale_xy
    ]), Color("#11191d"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1050, 389) * scale_xy, Vector2(1092, 377) * scale_xy,
        Vector2(1150, 514) * scale_xy, Vector2(1120, 540) * scale_xy
    ]), Color("#11191d"))
    draw_line(Vector2(945, 545) * scale_xy, Vector2(912, 553) * scale_xy, Color("#e6d9c4"), 10.0 * radius_scale, true)
    draw_line(Vector2(1120, 540) * scale_xy, Vector2(1160, 545) * scale_xy, Color("#e6d9c4"), 10.0 * radius_scale, true)
    draw_colored_polygon(PackedVector2Array([
        Vector2(1008, 280) * scale_xy, Vector2(966, 326) * scale_xy,
        Vector2(900, 388) * scale_xy, Vector2(881, 368) * scale_xy
    ]), Color("#101820"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1060, 278) * scale_xy, Vector2(1105, 310) * scale_xy,
        Vector2(1165, 345) * scale_xy, Vector2(1150, 365) * scale_xy
    ]), Color("#101820"))
    draw_circle(Vector2(878, 560) * scale_xy, 17.0 * radius_scale, Color("#f2eee2"))
    draw_circle(Vector2(872, 554) * scale_xy, 4.0 * radius_scale, Color("#1d2830"))
    draw_circle(Vector2(886, 564) * scale_xy, 4.0 * radius_scale, Color("#1d2830"))

    # Grass flecks and restrained vignette for cinematic depth.
    for i in range(48):
        var gx := float((i * 83) % 1280)
        var gy := 650.0 + float((i * 29) % 70)
        draw_line(Vector2(gx, gy) * scale_xy, Vector2(gx + 5.0, gy - 9.0) * scale_xy, Color(0.66, 0.77, 0.52, 0.22), 1.2 * radius_scale, true)
    draw_rect(Rect2(Vector2.ZERO, viewport), Color(0.02, 0.04, 0.07, 0.12))
    draw_line(Vector2(0, 0) * scale_xy, Vector2(390, 0) * scale_xy, Color("#ffb347"), 8.0 * radius_scale, true)
    draw_line(Vector2(0, 0) * scale_xy, Vector2(0, 250) * scale_xy, Color("#e45b3f"), 8.0 * radius_scale, true)

func _load_or_create_team() -> void:
    # Restore the user's last active team (including a renamed team) first.
    team = SAVE_SCRIPT.load_active_team()
    if team == null:
        team = SAVE_SCRIPT.load_team("Anak Kampung FC")
    if team == null:
        team = TEAM_SCRIPT.new()
        team.team_name = "Anak Kampung FC"
        team.primary_color = Color("#1748e8")
        team.secondary_color = Color("#f5f5f5")
        var names := ["Kiper", "Bek Kiri", "Bek Kanan", "Gelandang", "Penyerang"]
        var positions := ["GK", "DF", "DF", "MF", "FW"]
        for i in range(5):
            var profile: PlayerProfile = PLAYER_SCRIPT.new()
            profile.player_name = names[i]
            profile.jersey_number = i + 1
            profile.position_name = positions[i]
            profile.age_group = PlayerProfile.AgeGroup.CHILD if i in [0, 2, 4] else PlayerProfile.AgeGroup.TEEN
            team.players.append(profile)
        SAVE_SCRIPT.save_team(team)

func _build_shell() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_PASS
    theme = _build_visual_theme()

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 42)
    margin.add_theme_constant_override("margin_right", 42)
    margin.add_theme_constant_override("margin_top", 24)
    margin.add_theme_constant_override("margin_bottom", 18)
    add_child(margin)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 14)
    margin.add_child(layout)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 28)
    header.custom_minimum_size.y = 76
    layout.add_child(header)

    var brand := VBoxContainer.new()
    brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    brand.add_theme_constant_override("separation", 0)
    header.add_child(brand)

    var title := Label.new()
    title.text = "TARKAM SORE"
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("#fff0d4"))
    brand.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "SEPAKBOLA PUNYA KAMPUNG"
    subtitle.add_theme_font_size_override("font_size", 10)
    subtitle.add_theme_color_override("font_color", Color("#f3a65c"))
    brand.add_child(subtitle)

    var nav := HBoxContainer.new()
    nav.add_theme_constant_override("separation", 8)
    header.add_child(nav)
    var compact := get_viewport_rect().size.x < 760.0
    var nav_font_size := 11 if compact else 14
    for item in ["BERANDA", "TIM", "PEMAIN", "SKILL", "PENGATURAN"]:
        var button := Button.new()
        button.text = item
        button.flat = true
        button.custom_minimum_size = Vector2(0, 44)
        button.add_theme_font_size_override("font_size", nav_font_size)
        button.add_theme_color_override("font_color", Color("#e6e1d6"))
        button.add_theme_color_override("font_hover_color", Color("#ffbd72"))
        button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
        button.add_theme_stylebox_override("hover", _style_box(Color(1.0, 0.68, 0.34, 0.12), Color(1.0, 0.68, 0.34, 0.0), 18))
        button.add_theme_stylebox_override("pressed", _style_box(Color(1.0, 0.68, 0.34, 0.2), Color(1.0, 0.68, 0.34, 0.0), 18))
        button.pressed.connect(_on_nav.bind(item))
        nav.add_child(button)

    var rule := ColorRect.new()
    rule.custom_minimum_size.y = 1
    rule.color = Color(1.0, 0.82, 0.62, 0.28)
    layout.add_child(rule)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    layout.add_child(scroll)

    page = VBoxContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_theme_constant_override("separation", 16)
    scroll.add_child(page)

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 12)
    layout.add_child(footer)

    var live_dot := ColorRect.new()
    live_dot.color = Color("#e7a45f")
    live_dot.custom_minimum_size = Vector2(7, 7)
    footer.add_child(live_dot)

    status_label = Label.new()
    status_label.text = "MODE OFFLINE  •  PROGRES TERSIMPAN DI PERANGKAT"
    status_label.add_theme_font_size_override("font_size", 10)
    status_label.add_theme_color_override("font_color", Color("#d7c9b5"))
    footer.add_child(status_label)

func _add_menu_action(parent: Control, text: String, callback: Callable, primary := false) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(0, 54 if primary else 46)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 16 if primary else 13)
    button.add_theme_color_override("font_color", Color("#201b19") if primary else Color("#fff0dc"))
    button.add_theme_color_override("font_hover_color", Color("#fff4e7"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#f3a65c") if primary else Color(0.08, 0.12, 0.15, 0.48)
    normal.border_color = Color("#ffd39a") if primary else Color(1.0, 0.82, 0.62, 0.28)
    normal.set_border_width_all(1 if primary else 0)
    normal.set_corner_radius_all(26)
    normal.content_margin_left = 24
    normal.content_margin_right = 24
    normal.content_margin_top = 12
    normal.content_margin_bottom = 12
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#ffc27c") if primary else Color(1.0, 0.72, 0.4, 0.18)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    button.add_theme_stylebox_override("focus", hover)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _add_menu_stat(parent: Control, value: String, caption: String) -> void:
    var stat := VBoxContainer.new()
    stat.add_theme_constant_override("separation", 1)
    parent.add_child(stat)
    var number := Label.new()
    number.text = value
    number.add_theme_font_size_override("font_size", 27)
    number.add_theme_color_override("font_color", Color("#ffc17a"))
    stat.add_child(number)
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size", 10)
    label.add_theme_color_override("font_color", Color("#ded4c6"))
    stat.add_child(label)

func _build_visual_theme() -> Theme:
    var ui_theme := Theme.new()
    var normal := _style_box(Color("#172631"), Color("#49616a"), 12)
    var hover := _style_box(Color("#29434b"), Color("#ffb347"), 12)
    var pressed := _style_box(Color("#a94332"), Color("#ffd08b"), 12)
    # Use a restrained translucent glass surface instead of the old hard,
    # orange-outlined card treatment that made every menu page feel boxed in.
    var panel := _style_box(Color(0.045, 0.075, 0.085, 0.38), Color(1.0, 0.82, 0.62, 0.10), 26)
    panel.set_border_width_all(0)
    panel.shadow_size = 2
    ui_theme.set_stylebox("normal", "Button", normal)
    ui_theme.set_stylebox("hover", "Button", hover)
    ui_theme.set_stylebox("pressed", "Button", pressed)
    ui_theme.set_stylebox("focus", "Button", hover)
    ui_theme.set_color("font_color", "Button", Color("#f4f1e8"))
    ui_theme.set_color("font_hover_color", "Button", Color("#ffcf8b"))
    ui_theme.set_color("font_pressed_color", "Button", Color.WHITE)
    ui_theme.set_font_size("font_size", "Button", 17)
    ui_theme.set_stylebox("panel", "PanelContainer", panel)
    ui_theme.set_stylebox("normal", "LineEdit", _style_box(Color("#101820"), Color("#536d75"), 8))
    ui_theme.set_stylebox("focus", "LineEdit", _style_box(Color("#172631"), Color("#ffb347"), 8))
    ui_theme.set_color("font_color", "LineEdit", Color("#f4f1e8"))
    ui_theme.set_color("font_placeholder_color", "LineEdit", Color("#8fa5aa"))
    ui_theme.set_stylebox("normal", "SpinBox", _style_box(Color("#101820"), Color("#536d75"), 8))
    ui_theme.set_stylebox("focus", "SpinBox", _style_box(Color("#172631"), Color("#ffb347"), 8))
    ui_theme.set_stylebox("normal", "OptionButton", normal)
    ui_theme.set_stylebox("hover", "OptionButton", hover)
    ui_theme.set_color("font_color", "OptionButton", Color("#f4f1e8"))
    ui_theme.set_color("font_hover_color", "OptionButton", Color("#ffcf8b"))
    return ui_theme

func _style_box(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = edge
    style.set_border_width_all(1)
    style.set_corner_radius_all(maxi(radius, 16))
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    style.shadow_color = Color(0, 0, 0, 0.28)
    style.shadow_size = 3
    return style

func _clear_page() -> void:
    for child in page.get_children():
        page.remove_child(child)
        child.queue_free()

func _heading(value: String) -> void:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 26)
    label.add_theme_color_override("font_color", Color("#ffb347"))
    page.add_child(label)

func _button(value: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size.y = 48
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(callback)
    page.add_child(button)
    return button

func _on_nav(item: String) -> void:
    match item:
        "BERANDA": show_home()
        "TIM": show_team()
        "PEMAIN": show_player()
        "SKILL": show_skills()
        "PENGATURAN": show_settings()

func show_home() -> void:
    _clear_page()

    var hero := HBoxContainer.new()
    hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
    hero.add_theme_constant_override("separation", 22)
    page.add_child(hero)

    var story := VBoxContainer.new()
    story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    story.size_flags_vertical = Control.SIZE_EXPAND_FILL
    story.add_theme_constant_override("separation", 12)
    hero.add_child(story)

    var eyebrow := Label.new()
    eyebrow.text = "LIGA KAMPUNG  /  MUSIM PERTAMA"
    eyebrow.add_theme_font_size_override("font_size", 12)
    eyebrow.add_theme_color_override("font_color", Color("#ffbd72"))
    story.add_child(eyebrow)

    var title := Label.new()
    title.text = "SORE INI.\nKITA YANG\nPUNYA CERITA."
    title.add_theme_font_size_override("font_size", 54 if get_viewport_rect().size.x >= 760.0 else 36)
    title.add_theme_color_override("font_color", Color("#fff0d9"))
    title.add_theme_constant_override("line_spacing", -5)
    story.add_child(title)

    var tagline := Label.new()
    tagline.text = "Dari gang kecil ke laga besar.\nBawa nama kampungmu ke lapangan."
    tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tagline.add_theme_font_size_override("font_size", 17)
    tagline.add_theme_color_override("font_color", Color("#e4d6c4"))
    story.add_child(tagline)

    var team_line := Label.new()
    team_line.text = "%s   •   %s   •   %d PEMAIN" % [team.team_name.to_upper(), _emblem_label(team.emblem_id), team.players.size()]
    team_line.add_theme_font_size_override("font_size", 12)
    team_line.add_theme_color_override("font_color", Color("#ffc17a"))
    story.add_child(team_line)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 10)
    actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    story.add_child(actions)
    _add_menu_action(actions, "▶   MULAI TANDING", _start_match, true)
    _add_menu_action(actions, "ATUR TIM  ↗", show_team, false)

    var quick_links := HBoxContainer.new()
    quick_links.add_theme_constant_override("separation", 20)
    story.add_child(quick_links)
    for entry in [["ROSTER", show_player], ["CARA BERMAIN", show_tutorial], ["GERAKAN SKILL", show_skills], ["OPSI GAME", show_settings]]:
        var link := Button.new()
        link.text = str(entry[0])
        link.flat = true
        link.add_theme_font_size_override("font_size", 11)
        link.add_theme_color_override("font_color", Color("#e8d8c5"))
        link.add_theme_color_override("font_hover_color", Color("#ffbd72"))
        link.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
        link.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
        link.pressed.connect(entry[1])
        quick_links.add_child(link)

    var side := VBoxContainer.new()
    side.custom_minimum_size.x = 210
    side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    side.add_theme_constant_override("separation", 16)
    hero.add_child(side)

    var side_title := Label.new()
    side_title.text = "SATU LAPANGAN.\nBANYAK CERITA."
    side_title.add_theme_font_size_override("font_size", 18)
    side_title.add_theme_color_override("font_color", Color("#fff0d9"))
    side.add_child(side_title)

    var divider := ColorRect.new()
    divider.custom_minimum_size.y = 2
    divider.color = Color("#f3a65c")
    side.add_child(divider)

    var stats := HBoxContainer.new()
    stats.add_theme_constant_override("separation", 20)
    side.add_child(stats)
    _add_menu_stat(stats, "5v5", "FORMAT LAGA")
    _add_menu_stat(stats, "100%", "OFFLINE")
    _add_menu_stat(stats, "0", "BATAS GAYA")

    var note := Label.new()
    note.text = "Atur skuadmu, pilih warna kebanggaan, lalu buktikan siapa jagoan lapangan."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 12)
    note.add_theme_color_override("font_color", Color("#d8c9b7"))
    side.add_child(note)

func show_team() -> void:
    _clear_page()
    _heading("BENTUK TIM KAMU")
    team_name_input = LineEdit.new()
    team_name_input.placeholder_text = "Nama tim"
    team_name_input.text = team.team_name
    page.add_child(team_name_input)

    var home_label := Label.new()
    home_label.text = "Warna kostum kandang"
    page.add_child(home_label)
    home_color = ColorPickerButton.new()
    home_color.color = team.primary_color
    page.add_child(home_color)

    var away_label := Label.new()
    away_label.text = "Warna kostum tandang"
    page.add_child(away_label)
    away_color = ColorPickerButton.new()
    away_color.color = team.secondary_color
    page.add_child(away_color)

    var emblem_label := Label.new()
    emblem_label.text = "Lambang tim"
    page.add_child(emblem_label)
    emblem_select = OptionButton.new()
    for emblem_name in ["Bawaan", "Bintang", "Petir", "Elang", "Bola", "Perisai"]:
        emblem_select.add_item(emblem_name)
    var emblem_ids := ["default", "star", "bolt", "eagle", "ball", "shield"]
    emblem_select.select(maxi(0, emblem_ids.find(team.emblem_id)))
    page.add_child(emblem_select)

    var formation_label := Label.new()
    formation_label.text = "Formasi 5 lawan 5"
    page.add_child(formation_label)
    formation_select = OptionButton.new()
    for formation_name in ["1-2-1 • Seimbang", "1-1-2 • Menyerang", "1-3 • Bertahan"]:
        formation_select.add_item(formation_name)
    var formation_ids := ["1-2-1", "1-1-2", "1-3"]
    formation_select.select(maxi(0, formation_ids.find(team.formation_id)))
    page.add_child(formation_select)

    _button("SIMPAN TIM", _save_team)
    _button("KEMBALI", show_home)

func _save_team() -> void:
    var name := team_name_input.text.strip_edges()
    if name.is_empty():
        _set_status("Nama tim belum diisi.")
        return
    team.team_name = name
    team.primary_color = home_color.color
    team.secondary_color = away_color.color
    var emblem_ids := ["default", "star", "bolt", "eagle", "ball", "shield"]
    team.emblem_id = emblem_ids[clampi(emblem_select.selected, 0, emblem_ids.size() - 1)]
    var formation_ids := ["1-2-1", "1-1-2", "1-3"]
    team.formation_id = formation_ids[clampi(formation_select.selected, 0, formation_ids.size() - 1)]
    if SAVE_SCRIPT.save_team(team):
        _set_status("Tim berhasil disimpan di perangkat.")
        team_updated.emit(team)
        show_team()
    else:
        _set_status("Gagal menyimpan tim. Periksa ruang penyimpanan perangkat.")

func show_player() -> void:
    _clear_page()
    _heading("DAFTAR PEMAIN  •  %d / 5" % team.players.size())
    for i in range(team.players.size()):
        var profile: PlayerProfile = team.players[i]
        if profile == null:
            continue
        var editor := VBoxContainer.new()
        editor.add_theme_constant_override("separation", 5)
        page.add_child(editor)
        var player_heading := Label.new()
        player_heading.text = "PEMAIN %d  •  #%02d" % [i + 1, profile.jersey_number]
        player_heading.add_theme_color_override("font_color", Color("#ffcf8b"))
        editor.add_child(player_heading)

        var edit_name := LineEdit.new()
        edit_name.text = profile.player_name
        edit_name.placeholder_text = "Nama pemain"
        editor.add_child(edit_name)

        var options := HBoxContainer.new()
        editor.add_child(options)
        var edit_age := OptionButton.new()
        for age_name in ["Anak-anak", "Remaja"]:
            edit_age.add_item(age_name)
        edit_age.select(clampi(profile.age_group, PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN))
        edit_age.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        options.add_child(edit_age)

        var edit_position := OptionButton.new()
        for position_name in ["Penjaga gawang", "Bek", "Gelandang", "Penyerang"]:
            edit_position.add_item(position_name)
        edit_position.select(["GK", "DF", "MF", "FW"].find(profile.position_name))
        edit_position.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        options.add_child(edit_position)

        var edit_number := SpinBox.new()
        edit_number.min_value = 1
        edit_number.max_value = 99
        edit_number.value = profile.jersey_number
        options.add_child(edit_number)

        var appearance_options := HBoxContainer.new()
        editor.add_child(appearance_options)
        var edit_skin := OptionButton.new()
        for skin_name in ["Cerah", "Sawo matang", "Cokelat", "Gelap"]:
            edit_skin.add_item(skin_name)
        edit_skin.select(clampi(profile.skin_tone, 0, 3))
        edit_skin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        appearance_options.add_child(edit_skin)
        var edit_hair := OptionButton.new()
        for hair_name in ["Pendek", "Tebal", "Cepak"]:
            edit_hair.add_item(hair_name)
        edit_hair.select(clampi(profile.hair_style, 0, 2))
        edit_hair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        appearance_options.add_child(edit_hair)

        var save_player_button := Button.new()
        save_player_button.text = "SIMPAN PERUBAHAN PEMAIN"
        save_player_button.pressed.connect(_save_existing_player.bind(i, edit_name, edit_age, edit_position, edit_number, edit_skin, edit_hair))
        editor.add_child(save_player_button)

    player_name_input = LineEdit.new()
    player_name_input.placeholder_text = "Nama pemain baru"
    page.add_child(player_name_input)

    var age_label := Label.new()
    age_label.text = "Kelompok umur"
    page.add_child(age_label)
    age_select = OptionButton.new()
    age_select.add_item("Anak-anak")
    age_select.add_item("Remaja")
    age_select.select(PlayerProfile.AgeGroup.CHILD)
    page.add_child(age_select)

    var pos_label := Label.new()
    pos_label.text = "Posisi bermain"
    page.add_child(pos_label)
    position_select = OptionButton.new()
    for position in ["Penjaga gawang", "Bek", "Gelandang", "Penyerang"]:
        position_select.add_item(position)
    position_select.select(3)
    page.add_child(position_select)

    var number_label := Label.new()
    number_label.text = "Nomor punggung"
    page.add_child(number_label)
    number_select = SpinBox.new()
    number_select.min_value = 1
    number_select.max_value = 99
    number_select.value = _next_jersey_number()
    page.add_child(number_select)

    var appearance_label := Label.new()
    appearance_label.text = "Warna kulit"
    page.add_child(appearance_label)
    skin_select = OptionButton.new()
    for skin_name in ["Cerah", "Sawo matang", "Cokelat", "Gelap"]:
        skin_select.add_item(skin_name)
    skin_select.select(1)
    page.add_child(skin_select)

    var hair_label := Label.new()
    hair_label.text = "Gaya rambut"
    page.add_child(hair_label)
    hair_select = OptionButton.new()
    for hair_name in ["Pendek", "Tebal", "Cepak"]:
        hair_select.add_item(hair_name)
    hair_select.select(0)
    page.add_child(hair_select)

    var add_button := _button("TAMBAHKAN KE TIM", _add_player)
    add_button.disabled = team.players.size() >= 5
    _button("KEMBALI", show_home)

func _goalkeeper_count(replacement_index: int = -1, replacement_position: String = "") -> int:
    var count := 0
    for i in range(team.players.size()):
        var profile: PlayerProfile = team.players[i]
        if profile == null:
            continue
        var position := replacement_position if i == replacement_index else profile.position_name
        if position == "GK":
            count += 1
    return count

func _has_valid_roster() -> bool:
    if team == null or team.players.size() != 5 or _goalkeeper_count() != 1:
        return false
    var jersey_numbers: Dictionary = {}
    for profile in team.players:
        if profile == null or profile.player_name.strip_edges().is_empty():
            return false
        if jersey_numbers.has(profile.jersey_number):
            return false
        jersey_numbers[profile.jersey_number] = true
    return true

func _save_existing_player(index: int, name_input: LineEdit, age_option: OptionButton, position_option: OptionButton, number_input: SpinBox, skin_option: OptionButton, hair_option: OptionButton) -> void:
    if index < 0 or index >= team.players.size():
        return
    var new_name := name_input.text.strip_edges()
    if new_name.is_empty():
        _set_status("Nama pemain tidak boleh kosong.")
        return
    var new_number := int(number_input.value)
    var new_position: String = ["GK", "DF", "MF", "FW"][clampi(position_option.selected, 0, 3)]
    if _goalkeeper_count(index, new_position) > 1:
        _set_status("Tim tidak boleh memiliki lebih dari satu penjaga gawang.")
        return
    for i in range(team.players.size()):
        if i != index and team.players[i] != null and team.players[i].jersey_number == new_number:
            _set_status("Nomor punggung sudah dipakai pemain lain.")
            return
    var profile: PlayerProfile = team.players[index]
    profile.player_name = new_name
    profile.age_group = clampi(age_option.selected, PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN)
    profile.position_name = new_position
    profile.jersey_number = new_number
    profile.skin_tone = clampi(skin_option.selected, 0, 3)
    profile.hair_style = clampi(hair_option.selected, 0, 2)
    if SAVE_SCRIPT.save_team(team):
        team_updated.emit(team)
        _set_status("Profil %s berhasil diperbarui." % new_name)
        show_player()
    else:
        _set_status("Perubahan profil gagal disimpan.")

func _add_player() -> void:
    if team.players.size() >= 5:
        _set_status("Satu tim maksimal terdiri dari 5 pemain.")
        return
    var player_name := player_name_input.text.strip_edges()
    if player_name.is_empty():
        _set_status("Isi nama pemain terlebih dahulu.")
        return
    var jersey := int(number_select.value)
    for existing in team.players:
        if existing != null and existing.jersey_number == jersey:
            _set_status("Nomor punggung tersebut sudah digunakan.")
            return
    var new_position: String = ["GK", "DF", "MF", "FW"][clampi(position_select.selected, 0, 3)]
    var resulting_goalkeepers := _goalkeeper_count() + (1 if new_position == "GK" else 0)
    if resulting_goalkeepers > 1:
        _set_status("Tim tidak boleh memiliki lebih dari satu penjaga gawang.")
        return
    var profile: PlayerProfile = PLAYER_SCRIPT.new()
    profile.player_name = player_name
    profile.age_group = clampi(age_select.selected, PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN)
    profile.position_name = new_position
    profile.jersey_number = jersey
    profile.skin_tone = clampi(skin_select.selected, 0, 3)
    profile.hair_style = clampi(hair_select.selected, 0, 2)
    team.players.append(profile)
    if SAVE_SCRIPT.save_team(team):
        team_updated.emit(team)
        _set_status("%s berhasil ditambahkan." % player_name)
        show_player()
    else:
        team.players.pop_back()
        _set_status("Pemain gagal disimpan.")

func _next_jersey_number() -> int:
    for number in range(1, 100):
        var used := false
        for profile in team.players:
            if profile != null and profile.jersey_number == number:
                used = true
                break
        if not used:
            return number
    return 99

func _age_name(age: int) -> String:
    return ["Anak-anak", "Remaja", "Dewasa"][clampi(age, 0, 2)]

func _emblem_label(emblem_id: String) -> String:
    match emblem_id:
        "star": return "BINTANG"
        "bolt": return "PETIR"
        "eagle": return "ELANG"
        "ball": return "BOLA"
        "shield": return "PERISAI"
    return "BAWAAN"

func _position_name(position: String) -> String:
    match position:
        "GK": return "Kiper"
        "DF": return "Bek"
        "MF": return "Gelandang"
        "FW": return "Penyerang"
    return position

func _tutorial_section(title_text: String, body_text: String) -> void:
    var section := VBoxContainer.new()
    section.add_theme_constant_override("separation", 4)
    var title := Label.new()
    title.text = title_text
    title.add_theme_font_size_override("font_size", 16)
    title.add_theme_color_override("font_color", Color("#ffbd72"))
    section.add_child(title)
    var body := Label.new()
    body.text = body_text
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_theme_font_size_override("font_size", 13)
    body.add_theme_color_override("font_color", Color("#e4d6c4"))
    section.add_child(body)
    page.add_child(section)

func show_tutorial() -> void:
    _clear_page()
    _heading("CARA BERMAIN")
    _tutorial_section("1. GERAK DAN KAMERA", "Gunakan joystick di kiri bawah untuk bergerak. Arah joystick mengikuti sudut kamera. Geser area kanan atas untuk memutar kamera; lepas jari pada joystick untuk berhenti.")
    _tutorial_section("2. SAAT MENYERANG", "UMPAN mengoper ke rekan. TEROBOS mengirim bola ke ruang depan. LAMBUNG mengangkat bola. TEMBAK mengarahkan bola ke gawang lawan. Pilih gerakan pada daftar SKILL sebelum menekan tombol SKILL.")
    _tutorial_section("3. SAAT BERTAHAN", "TEKEL merebut bola dari jarak dekat. PRESS membuat pemain menekan lawan selama tombol ditahan. SAPU membuang bola menjauh. SLIDE melakukan tekel meluncur. Tombol GANTI memilih pemain lapangan lain.")
    _tutorial_section("4. SPRINT DAN PENGUASAAN", "Tahan SPRINT untuk berlari lebih cepat dan lepaskan untuk kembali ke kecepatan normal. Bola lebih mudah dikontrol saat pemain berada dekat dan bergerak ke arahnya.")
    _tutorial_section("5. ATURAN PERTANDINGAN", "Laga dimainkan 5 lawan 5. Cetak gol ke gawang lawan. Bola keluar garis samping menghasilkan lemparan ke dalam; bola keluar garis gawang menghasilkan tendangan sudut atau tendangan gawang sesuai sentuhan terakhir. Kedua tim bertukar sisi pada babak kedua.")
    _tutorial_section("6. JEDA", "Tekan tombol jeda di kanan atas untuk berhenti sementara. Tombol KEMBALI KE MENU UTAMA tersedia di panel jeda. Jika aplikasi Android berpindah ke latar belakang, pertandingan dijeda otomatis.")
    _button("KEMBALI", show_home)

func show_skills() -> void:
    _clear_page()
    _heading("KOLEKSI SKILL")
    for skill in SKILL_SCRIPT.all_skills():
        var label := Label.new()
        label.text = "★  %s  •  Tingkat %d" % [skill["name"], skill["difficulty"]]
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        page.add_child(label)
    _button("KEMBALI", show_home)

func show_settings() -> void:
    _clear_page()
    _heading("PENGATURAN PERTANDINGAN")
    var audio_label := Label.new()
    audio_label.text = "Volume suara"
    page.add_child(audio_label)
    var audio_slider := HSlider.new()
    audio_slider.min_value = 0.0
    audio_slider.max_value = 1.0
    audio_slider.step = 0.05
    audio_slider.value = selected_audio_volume
    audio_slider.custom_minimum_size.y = 38
    audio_slider.value_changed.connect(_on_audio_volume_selected)
    page.add_child(audio_slider)
    var audio_value := Label.new()
    audio_value.text = "%d%%" % roundi(selected_audio_volume * 100.0)
    audio_slider.value_changed.connect(func(value: float) -> void:
        audio_value.text = "%d%%" % roundi(value * 100.0)
    )
    page.add_child(audio_value)
    var half_label := Label.new()
    half_label.text = "Durasi setiap babak"
    page.add_child(half_label)
    half_select = OptionButton.new()
    for minutes in [3, 5, 7, 10]:
        half_select.add_item("%d menit" % minutes)
    half_select.select(maxi(0, [3, 5, 7, 10].find(selected_half_minutes)))
    half_select.item_selected.connect(_on_half_selected)
    page.add_child(half_select)

    var difficulty_label := Label.new()
    difficulty_label.text = "Tingkat kesulitan"
    page.add_child(difficulty_label)
    difficulty_select = OptionButton.new()
    for difficulty in ["Santai", "Normal", "Sulit"]:
        difficulty_select.add_item(difficulty)
    difficulty_select.select(clampi(selected_difficulty - 1, 0, 2))
    difficulty_select.item_selected.connect(_on_difficulty_selected)
    page.add_child(difficulty_select)
    _button("KEMBALI", show_home)

func _load_audio_setting() -> void:
    var config := ConfigFile.new()
    if config.load("user://tarkam/settings.cfg") == OK:
        selected_audio_volume = clampf(float(config.get_value("audio", "master_volume", 0.65)), 0.0, 1.0)

func _on_audio_volume_selected(value: float) -> void:
    selected_audio_volume = clampf(value, 0.0, 1.0)
    var directory := ProjectSettings.globalize_path("user://tarkam")
    DirAccess.make_dir_recursive_absolute(directory)
    var config := ConfigFile.new()
    config.set_value("audio", "master_volume", selected_audio_volume)
    config.save("user://tarkam/settings.cfg")
    audio_volume_changed.emit(selected_audio_volume)

func _on_half_selected(index: int) -> void:
    selected_half_minutes = [3, 5, 7, 10][clampi(index, 0, 3)]

func _on_difficulty_selected(index: int) -> void:
    selected_difficulty = clampi(index + 1, 1, 3)

func _start_match() -> void:
    if not _has_valid_roster():
        _set_status("Susunan tim harus berisi 5 pemain, nomor punggung unik, dan tepat satu kiper.")
        show_player()
        return
    var config: MatchConfig = MATCH_SCRIPT.new()
    config.players_per_team = 5
    config.half_minutes = selected_half_minutes
    config.difficulty = selected_difficulty
    config.offline_mode = true
    config.enable_skill_moves = true
    config.enable_street_rules = true
    match_requested.emit(config)
    _set_status("Konfigurasi pertandingan siap.")

func _set_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message
