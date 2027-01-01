class_name LingeringWellEffect
extends EquipmentEffect
## Gravity Well reaches further, lasts longer, and the implosion slows survivors.

@export var card: CardData
@export var radius_bonus: float = 90.0
@export var extra_seconds: float = 0.6
@export var slow: float = 0.5
@export var slow_duration: float = 2.5
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var well := effect.duplicate() as GravityWellEffect
		if well != null:
			well.pull_radius += radius_bonus
			well.duration += extra_seconds
			well.slow = slow
			well.slow_duration = slow_duration
		effects.append(well if well != null else effect)
	return cast_card.with_effects(effects, card_description)
