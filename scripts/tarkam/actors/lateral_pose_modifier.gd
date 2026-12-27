extends SkeletonModifier3D
class_name TarkamLateralPoseModifier

var target_skeleton: Skeleton3D
var lateral_amount := 0.0
var locomotion_weight := 0.0
var target_bones: Dictionary = {}
var foot_bones: Dictionary = {}
var gait_phase := 0.0
var left_foot_anchor_world := Vector3.ZERO
var right_foot_anchor_world := Vector3.ZERO
var left_foot_anchor_local := Vector3.ZERO
var right_foot_anchor_local := Vector3.ZERO
var left_foot_locked := false
var right_foot_locked := false
var sprinting := false
var run_style := 0
var carrying_ball := false
var turn_amount := 0.0
var smoothed_gaze_yaw := 0.0
var smoothed_gaze_pitch := 0.0

func configure(target: Skeleton3D) -> void:
    target_skeleton = target
    target_bones.clear()
    if target_skeleton == null:
        return
    for bone_name in ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "Spine", "UpperChest", "Neck", "Head"]:
        target_bones[bone_name] = target_skeleton.find_bone(bone_name)
    foot_bones = {
        "left_upper": target_skeleton.find_bone("LeftUpperLeg"),
        "left_lower": target_skeleton.find_bone("LeftLowerLeg"),
        "left_foot": target_skeleton.find_bone("LeftFoot"),
        "right_upper": target_skeleton.find_bone("RightUpperLeg"),
        "right_lower": target_skeleton.find_bone("RightLowerLeg"),
        "right_foot": target_skeleton.find_bone("RightFoot")
    }
    left_foot_locked = false
    right_foot_locked = false

func set_motion_context(
        lateral: float, weight: float, phase: float = 0.0,
        is_sprinting: bool = false, style_index: int = 0,
        has_ball: bool = false, turn: float = 0.0
    ) -> void:
    lateral_amount = clampf(lateral, -1.0, 1.0)
    locomotion_weight = clampf(weight, 0.0, 1.0)
    gait_phase = fposmod(phase, 1.0)
    sprinting = is_sprinting
    run_style = posmod(style_index, 6)
    carrying_ball = has_ball
    turn_amount = clampf(turn, -1.0, 1.0)
    if locomotion_weight <= 0.02:
        left_foot_locked = false
        right_foot_locked = false

static func clamp_two_bone_target(hip: Vector3, ankle_target: Vector3, upper_length: float, lower_length: float) -> Vector3:
    var offset := ankle_target - hip
    var distance := offset.length()
    if distance <= 0.0001 or upper_length <= 0.0001 or lower_length <= 0.0001:
        return hip
    var minimum_distance := absf(upper_length - lower_length) + 0.001
    var maximum_distance := maxf(minimum_distance, upper_length + lower_length - 0.001)
    return hip + offset / distance * clampf(distance, minimum_distance, maximum_distance)

static func solve_two_bone_knee(hip: Vector3, current_knee: Vector3, ankle_target: Vector3, upper_length: float, lower_length: float) -> Vector3:
    var to_target := ankle_target - hip
    var raw_distance := to_target.length()
    if raw_distance <= 0.0001 or upper_length <= 0.0001 or lower_length <= 0.0001:
        return current_knee
    var minimum_distance := absf(upper_length - lower_length) + 0.001
    var maximum_distance := maxf(minimum_distance, upper_length + lower_length - 0.001)
    var distance := clampf(raw_distance, minimum_distance, maximum_distance)
    var direction := to_target / raw_distance
    var knee_offset := current_knee - hip
    var pole := knee_offset - direction * knee_offset.dot(direction)
    if pole.length_squared() <= 0.000001:
        pole = direction.cross(Vector3.RIGHT)
        if pole.length_squared() <= 0.000001:
            pole = direction.cross(Vector3.FORWARD)
    pole = pole.normalized()
    var along := (upper_length * upper_length - lower_length * lower_length + distance * distance) / (2.0 * distance)
    var height := sqrt(maxf(0.0, upper_length * upper_length - along * along))
    return hip + direction * along + pole * height

