extends RefCounted
class_name TarkamSaveManager

static func save_team(team: TeamData) -> bool:
    if team == null or team.team_name.strip_edges().is_empty():
        return false

    var directory := ProjectSettings.globalize_path("user://tarkam/teams")
    var error := DirAccess.make_dir_recursive_absolute(directory)
    if error != OK and error != ERR_ALREADY_EXISTS:
        return false

    var serialized := JSON.stringify(team.to_dict(), "\t")
    var named_file := FileAccess.open(_team_path(team.team_name), FileAccess.WRITE)
    if named_file == null:
        return false
    named_file.store_string(serialized)
    named_file.close()

    var active_file := FileAccess.open("user://tarkam/teams/active_team.json", FileAccess.WRITE)
    if active_file == null:
        return false
    active_file.store_string(serialized)
    active_file.close()
    return true

static func load_team(team_name: String) -> TeamData:
    # A named lookup must never return a different team's active save.
    if team_name.strip_edges().is_empty():
        return load_active_team()

    var path := _team_path(team_name)
    if not FileAccess.file_exists(path):
        return null

    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not parsed is Dictionary:
        return null
    var team := TeamData.from_dict(parsed)
    if team == null:
        return null
    # Guard against a hash collision or stale/misnamed file.
    if team.team_name.strip_edges().to_lower() != team_name.strip_edges().to_lower():
        push_warning("TARKAM SORE: nama tim pada file simpan tidak cocok.")
        return null
    return team

static func load_active_team() -> TeamData:
    var active_path := "user://tarkam/teams/active_team.json"
    if not FileAccess.file_exists(active_path):
        return null
    var active_data = JSON.parse_string(FileAccess.get_file_as_string(active_path))
    if not active_data is Dictionary:
        return null
    return TeamData.from_dict(active_data)

static func _team_path(team_name: String) -> String:
    var safe_hash := str(hash(team_name.strip_edges().to_lower()))
    return "user://tarkam/teams/team_%s.json" % safe_hash
