class_name Pickup
extends Sprite2D
## A coin or an XP gem on the ground. PickupField moves and collects it.

## From this value on, the big size and tint are used.
@export var big_value: int = 5
@export var small_size: float = 17.0
@export var big_size: float = 26.0
@export var small_tint: Color = Color.WHITE
@export var big_tint: Color = Color.WHITE

var value: int = 1
var attracted: bool = false
var speed: float = 0.0


func setup(new_value: int, at: Vector2) -> void:
	value = new_value
	position = at
	attracted = false
	speed = 0.0
	var is_big := value >= big_value
	scale = Vector2.ONE * (big_size if is_big else small_size) / texture.get_width()
	self_modulate = big_tint if is_big else small_tint
	show()
