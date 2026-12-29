@abstract
class_name CardEffect
extends Resource
## One thing a card does when it is cast. Subclasses live in res://effects/ and
## export their numbers, so a card is tuned in the inspector without code.


@abstract func cast(run: Run, card: CardData) -> void
