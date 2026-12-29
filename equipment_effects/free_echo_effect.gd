class_name FreeEchoEffect
extends EquipmentEffect
## Some of the cards from the deck are echoed without using up an Echo Rune, and no
## echo has a drawback.

## Every how many cards.
@export_range(2, 20) var every: int = 6

var _cards: int = 0


func gives_echo(_run: Run) -> bool:
	_cards += 1
	return _cards % every == 0


func change_card(_run: Run, card: CardData, is_echo: bool) -> CardData:
	if not is_echo:
		return card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in card.effects:
		if effect is DelayDrawEffect:
			continue
		if effect is SacrificeEffect:
			effect = effect.duplicate()
			(effect as SacrificeEffect).max_hp_cost = 0.0
		effects.append(effect)
	return card.with_effects(effects)
