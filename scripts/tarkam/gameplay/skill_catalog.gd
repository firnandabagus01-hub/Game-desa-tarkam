extends RefCounted
class_name TarkamSkillCatalog

const SKILLS := [
    {"id": "step_over", "name": "Step Over", "category": "dribble", "difficulty": 1},
    {"id": "body_feint", "name": "Body Feint", "category": "dribble", "difficulty": 1},
    {"id": "roulette", "name": "Roulette", "category": "dribble", "difficulty": 2},
    {"id": "elastico", "name": "Elastico", "category": "dribble", "difficulty": 3},
    {"id": "rainbow_flick", "name": "Rainbow Flick", "category": "air", "difficulty": 3},
    {"id": "heel_flick", "name": "Heel Flick", "category": "air", "difficulty": 2},
    {"id": "nutmeg", "name": "Nutmeg", "category": "dribble", "difficulty": 2},
    {"id": "bicycle_kick", "name": "Bicycle Kick", "category": "shot", "difficulty": 4},
    {"id": "power_shot", "name": "Power Shot", "category": "shot", "difficulty": 2}
]

static func all_skills() -> Array:
    return SKILLS.duplicate(true)

static func find_skill(skill_id: String) -> Dictionary:
    for skill in SKILLS:
        if skill["id"] == skill_id:
            return skill.duplicate(true)
    return {}

static func is_valid_skill(skill_id: String) -> bool:
    return not find_skill(skill_id).is_empty()
