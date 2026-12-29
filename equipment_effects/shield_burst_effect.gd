class_name ShieldBurstEffect
extends EquipmentEffect
## Damage that a shield absorbs is thrown back at everything nearby.

## Damage per point absorbed.
@export var multiplier: float = 3.0
@export var radius: float = 150.0

var _absorbed: float = 0.0


func on_shield_hit(_run: Run, absorbed: float) -> void:
	_absorbed += absorbed


func tick(run: Run, _delta: float) -> void:
	if _absorbed <= 0.0:
		return
	run.explode(run.player.position, radius, _absorbed * multiplier, Color("cfe4f7"))
	_absorbed = 0.0
