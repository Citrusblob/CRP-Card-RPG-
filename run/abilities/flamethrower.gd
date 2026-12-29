class_name Flamethrower
extends Ability
## Follows the player and burns everything in a cone toward the nearest enemy.

const FADE_TIME := 0.2

@export var cone: Sprite2D
@export var glow: Sprite2D

var _effect: ConeEffect
var _age: float
var _next_tick: float
var _direction: Vector2 = Vector2.RIGHT


func launch(effect: ConeEffect) -> void:
	_effect = effect
	_age = 0.0
	_next_tick = 0.0
	_aim()
	_update_look(0.0)


func tick(delta: float) -> bool:
	_age += delta
	position = run.player.position
	_aim()
	var strength := clampf(minf(_age, _effect.duration - _age) / FADE_TIME, 0.0, 1.0)
	_update_look(strength)
	if _age >= _next_tick:
		_next_tick += _effect.tick_interval
		_burn()
	return _age < _effect.duration


func _aim() -> void:
	_direction = run.aim_direction(position)
	rotation = _direction.angle()


func _burn() -> void:
	var half_angle := deg_to_rad(_effect.half_angle_degrees)
	for enemy: Enemy in run.horde.in_radius(position, _effect.range):
		var to_enemy := enemy.position - position
		var distance := to_enemy.length()
		if distance > _effect.range + enemy.radius:
			continue
		var allowance := half_angle
		if distance > 1.0:
			allowance += atan(enemy.radius / distance)
		if absf(_direction.angle_to(to_enemy)) <= allowance:
			run.hit(enemy, _effect.damage)


func _update_look(strength: float) -> void:
	var pulse := 1.0 + sin(_age * 28.0) * 0.06
	var length := _effect.range * strength * pulse
	cone.scale = Vector2(length / cone.texture.get_width(),
			(_effect.range * tan(deg_to_rad(_effect.half_angle_degrees)) * 2.0 * strength)
			/ cone.texture.get_height())
	glow.scale = Vector2.ONE * (0.55 + 0.2 * strength)
	modulate.a = strength
