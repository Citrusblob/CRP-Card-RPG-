class_name FreeEchoEffect
extends EquipmentEffect
## Some of the cards from the deck are echoed without using up an Echo Rune, and no
## echo of a card that delays the next draw has no drawback. Healthy Sacrifice still
## costs max HP, and Inner Sight draws no extra card, when echoed.

## Every how many cards.
@export_range(2, 20) var every: int = 8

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
		if effect is DrawCardsEffect:
			continue
		effects.append(effect)
	return card.with_effects(effects)
