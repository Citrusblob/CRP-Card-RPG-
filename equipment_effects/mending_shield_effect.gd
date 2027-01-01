class_name MendingShieldEffect
extends EquipmentEffect
## Mend also wraps the player in a short shield.

@export var card: CardData
@export var shield: float = 14.0
@export var seconds: float = 4.0


func on_cast(run: Run, cast_card: CardData, _is_echo: bool) -> void:
	if cast_card.id != card.id:
		return
	run.player.vitals.add_shield(shield, seconds)
	run.pulse(run.player.position, 70.0, Color("9fd4ff"))
