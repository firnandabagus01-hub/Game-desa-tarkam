extends RefCounted
class_name TarkamSaveManager

static func save_team(team: TeamData) -> bool:
    if team == null or team.team_name.strip_edges().is_empty():
        return false

    var directory := ProjectSettings.globalize_path("user://tarkam/teams")
    var error := DirAccess.make_dir_recursive_absolute(directory)
    if error != OK and error != ERR_ALREADY_EXISTS:
        return false

    var path := _team_path(team.team_name)
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return false

    file.store_string(JSON.stringify(team.to_dict(), "\t"))
    file.close()
    return true

static func load_team(team_name: String) -> TeamData:
    var path := _team_path(team_name)
    if not FileAccess.file_exists(path):
        return null

    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not parsed is Dictionary:
        return null
    return TeamData.from_dict(parsed)

static func _team_path(team_name: String) -> String:
    var safe_hash := str(hash(team_name.strip_edges().to_lower()))
    return "user://tarkam/teams/team_%s.json" % safe_hash
