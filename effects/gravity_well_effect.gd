class_name GravityWellEffect
extends CardEffect
## Pulls enemies together, then implodes.

@export var scene: PackedScene
@export var damage: float = 45.0
@export var pull_radius: float = 230.0
## Pixels per second towards the centre.
@export var pull_speed: float = 210.0
@export var blast_radius: float = 130.0
@export var duration: float = 1.8


func cast(run: Run, _card: CardData) -> void:
	var well := run.spawn(scene, run.horde.densest_point(380.0)) as GravityWell
	well.launch(self)
