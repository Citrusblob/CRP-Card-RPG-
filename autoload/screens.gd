extends CanvasLayer
## Autoload. Switches between full-screen scenes with a short fade.

const MAIN_MENU := "res://screens/main_menu.tscn"
const RUN := "res://run/run.tscn"
const RESULTS := "res://screens/results.tscn"
const SHOP := "res://screens/shop.tscn"
const DECK_EDITOR := "res://screens/deck_editor.tscn"
const EQUIPMENT := "res://screens/equipment.tscn"

const FADE_TIME := 0.16

@export var fade: ColorRect

var _is_switching: bool = false


func go_to(path: String) -> void:
	if _is_switching:
		return
	_is_switching = true
	fade.show()
	await create_tween().tween_property(fade, "color:a", 1.0, FADE_TIME).finished
	get_tree().paused = false
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Could not open %s: %s" % [path, error_string(error)])
	await create_tween().tween_property(fade, "color:a", 0.0, FADE_TIME).finished
	fade.hide()
	_is_switching = false
