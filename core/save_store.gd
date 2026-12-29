class_name SaveStore
extends RefCounted
## Reads and writes the profile as versioned JSON.

## Raise this when the format changes, and add a step to _migrate().
const VERSION := 1
const DEFAULT_PATH := "user://save.json"

var path: String


func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path


## Writes to a temporary file first, so a crash cannot leave half a save.
func save(profile: PlayerProfile) -> Error:
	var data := profile.to_dict()
	data["version"] = VERSION
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not written:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(temporary, path)


## Returns null when there is no usable save. An unreadable file is kept as
## a .bak copy, so nothing is lost when the game saves again.
func load_profile() -> PlayerProfile:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		_back_up("it is not valid JSON")
		return null
	var data: Dictionary = json.data
	var version: Variant = data.get("version")
	if not (version is float or version is int) or int(version) < 1:
		_back_up("it has no valid version")
		return null
	if int(version) > VERSION:
		_back_up("it was made by a newer version of the game")
		return null
	return PlayerProfile.from_dict(_migrate(data, int(version)))


## Upgrades old data one version at a time, for example:
## if version == 1: data["gems"] = 0; version = 2
func _migrate(data: Dictionary, _version: int) -> Dictionary:
	return data


func _back_up(reason: String) -> void:
	push_warning("Save %s was not loaded because %s. Copied to %s.bak." % [path, reason, path])
	DirAccess.copy_absolute(path, path + ".bak")
