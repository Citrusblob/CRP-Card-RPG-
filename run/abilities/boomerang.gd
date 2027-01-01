class_name Boomerang
extends Ability
## Flies out, slows down, and returns to the player. Hits once per direction.

const SPIN_SPEED := 18.0
const CATCH_DISTANCE := 26.0
## Hit radius that matches the size of the sprite in the scene.
const SPRITE_RADIUS := 34.0

var _effect: BoomerangEffect
var _direction: Vector2
var _travelled: float
var _returning: bool
var _return_speed: float
var _hits: Dictionary[int, bool] = {}


func launch(effect: BoomerangEffect, angle_offset: float = 0.0) -> void:
	_effect = effect
	_direction = run.aim_direction(position).rotated(angle_offset)
	_travelled = 0.0
	_returning = false
	_return_speed = 0.0
	_hits.clear()
	scale = Vector2.ONE * effect.hit_radius / SPRITE_RADIUS


func tick(delta: float) -> bool:
	rotation += SPIN_SPEED * delta
	if _returning:
		_return_speed = minf(_return_speed + _effect.speed * 2.5 * delta, _effect.speed * 1.3)
		position = position.move_toward(run.player.position, _return_speed * delta)
		if position.distance_to(run.player.position) < CATCH_DISTANCE:
			return false
	else:
		var speed := _effect.speed * maxf(1.0 - _travelled / _effect.reach, 0.12)
		position += _direction * speed * delta
		_travelled += speed * delta
		if _travelled >= _effect.reach * 0.97:
			_returning = true
			_hits.clear()
	for enemy: Enemy in run.horde.in_radius(position, _effect.hit_radius):
		if not _hits.has(enemy.serial):
			_hits[enemy.serial] = true
			var away := (enemy.position - run.player.position).normalized()
			run.hit(enemy, _effect.damage, away * _effect.knockback)
	return true
