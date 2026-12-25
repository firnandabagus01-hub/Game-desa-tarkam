extends Control
class_name TarkamMenuManager

signal match_requested(config: MatchConfig)
signal team_updated(team: TeamData)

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
var home_color: ColorPickerButton
var away_color: ColorPickerButton
var half_select: OptionButton
var difficulty_select: OptionButton
var selected_half_minutes := 5
var selected_difficulty := 2

func _ready() -> void:
    _load_or_create_team()
    _build_shell()
    show_home()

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
    var bg := ColorRect.new()
    bg.color = Color("#101820")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var street_accent := Polygon2D.new()
    street_accent.polygon = PackedVector2Array([Vector2(0, 0), Vector2(520, 0), Vector2(0, 280)])
    street_accent.color = Color("#d85b35")
    add_child(street_accent)

    var blue_accent := Polygon2D.new()
    blue_accent.polygon = PackedVector2Array([Vector2(1280, 0), Vector2(1280, 330), Vector2(940, 0)])
    blue_accent.color = Color("#1748e8")
    add_child(blue_accent)

    var sunset_accent := Polygon2D.new()
    sunset_accent.polygon = PackedVector2Array([Vector2(0, 720), Vector2(0, 620), Vector2(440, 720)])
    sunset_accent.color = Color("#ffb347")
    add_child(sunset_accent)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 22)
    margin.add_theme_constant_override("margin_right", 22)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 20)
    add_child(margin)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 10)
    margin.add_child(layout)

    var title := Label.new()
    title.text = "TARKAM SORE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("#ffb347"))
    layout.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "JALANAN PUNYA CERITA  •  SEPAKBOLA KAMPUNG"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_color_override("font_color", Color("#d8e0e8"))
    layout.add_child(subtitle)

    var nav := HBoxContainer.new()
    nav.add_theme_constant_override("separation", 5)
    layout.add_child(nav)
    for item in ["BERANDA", "TIM", "PEMAIN", "SKILL", "PENGATURAN"]:
        var button := Button.new()
        button.text = item
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(_on_nav.bind(item))
        nav.add_child(button)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    layout.add_child(scroll)
    page = VBoxContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.add_theme_constant_override("separation", 10)
    scroll.add_child(page)

    status_label = Label.new()
    status_label.text = "MODE OFFLINE • DATA DISIMPAN DI PERANGKAT"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_color_override("font_color", Color("#9fb3c8"))
    layout.add_child(status_label)

func _clear_page() -> void:
    for child in page.get_children():
        page.remove_child(child)
        child.queue_free()

func _heading(value: String) -> void:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 22)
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
    _heading("PILIH PERMAINAN")
    var info := Label.new()
    info.text = "TIM AKTIF  •  %s\nPEMAIN  •  %d / 5\nPERTANDINGAN LOKAL  •  TANPA INTERNET" % [team.team_name, team.players.size()]
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    page.add_child(info)
    _button("MAIN SEKARANG", _start_match)
    _button("KELOLA TIM", show_team)
    _button("KUSTOMISASI PEMAIN", show_player)
    _button("KOLEKSI SKILL", show_skills)
    _button("PENGATURAN", show_settings)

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

        var save_player_button := Button.new()
        save_player_button.text = "SIMPAN PERUBAHAN PEMAIN"
        save_player_button.pressed.connect(_save_existing_player.bind(i, edit_name, edit_age, edit_position, edit_number))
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

    var add_button := _button("TAMBAHKAN KE TIM", _add_player)
    add_button.disabled = team.players.size() >= 5
    _button("KEMBALI", show_home)

func _save_existing_player(index: int, name_input: LineEdit, age_option: OptionButton, position_option: OptionButton, number_input: SpinBox) -> void:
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
