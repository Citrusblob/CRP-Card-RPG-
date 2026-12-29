class_name PlayerProfile
extends RefCounted
## Everything that survives between runs: coins, cards, equipment and records.

var coins: int = 0
## Copies owned per card id.
var collection: Dictionary[String, int] = {}
## Copies in the deck per card id.
var deck: Dictionary[String, int] = {}
var equipment := EquipmentInventory.new()
var best_time: float = 0.0
var runs_played: int = 0
var total_kills: int = 0
var packs_opened: int = 0


static func create_new(rules: DeckRules) -> PlayerProfile:
	var profile := PlayerProfile.new()
	profile.coins = rules.starting_coins
	profile.deck = rules.starter_counts()
	profile.collection = profile.deck.duplicate()
	return profile


func owned(id: String) -> int:
	return collection.get(id, 0)


func add_card(id: String) -> void:
	collection[id] = owned(id) + 1


func spend(amount: int) -> bool:
	if amount < 0 or amount > coins:
		return false
	coins -= amount
	return true


## Adds the result of a run and marks the summary if it set a new best time.
func bank_run(summary: RunSummary) -> void:
	coins += maxi(summary.coins, 0)
	runs_played += 1
	total_kills += summary.kills
	summary.is_best_time = summary.time > best_time
	best_time = maxf(best_time, summary.time)


## Makes a loaded profile playable after cards or deck rules have changed.
func repair(library: CardLibrary, rules: DeckRules) -> void:
	_drop_invalid(collection, library)
	_drop_invalid(deck, library)
	if DeckBuilder.is_valid_deck(deck, collection, rules):
		return
	deck = rules.starter_counts()
	for id: String in deck:
		collection[id] = maxi(owned(id), deck[id])


func to_dict() -> Dictionary:
	return {
		"coins": coins,
		"collection": collection,
		"deck": deck,
		"equipment": equipment.to_array(),
		"best_time": best_time,
		"runs_played": runs_played,
		"total_kills": total_kills,
		"packs_opened": packs_opened,
	}


static func from_dict(data: Dictionary) -> PlayerProfile:
	var profile := PlayerProfile.new()
	profile.coins = maxi(_to_int(data.get("coins")), 0)
	profile.collection = _to_counts(data.get("collection"))
	profile.deck = _to_counts(data.get("deck"))
	profile.equipment = EquipmentInventory.from_variant(data.get("equipment"))
	profile.best_time = maxf(_to_float(data.get("best_time")), 0.0)
	profile.runs_played = _to_int(data.get("runs_played"))
	profile.total_kills = _to_int(data.get("total_kills"))
	profile.packs_opened = _to_int(data.get("packs_opened"))
	return profile


static func _drop_invalid(counts: Dictionary[String, int], library: CardLibrary) -> void:
	for id: String in counts.keys():
		if not library.has(id) or counts[id] < 1:
			counts.erase(id)


static func _to_float(value: Variant) -> float:
	return float(value) if value is float or value is int else 0.0


static func _to_int(value: Variant) -> int:
	return roundi(_to_float(value))


static func _to_counts(value: Variant) -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	if value is Dictionary:
		var source: Dictionary = value
		for key: Variant in source:
			counts[str(key)] = _to_int(source[key])
	return counts
