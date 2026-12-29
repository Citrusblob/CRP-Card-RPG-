class_name LastingPackEffect
extends EquipmentEffect
## Summoned companions stay until the run ends. When the pack is full, new ones
## take the place of the oldest, so upgrades still reach it.

## A card with a SummonEffect.
@export var card: CardData
@export var pack_size: int = 4
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var summon := effect.duplicate() as SummonEffect
		if summon != null:
			summon.duration = INF
		effects.append(summon if summon != null else effect)
	return cast_card.with_effects(effects, card_description)


func on_cast(run: Run, cast_card: CardData, _is_echo: bool) -> void:
	if cast_card.id != card.id:
		return
	var pack := run.get_abilities((cast_card.effects[0] as SummonEffect).scene)
	for i: int in pack.size() - pack_size:
		(pack[i] as SpiritWolf).dismiss()
