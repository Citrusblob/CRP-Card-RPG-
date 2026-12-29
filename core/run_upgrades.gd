class_name RunUpgrades
extends RefCounted
## Card upgrades of one run. They are stored per card id, so every copy of a
## card has them, and they are gone when the run ends.

var _library: CardLibrary
var _levels: Dictionary[String, int] = {}
var _upgraded: Dictionary[String, CardData] = {}


func _init(library: CardLibrary) -> void:
	_library = library


func level(id: String) -> int:
	return _levels.get(id, 0)


## The card with its current upgrades, or null for an unknown id.
func get_card(id: String) -> CardData:
	return _upgraded.get(id, _library.get_card(id))


func can_upgrade(id: String) -> bool:
	return _library.has(id) and level(id) < _library.get_card(id).upgrade_limit()


func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	_levels[id] = level(id) + 1
	_upgraded[id] = _library.get_card(id).upgraded(_levels[id])
	return true


## Picks up to `count` different cards of the deck that can still be upgraded.
func roll_choices(deck: Dictionary[String, int], count: int,
		rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = []
	for id: String in deck:
		if can_upgrade(id):
			pool.append(id)
	var choices: Array[String] = []
	while choices.size() < count and not pool.is_empty():
		choices.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return choices
