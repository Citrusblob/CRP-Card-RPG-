class_name Coin
extends Sprite2D
## A coin on the ground. CoinField moves and collects it.

const BIG_VALUE := 5

var value: int = 1
var attracted: bool = false
var speed: float = 0.0


func setup(new_value: int, at: Vector2) -> void:
	position = at
	attracted = false
	speed = 0.0
	set_value(new_value)
	show()


func set_value(new_value: int) -> void:
	value = new_value
	var size := 26.0 if value >= BIG_VALUE else 17.0
	scale = Vector2.ONE * size / texture.get_width()
