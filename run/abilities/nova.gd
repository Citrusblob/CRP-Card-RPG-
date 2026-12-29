class_name Nova
extends Ability
## Expanding ring. Hits each enemy once, when the ring reaches it.

const FADE_TIME := 0.25

@export var ring: Sprite2D
@export var glow: Sprite2D

var _effect: NovaEffect
var _age: float
var _hits: Dictionary[int, bool] = {}
## Remembered at launch: the ring hits later, after the cast has finished.
var _from_echo: bool = false


func launch(effect: NovaEffect) -> void:
	_effect = effect
	_age = 0.0
	_hits.clear()
	_from_echo = run.casting_echo
	modulate = effect.color
	_update_look(0.0)


func tick(delta: float) -> bool:
	_age += delta
	position = run.player.position
	var progress := minf(_age / _effect.expand_time, 1.0)
	_update_look(progress)
	if _age - delta < _effect.expand_time:
		for enemy: Enemy in run.horde.in_radius(position, _effect.radius * progress):
			if not _hits.has(enemy.serial):
				_hits[enemy.serial] = true
				_affect(enemy)
	return _age < _effect.expand_time + FADE_TIME


func _affect(enemy: Enemy) -> void:
	if _effect.slow > 0.0:
		enemy.apply_slow(_effect.slow, _effect.slow_duration, _from_echo)
	var push := (enemy.position - position).normalized() * _effect.knockback
	run.hit(enemy, _effect.damage, push)


func _update_look(progress: float) -> void:
	var diameter := maxf(_effect.radius * 2.0 * progress, 1.0)
	ring.scale = Vector2.ONE * diameter / ring.texture.get_width()
	glow.scale = Vector2.ONE * diameter / glow.texture.get_width()
	modulate.a = 1.0 - clampf((_age - _effect.expand_time) / FADE_TIME, 0.0, 1.0)
