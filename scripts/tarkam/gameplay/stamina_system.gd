extends RefCounted
class_name TarkamStaminaSystem

const MAX_STAMINA := 100.0
const SPRINT_THRESHOLD := 15.0
const SPRINT_DRAIN_RATE := 15.0
const BALL_SPRINT_DRAIN_RATE := 20.0
const MOVING_RECOVERY_RATE := 4.0
const IDLE_RECOVERY_RATE := 8.0

static func can_sprint(stamina: float) -> bool:
    return clampf(stamina, 0.0, MAX_STAMINA) >= SPRINT_THRESHOLD

static func advance(
        current: float,
        delta: float,
        sprinting: bool,
        moving: bool,
        carrying_ball: bool = false
    ) -> float:
    var stamina := clampf(current, 0.0, MAX_STAMINA)
    if delta <= 0.0:
        return stamina
    if sprinting and can_sprint(stamina):
        var drain_rate := BALL_SPRINT_DRAIN_RATE if carrying_ball else SPRINT_DRAIN_RATE
        stamina -= drain_rate * delta
    elif moving:
        stamina += MOVING_RECOVERY_RATE * delta
    else:
        stamina += IDLE_RECOVERY_RATE * delta
    return clampf(stamina, 0.0, MAX_STAMINA)
