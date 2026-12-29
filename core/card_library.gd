class_name CardLibrary
extends RefCounted
## All cards in the game, looked up by id or rarity.

## Sorted by rarity, then by name.
var all: Array[CardData] = []

var _by_id: Dictionary[String, CardData] = {}


func _init(cards: Array[CardData] = []) -> void:
	for card: CardData in cards:
		if _by_id.has(card.id):
			push_error("Duplicate card id '%s' in %s" % [card.id, card.resource_path])
			continue
		_by_id[card.id] = card
		all.append(card)
	all.sort_custom(_sort_cards)


static func load_from(directory: String) -> CardLibrary:
	var cards: Array[CardData] = []
	for file: String in ResourceLoader.list_directory(directory):
		if file.ends_with("/"):
			continue
		var card := load(directory.path_join(file)) as CardData
		if card == null:
			continue
		var problems := card.get_problems()
		if problems.is_empty():
			cards.append(card)
		else:
			push_error("Skipped card %s: %s" % [file, ", ".join(problems)])
	return CardLibrary.new(cards)


func has(id: String) -> bool:
	return _by_id.has(id)


func get_card(id: String) -> CardData:
	return _by_id.get(id)


func with_rarity(tier: Rarity.Tier) -> Array[CardData]:
	return all.filter(func(card: CardData) -> bool: return card.rarity == tier)


static func _sort_cards(a: CardData, b: CardData) -> bool:
	if a.rarity != b.rarity:
		return a.rarity < b.rarity
	return a.display_name.naturalnocasecmp_to(b.display_name) < 0
