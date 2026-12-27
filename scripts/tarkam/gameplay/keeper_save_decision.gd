extends RefCounted

static func can_secure_at_contact(
        ball_position: Vector3,
        ball_velocity: Vector3,
        keeper_position: Vector3,
        contact_time: float,
        catch_range: float = 1.35,
        max_height: float = 1.55,
        max_speed: float = 11.5
    ) -> bool:
    var predicted_position := ball_position + ball_velocity * maxf(contact_time, 0.0)
    var hand_anchor := keeper_position + Vector3.UP * 0.8
    return (
        predicted_position.distance_to(hand_anchor) <= catch_range
        and predicted_position.y <= max_height
        and ball_velocity.length() <= max_speed
    )
