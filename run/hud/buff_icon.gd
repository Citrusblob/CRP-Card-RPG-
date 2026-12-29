class_name BuffIcon
extends Control
## An active buff with its remaining time.

@onready var _icon: TextureRect = %Icon
@onready var _time: Label = %Time


func show_buff(icon: Texture2D, seconds: float) -> void:
	_icon.texture = icon
	_time.text = str(ceili(seconds))