func _process_modification() -> void:
    if target_skeleton == null:
        return
    var lateral_pose := lateral_amount * locomotion_weight
    if locomotion_weight > 0.02:
        _apply_bone_offset("LeftUpperLeg", Vector3.BACK, -lateral_pose * 0.12)
        _apply_bone_offset("RightUpperLeg", Vector3.BACK, lateral_pose * 0.12)
        _apply_bone_offset("LeftLowerLeg", Vector3.RIGHT, absf(lateral_pose) * 0.05)
        _apply_bone_offset("RightLowerLeg", Vector3.RIGHT, absf(lateral_pose) * 0.05)
        _apply_bone_offset("LeftUpperArm", Vector3.BACK, lateral_pose * 0.06)
        _apply_bone_offset("RightUpperArm", Vector3.BACK, -lateral_pose * 0.06)
        _apply_bone_offset("Spine", Vector3.UP, lateral_pose * 0.055)
        if sprinting:
            _apply_sprint_personality()
        if carrying_ball:
            _apply_ball_carry_pose()
        if absf(turn_amount) > 0.04:
            _apply_turn_pose()
    _apply_head_tracking(lateral_pose)
    if locomotion_weight > 0.02 and not sprinting:
        # Authored run/sprint cycles already contain fast foot flight and
        # contact timing. Locking a foot across a sprint half-cycle can pull
        # the knee into an unnatural arc on short youth rigs.
        _update_foot_lock("left", gait_phase < 0.5)
        _update_foot_lock("right", gait_phase >= 0.5)
    elif sprinting:
        left_foot_locked = false
        right_foot_locked = false

func _apply_sprint_personality() -> void:
    # Four lightweight, post-retarget sprint personalities. These offsets are
    # applied after the shared CC0 locomotion clip, so one base cycle can read
    # differently across the roster without changing gameplay movement.
    var phase_angle := gait_phase * TAU
    var alternating := sin(phase_angle)
    match run_style:
        0: # Balanced footballer: compact, natural arm pump.
            _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -0.16 + alternating * 0.10)
            _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -0.16 - alternating * 0.10)
            _apply_bone_offset("Spine", Vector3.RIGHT, -0.045)
        1: # Power runner: stronger forward drive and shoulder counter-swing.
            _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -0.28 + alternating * 0.20)
            _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -0.28 - alternating * 0.20)
            _apply_bone_offset("Spine", Vector3.RIGHT, -0.10)
            _apply_bone_offset("UpperChest", Vector3.RIGHT, -0.035)
        2: # Agile runner: elbows tucked and quicker, narrower arm carriage.
            _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -0.38 + alternating * 0.08)
            _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -0.38 - alternating * 0.08)
            _apply_bone_offset("LeftLowerArm", Vector3.RIGHT, -0.42)
            _apply_bone_offset("RightLowerArm", Vector3.RIGHT, -0.42)
            _apply_bone_offset("Spine", Vector3.RIGHT, -0.065)
        3: # Ninja / Naruto-inspired sprint: chest low, both arms swept back.
            _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -1.02)
            _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -1.02)
            _apply_bone_offset("LeftLowerArm", Vector3.RIGHT, -0.20)
            _apply_bone_offset("RightLowerArm", Vector3.RIGHT, -0.20)
            _apply_bone_offset("Spine", Vector3.RIGHT, -0.20)
            _apply_bone_offset("UpperChest", Vector3.RIGHT, -0.08)
            _apply_bone_offset("Head", Vector3.RIGHT, 0.08)
        4: # Long-stride runner: broad arm drive and longer hip extension.
            _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -0.22 + alternating * 0.26)
            _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -0.22 - alternating * 0.26)
            _apply_bone_offset("LeftUpperLeg", Vector3.RIGHT, -0.10 - alternating * 0.12)
            _apply_bone_offset("RightUpperLeg", Vector3.RIGHT, -0.10 + alternating * 0.12)
            _apply_bone_offset("Spine", Vector3.RIGHT, -0.025)
        5: # High-knee runner: upright chest, stronger knee lift and compact arms.
            _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -0.46 + alternating * 0.16)
            _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -0.46 - alternating * 0.16)
            _apply_bone_offset("LeftLowerArm", Vector3.RIGHT, -0.30)
            _apply_bone_offset("RightLowerArm", Vector3.RIGHT, -0.30)
            _apply_bone_offset("LeftUpperLeg", Vector3.RIGHT, -0.16 - alternating * 0.18)
            _apply_bone_offset("RightUpperLeg", Vector3.RIGHT, -0.16 + alternating * 0.18)
            _apply_bone_offset("Spine", Vector3.RIGHT, -0.04)


func _apply_ball_carry_pose() -> void:
    # A restrained forward focus and compact arm carriage distinguish close
    # control without moving the root or interfering with ball physics.
    var phase_angle := gait_phase * TAU
    var alternating := sin(phase_angle)
    _apply_bone_offset("Spine", Vector3.RIGHT, -0.055)
    _apply_bone_offset("Head", Vector3.RIGHT, 0.035)
    _apply_bone_offset("LeftUpperArm", Vector3.RIGHT, -0.10 + alternating * 0.07)
    _apply_bone_offset("RightUpperArm", Vector3.RIGHT, -0.10 - alternating * 0.07)
    _apply_bone_offset("LeftLowerArm", Vector3.RIGHT, -0.12)
    _apply_bone_offset("RightLowerArm", Vector3.RIGHT, -0.12)


