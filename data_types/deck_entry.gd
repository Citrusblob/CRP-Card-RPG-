class_name DeckEntry
extends Resource
## A number of copies of one card.

@export var card: CardData
@export_range(1, 20) var count: int = 1
