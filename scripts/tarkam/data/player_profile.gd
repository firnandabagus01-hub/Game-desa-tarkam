extends Resource
class_name PlayerProfile

enum AgeGroup { CHILD, TEEN, ADULT }

@export var player_name: String = "Pemain Baru"
@export_range(0, 2) var age_group: int = AgeGroup.CHILD
@export_range(1, 99) var jersey_number: int = 10
@export_enum("GK", "DF", "MF", "FW") var position_name: String = "MF"
@export_range(0, 3) var skin_tone: int = 1
@export_range(0, 2) var hair_style: int = 0
@export_enum("Laki-laki", "Perempuan") var body_variant: int = 0
@export_range(0, 5) var face_variant: int = 0
@export var skill_ids: PackedStringArray = []

func height_scale() -> float:
    match age_group:
        AgeGroup.CHILD:
            return 0.78
        AgeGroup.TEEN:
            return 0.91
        _:
            return 1.0

func to_dict() -> Dictionary:
    return {
        "player_name": player_name,
        "age_group": int(age_group),
        "jersey_number": jersey_number,
        "position_name": position_name,
        "skin_tone": skin_tone,
        "hair_style": hair_style,
        "body_variant": body_variant,
        "face_variant": face_variant,
        "skill_ids": Array(skill_ids)
    }

static func from_dict(data: Dictionary) -> PlayerProfile:
    var profile := PlayerProfile.new()
    profile.player_name = str(data.get("player_name", "Pemain Baru"))
    profile.age_group = clampi(int(data.get("age_group", AgeGroup.ADULT)), AgeGroup.CHILD, AgeGroup.ADULT)
    profile.jersey_number = clampi(int(data.get("jersey_number", 10)), 1, 99)
    profile.position_name = str(data.get("position_name", "MF"))
    if not ["GK", "DF", "MF", "FW"].has(profile.position_name):
        profile.position_name = "MF"
    profile.skin_tone = clampi(int(data.get("skin_tone", 1)), 0, 3)
    profile.hair_style = clampi(int(data.get("hair_style", 0)), 0, 2)
    profile.body_variant = clampi(int(data.get("body_variant", 0)), 0, 1)
    profile.face_variant = clampi(int(data.get("face_variant", 0)), 0, 5)
    profile.skill_ids = PackedStringArray(data.get("skill_ids", []))
    return profile
