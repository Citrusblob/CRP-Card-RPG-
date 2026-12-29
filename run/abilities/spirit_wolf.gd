class_name SpiritWolf
extends Ability
## Runs from enemy to enemy and bites. Returns to the player when idle.

const HUNT_RANGE := 430.0
const FADE_TIME := 0.4

@export var sprite: Sprite2D

var _effect: SummonEffect
var _age: float
## Seconds until it is gone.
var _fade_left: float
var _next_bite: float
var _target: Enemy
var _target_serial: int


func launch(effect: SummonEffect) -> void:
	_effect = effect
	_age = 0.0
	_fade_left = effect.duration
	_next_bite = 0.0
	_target = null


func tick(delta: float) -> bool:
	_age += delta
	_fade_left -= delta
	modulate.a = clampf(minf(_age, _fade_left) / FADE_TIME, 0.0, 1.0)
	if not _has_target():
		_target = run.horde.random_enemy_near(run.player.position, HUNT_RANGE * 0.6)
		if _target == null:
			_target = run.horde.nearest(run.player.position, HUNT_RANGE)
		if _target != null:
			_target_serial = _target.serial
	var goal := _target.position if _target != null else run.player.position
	var stop_distance := _target.radius + 10.0 if _target != null else 60.0
	var to_goal := goal - position
	if to_goal.length() > stop_distance:
		position += to_goal.normalized() * _effect.speed * delta
		sprite.flip_h = to_goal.x < 0.0
		sprite.position.y = -absf(sin(_age * 14.0)) * 7.0
	elif _target != null and _age >= _next_bite:
		_next_bite = _age + _effect.bite_interval
		run.hit(_target, _effect.damage, to_goal.normalized() * 40.0)
		run.fx.sparks(goal, Color("a9ecff"), 3)
	return _fade_left > 0.0


## Lets it fade out now instead of when its time is over.
func dismiss() -> void:
	_fade_left = minf(_fade_left, FADE_TIME)


func _has_target() -> bool:
	return _target != null and _target.alive and _target.serial == _target_serial \
			and _target.position.distance_to(run.player.position) < HUNT_RANGE
