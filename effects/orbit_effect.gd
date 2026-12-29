class_name OrbitEffect
extends CardEffect
## Blades that circle the player and cut what they touch.

@export var scene: PackedScene
@export var count: int = 4
@export var damage: float = 11.0
@export var orbit_radius: float = 105.0
@export var turns_per_second: float = 0.75
@export var duration: float = 7.0
@export var blade_radius: float = 24.0


func cast(run: Run, _card: CardData) -> void:
	var blades := run.spawn(scene, run.player.position) as OrbitBlades
	blades.launch(self)
