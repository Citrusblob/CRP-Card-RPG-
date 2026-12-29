class_name MineEffect
extends CardEffect
## Scatters mines around the player. They explode when an enemy steps on them.

@export var scene: PackedScene
@export var count: int = 5
@export var damage: float = 24.0
@export var blast_radius: float = 75.0
@export var scatter_radius: float = 150.0
@export var lifetime: float = 25.0


func cast(run: Run, _card: CardData) -> void:
	var start_angle := run.rng.randf() * TAU
	for i: int in count:
		var distance := scatter_radius * run.rng.randf_range(0.5, 1.0)
		var offset := Vector2.from_angle(start_angle + TAU * i / count) * distance
		var mine := run.spawn(scene, run.player.position) as Mine
		mine.launch(self, run.player.position + offset)
