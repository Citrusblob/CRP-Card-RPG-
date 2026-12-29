class_name Meteor
extends Ability
## Marks the ground, falls, and explodes.

const FALL_FROM := Vector2(-190.0, -430.0)

@export var marker: Sprite2D
@export var rock: Node2D

var _effect: MeteorEffect
var _delay: float
var _age: float


func launch(effect: MeteorEffect, delay: float) -> void:
	_effect = effect
	_delay = delay
	_age = 0.0
	hide()


func tick(delta: float) -> bool:
	if _delay > 0.0:
		_delay -= delta
		return true
	show()
	_age += delta
	var progress := minf(_age / _effect.fall_time, 1.0)
	marker.scale = Vector2.ONE * _effect.blast_radius * 2.0 * progress / marker.texture.get_width()
	marker.modulate.a = 0.25 + 0.5 * progress
	rock.position = FALL_FROM * (1.0 - progress)
	if progress < 1.0:
		return true
	run.explode(position, _effect.blast_radius, _effect.damage, _effect.color)
	run.equipment.on_impact(run, _effect, position)
	run.shake(_effect.shake)
	return false
