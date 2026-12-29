class_name Mine
extends Ability
## Lies on the ground until an enemy comes close or its time runs out.

const TOSS_TIME := 0.35
const TRIGGER_RADIUS := 20.0

var _effect: MineEffect
var _start: Vector2
var _target: Vector2
var _age: float


func launch(effect: MineEffect, target: Vector2) -> void:
	_effect = effect
	_start = position
	_target = target
	_age = 0.0


func tick(delta: float) -> bool:
	_age += delta
	if _age < TOSS_TIME:
		var progress := _age / TOSS_TIME
		position = _start.lerp(_target, progress) + Vector2.UP * sin(progress * PI) * 50.0
		rotation = progress * TAU
		return true
	position = _target
	rotation = 0.0
	if run.horde.any_in_radius(position, TRIGGER_RADIUS):
		run.explode(position, _effect.blast_radius, _effect.damage, Color("ffb35c"))
		run.equipment.on_impact(run, _effect, position)
		return false
	modulate.a = clampf(_effect.lifetime - _age, 0.0, 1.0)
	return _age < _effect.lifetime
