class_name SolarBeam
extends Ability
## Two opposite beams that rotate around the player, or four in a cross.

const FADE_TIME := 0.3

@export var beams: Array[Sprite2D] = []

var _effect: BeamEffect
var _age: float
var _next_hit: float


func launch(effect: BeamEffect) -> void:
	_effect = effect
	_age = 0.0
	_next_hit = 0.0
	rotation = run.aim_direction(position).angle()
	for i: int in beams.size():
		beams[i].visible = i < effect.beam_count
		beams[i].scale.x = effect.length / beams[i].texture.get_width()


func tick(delta: float) -> bool:
	_age += delta
	position = run.player.position
	rotation += TAU * _effect.turns / _effect.duration * delta
	var strength := clampf(minf(_age, _effect.duration - _age) / FADE_TIME, 0.0, 1.0)
	for i: int in mini(_effect.beam_count, beams.size()):
		var pulse := 1.0 + sin(_age * 40.0) * 0.08
		beams[i].scale.y = _effect.width * 1.6 * strength * pulse / beams[i].texture.get_height()
	if _age >= _next_hit:
		_next_hit += _effect.hit_interval
		_burn()
	return _age < _effect.duration


## Enemies the beams currently cross.
func enemies_in_beams() -> Array[Enemy]:
	var found: Array[Enemy] = []
	if _effect == null:
		return found
	var axes := 1 if _effect.beam_count <= 2 else 2
	var struck: Dictionary[int, bool] = {}
	for axis: int in axes:
		var direction := Vector2.from_angle(rotation + axis * PI * 0.5)
		for enemy: Enemy in run.horde.in_radius(position, _effect.length):
			if struck.has(enemy.serial):
				continue
			var distance := absf((enemy.position - position).cross(direction))
			if distance < _effect.width * 0.5 + enemy.radius:
				struck[enemy.serial] = true
				found.append(enemy)
	return found


func _burn() -> void:
	for enemy: Enemy in enemies_in_beams():
		run.hit(enemy, _effect.damage)
