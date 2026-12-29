class_name OrbitBlades
extends Ability
## Circles the player. The scene holds one blade, which is copied as needed.

const REHIT_TIME := 0.4
const FADE_TIME := 0.3

@export var blade_template: Sprite2D

var _effect: OrbitEffect
var _blades: Array[Sprite2D] = []
var _age: float
var _angle: float
## Time at which an enemy can be hit again.
var _next_hit: Dictionary[int, float] = {}


func launch(effect: OrbitEffect) -> void:
	_effect = effect
	_age = 0.0
	_angle = run.rng.randf() * TAU
	_next_hit.clear()
	while _blades.size() < effect.count:
		var blade := blade_template.duplicate() as Sprite2D
		add_child(blade)
		_blades.append(blade)
	for i: int in _blades.size():
		_blades[i].visible = i < effect.count
	_place_blades()


func tick(delta: float) -> bool:
	_age += delta
	_angle += TAU * _effect.turns_per_second * delta
	position = run.player.position
	_place_blades()
	for i: int in _effect.count:
		var blade := _blades[i]
		for enemy: Enemy in run.horde.in_radius(position + blade.position, _effect.blade_radius):
			if _age >= _next_hit.get(enemy.serial, 0.0):
				_next_hit[enemy.serial] = _age + REHIT_TIME
				run.hit(enemy, _effect.damage, blade.position.normalized() * 70.0)
	return _age < _effect.duration


func _place_blades() -> void:
	var grow := minf(minf(_age, _effect.duration - _age) / FADE_TIME, 1.0)
	for i: int in _effect.count:
		var angle := _angle + TAU * i / _effect.count
		_blades[i].position = Vector2.from_angle(angle) * _effect.orbit_radius * grow
		_blades[i].rotation = angle + PI / 2.0
	modulate.a = grow
