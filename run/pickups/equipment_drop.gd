class_name EquipmentDrop
extends Node2D
## A found piece on the ground, with a pillar of light in the colour of its rarity.

@export var icon: Sprite2D
@export var beam: Sprite2D
@export var glow: Sprite2D

var item: EquipmentItem

var _age: float = 0.0


func setup(new_item: EquipmentItem, at: Vector2) -> void:
	item = new_item
	position = at
	icon.texture = item.data.icon
	var color := Rarity.color(item.data.rarity)
	beam.modulate = Color(color, 0.0)
	glow.modulate = color


func tick(delta: float) -> void:
	_age += delta
	icon.position.y = -14.0 + sin(_age * 3.5) * 4.0
	beam.modulate.a = minf(_age / 0.3, 1.0) * (0.75 + 0.15 * sin(_age * 5.0))
	glow.scale = Vector2.ONE * (0.95 + 0.1 * sin(_age * 5.0))
