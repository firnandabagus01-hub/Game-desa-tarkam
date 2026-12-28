extends RefCounted
class_name TarkamTeamFactory

const PLAYER_SCRIPT = preload("res://scripts/tarkam/actors/player_controller.gd")

static func create_default_team(team_name: String, tint: Color) -> TeamData:
    var team := TeamData.new()
    team.team_name = team_name
    team.primary_color = tint

    var default_names := [
        "Kiper", "Pemain 2", "Pemain 3", "Pemain 4", "Pemain 5"
    ]
    for i in range(5):
        var profile := PlayerProfile.new()
        profile.player_name = default_names[i]
        profile.jersey_number = i + 1
        profile.position_name = ["GK", "DF", "MF", "FW", "FW"][i]
        profile.age_group = [PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN, PlayerProfile.AgeGroup.CHILD, PlayerProfile.AgeGroup.TEEN, PlayerProfile.AgeGroup.CHILD][i]
        profile.skin_tone = [1, 2, 1, 0, 2][i]
        profile.hair_style = [0, 1, 2, 0, 1][i]
        profile.body_variant = 0
        profile.face_variant = i
        team.players.append(profile)

    return team

static func spawn_team(parent: Node3D, team: TeamData,
        positions: Array[Vector3]) -> Array[CharacterBody3D]:
    var spawned: Array[CharacterBody3D] = []
    if parent == null or team == null:
        return spawned

    for i in range(mini(team.players.size(), 5)):
        var profile := team.players[i]
        var actor := CharacterBody3D.new()
        actor.set_script(PLAYER_SCRIPT)
        actor.set("profile", profile)
        actor.set("shirt_color", team.primary_color)
        actor.set("age_group", int(profile.age_group))
        actor.set("player_name", profile.player_name)

        if i < positions.size():
            actor.position = positions[i]

        parent.add_child(actor)
        spawned.append(actor)

    return spawned
