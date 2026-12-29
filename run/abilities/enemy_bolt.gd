class_name EnemyBolt
extends Ability
## A shot from a ranged enemy. Only hits the player.

const HIT_RADIUS := 7.0
const LIFETIME := 4.5

var _velocity: Vector2
var _damage: float
var _age: float


func launch(velocity: Vector2, damage: float) -> void:
	_velocity = velocity
	_damage = damage
	_age = 0.0
	rotation = velocity.angle()


func tick(delta: float) -> bool:
	if run.horde.is_frozen():
		return true
	_age += delta
	position += _velocity * delta
	if position.distance_to(run.player.position) < HIT_RADIUS + run.balance.radius:
		run.player.take_hit(_damage)
		return false
	return _age < LIFETIME
