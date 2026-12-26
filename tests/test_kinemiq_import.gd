extends SceneTree

const ROOT := "res://assets/animations/kinemiq_cc0/"
const CLIPS := [
    "Idle_relaxed.glb",
    "Walk_forwards.glb",
    "Run_jog_forwards.glb",
    "Run_sprint.glb",
    "Death_fall_backwards.glb",
    "Move_get_up_from_the_ground.glb"
]

var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    print("=== KINEMIQ GLB IMPORT REGRESSION ===")
    _check_scene("KinemIQ_Mannequin.glb", true)
    for clip in CLIPS:
        _check_scene(clip, false)

    if failures == 0:
        print("PASS: KinemIQ mannequin and all six animation GLBs imported.")
        quit(0)
    else:
        push_error("FAIL: %d KinemIQ import check(s) failed." % failures)
        quit(1)

func _check_scene(filename: String, require_skeleton: bool) -> void:
    var path := ROOT + filename
    print("--- ", filename, " ---")

    var packed := load(path) as PackedScene
    if packed == null:
        _fail(filename + ": tidak dapat dimuat sebagai PackedScene")
        return

    var instance := packed.instantiate()
    if instance == null:
        _fail(filename + ": instantiate gagal")
        return

    var players: Array[AnimationPlayer] = []
    var skeletons: Array[Skeleton3D] = []
    _collect(instance, players, skeletons)

    print("AnimationPlayer: ", players.size())
    print("Skeleton3D: ", skeletons.size())

    if players.is_empty():
        _fail(filename + ": AnimationPlayer tidak ditemukan")
    else:
        var total_animations := 0
        var total_tracks := 0
        for player in players:
            for animation_name in player.get_animation_list():
                var animation := player.get_animation(animation_name)
                if animation == null:
                    continue
                total_animations += 1
                total_tracks += animation.get_track_count()
                print("  CLIP ", animation_name,
                    " tracks=", animation.get_track_count(),
                    " duration=", animation.length)

        print("Total clips: ", total_animations)
        print("Total tracks: ", total_tracks)

        if total_animations == 0:
            _fail(filename + ": tidak ada klip animasi")
        if total_tracks == 0:
            _fail(filename + ": seluruh track animasi kosong")

    if require_skeleton:
        var max_bones := 0
        for skeleton in skeletons:
            max_bones = maxi(max_bones, skeleton.get_bone_count())
        print("Maximum skeleton bones: ", max_bones)
        if max_bones < 60:
            _fail(filename + ": skeleton mannequin kurang dari 60 tulang")

    instance.free()

func _collect(node: Node, players: Array[AnimationPlayer],
        skeletons: Array[Skeleton3D]) -> void:
    if node is AnimationPlayer:
        players.append(node as AnimationPlayer)
    if node is Skeleton3D:
        skeletons.append(node as Skeleton3D)
    for child in node.get_children():
        _collect(child, players, skeletons)

func _fail(message: String) -> void:
    failures += 1
    push_error(message)
