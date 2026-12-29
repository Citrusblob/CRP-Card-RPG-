class_name Blast
extends Ability
## The flash of an explosion. The damage is done by Run.explode().

const DURATION := 0.3

@export var ring: Sprite2D
@export var glow: Sprite2D

var _radius: float
var _age: float


func launch(radius: float, color: Color) -> void:
	_radius = radius
	_age = 0.0
	modulate = color
	_update_look()


func tick(delta: float) -> bool:
	_age += delta
	_update_look()
	return _age < DURATION


func _update_look() -> void:
	var progress := minf(_age / DURATION, 1.0)
	var diameter := _radius * 2.0 * (0.4 + 0.6 * ease(progress, 0.3))
	ring.scale = Vector2.ONE * diameter / ring.texture.get_width()
	glow.scale = Vector2.ONE * diameter * 1.2 / glow.texture.get_width()
	modulate.a = 1.0 - progress
