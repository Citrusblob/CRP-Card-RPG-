class_name ShatterEffect
extends EquipmentEffect
## Slowed and frozen enemies burst when they die. One burst can set off the next.

## Damage as a share of the max HP of the enemy that died.
@export var hp_share: float = 0.15
@export var radius: float = 90.0

## Keeps a chain through a full horde from stalling the game. Bursts that do not
## fit are dropped.
const MAX_WAITING := 40
const MAX_PER_STEP := 4


class Burst:
	var at: Vector2
	var damage: float


var _waiting: Array[Burst] = []


func on_enemy_died(run: Run, enemy: Enemy) -> void:
	if (enemy.slow_time <= 0.0 and not run.horde.is_frozen()) or _waiting.size() >= MAX_WAITING:
		return
	var burst := Burst.new()
	burst.at = enemy.position
	burst.damage = enemy.data.max_hp * run.waves.hp_multiplier(run.elapsed) * hp_share
	_waiting.append(burst)


func tick(run: Run, _delta: float) -> void:
	for i: int in mini(_waiting.size(), MAX_PER_STEP):
		var burst: Burst = _waiting.pop_front()
		run.explode(burst.at, radius, burst.damage, Color("9fe8ff"))
