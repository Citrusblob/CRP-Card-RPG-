class_name CloudEffect
extends CardEffect
## A lingering cloud on the thickest group of enemies nearby.

@export var scene: PackedScene
@export var damage: float = 6.0
@export var tick_interval: float = 0.4
@export var radius: float = 120.0
@export var duration: float = 7.0


func cast(run: Run, _card: CardData) -> void:
	var cloud := run.spawn(scene, run.horde.densest_point(420.0)) as PoisonCloud
	cloud.launch(self)
