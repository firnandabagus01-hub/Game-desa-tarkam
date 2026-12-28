extends SceneTree

const PLAYER_VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const EXPECTED_IDLE_BLEND := 0.18

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("LOCOMOTION TRANSITION TEST FAILED: " + message)
    quit(1)
    return false

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var visual = PLAYER_VISUAL_SCRIPT.new()
    root.add_child(visual)

    var animation_player := AnimationPlayer.new()
    visual.add_child(animation_player)
    var library := AnimationLibrary.new()
    for clip_name in ["Idle", "Walk", "Run"]:
        var clip := Animation.new()
        clip.length = 1.0
        clip.loop_mode = Animation.LOOP_LINEAR
        library.add_animation(clip_name, clip)
    animation_player.add_animation_library("", library)

    visual.rigged_model_active = true
    visual.movement_backward = false
    visual.movement_has_ball = false
    visual.rigged_animation_player = animation_player
    visual._play_rigged_animation(PackedStringArray(["Run"]))
    if not _expect(animation_player.current_animation == "Run",
            "Locomotion test must begin in the running clip."):
        return

    visual._hold_rigged_idle_pose()
    if not _expect(animation_player.current_animation == "Idle" and animation_player.is_playing(),
            "Stopping locomotion must play the authored Idle clip with a transition."):
        return
    if not _expect(is_equal_approx(visual.rigged_locomotion_speed_target, 0.52)
            and visual.rigged_locomotion_speed_blending,
            "Idle must request a restrained playback speed through smoothing."):
        return
    visual._update_locomotion_animation_speed(0.1)
    if not _expect(animation_player.speed_scale > 0.52 and animation_player.speed_scale < 1.0,
            "Idle playback speed must ease toward its target."):
        return
    visual._update_locomotion_animation_speed(2.0)
    if not _expect(absf(animation_player.speed_scale - 0.52) < 0.0001,
            "Idle playback speed must settle at its restrained target."):
        return
    if not _expect(is_equal_approx(visual.IDLE_TRANSITION_BLEND_SECONDS, EXPECTED_IDLE_BLEND),
            "Idle transition must use a non-zero 0.18 second blend."):
        return

    visual.set_locomotion(2.0, "walk")
    if not _expect(animation_player.current_animation == "Walk",
            "Leaving Idle must select Walk; current=" + animation_player.current_animation + " tracked=" + visual.rigged_animation_name + " available=" + str(animation_player.get_animation_list())):
        return
    if not _expect(is_equal_approx(visual.rigged_locomotion_speed_target, 1.0),
            "Walk playback speed must return to its movement-relative target."):
        return
    visual._update_locomotion_animation_speed(0.1)
    if not _expect(animation_player.speed_scale > 0.52 and animation_player.speed_scale < 1.0,
            "Walk playback speed must ease up from the restrained Idle rate."):
        return

    visual.set_action_pose(4, 0.3)
    if not _expect(not visual.rigged_locomotion_speed_blending,
            "Locomotion speed blending must stop while a football action owns the pose."):
        return

    visual.queue_free()
    print("SMOOTH AUTHORED IDLE AND LOCOMOTION SPEED TRANSITIONS PASS")
    quit(0)
