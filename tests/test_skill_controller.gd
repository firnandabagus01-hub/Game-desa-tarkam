extends SceneTree

const SKILL_SCRIPT = preload("res://scripts/tarkam/gameplay/skill_controller.gd")

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var skills: Variant = SKILL_SCRIPT.new()
    skills.active_skill = "roulette"
    skills.remaining_time = 0.6
    skills.elapsed_time = 0.3
    skills.cooldown_time = 1.2
    skills.ball_action_applied = true
    var opponent := Node3D.new()
    skills.opponents.append(opponent)
    skills.reset_state()
    if not skills.active_skill.is_empty() or skills.remaining_time != 0.0 or skills.elapsed_time != 0.0:
        push_error("TEST FAILED: active skill timing was not reset")
        quit(1)
        return
    if skills.cooldown_time != 0.0 or skills.ball_action_applied or not skills.opponents.is_empty():
        push_error("TEST FAILED: skill cooldown/contact/opponents were not reset")
        quit(1)
        return
    opponent.free()
    skills.free()
    print("PASS: skill controller clears active skill, cooldown, contact and opponent state.")
    quit(0)
