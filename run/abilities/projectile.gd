class_name Projectile
extends Ability
## Flies straight and hits enemies on contact.

const HIT_RADIUS := 12.0

var _effect: ProjectileEffect
var _velocity: Vector2
var _angle: float
var _delay: float
var _age: float
var _in_flight: bool
var _hits: Dictionary[int, bool] = {}


func launch(effect: ProjectileEffect, angle: float, delay: float) -> void:
	_effect = effect
	_angle = angle
	_delay = delay
	_age = 0.0
	_in_flight = false
	_hits.clear()
	hide()
	if delay <= 0.0:
		_take_off()


func tick(delta: float) -> bool:
	if not _in_flight:
		_delay -= delta
		if _delay <= 0.0:
			_take_off()
		return true
	_age += delta
	position += _velocity * delta
	for enemy: Enemy in run.horde.in_radius(position, HIT_RADIUS):
		if _hits.has(enemy.serial):
			continue
		_hits[enemy.serial] = true
		if _effect.splash_radius > 0.0:
			run.explode(position, _effect.splash_radius, _effect.damage, modulate)
			run.equipment.on_impact(run, _effect, position)
		else:
			run.hit(enemy, _effect.damage, _velocity.normalized() * _effect.knockback)
		if _hits.size() > _effect.pierce:
			return false
	return _age < _effect.lifetime


func _take_off() -> void:
	_in_flight = true
	position = run.player.position
	_velocity = run.aim_direction(position).rotated(_angle) * _effect.speed
	rotation = _velocity.angle()
	show()
