class_name ConeEffect
extends CardEffect
## A cone of fire in front of the player. Enemies that stay inside keep burning.

@export var scene: PackedScene
@export var damage: float = 8.0
@export var tick_interval: float = 0.22
@export var range: float = 220.0
## Half of the cone's opening, in degrees.
@export var half_angle_degrees: float = 28.0
@export var duration: float = 3.0
## Share of speed that burned enemies lose. 0 = no slow.
@export_range(0.0, 0.95) var slow: float = 0.0
@export var slow_duration: float = 0.0


func cast(run: Run, _card: CardData) -> void:
	var cone := run.spawn(scene, run.player.position) as Flamethrower
	cone.launch(self)
