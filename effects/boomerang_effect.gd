class_name BoomerangEffect
extends CardEffect
## Throws a weapon that cuts through everything on the way out and back.

@export var scene: PackedScene
@export var count: int = 1
@export var damage: float = 14.0
@export var reach: float = 330.0
@export var speed: float = 620.0
@export var hit_radius: float = 34.0
@export var knockback: float = 90.0


func cast(run: Run, _card: CardData) -> void:
	for i: int in count:
		var boomerang := run.spawn(scene, run.player.position) as Boomerang
		boomerang.launch(self, TAU * i / count)
