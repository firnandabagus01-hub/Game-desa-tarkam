extends Resource
class_name MatchConfig

@export_range(1, 10) var players_per_team: int = 5
@export_range(1, 30) var half_minutes: int = 5
@export_range(1, 3) var difficulty: int = 2
@export var offline_mode: bool = true
@export var enable_skill_moves: bool = true
@export var enable_street_rules: bool = true
