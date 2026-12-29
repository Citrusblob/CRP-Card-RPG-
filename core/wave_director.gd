class_name WaveDirector
extends RefCounted
## Decides which enemies spawn at each step of a run.

var _table: WaveTable
var _rng: RandomNumberGenerator
var _budget: float = 1.0
var _next_boss: float
var _bosses_spawned: int = 0


func _init(table: WaveTable, rng: RandomNumberGenerator) -> void:
	_table = table
	_rng = rng
	_next_boss = table.boss_interval


func tick(delta: float, time: float, alive: int) -> Array[EnemyData]:
	var spawns: Array[EnemyData] = []
	var next_boss := _table.boss_for(_bosses_spawned)
	if next_boss != null and _table.boss_interval > 0.0 and time >= _next_boss:
		_next_boss += _table.boss_interval
		_bosses_spawned += 1
		spawns.append(next_boss)
	if alive >= _table.max_alive:
		return spawns
	_budget += _table.spawn_rate(time) * delta
	while _budget >= 1.0:
		_budget -= 1.0
		var enemy := _table.pick_enemy(time, _rng)
		if enemy != null:
			spawns.append(enemy)
	return spawns
