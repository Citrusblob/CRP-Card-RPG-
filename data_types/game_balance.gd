class_name GameBalance
extends Resource
## Numbers for the player and the card timer.

@export_group("Cards")
## Seconds between automatic draws.
@export var draw_interval: float = 2.0
## Seconds before the first draw of a run.
@export var first_draw_delay: float = 0.8
## Seconds between a cast and its echo.
@export var echo_delay: float = 0.35
## Enemies further away than this are not targeted.
@export var targeting_range: float = 620.0

@export_group("Player")
@export var max_hp: float = 100.0
@export var move_speed: float = 190.0
@export var radius: float = 13.0
## Seconds without damage after a hit.
@export var hit_invulnerability: float = 0.45
## Seconds without damage after a revive.
@export var revive_invulnerability: float = 2.0
@export var pickup_radius: float = 85.0
## Most HP per second that lifesteal can restore.
@export var lifesteal_cap_per_second: float = 8.0
