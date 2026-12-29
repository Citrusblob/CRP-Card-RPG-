class_name DeckBuilder
extends RefCounted
## Edits a copy of a deck within the deck rules and the owned collection.

enum AddCheck { OK, NOT_OWNED, NO_MORE_COPIES, COPY_LIMIT, DECK_FULL }

var counts: Dictionary[String, int] = {}

var _rules: DeckRules
var _collection: Dictionary[String, int]


func _init(rules: DeckRules, collection: Dictionary[String, int],
		deck: Dictionary[String, int]) -> void:
	_rules = rules
	_collection = collection
	counts = deck.duplicate()


func size() -> int:
	return total(counts)


func count(id: String) -> int:
	return counts.get(id, 0)


func check_add(id: String) -> AddCheck:
	var owned: int = _collection.get(id, 0)
	if owned == 0:
		return AddCheck.NOT_OWNED
	if count(id) >= _rules.max_copies:
		return AddCheck.COPY_LIMIT
	if count(id) >= owned:
		return AddCheck.NO_MORE_COPIES
	if size() >= _rules.max_size:
		return AddCheck.DECK_FULL
	return AddCheck.OK


func add(id: String) -> AddCheck:
	var check := check_add(id)
	if check == AddCheck.OK:
		counts[id] = count(id) + 1
	return check


func remove(id: String) -> bool:
	if count(id) == 0:
		return false
	counts[id] -= 1
	if counts[id] == 0:
		counts.erase(id)
	return true


func is_valid() -> bool:
	return is_valid_deck(counts, _collection, _rules)


static func total(deck: Dictionary[String, int]) -> int:
	var sum := 0
	for id: String in deck:
		sum += deck[id]
	return sum


static func is_valid_deck(deck: Dictionary[String, int], collection: Dictionary[String, int],
		rules: DeckRules) -> bool:
	for id: String in deck:
		if deck[id] < 1 or deck[id] > rules.max_copies or deck[id] > collection.get(id, 0):
			return false
	var deck_size := total(deck)
	return deck_size >= rules.min_size and deck_size <= rules.max_size