func _apply_turn_pose() -> void:
    # Counter-lean the torso and arms into directional changes. This is a
    # visual-only overlay; root motion, steering and foot-contact timing stay intact.
    var turn := turn_amount * locomotion_weight
    _apply_bone_offset("Spine", Vector3.FORWARD, -turn * 0.075)
    _apply_bone_offset("UpperChest", Vector3.FORWARD, -turn * 0.11)
    _apply_bone_offset("Head", Vector3.FORWARD, turn * 0.035)
    _apply_bone_offset("LeftUpperArm", Vector3.UP, turn * 0.055)
    _apply_bone_offset("RightUpperArm", Vector3.UP, -turn * 0.055)

func _apply_head_tracking(lateral_pose: float) -> void:
    # Smooth small gaze changes across modifier ticks so lateral movement,
    # turns and ball focus do not cause abrupt head snaps.
    var target_yaw := clampf(lateral_pose * 0.12 + turn_amount * locomotion_weight * 0.06, -0.16, 0.16)
    var target_pitch := -0.075 if carrying_ball else 0.0
    smoothed_gaze_yaw = lerpf(smoothed_gaze_yaw, target_yaw, 0.22)
    smoothed_gaze_pitch = lerpf(smoothed_gaze_pitch, target_pitch, 0.22)
    _apply_bone_offset("Neck", Vector3.UP, smoothed_gaze_yaw * 0.28)
    _apply_bone_offset("Head", Vector3.UP, smoothed_gaze_yaw * 0.72)
    _apply_bone_offset("Head", Vector3.RIGHT, smoothed_gaze_pitch)


func _update_foot_lock(side: String, should_lock: bool) -> void:
    var locked_key := side + "_foot_locked"
    var anchor_key := side + "_foot_anchor_world"
    var local_anchor_key := side + "_foot_anchor_local"
    var upper_index := int(foot_bones.get(side + "_upper", -1))
    var lower_index := int(foot_bones.get(side + "_lower", -1))
    var foot_index := int(foot_bones.get(side + "_foot", -1))
    if upper_index < 0 or lower_index < 0 or foot_index < 0:
        return
    if not should_lock:
        set(locked_key, false)
        return
    var foot_pose := target_skeleton.get_bone_global_pose(foot_index)
    if not bool(get(locked_key)):
        set(local_anchor_key, foot_pose.origin)
        set(anchor_key, target_skeleton.global_transform * foot_pose.origin)
        set(locked_key, true)
    else:
        # The stance anchor must travel with the player root. A fixed world-space
        # anchor makes IK stretch the leg behind a moving character indefinitely.
        var local_anchor: Vector3 = get(local_anchor_key)
        set(anchor_key, target_skeleton.global_transform * local_anchor)
    _apply_two_bone_foot_ik(side, get(anchor_key))

func _apply_two_bone_foot_ik(side: String, anchor_world: Vector3) -> void:
    var upper_index := int(foot_bones[side + "_upper"])
    var lower_index := int(foot_bones[side + "_lower"])
    var foot_index := int(foot_bones[side + "_foot"])
    var upper_pose := target_skeleton.get_bone_global_pose(upper_index)
    var lower_pose := target_skeleton.get_bone_global_pose(lower_index)
    var foot_pose := target_skeleton.get_bone_global_pose(foot_index)
    var hip := upper_pose.origin
    var knee := lower_pose.origin
    var ankle := foot_pose.origin
    var requested_target := target_skeleton.global_transform.affine_inverse() * anchor_world
    var upper_length := hip.distance_to(knee)
    var lower_length := knee.distance_to(ankle)
    var target := clamp_two_bone_target(hip, requested_target, upper_length, lower_length)
    var knee_target := solve_two_bone_knee(hip, knee, target, upper_length, lower_length)
    var upper_delta := Quaternion(knee - hip, knee_target - hip)
    target_skeleton.set_bone_global_pose(upper_index, Transform3D(Basis(upper_delta) * upper_pose.basis, hip))
    lower_pose = target_skeleton.get_bone_global_pose(lower_index)
    foot_pose = target_skeleton.get_bone_global_pose(foot_index)
    var current_lower := foot_pose.origin - lower_pose.origin
    var target_lower := target - lower_pose.origin
    if current_lower.length_squared() <= 0.000001 or target_lower.length_squared() <= 0.000001:
        return
    var lower_delta := Quaternion(current_lower, target_lower)
    target_skeleton.set_bone_global_pose(lower_index, Transform3D(Basis(lower_delta) * lower_pose.basis, lower_pose.origin))

func _apply_bone_offset(bone_name: String, axis: Vector3, angle: float) -> void:
    var bone_index := int(target_bones.get(bone_name, -1))
    if bone_index < 0:
        return
    var base_pose := target_skeleton.get_bone_pose_rotation(bone_index)
    target_skeleton.set_bone_pose_rotation(
        bone_index,
        base_pose * Quaternion(axis.normalized(), angle)
    )
