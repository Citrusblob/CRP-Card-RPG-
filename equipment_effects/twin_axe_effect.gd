class_name TwinAxeEffect
extends EquipmentEffect
## Returning Axe throws a second axe the opposite way.

@export var card: CardData
@export var axes: int = 2
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var axe := effect.duplicate() as BoomerangEffect
		if axe != null:
			axe.count = axes
		effects.append(axe if axe != null else effect)
	return cast_card.with_effects(effects, card_description)
