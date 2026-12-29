class_name Thornmail
extends Ability
## A ring of thorns around the player. Hits on the player strike nearby enemies.

const FADE_TIME := 0.25

@export var ring: Sprite2D

var _effect: ThornmailEffect
var _age: float


func launch(effect: ThornmailEffect) -> void:
	_effect = effect
	_age = 0.0
	_update_look(0.0)


func tick(delta: float) -> bool:
	_age += delta
	position = run.player.position
	var strength := clampf(minf(_age, _effect.duration - _age) / FADE_TIME, 0.0, 1.0)
	_update_look(strength)
	return _age < _effect.duration


func damage() -> float:
	return _effect.damage if _effect != null else 0.0


func retaliate() -> void:
	if _age >= _effect.duration:
		return
	for enemy: Enemy in run.horde.in_radius(run.player.position, _effect.radius):
		var away := (enemy.position - run.player.position).normalized()
		run.hit(enemy, _effect.damage, away * 50.0)
	run.pulse(run.player.position, _effect.radius, Color("d7c07a"))


func _update_look(strength: float) -> void:
	var diameter := maxf(_effect.radius * 2.0 * strength, 1.0)
	ring.scale = Vector2.ONE * diameter / ring.texture.get_width()
	ring.rotation += 0.04
	modulate.a = strength
