class_name MagnetDrop
extends Node2D
## A rare magnet on the ground, with a blue pillar of light.

@export var icon: Sprite2D
@export var beam: Sprite2D
@export var glow: Sprite2D

var _age: float = 0.0


func setup(at: Vector2) -> void:
	position = at
	var color := Rarity.color(Rarity.Tier.RARE)
	beam.modulate = Color(color, 0.0)
	glow.modulate = color


func tick(delta: float) -> void:
	_age += delta
	icon.position.y = -14.0 + sin(_age * 3.5) * 4.0
	beam.modulate.a = minf(_age / 0.3, 1.0) * (0.75 + 0.15 * sin(_age * 5.0))
	glow.scale = Vector2.ONE * (0.95 + 0.1 * sin(_age * 5.0))
