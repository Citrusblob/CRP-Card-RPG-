class_name SacrificePowerEffect
extends EquipmentEffect
## Every cast of a card that lowers max HP also raises damage until the run ends.

@export var damage_bonus: float = 0.15
## Casts beyond this number give nothing more.
@export var limit: int = 6

var _casts: int = 0


func on_cast(run: Run, card: CardData, _is_echo: bool) -> void:
	var is_sacrifice := card.effects.any(
			func(effect: CardEffect) -> bool: return effect is SacrificeEffect)
	if not is_sacrifice or _casts >= limit:
		return
	_casts += 1
	run.equipment.bonus_damage += damage_bonus
	run.pulse(run.player.position, 150.0, Color("ffb13d"))
