class_name DeckRules
extends Resource
## Deck limits, and what a new player starts with.

@export var min_size: int = 10
@export var max_size: int = 20
@export var max_copies: int = 5
@export var starting_coins: int = 0
@export var starter_deck: Array[DeckEntry] = []


func starter_counts() -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	for entry: DeckEntry in starter_deck:
		counts[entry.card.id] = counts.get(entry.card.id, 0) + entry.count
	return counts
