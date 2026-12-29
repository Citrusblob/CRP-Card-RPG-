class_name SacrificePowerEffect
extends EquipmentEffect
## Every cast of a card that lowers max HP also raises damage until the run ends.
## Echoes do not count.

@export var damage_bonus: float = 0.06
## Casts beyond this number give nothing more.
@export var limit: int = 5

var _casts: int = 0


func on_cast(run: Run, card: CardData, is_echo: bool) -> void:
	# An echo is not paid for with HP while Crown of Echoes is worn.
	if is_echo:
		return
	var is_sacrifice := card.effects.any(
			func(effect: CardEffect) -> bool: return effect is SacrificeEffect)
	if not is_sacrifice or _casts >= limit:
		return
	_casts += 1
	run.equipment.bonus_damage += damage_bonus
	run.pulse(run.player.position, 150.0, Color("ffb13d"))
