class_name VolumeControl
extends HBoxContainer
## Mute button and volume slider. Works in any screen without further setup.

@export var on_icon: Texture2D
@export var off_icon: Texture2D

@onready var _mute_button: Button = %MuteButton
@onready var _slider: HSlider = %Slider
@onready var _percent: Label = %Percent


func _ready() -> void:
	_refresh()
	_slider.value_changed.connect(_on_slider_changed)
	_mute_button.pressed.connect(_on_mute_pressed)


func _on_slider_changed(value: float) -> void:
	Sfx.set_volume(value)
	if Sfx.settings.muted:
		Sfx.set_muted(false)
	Sfx.play(&"ui_click")
	_refresh()


func _on_mute_pressed() -> void:
	Sfx.set_muted(not Sfx.settings.muted)
	Sfx.play(&"ui_click")
	_refresh()


func _refresh() -> void:
	var muted := Sfx.settings.muted
	_slider.set_value_no_signal(Sfx.settings.volume)
	_slider.modulate.a = 0.45 if muted else 1.0
	_mute_button.icon = off_icon if muted else on_icon
	_mute_button.tooltip_text = "Turn sound on" if muted else "Turn sound off"
	_percent.text = "Off" if muted else "%d%%" % roundi(Sfx.settings.volume * 100.0)
