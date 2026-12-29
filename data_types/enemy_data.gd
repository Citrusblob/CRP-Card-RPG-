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
