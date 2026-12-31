class_name EnemyData
extends Resource
## One enemy type. Reference it from res://data/wave_table.tres to make it spawn.

enum Behavior {
	CHASE, ## Walks straight at the player.
	RANGED, ## Keeps its distance and shoots.
}

@export var display_name: String = ""
@export var texture: Texture2D
@export var behavior: Behavior = Behavior.CHASE
@export var max_hp: float = 10.0
@export var speed: float = 80.0
@export var contact_damage: float = 8.0
## Collision radius in pixels.
@export var radius: float = 16.0
## Width of the sprite on screen in pixels.
@export var sprite_size: float = 44.0
## 0 = full knockback, 1 = cannot be pushed or pulled.
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0
@export var death_color: Color = Color.WHITE

## Value of the XP gem it drops. 0 = no gem.
@export var xp: int = 1

## Empty = it never drops equipment.
@export var equipment_drops: EquipmentDrops

@export_group("Coins")
@export_range(0.0, 1.0) var coin_chance: float = 0.3
@export var coin_value: int = 1
## The value is split over this many coins.
@export var coin_count: int = 1

@export_group("Ranged")
@export var attack_range: float = 300.0
@export var attack_interval: float = 2.5
@export var bolt_damage: float = 8.0
@export var bolt_speed: float = 210.0

@export_group("Split on death")
@export var splits_into: EnemyData
@export var split_count: int = 0

@export_group("Elite")
## Tougher than a normal enemy. Elites spawn only at the edge of the screen.
@export var is_elite: bool = false

@export_group("Boss")
@export var is_boss: bool = false

enum Mechanic {
	NONE,
	CHARGE, ## Locks a line, then dashes along it.
	SLAM, ## Marks a circle, then hits everything inside it.
	SUMMON, ## Marks a ring, then calls minions.
	SPREAD, ## Marks a fan, then fires a spread of bolts.
}

@export var mechanic: Mechanic = Mechanic.NONE
## Seconds between the end of one mechanic and the next warning.
@export var mechanic_interval: float = 4.5
## How long the warning stays up before the mechanic hits.
@export var warning_time: float = 1.0
@export var mechanic_damage: float = 22.0
## Slam radius, charge length is separate, summon ring, spread reach.
@export var mechanic_range: float = 150.0
@export var charge_speed: float = 460.0
@export var charge_time: float = 0.42
@export var summon_enemy: EnemyData
@export var summon_count: int = 5
@export var spread_count: int = 7
## Full width of the spread, in degrees.
@export var spread_degrees: float = 72.0
