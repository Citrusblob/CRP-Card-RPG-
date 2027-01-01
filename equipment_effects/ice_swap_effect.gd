class_name IceSwapEffect
extends EquipmentEffect
## A slowed or frozen death swaps places with the nearest unslowed enemy.
## Ice bursts at both spots. One burst can set off the next death.

@export var damage: float = 28.0
@export var radius: float = 80.0
@export var slow: float = 0.45
@export var slow_duration: float = 2.0

const MAX_WAITING := 24
const MAX_PER_STEP := 4


class Swap:
	var at: Vector2


var _waiting: Array[Swap] = []


func on_enemy_died(run: Run, enemy: Enemy) -> void:
	if (enemy.slow_time <= 0.0 and not run.horde.is_frozen()) or _waiting.size() >= MAX_WAITING:
		return
	var swap := Swap.new()
	swap.at = enemy.position
	_waiting.append(swap)


func tick(run: Run, _delta: float) -> void:
	for i: int in mini(_waiting.size(), MAX_PER_STEP):
		var swap: Swap = _waiting.pop_front()
		var other := _nearest_unslowed(run, swap.at)
		if other != null:
			var other_at := other.position
			other.position = swap.at
			other.apply_slow(slow, slow_duration)
			run.explode(other_at, radius, damage, Color("9fe8ff"))
		run.explode(swap.at, radius, damage, Color("9fe8ff"))


func _nearest_unslowed(run: Run, from: Vector2) -> Enemy:
	var best: Enemy = null
	var best_distance := INF
	var reach := 420.0
	for enemy: Enemy in run.horde.in_radius(from, reach):
		if enemy.slow_time > 0.0 or run.horde.is_frozen():
			continue
		var distance := enemy.position.distance_squared_to(from)
		if distance < best_distance and distance > 1.0:
			best_distance = distance
			best = enemy
	return best
