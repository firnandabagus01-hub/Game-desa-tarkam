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

func _ready() -> void:
    _load_or_create_team()
    _load_audio_setting()
    _build_shell()
    show_home()
    queue_redraw()

func _draw() -> void:
    # Original illustrated street-football backdrop, drawn responsively in CanvasItem space.
    var viewport := get_rect().size
    if viewport.x < 2.0 or viewport.y < 2.0:
        viewport = Vector2(1280, 720)
    var scale_xy := Vector2(viewport.x / 1280.0, viewport.y / 720.0)
    var radius_scale := minf(scale_xy.x, scale_xy.y)
    for band in range(24):
        var t := float(band) / 23.0
        var shade := Color("#101820").lerp(Color("#3b2630"), t * 0.78)
        draw_rect(Rect2(0, viewport.y * band / 24.0, viewport.x, viewport.y / 24.0 + 2.0), shade)
    # Warm floodlights and distant village silhouettes.
    draw_circle(Vector2(1050, 165) * scale_xy, 150.0 * radius_scale, Color(1.0, 0.47, 0.20, 0.10))
    draw_rect(Rect2(Vector2(0, 355) * scale_xy, Vector2(viewport.x, viewport.y * 0.16)), Color("#17232b"))
    for i in range(18):
        var x := 24.0 + float(i) * 74.0
        var h := 34.0 + float((i * 17) % 46)
        draw_rect(Rect2(Vector2(x, 355.0 - h) * scale_xy, Vector2(48, h) * scale_xy), Color("#202e35"))
        draw_rect(Rect2(Vector2(x + 8, 365) * scale_xy, Vector2(7, 9) * scale_xy), Color("#ffb347", 0.65))
        draw_rect(Rect2(Vector2(x + 29, 365) * scale_xy, Vector2(7, 9) * scale_xy), Color("#ffb347", 0.45))
    # Floodlit pitch perspective.
    draw_colored_polygon(PackedVector2Array([
        Vector2(410, 390) * scale_xy, Vector2(1280, 390) * scale_xy,
        Vector2(1280, 720) * scale_xy, Vector2(245, 720) * scale_xy
    ]), Color("#183b37", 0.92))
    for i in range(7):
        var y := 420.0 + float(i) * 48.0
        draw_line(Vector2(410.0 - i * 24.0, y) * scale_xy, Vector2(1280, y) * scale_xy, Color(0.82, 0.91, 0.76, 0.20), 2.0 * radius_scale, true)
    draw_line(Vector2(410, 390) * scale_xy, Vector2(245, 720) * scale_xy, Color("#d8e0c4"), 2.0 * radius_scale, true)
    draw_line(Vector2(1280, 390) * scale_xy, Vector2(1280, 720) * scale_xy, Color("#d8e0c4"), 2.0 * radius_scale, true)
    draw_arc(Vector2(820, 610) * scale_xy, 115.0 * radius_scale, 3.15, 6.25, 40, Color(0.9, 0.95, 0.82, 0.45), 2.0 * radius_scale, true)
    # Crowd silhouettes.
    for i in range(34):
        var x := 440.0 + float(i) * 24.0
        var y := 378.0 + float((i * 11) % 17)
        draw_circle(Vector2(x, y) * scale_xy, 5.0 * radius_scale, Color("#e7a46c", 0.8))
        draw_rect(Rect2(Vector2(x - 5, y + 5) * scale_xy, Vector2(10, 17) * scale_xy), Color("#263e59"))
    # A bold, anonymous street-player silhouette and ball, not copied from any game artwork.
    draw_circle(Vector2(1035, 218) * scale_xy, 36.0 * radius_scale, Color("#10151a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1002, 260) * scale_xy, Vector2(1068, 255) * scale_xy,
        Vector2(1100, 395) * scale_xy, Vector2(1040, 418) * scale_xy,
        Vector2(985, 370) * scale_xy
    ]), Color("#10151a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1002, 365) * scale_xy, Vector2(1040, 405) * scale_xy,
        Vector2(980, 555) * scale_xy, Vector2(940, 548) * scale_xy
    ]), Color("#10151a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1050, 395) * scale_xy, Vector2(1092, 380) * scale_xy,
        Vector2(1150, 520) * scale_xy, Vector2(1120, 542) * scale_xy
    ]), Color("#10151a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1008, 278) * scale_xy, Vector2(965, 330) * scale_xy,
        Vector2(900, 390) * scale_xy, Vector2(882, 370) * scale_xy
    ]), Color("#10151a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1060, 275) * scale_xy, Vector2(1105, 310) * scale_xy,
        Vector2(1165, 345) * scale_xy, Vector2(1150, 365) * scale_xy
    ]), Color("#10151a"))
    draw_circle(Vector2(878, 560) * scale_xy, 17.0 * radius_scale, Color("#f2eee2"))
    draw_circle(Vector2(872, 554) * scale_xy, 4.0 * radius_scale, Color("#1d2830"))
    draw_circle(Vector2(886, 564) * scale_xy, 4.0 * radius_scale, Color("#1d2830"))
    draw_line(Vector2(0, 0) * scale_xy, Vector2(390, 0) * scale_xy, Color("#ffb347"), 8.0 * radius_scale, true)
    draw_line(Vector2(0, 0) * scale_xy, Vector2(0, 250) * scale_xy, Color("#e45b3f"), 8.0 * radius_scale, true)

func _load_or_create_team() -> void:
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
            profile.age_group = PlayerProfile.AgeGroup.ADULT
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
    var panel := _style_box(Color("#101c25"), Color("#d85b35"), 16)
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
    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    style.shadow_color = Color(0, 0, 0, 0.28)
    style.shadow_size = 5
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
    for entry in [["ROSTER", show_player], ["GERAKAN SKILL", show_skills], ["OPSI GAME", show_settings]]:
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
        for age_name in ["Anak-anak", "Remaja", "Dewasa"]:
            edit_age.add_item(age_name)
        edit_age.select(clampi(profile.age_group, 0, 2))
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
    age_select.add_item("Dewasa")
    age_select.select(2)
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

func _save_existing_player(index: int, name_input: LineEdit, age_option: OptionButton, position_option: OptionButton, number_input: SpinBox, skin_option: OptionButton, hair_option: OptionButton) -> void:
    if index < 0 or index >= team.players.size():
        return
    var new_name := name_input.text.strip_edges()
    if new_name.is_empty():
        _set_status("Nama pemain tidak boleh kosong.")
        return
    var new_number := int(number_input.value)
    for i in range(team.players.size()):
        if i != index and team.players[i] != null and team.players[i].jersey_number == new_number:
            _set_status("Nomor punggung sudah dipakai pemain lain.")
            return
    var profile: PlayerProfile = team.players[index]
    profile.player_name = new_name
    profile.age_group = clampi(age_option.selected, 0, 2)
    profile.position_name = ["GK", "DF", "MF", "FW"][position_option.selected]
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
    var profile: PlayerProfile = PLAYER_SCRIPT.new()
    profile.player_name = player_name
    profile.age_group = clampi(age_select.selected, PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.ADULT)
    profile.position_name = ["GK", "DF", "MF", "FW"][position_select.selected]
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
    if team.players.size() != 5:
        _set_status("Tim harus memiliki tepat 5 pemain sebelum bertanding.")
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
