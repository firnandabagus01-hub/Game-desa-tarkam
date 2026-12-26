extends SceneTree

const PLAYER_VISUAL = preload("res://scripts/tarkam/actors/player_visual.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var visual = PLAYER_VISUAL.new()
    var skeleton := Skeleton3D.new()
    skeleton.add_bone("LeftUpLeg")
    var base_pose := Quaternion(Vector3.UP, 0.17)
    skeleton.set_bone_pose_rotation(0, base_pose)
    visual.rigged_skeleton = skeleton
    visual.rigged_bone_indices = {"LeftUpLeg": 0}

    visual.set_action_pose(5, 0.5)
    visual._set_rigged_bone_pose("leftupleg", Vector3.RIGHT, 0.7)
    var animated_pose := skeleton.get_bone_pose_rotation(0)
    if absf(absf(animated_pose.dot(base_pose)) - 1.0) < 0.0001:
        push_error("TEST FAILED: action pose did not rotate the leg")
        quit(1)
        return

    visual.set_action_pose(-1, 0.0)
    var restored_pose := skeleton.get_bone_pose_rotation(0)
    if absf(absf(restored_pose.dot(base_pose)) - 1.0) > 0.0001:
        push_error("TEST FAILED: action completion did not restore the base bone pose")
        quit(1)
        return

    var early := visual._phase_pulse(0.0, 0.0, 0.5)
    var middle := visual._phase_pulse(0.25, 0.0, 0.5)
    var late := visual._phase_pulse(0.5, 0.0, 0.5)
    var pass_contact := visual._phase_pulse_at(0.43, 0.16, 0.43, 0.82)
    var shot_contact := visual._phase_pulse_at(0.40, 0.16, 0.40, 0.82)
    var contact_before := visual._phase_pulse_at(0.30, 0.16, 0.43, 0.82)
    if absf(early) > 0.0001 or absf(middle - 1.0) > 0.0001 or absf(late) > 0.0001:
        push_error("TEST FAILED: phased kick curve has incorrect endpoints or peak")
        quit(1)
        return
    if absf(pass_contact - 1.0) > 0.0001 or absf(shot_contact - 1.0) > 0.0001 or contact_before >= pass_contact:
        push_error("TEST FAILED: kick contact peak does not align with ball impulse timing")
        quit(1)
        return

    visual.free()
    skeleton.free()
    print("PASS: action bone pose restores base rotation; phased kick curve is bounded.")
    quit(0)
