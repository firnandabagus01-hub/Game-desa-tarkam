extends Control
class_name TarkamMenuManager

signal match_requested(config)
signal team_updated(team)

const TEAM_SCRIPT = preload("res://scripts/tarkam/data/team_data.gd")
const PLAYER_SCRIPT = preload("res://scripts/tarkam/data/player_profile.gd")
const MATCH_SCRIPT = preload("res://scripts/tarkam/data/match_config.gd")

var team
var page: Control
var team_name_input: LineEdit
var player_name_input: LineEdit
var age_select: OptionButton
var position_select: OptionButton
var number_select: SpinBox
var home_color: ColorPickerButton
var away_color: ColorPickerButton
var status_label: Label

func _ready():
    team = TEAM_SCRIPT.new()
    team.team_name = "Anak Kampung FC"
    _build_shell()
    show_home()

func _build_shell():
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg = ColorRect.new()
    bg.color = Color("#101820")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var margin = MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 22)
    margin.add_theme_constant_override("margin_right", 22)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 20)
    add_child(margin)

    var layout = VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    margin.add_child(layout)

    var title = Label.new()
    title.text = "TARKAM SORE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",  thirty())
    title.add_theme_color_override("font_color", Color("#ffb347"))
    layout.add_child(title)

    var subtitle = Label.new()
    subtitle.text = "JALANAN PUNYA CERITA"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_color_override("font_color", Color("#d8e0e8"))
    layout.add_child(subtitle)

    var nav = HBoxContainer.new()
    nav.add_theme_constant_override("separation", 6)
    layout.add_child(nav)
    for item in ["BERANDA", "TIM", "PEMAIN", "SKILL", "PENGATURAN"]:
        var b = Button.new()
        b.text = item
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.pressed.connect(_on_nav.bind(item))
        nav.add_child(b)

    page = VBoxContainer.new()
    page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_theme_constant_override("separation", 10)
    layout.add_child(page)

    status_label = Label.new()
    status_label.text = "MODE OFFLINE"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_color_override("font_color", Color("#9fb3c8"))
    layout.add_child(status_label)

func thirty() -> int:
    return 30

func _clear_page():
    for child in page.get_children():
        child.queue_free()

func _heading(value: String):
    var label = Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 22)
    label.add_theme_color_override("font_color", Color("#ffb347"))
    page.add_child(label)

func _button(value: String, callback: Callable):
    var b = Button.new()
    b.text = value
    b.custom_minimum_size.y = 48
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.pressed.connect(callback)
    page.add_child(b)
    return b

func _on_nav(item: String):
    match item:
        "BERANDA": show_home()
        "TIM": show_team()
        "PEMAIN": show_player()
        "SKILL": show_skills()
        "PENGATURAN": show_settings()

func show_home():
    _clear_page()
    _heading("PILIH PERMAINAN")
    _button("MAIN SEKARANG", _start_match)
    _button("KELOLA TIM", show_team)
    _button("KUSTOMISASI PEMAIN", show_player)
    _button("KOLEKSI SKILL", show_skills)
    _button("PENGATURAN", show_settings)
    var info = Label.new()
    info.text = "Tim aktif: " + str(team.team_name) + "\nPertandingan lokal • Tanpa internet"
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    page.add_child(info)

func show_team():
    _clear_page()
    _heading("BENTUK TIM KAMU")
    team_name_input = LineEdit.new()
    team_name_input.placeholder_text = "Nama tim"
    team_name_input.text = str(team.team_name)
    page.add_child(team_name_input)

    var home_label = Label.new()
    home_label.text = "Warna kostum kandang"
    page.add_child(home_label)
    home_color = ColorPickerButton.new()
    home_color.color = team.home_color
    page.add_child(home_color)

    var away_label = Label.new()
    away_label.text = "Warna kostum tandang"
    page.add_child(away_label)
    away_color = ColorPickerButton.new()
    away_color.color = team.away_color
    page.add_child(away_color)

    _button("SIMPAN TIM", _save_team)
    _button("KEMBALI", show_home)

func _save_team():
    var name = team_name_input.text.strip_edges()
    if name.is_empty():
        status_label.text = "Nama tim belum diisi."
        return
    team.team_name = name
    team.home_color = home_color.color
    team.away_color = away_color.color
    var folder = DirAccess.open("user://")
    if folder:
        folder.make_dir_recursive("tarkam")
    var file = FileAccess.open("user://tarkam/team.json", FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(team.to_dict(), "\t"))
        file.close()
        status_label.text = "Tim tersimpan di perangkat."
        team_updated.emit(team)
    else:
        status_label.text = "Gagal menyimpan tim."

func show_player():
    _clear_page()
    _heading("BUAT PEMAIN")
    player_name_input = LineEdit.new()
    player_name_input.placeholder_text = "Nama pemain"
    page.add_child(player_name_input)

    var age_label = Label.new()
    age_label.text = "Kelompok umur"
    page.add_child(age_label)
    age_select = OptionButton.new()
    age_select.add_item("Anak-anak")
    age_select.add_item("Remaja")
    age_select.add_item("Dewasa")
    page.add_child(age_select)

    var pos_label = Label.new()
    pos_label.text = "Posisi bermain"
    page.add_child(pos_label)
    position_select = OptionButton.new()
    for pos in ["Penjaga gawang", "Bek", "Gelandang", "Penyerang"]:
        position_select.add_item(pos)
    page.add_child(position_select)

    var number_label = Label.new()
    number_label.text = "Nomor punggung"
    page.add_child(number_label)
    number_select = SpinBox.new()
    number_select.min_value = 1
    number_select.max_value = 99
    number_select.value = 10
    page.add_child(number_select)

    _button("TAMBAHKAN KE TIM", _add_player)
    _button("KEMBALI", show_home)

func _add_player():
    var player_name = player_name_input.text.strip_edges()
    if player_name.is_empty():
        status_label.text = "Isi nama pemain terlebih dahulu."
        return
    var profile = PLAYER_SCRIPT.new()
    profile.name = player_name
    profile.age_group = age_select.selected
    profile.position = position_select.get_item_text(position_select.selected)
    profile.jersey_number = int(number_select.value)
    team.players.append(profile)
    _save_team_data()
    status_label.text = player_name + " ditambahkan ke tim."

func _save_team_data():
    DirAccess.make_dir_recursive_absolute("user://tarkam")
    var file = FileAccess.open("user://tarkam/team.json", FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(team.to_dict(), "\t"))
        file.close()
        team_updated.emit(team)

func show_skills():
    _clear_page()
    _heading("KOLEKSI SKILL")
    var skills = [
        "Step Over — mengecoh lawan dengan gerak kaki",
        "Body Feint — tipuan arah badan",
        "Roulette — putaran untuk melewati lawan",
        "Elastico — sentuhan cepat luar-dalam",
        "Rainbow Flick — cungkil bola melewati lawan",
        "Heel Flick — operan atau sentuhan tumit",
        "Nutmeg — melewatkan bola di antara kaki",
        "Bicycle Kick — tendangan salto",
        "Power Shot — tembakan bertenaga"
    ]
    for skill in skills:
        var label = Label.new()
        label.text = "★  " + skill
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        page.add_child(label)
    _button("KEMBALI", show_home)

func show_settings():
    _clear_page()
    _heading("PENGATURAN")
    var note = Label.new()
    note.text = "Pengaturan grafis dan audio akan tersedia di tahap integrasi."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    page.add_child(note)
    _button("KEMBALI", show_home)

func _start_match():
    var config = MATCH_SCRIPT.new()
    match_requested.emit(config)
    status_label.text = "Permintaan mulai pertandingan dikirim."
