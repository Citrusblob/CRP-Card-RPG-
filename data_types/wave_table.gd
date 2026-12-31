class_name WaveTable
extends Resource
## How the horde grows over a run.

@export var entries: Array[SpawnEntry] = []
## Spawning pauses while this many enemies are alive.
@export var max_alive: int = 600

@export_group("Spawn rate")
## Enemies per second at the start.
@export var base_spawn_rate: float = 1.1
## Added per minute.
@export var spawn_rate_per_minute: float = 1.0
## Extra growth with the square of the minutes played.
@export var spawn_rate_per_minute_squared: float = 0.38

@export_group("Strength")
## +0.3 means 30% more HP per minute.
@export var hp_growth_per_minute: float = 0.08
## Extra growth with the square of the minutes played. Upgraded cards get
## stronger the longer a run lasts, and this is what catches up with them.
@export var hp_growth_per_minute_squared: float = 0.1
@export var damage_growth_per_minute: float = 0.0
@export var damage_growth_per_minute_squared: float = 0.035

@export_group("Elite")
## Spawned on its own timer, only at the edge of the screen. Empty = no elites.
@export var elite: EnemyData

@export_group("Boss")
## First boss, kept so older references still find a boss. The roster rotates.
@export var boss: EnemyData
## One boss per appearance, in order. Empty = always use boss.
@export var bosses: Array[EnemyData] = []
## Seconds between bosses. 0 = no bosses.
@export var boss_interval: float = 120.0


## Boss for this appearance, counting from 0. Later appearances wrap around.
func boss_for(appearance: int) -> EnemyData:
	if bosses.is_empty():
		return boss
	return bosses[appearance % bosses.size()]


func spawn_rate(time: float) -> float:
	var minutes := time / 60.0
	return base_spawn_rate + spawn_rate_per_minute * minutes \
			+ spawn_rate_per_minute_squared * minutes * minutes


func hp_multiplier(time: float) -> float:
	var minutes := time / 60.0
	return 1.0 + hp_growth_per_minute * minutes \
			+ hp_growth_per_minute_squared * minutes * minutes


func damage_multiplier(time: float) -> float:
	var minutes := time / 60.0
	return 1.0 + damage_growth_per_minute * minutes \
			+ damage_growth_per_minute_squared * minutes * minutes


func pick_enemy(time: float, rng: RandomNumberGenerator) -> EnemyData:
	var total := 0.0
	for entry: SpawnEntry in entries:
		if entry.is_active(time):
			total += entry.weight
	var roll := rng.randf() * total
	for entry: SpawnEntry in entries:
		if not entry.is_active(time):
			continue
		roll -= entry.weight
		if roll < 0.0:
			return entry.enemy
	return null
