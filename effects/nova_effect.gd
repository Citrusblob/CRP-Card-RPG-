class_name NovaEffect
extends CardEffect
## A ring that expands from the player. Can damage, push and slow.

@export var scene: PackedScene
@export var damage: float = 12.0
@export var radius: float = 190.0
## Seconds until the ring reaches full size.
@export var expand_time: float = 0.35
@export var knockback: float = 0.0
## Share of speed that slowed enemies lose.
@export_range(0.0, 0.95) var slow: float = 0.0
@export var slow_duration: float = 0.0
@export var color: Color = Color.WHITE


func cast(run: Run, _card: CardData) -> void:
	var nova := run.spawn(scene, run.player.position) as Nova
	nova.launch(self)
