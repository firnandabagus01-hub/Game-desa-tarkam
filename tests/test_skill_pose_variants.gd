extends SceneTree

const VISUAL_SCRIPT = preload("res://scripts/tarkam/actors/player_visual.gd")
const DRIVER_SCRIPT = preload("res://scripts/tarkam/actors/animation_driver.gd")
const SKILL_IDS := [
    "step_over", "body_feint", "roulette", "elastico", "rainbow_flick",
    "heel_flick", "nutmeg", "bicycle_kick", "power_shot"
]
const BONE_NAMES := [
    "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg",
    "LeftFoot", "RightFoot", "LeftUpperArm", "RightUpperArm", "Spine", "Chest"
]

func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("SKILL POSE TEST FAILED: " + message)
    quit(1)
    return false

func _signature(visual: TarkamPlayerVisual) -> PackedFloat32Array:
    var result := PackedFloat32Array()
    for bone_name in BONE_NAMES:
        var bone_index := visual.rigged_skeleton.find_bone(bone_name)
        if bone_index < 0:
            continue
        var rotation := visual.rigged_skeleton.get_bone_pose_rotation(bone_index).get_euler()
        result.append(rotation.x)
        result.append(rotation.y)
        result.append(rotation.z)
    return result

func _initialize() -> void:
    call_deferred("_run_test")

func _run_test() -> void:
    var visual: TarkamPlayerVisual = VISUAL_SCRIPT.new()
    visual.set_appearance(2, Color("#1650dc"), Color("#263445"), 1, 0, 0, 0)
    root.add_child(visual)
    await process_frame
    await process_frame
    await process_frame
    if not _expect(visual.rigged_model_active and visual.rigged_skeleton != null, "Quaternius target visual must be ready."):
        return

    var signatures: Array[PackedFloat32Array] = []
    var driver: TarkamAnimationDriver = DRIVER_SCRIPT.new()
    root.add_child(driver)
    driver.set_process(false) # Advance the action clock only through explicit test deltas.
    driver.set_visual(visual)
    driver.play_skill("unknown_skill", 0.5)
    if not _expect(driver.motion == DRIVER_SCRIPT.Motion.IDLE and driver.action_contact_time == -1.0,
            "Unknown skill IDs must not silently trigger Step Over or any skill action."):
        return
    driver.play_skill("  STEP OVER  ", 0.5)
    if not _expect(driver.motion == DRIVER_SCRIPT.Motion.SKILL and driver.skill_variant == 0,
            "Skill IDs must accept case and surrounding whitespace consistently."):
        return
    driver.reset_motion()
    for variant in range(9):
        visual.set_action_pose(-1, 0.0)
        await process_frame
        driver.play_skill(SKILL_IDS[variant], 0.5)
        driver._process(0.25)
        await process_frame
        if not _expect(visual.action_pose_id == 8 and visual.skill_variant == variant,
                "Live animation driver must dispatch skill %s to its matching visual pose." % SKILL_IDS[variant]):
            return
        if not _expect(visual.action_blend > 0.45 and visual.action_blend < 0.55,
                "Skill %s must receive normalized action progress from the driver." % SKILL_IDS[variant]):
            return
        var signature := _signature(visual)
        if not _expect(signature.size() == BONE_NAMES.size() * 3, "All humanoid pose bones must be available."):
            return
        for previous in signatures:
            var squared_distance := 0.0
            for index in range(signature.size()):
                squared_distance += pow(signature[index] - previous[index], 2.0)
            if not _expect(squared_distance > 0.0025, "Skill variant %d must have a distinct body pose." % variant):
                return
        signatures.append(signature)

        # Advance the same live action into late follow-through, then let it
        # finish. The visual must keep its selected variant and normalized
        # progress before returning to the normal locomotion state.
        driver._process(0.11)
        if not _expect(visual.action_pose_id == 8 and visual.skill_variant == variant
                and visual.action_blend > 0.68 and visual.action_blend < 0.76,
                "Skill %s must advance to its follow-through phase." % SKILL_IDS[variant]):
            return
        driver._process(0.15)
        if not _expect(visual.action_pose_id == -1,
                "Skill %s must release its action pose after completion." % SKILL_IDS[variant]):
            return

    driver.free()
    visual.queue_free()
    await process_frame
    print("NINE FOOTBALL SKILL POSES PASS")
    quit(0)
