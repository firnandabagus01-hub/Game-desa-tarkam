extends Resource
class_name TeamData

@export var team_name: String = "Tim Baru"
@export var primary_color: Color = Color(0.08, 0.28, 0.92)
@export var secondary_color: Color = Color.WHITE
@export var emblem_id: String = "default"
@export var formation_id: String = "1-2-1"
@export var players: Array[PlayerProfile] = []

func to_dict() -> Dictionary:
    var player_data: Array[Dictionary] = []
    for player in players:
        if player != null:
            player_data.append(player.to_dict())

    return {
        "team_name": team_name,
        "primary_color": primary_color.to_html(true),
        "secondary_color": secondary_color.to_html(true),
        "emblem_id": emblem_id,
        "formation_id": formation_id,
        "players": player_data
    }

static func from_dict(data: Dictionary) -> TeamData:
    var team := TeamData.new()
    team.team_name = str(data.get("team_name", "Tim Baru"))
    team.primary_color = Color.from_string(
        str(data.get("primary_color", "#1748e8")),
        Color.BLUE
    )
    team.secondary_color = Color.from_string(
        str(data.get("secondary_color", "#ffffff")),
        Color.WHITE
    )
    team.emblem_id = str(data.get("emblem_id", "default"))
    team.formation_id = str(data.get("formation_id", "1-2-1"))
    if not ["1-2-1", "1-1-2", "1-3"].has(team.formation_id):
        team.formation_id = "1-2-1"

    for item in data.get("players", []):
        if item is Dictionary:
            team.players.append(PlayerProfile.from_dict(item))

    return team
