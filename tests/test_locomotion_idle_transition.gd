extends SceneTree

const PLAYER_VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const EXPECTED_IDLE_BLEND := 0.18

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
    visual.rigged_animation_player = animation_player
    visual._play_rigged_animation(PackedStringArray(["Run"]))
    assert(animation_player.current_animation == "Run",
        "Locomotion test must begin in the running clip.")

    visual._hold_rigged_idle_pose()
    assert(animation_player.current_animation == "Idle",
        "Stopping locomotion must select the authored Idle clip.")
    assert(animation_player.is_playing(),
        "Authored Idle must remain active for its transition blend.")
    assert(is_equal_approx(visual.rigged_locomotion_speed_target, 0.52),
        "Idle breathing must request a restrained playback speed.")
    assert(visual.rigged_locomotion_speed_blending,
        "Idle playback speed must transition instead of snapping.")
    visual._update_locomotion_animation_speed(0.1)
    assert(animation_player.speed_scale > 0.52 and animation_player.speed_scale < 1.0,
        "Idle playback speed must ease toward its target.")
    visual._update_locomotion_animation_speed(2.0)
    assert(is_equal_approx(animation_player.speed_scale, 0.52),
        "Idle playback speed must settle at its restrained target.")
    assert(is_equal_approx(visual.IDLE_TRANSITION_BLEND_SECONDS, EXPECTED_IDLE_BLEND),
        "Idle transition must use a non-zero 0.18 second blend.")

    visual.set_locomotion(2.0, "walk")
    assert(animation_player.current_animation == "Walk",
        "Leaving Idle must select the authored Walk clip.")
    assert(is_equal_approx(visual.rigged_locomotion_speed_target, 1.0),
        "Walk playback speed must return to its movement-relative target.")
    visual._update_locomotion_animation_speed(0.1)
    assert(animation_player.speed_scale > 0.52 and animation_player.speed_scale < 1.0,
        "Walk playback speed must ease up from the restrained Idle rate.")

    visual.set_action_pose(4, 0.3)
    assert(not visual.rigged_locomotion_speed_blending,
        "Locomotion speed blending must stop while a football action owns the pose.")

    visual.queue_free()
    print("SMOOTH AUTHORED IDLE AND LOCOMOTION SPEED TRANSITIONS PASS")
    quit(0)
