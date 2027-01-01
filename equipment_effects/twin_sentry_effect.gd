class_name TwinSentryEffect
extends EquipmentEffect
## Sentry places two turrets, and they stay longer.

@export var card: CardData
@export var sentries: int = 2
@export var duration_multiplier: float = 1.4
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var sentry := effect.duplicate() as SentryEffect
		if sentry != null:
			sentry.count = sentries
			sentry.duration *= duration_multiplier
		effects.append(sentry if sentry != null else effect)
	return cast_card.with_effects(effects, card_description)
