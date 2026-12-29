class_name SpawnEntry
extends Resource
## When, and how often relative to the others, an enemy type spawns.

@export var enemy: EnemyData
## Run time in seconds from which this enemy can spawn.
@export var start_time: float = 0.0
## Run time in seconds after which it stops. 0 = never stops.
@export var end_time: float = 0.0
@export var weight: float = 1.0


func is_active(time: float) -> bool:
	return time >= start_time and (end_time <= 0.0 or time < end_time)
