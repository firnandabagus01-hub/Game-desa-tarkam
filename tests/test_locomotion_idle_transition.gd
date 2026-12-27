extends SceneTree

const PLAYER_VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const EXPECTED_IDLE_BLEND := 0.18

func _initialize() -> void:
    var visual = PLAYER_VISUAL_SCRIPT.new()
    root.add_child(visual)

    var animation_player := AnimationPlayer.new()
    visual.add_child(animation_player)
    var library := AnimationLibrary.new()
    library.add_animation("Idle", Animation.new())
    library.add_animation("Walk", Animation.new())
    library.add_animation("Run", Animation.new())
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
    assert(is_equal_approx(animation_player.speed_scale, 0.52),
        "Idle breathing playback speed must remain restrained.")
    assert(is_equal_approx(visual.IDLE_TRANSITION_BLEND_SECONDS, EXPECTED_IDLE_BLEND),
        "Idle transition must use a non-zero 0.18 second blend.")

    visual.queue_free()
    print("SMOOTH AUTHORED IDLE TRANSITION PASS")
    quit(0)
