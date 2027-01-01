class_name LastingThornsEffect
extends EquipmentEffect
## Thornmail stays up longer and reaches further.

@export var card: CardData
@export var duration_multiplier: float = 2.0
@export var radius_multiplier: float = 1.3
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var mail := effect.duplicate() as ThornmailEffect
		if mail != null:
			mail.duration *= duration_multiplier
			mail.radius *= radius_multiplier
		effects.append(mail if mail != null else effect)
	return cast_card.with_effects(effects, card_description)
