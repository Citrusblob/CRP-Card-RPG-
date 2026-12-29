class_name BeamEffect
extends CardEffect
## Beams that sweep around the player and burn everything they cross.

@export var scene: PackedScene
@export var damage: float = 22.0
@export var hit_interval: float = 0.15
@export var length: float = 560.0
@export var width: float = 46.0
@export var turns: float = 1.5
@export var duration: float = 5.0


func cast(run: Run, _card: CardData) -> void:
	var beam := run.spawn(scene, run.player.position) as SolarBeam
	beam.launch(self)
