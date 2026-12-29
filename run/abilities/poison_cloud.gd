class_name PoisonCloud
extends Ability
## Damages everything inside at a fixed interval.

const FADE_TIME := 0.5

@export var puffs: Array[Sprite2D] = []

var _effect: CloudEffect
var _age: float
var _next_tick: float


func launch(effect: CloudEffect) -> void:
	_effect = effect
	_age = 0.0
	_next_tick = 0.15
	scale = Vector2.ONE * effect.radius / 100.0
	modulate.a = 0.0


func tick(delta: float) -> bool:
	_age += delta
	modulate.a = clampf(minf(_age, _effect.duration - _age) / FADE_TIME, 0.0, 1.0)
	for i: int in puffs.size():
		puffs[i].rotation += delta * (0.5 if i % 2 == 0 else -0.4)
	if _age >= _next_tick:
		_next_tick += _effect.tick_interval
		for enemy: Enemy in run.horde.in_radius(position, _effect.radius):
			run.hit(enemy, _effect.damage)
	return _age < _effect.duration
