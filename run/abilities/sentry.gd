class_name Sentry
extends Ability
## Stays put and shoots the nearest enemy until its time runs out.

const FADE_TIME := 0.3

@export var body: Sprite2D
@export var barrel: Sprite2D

var _effect: SentryEffect
var _age: float
var _next_shot: float


func launch(effect: SentryEffect) -> void:
	_effect = effect
	_age = 0.0
	_next_shot = 0.12
	modulate.a = 0.0


func tick(delta: float) -> bool:
	_age += delta
	var target := run.horde.nearest(position, _effect.range)
	if target != null:
		var aim := position.direction_to(target.position)
		barrel.rotation = aim.angle()
		body.flip_h = aim.x < 0.0
	var strength := clampf(minf(_age, _effect.duration - _age) / FADE_TIME, 0.0, 1.0)
	modulate.a = strength
	if target != null and _age >= _next_shot:
		_next_shot += maxf(_effect.fire_interval, 0.12)
		run.hit(target, _effect.damage, position.direction_to(target.position) * 30.0)
		run.fx.sparks(target.position, Color("ffd27a"), 3)
	return _age < _effect.duration
