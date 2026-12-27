extends Node
class_name TarkamAudioManager

@export_range(0.0, 1.0, 0.05) var master_volume := 0.65

var effect_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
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
    music_player = AudioStreamPlayer.new()
    music_player.name = "OriginalMenuTheme"
    music_player.volume_db = linear_to_db(maxf(master_volume * 0.16, 0.001))
    if audio_output_available:
        music_player.stream = _make_menu_theme()
    add_child(music_player)

func set_master_volume(value: float) -> void:
    master_volume = clampf(value, 0.0, 1.0)
    var volume_db := linear_to_db(maxf(master_volume, 0.001))
    if is_instance_valid(effect_player):
        effect_player.volume_db = volume_db
    if is_instance_valid(ambience_player):
        ambience_player.volume_db = linear_to_db(maxf(master_volume * 0.045, 0.001))
    if is_instance_valid(music_player):
        music_player.volume_db = linear_to_db(maxf(master_volume * 0.16, 0.001))

func start_menu_music() -> void:
    if not audio_output_available:
        return
    if is_instance_valid(music_player) and not music_player.playing:
        music_player.play()

func stop_menu_music() -> void:
    if is_instance_valid(music_player):
        music_player.stop()

func start_ambience() -> void:
    stop_menu_music()
    if not audio_output_available:
        return
    if is_instance_valid(ambience_player) and not ambience_player.playing:
        ambience_player.play()

func stop_ambience() -> void:
    if is_instance_valid(ambience_player):
        ambience_player.stop()

func _make_menu_theme() -> AudioStreamWAV:
    # Original, offline four-bar dusk theme: warm sustained chords, a light plucked motif, and soft bass.
    var sample_rate := 22050
    var duration := 8.0
    var sample_count := int(sample_rate * duration)
    var wave := PackedFloat32Array()
    wave.resize(sample_count)
    var chords: Array = [
        [146.83, 220.00, 293.66, 369.99],
        [110.00, 164.81, 220.00, 277.18],
        [123.47, 185.00, 246.94, 293.66],
        [98.00, 146.83, 196.00, 246.94]
    ]
    var bass_notes: Array[float] = [73.42, 55.00, 61.74, 49.00]
    var melody: Array[float] = [
        587.33, 0.0, 739.99, 0.0, 880.00, 739.99, 659.25, 0.0,
        587.33, 0.0, 493.88, 587.33, 659.25, 0.0, 739.99, 0.0,
        880.00, 0.0, 739.99, 659.25, 587.33, 0.0, 493.88, 0.0,
        440.00, 493.88, 587.33, 0.0, 659.25, 587.33, 493.88, 0.0
    ]
    var eighth_duration := 0.25
    for i in range(sample_count):
        var time := float(i) / float(sample_rate)
        var chord_index := mini(int(time / 2.0), chords.size() - 1)
        var chord: Array = chords[chord_index]
        var pad := 0.0
        for frequency in chord:
            var base_frequency := float(frequency)
            pad += sin(TAU * base_frequency * time) * 0.72
            pad += sin(TAU * base_frequency * 2.0 * time) * 0.12
        pad /= float(chord.size())
        var note_index := int(time / eighth_duration) % melody.size()
        var note_frequency := melody[note_index]
        var note_time := fmod(time, eighth_duration)
        var pluck := 0.0
        if note_frequency > 0.0:
            var pluck_envelope := minf(1.0, note_time * 70.0) * exp(-note_time * 10.0)
            pluck = sin(TAU * note_frequency * note_time) * pluck_envelope
        var beat_time := fmod(time, 0.5)
        var bass := sin(TAU * bass_notes[chord_index] * beat_time) * exp(-beat_time * 7.0)
        var swell := 0.92 + 0.08 * sin(TAU * 0.125 * time)
        wave[i] = clampf((pad * 0.34 + pluck * 0.19 + bass * 0.10) * swell, -0.8, 0.8)

    # Crossfade the loop tail into its opening so the menu theme does not click at the seam.
    var crossfade_samples := int(sample_rate * 0.12)
    var crossfade_start := sample_count - crossfade_samples
    for i in range(crossfade_start, sample_count):
        var blend := float(i - crossfade_start) / float(crossfade_samples)
        wave[i] = lerpf(wave[i], wave[i - crossfade_start], blend)

    var samples := PackedByteArray()
    samples.resize(sample_count * 2)
    for i in range(sample_count):
        samples.encode_s16(i * 2, int(wave[i] * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = sample_count
    stream.data = samples
    return stream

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
    if is_instance_valid(music_player):
        music_player.stop()
        music_player.stream = null
