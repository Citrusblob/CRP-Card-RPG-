class_name RicochetEffect
extends CardEffect
## A lance that flies to an enemy, then bounces to the next one nearby.

@export var scene: PackedScene
@export var damage: float = 36.0
@export var speed: float = 560.0
## Extra enemies the lance can jump to after the first hit.
@export var bounces: int = 5
@export var bounce_range: float = 200.0
@export var knockback: float = 40.0


func cast(run: Run, _card: CardData) -> void:
	var lance := run.spawn(scene, run.player.position) as RicochetLance
	lance.launch(self)
