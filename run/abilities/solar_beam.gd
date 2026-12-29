class_name SolarBeam
extends Ability
## Two opposite beams that rotate around the player.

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
	for beam: Sprite2D in beams:
		beam.scale.x = effect.length / beam.texture.get_width()


func tick(delta: float) -> bool:
	_age += delta
	position = run.player.position
	rotation += TAU * _effect.turns / _effect.duration * delta
	var strength := clampf(minf(_age, _effect.duration - _age) / FADE_TIME, 0.0, 1.0)
	for beam: Sprite2D in beams:
		var pulse := 1.0 + sin(_age * 40.0) * 0.08
		beam.scale.y = _effect.width * 1.6 * strength * pulse / beam.texture.get_height()
	if _age >= _next_hit:
		_next_hit += _effect.hit_interval
		_burn()
	return _age < _effect.duration


func _burn() -> void:
	var direction := Vector2.from_angle(rotation)
	for enemy: Enemy in run.horde.in_radius(position, _effect.length):
		var distance := absf((enemy.position - position).cross(direction))
		if distance < _effect.width * 0.5 + enemy.radius:
			run.hit(enemy, _effect.damage)
