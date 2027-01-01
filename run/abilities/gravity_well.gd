class_name GravityWell
extends Ability
## Drags enemies to its centre and damages them when it collapses.

@export var swirl: Sprite2D

var _effect: GravityWellEffect
var _age: float


func launch(effect: GravityWellEffect) -> void:
	_effect = effect
	_age = 0.0
	swirl.scale = Vector2.ZERO


func tick(delta: float) -> bool:
	_age += delta
	swirl.rotation -= delta * 7.0
	var size := minf(_age / 0.25, 1.0) * lerpf(1.0, 0.45, _age / _effect.duration)
	swirl.scale = Vector2.ONE * size * _effect.pull_radius * 2.0 / swirl.texture.get_width()
	for enemy: Enemy in run.horde.in_radius(position, _effect.pull_radius):
		var pull := _effect.pull_speed * (1.0 - enemy.data.knockback_resistance) * delta
		enemy.position = enemy.position.move_toward(position, pull)
	if _age < _effect.duration:
		return true
	run.explode(position, _effect.blast_radius, _effect.damage, Color("b48cff"))
	if _effect.slow > 0.0:
		for enemy: Enemy in run.horde.in_radius(position, _effect.blast_radius):
			if enemy.alive:
				enemy.apply_slow(_effect.slow, _effect.slow_duration)
	return false
