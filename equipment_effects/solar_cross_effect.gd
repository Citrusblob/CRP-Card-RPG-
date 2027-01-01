class_name SolarCrossEffect
extends EquipmentEffect
## Solar Beam sweeps a second pair of beams, crossing the first pair.

@export var card: CardData
@export var beam_count: int = 4
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var beam := effect.duplicate() as BeamEffect
		if beam != null:
			beam.beam_count = beam_count
		effects.append(beam if beam != null else effect)
	return cast_card.with_effects(effects, card_description)
