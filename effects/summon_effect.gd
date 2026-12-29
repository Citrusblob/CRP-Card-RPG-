class_name SummonEffect
extends CardEffect
## Companions that hunt enemies on their own.

@export var scene: PackedScene
@export var count: int = 2
@export var damage: float = 16.0
@export var bite_interval: float = 0.35
@export var speed: float = 340.0
@export var duration: float = 12.0


func cast(run: Run, _card: CardData) -> void:
	for i: int in count:
		var offset := Vector2.from_angle(TAU * i / count) * 40.0
		var wolf := run.spawn(scene, run.player.position + offset) as SpiritWolf
		wolf.launch(self)
