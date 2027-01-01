class_name SearingFlameEffect
extends EquipmentEffect
## Flamethrower burns also slow the enemies they hit.

@export var card: CardData
@export var slow: float = 0.35
@export var slow_duration: float = 1.2
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var cone := effect.duplicate() as ConeEffect
		if cone != null:
			cone.slow = slow
			cone.slow_duration = slow_duration
		effects.append(cone if cone != null else effect)
	return cast_card.with_effects(effects, card_description)
