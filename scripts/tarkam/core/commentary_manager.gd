extends Node
class_name TarkamCommentaryManager

signal line_announced(line: String, category: String)

const GLOBAL_COOLDOWN := 4.2
const EVENT_COOLDOWNS := {
    "kickoff": 12.0, "pass": 7.0, "through_pass": 9.0, "lofted_pass": 9.0,
    "clearance": 8.0, "shot": 6.0, "tackle": 5.0, "skill": 5.5, "goal": 12.0,
    "corner": 8.0, "goal_kick": 8.0, "throw_in": 6.0, "halftime": 20.0,
    "second_half": 12.0, "full_time": 20.0
}
const EVENT_LINES := {
    "kickoff": ["Pertandingan dimulai! Kedua tim langsung mencari ritme permainan.", "Peluit awal berbunyi. Siapa yang menguasai lapangan sore ini?"],
    "pass": ["Bola dialirkan dengan rapi. Rekan setim mulai membuka ruang.", "Sirkulasi bola berjalan. Pertahanan lawan harus tetap waspada.", "Operan pendek menjaga serangan tetap hidup."],
    "through_pass": ["Terobosan dilepaskan! Ada ruang di belakang pertahanan.", "Umpan membelah lini tengah. Peluang mulai terbuka."],
    "lofted_pass": ["Bola diangkat ke depan. Siapa yang lebih dulu menyambutnya?", "Umpan lambung mengarah ke area berbahaya."],
    "clearance": ["Bola disapu jauh untuk menjauhkan ancaman.", "Pertahanan memilih bermain aman dan membuang bola."],
    "shot": ["Tembakan dilepaskan! Kiper harus siap.", "Ada ruang untuk menembak. Bola diarahkan ke gawang!", "Peluang datang dan percobaan langsung dilakukan."],
    "tackle": ["Duel perebutan bola berlangsung keras!", "Tekel tepat waktu. Penguasaan bola bisa berubah.", "Tekanan berhasil diberikan di area tengah."],
    "skill": ["Gerak tipu dilakukan untuk melewati penjagaan.", "Sentuhan teknik membuka sedikit ruang."],
    "goal": ["GOOOL! Lapangan langsung bergemuruh!", "Gol tercipta! Serangan itu akhirnya membuahkan hasil.", "Bola bersarang di gawang! Skor berubah!"],
    "corner": ["Tendangan sudut. Kesempatan mengirim bola ke kotak berbahaya.", "Sepak pojok didapat. Para pemain mulai mengambil posisi."],
    "goal_kick": ["Tendangan gawang. Permainan dibangun kembali dari belakang.", "Bola keluar melewati garis gawang. Kiper bersiap menendang."],
    "throw_in": ["Lemparan ke dalam. Kedua tim kembali merapat ke bola.", "Bola keluar dari sisi lapangan. Lemparan segera dilakukan."],
    "halftime": ["Peluit jeda berbunyi. Babak pertama telah selesai.", "Waktu istirahat tiba. Kedua tim bisa mengatur strategi."],
    "second_half": ["Babak kedua dimulai. Pertandingan kembali berjalan!", "Kedua tim kembali ke lapangan. Kita lanjutkan pertandingan."],
    "full_time": ["Peluit panjang! Pertandingan sore ini telah berakhir.", "Selesai sudah pertandingan. Hasil akhir telah ditentukan."]
}

var _rng := RandomNumberGenerator.new()
var _global_cooldown := 0.0
var _event_cooldowns: Dictionary = {}
var _last_line_by_event: Dictionary = {}

func _ready() -> void:
    _rng.randomize()

func _process(delta: float) -> void:
    _global_cooldown = maxf(0.0, _global_cooldown - delta)
    for event_name in _event_cooldowns.keys():
        _event_cooldowns[event_name] = maxf(0.0, float(_event_cooldowns[event_name]) - delta)

func announce_event(event_name: String, urgent: bool = false) -> String:
    var key := event_name.strip_edges().to_lower()
    if not EVENT_LINES.has(key) or float(_event_cooldowns.get(key, 0.0)) > 0.0:
        return ""
    if not urgent and _global_cooldown > 0.0:
        return ""
    var choices: Array = EVENT_LINES[key]
    if choices.is_empty():
        return ""
    var selected := str(choices[_rng.randi_range(0, choices.size() - 1)])
    var previous := str(_last_line_by_event.get(key, ""))
    if choices.size() > 1 and selected == previous:
        selected = str(choices[(choices.find(selected) + 1) % choices.size()])
    _last_line_by_event[key] = selected
    _event_cooldowns[key] = float(EVENT_COOLDOWNS.get(key, 7.0))
    _global_cooldown = GLOBAL_COOLDOWN
    line_announced.emit(selected, key)
    return selected
