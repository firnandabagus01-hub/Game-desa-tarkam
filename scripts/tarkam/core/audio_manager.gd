extends Node
class_name TarkamAudioManager

@export_range(0.0, 1.0, 0.05) var master_volume := 0.65

var effect_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var audio_output_available := true

func _ready() -> void:
    audio_output_available = DisplayServer.get_name() != "headless"
    effect_player = AudioStreamPlayer.new()
    effect_player.volume_db = linear_to_db(maxf(master_volume, 0.001))
    add_child(effect_player)
    ambience_player = AudioStreamPlayer.new()
    ambience_player.name = "VillageCrowdAmbience"
    ambience_player.volume_db = linear_to_db(maxf(master_volume * 0.045, 0.001))
    if audio_output_available:
        ambience_player.stream = _make_crowd_ambience()
    add_child(ambience_player)

func set_master_volume(value: float) -> void:
    master_volume = clampf(value, 0.0, 1.0)
    var volume_db := linear_to_db(maxf(master_volume, 0.001))
    if is_instance_valid(effect_player):
        effect_player.volume_db = volume_db
    if is_instance_valid(ambience_player):
        ambience_player.volume_db = linear_to_db(maxf(master_volume * 0.045, 0.001))

func start_ambience() -> void:
    if not audio_output_available:
        return
    if is_instance_valid(ambience_player) and not ambience_player.playing:
        ambience_player.play()

func stop_ambience() -> void:
    if is_instance_valid(ambience_player):
        ambience_player.stop()

func _make_crowd_ambience() -> AudioStreamWAV:
    var sample_rate := 22050
    var duration := 2.0
    var sample_count := int(sample_rate * duration)
    var samples := PackedByteArray()
    samples.resize(sample_count * 2)
    for i in range(sample_count):
        var time := float(i) / float(sample_rate)
        var murmur := sin(TAU * 72.0 * time) * 0.075
        murmur += sin(TAU * 91.0 * time) * 0.052
        murmur += sin(TAU * 137.0 * time) * 0.028
        murmur += sin(TAU * 213.0 * time) * 0.014
        var swell := 0.82 + 0.18 * sin(TAU * 0.5 * time)
        var sample := clampf(murmur * swell, -1.0, 1.0)
        samples.encode_s16(i * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = sample_count
    stream.data = samples
    return stream

func play_cue(cue: String) -> void:
    if not audio_output_available or not is_instance_valid(effect_player):
        return
    var settings := _cue_settings(cue)
    if settings.is_empty():
        return
    effect_player.stop()
    effect_player.stream = _make_tone(
        float(settings["start_frequency"]),
        float(settings["end_frequency"]),
        float(settings["duration"]),
        float(settings["volume"]),
        float(settings.get("noise", 0.0))
    )
    effect_player.play()

func restart_cue_name(kind: String) -> String:
    match kind:
        "TENDANGAN SUDUT": return "corner"
        "TENDANGAN GAWANG": return "goal_kick"
        "LEMPARAN KE DALAM": return "throw_in"
    return ""

func play_restart_cue(kind: String) -> void:
    var cue := restart_cue_name(kind)
    if not cue.is_empty():
        play_cue(cue)

func _cue_settings(cue: String) -> Dictionary:
    match cue:
        "whistle":
            return {"start_frequency": 1850.0, "end_frequency": 1650.0, "duration": 0.48, "volume": 0.22}
        "kick":
            return {"start_frequency": 145.0, "end_frequency": 62.0, "duration": 0.13, "volume": 0.48, "noise": 0.28}
        "tackle":
            return {"start_frequency": 95.0, "end_frequency": 48.0, "duration": 0.18, "volume": 0.42, "noise": 0.48}
        "goal":
            return {"start_frequency": 480.0, "end_frequency": 920.0, "duration": 0.72, "volume": 0.24}
        "skill":
            return {"start_frequency": 620.0, "end_frequency": 880.0, "duration": 0.22, "volume": 0.16}
        "corner":
            return {"start_frequency": 920.0, "end_frequency": 1120.0, "duration": 0.34, "volume": 0.17}
        "goal_kick":
            return {"start_frequency": 740.0, "end_frequency": 610.0, "duration": 0.28, "volume": 0.15}
        "throw_in":
            return {"start_frequency": 520.0, "end_frequency": 690.0, "duration": 0.19, "volume": 0.13}
    return {}

func _make_tone(start_frequency: float, end_frequency: float, duration: float, volume: float, noise_mix: float = 0.0) -> AudioStreamWAV:
    var sample_rate := 22050
    var sample_count := maxi(1, int(float(sample_rate) * duration))
    var samples := PackedByteArray()
    samples.resize(sample_count * 2)
    var phase := 0.0

    for i in range(sample_count):
        var time := float(i) / float(sample_rate)
        var progress := float(i) / float(sample_count)
        var frequency := lerpf(start_frequency, end_frequency, progress)
        phase += TAU * frequency / float(sample_rate)
        var attack := minf(1.0, time * 45.0)
        var release := pow(maxf(0.0, 1.0 - progress), 1.4)
        var tone := sin(phase)
        var noise := sin(float(i) * 12.9898) * sin(float(i) * 78.233)
        var mixed := lerpf(tone, noise, clampf(noise_mix, 0.0, 0.8))
        var sample := clampf(mixed * attack * release * volume, -1.0, 1.0)
        samples.encode_s16(i * 2, int(sample * 32767.0))

    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.data = samples
    return stream


func _exit_tree() -> void:
    # Release both active streams before their AudioStreamPlayers leave the tree.
    if is_instance_valid(effect_player):
        effect_player.stop()
        effect_player.stream = null
    if is_instance_valid(ambience_player):
        ambience_player.stop()
        ambience_player.stream = null
