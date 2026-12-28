extends SceneTree

const DECISION = preload("res://scripts/tarkam/gameplay/keeper_save_decision.gd")

func _initialize() -> void:
    var keeper := Vector3(0.0, 0.08, 0.0)
    if not DECISION.can_secure_at_contact(Vector3(0.0, 0.9, 1.0), Vector3(0.0, 0.0, -1.0), keeper, 0.15):
        push_error("TEST FAILED: a reachable low-speed ball inside the hand window was not catchable")
        quit(1)
        return
    if DECISION.can_secure_at_contact(Vector3(0.0, 1.8, 1.0), Vector3.ZERO, keeper, 0.0):
        push_error("TEST FAILED: a ball above the keeper's secure height was incorrectly catchable")
        quit(1)
        return
    if DECISION.can_secure_at_contact(Vector3(0.0, 0.9, 2.4), Vector3.ZERO, keeper, 0.0):
        push_error("TEST FAILED: a ball outside the keeper's reach was incorrectly catchable")
        quit(1)
        return
    if DECISION.can_secure_at_contact(Vector3(0.0, 0.9, 1.0), Vector3(0.0, 0.0, -13.0), keeper, 0.0):
        push_error("TEST FAILED: a high-speed shot was incorrectly treated as a secure catch")
        quit(1)
        return
    print("PASS: goalkeeper catch decisions account for predicted contact position, reach, height and ball speed.")
    quit(0)
