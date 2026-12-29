class_name AudioSettings
extends RefCounted
## Sound volume and mute. They have their own file, so the save stays untouched.

const DEFAULT_PATH := "user://settings.cfg"
const DEFAULT_VOLUME := 0.8
const SECTION := "audio"

var path: String
## From 0 to 1.
var volume: float = DEFAULT_VOLUME
var muted: bool = false


## Missing or unusable values keep their default.
func _init(settings_path: String = DEFAULT_PATH) -> void:
	path = settings_path
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return
	var saved_volume: Variant = file.get_value(SECTION, "volume", DEFAULT_VOLUME)
	if saved_volume is float or saved_volume is int:
		volume = clampf(float(saved_volume), 0.0, 1.0)
	var saved_muted: Variant = file.get_value(SECTION, "muted", false)
	if saved_muted is bool:
		muted = saved_muted


## Loads the file first, so that settings of other systems are kept.
func save() -> Error:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path):
		file.load(path)
	file.set_value(SECTION, "volume", volume)
	file.set_value(SECTION, "muted", muted)
	return file.save(path)
