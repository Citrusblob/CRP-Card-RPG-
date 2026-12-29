class_name RicochetLance
extends Ability
## Flies at one enemy, then turns toward the next unused enemy in range.

const HIT_RADIUS := 16.0
const MAX_FLIGHT := 2.4

@export var sprite: Sprite2D

var _effect: RicochetEffect
var _target: Enemy
var _target_serial: int
var _hits: Dictionary[int, bool] = {}
var _bounces_left: int
var _age: float
var _velocity: Vector2


func launch(effect: RicochetEffect) -> void:
	_effect = effect
	_hits.clear()
	_bounces_left = effect.bounces
	_age = 0.0
	_target = run.horde.nearest(run.player.position, run.balance.targeting_range)
	if _target == null:
		_velocity = run.player.facing * effect.speed
		_target_serial = 0
	else:
		_target_serial = _target.serial
		_velocity = position.direction_to(_target.position) * effect.speed
	rotation = _velocity.angle()


func tick(delta: float) -> bool:
	_age += delta
	if _has_target():
		_velocity = position.direction_to(_target.position) * _effect.speed
	position += _velocity * delta
	rotation = _velocity.angle()
	for enemy: Enemy in run.horde.in_radius(position, HIT_RADIUS):
		if _hits.has(enemy.serial):
			continue
		_strike(enemy)
		return _bounces_left >= 0 and _age < MAX_FLIGHT
	if _target != null and not _has_target():
		_target = _next_target()
		if _target == null:
			return false
		_target_serial = _target.serial
	return _age < MAX_FLIGHT


func _strike(enemy: Enemy) -> void:
	_hits[enemy.serial] = true
	run.hit(enemy, _effect.damage, _velocity.normalized() * _effect.knockback)
	run.fx.sparks(enemy.position, Color("c9a6ff"), 4)
	_bounces_left -= 1
	if _bounces_left < 0:
		_target = null
		return
	_target = _next_target()
	if _target != null:
		_target_serial = _target.serial


func _next_target() -> Enemy:
	return run.horde.nearest(position, _effect.bounce_range, _hits)


func _has_target() -> bool:
	return _target != null and _target.alive and _target.serial == _target_serial
