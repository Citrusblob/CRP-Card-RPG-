extends Node
## Autoload. Holds the game data and the player's profile, and saves it.

const CARD_DIRECTORY := "res://data/cards"
const EQUIPMENT_DIRECTORY := "res://data/equipment"

var balance: GameBalance
var deck_rules: DeckRules
var wave_table: WaveTable
var booster_pack: BoosterPack
var equipment_rules: EquipmentRules

var cards: CardLibrary
var equipment: EquipmentLibrary
var profile: PlayerProfile
## The most recent run, for the results screen.
var last_run: RunSummary

var _store: SaveStore
var _rng := RandomNumberGenerator.new()


# Loaded here instead of with preload(): the editor compiles autoloads before it
# has imported the textures of a fresh clone, and preload() would fail.
func _ready() -> void:
	balance = load("res://data/game_balance.tres")
	deck_rules = load("res://data/deck_rules.tres")
	wave_table = load("res://data/wave_table.tres")
	booster_pack = load("res://data/packs/standard_pack.tres")
	equipment_rules = load("res://data/equipment_rules.tres")
	cards = CardLibrary.load_from(CARD_DIRECTORY)
	equipment = EquipmentLibrary.load_from(EQUIPMENT_DIRECTORY)
	use_store(SaveStore.new())


## Loads the profile from a store. Tests use this to stay away from the real save.
func use_store(store: SaveStore) -> void:
	_store = store
	profile = store.load_profile()
	if profile == null:
		profile = PlayerProfile.create_new(deck_rules)
	profile.repair(cards, deck_rules)
	profile.equipment.repair(equipment)


func save() -> void:
	var error := _store.save(profile)
	if error != OK:
		push_error("Could not save to %s: %s" % [_store.path, error_string(error)])


func finish_run(summary: RunSummary) -> void:
	last_run = summary
	profile.bank_run(summary)
	save()


func buy_pack(pack: BoosterPack) -> Array[CardData]:
	var opened := PackOpener.buy(profile, pack, cards, _rng)
	if not opened.is_empty():
		save()
	return opened


func set_deck(deck: Dictionary[String, int]) -> void:
	profile.deck = deck.duplicate()
	save()


## Saves at once, so a found piece is kept however the run ends.
func collect_equipment(item: EquipmentItem) -> void:
	profile.equipment.add(item)
	save()


func equip(item: EquipmentItem) -> void:
	if profile.equipment.equip(item):
		save()


func unequip(slot: EquipmentData.Slot) -> void:
	if profile.equipment.unequip(slot):
		save()


## Returns the coins received. Worn pieces cannot be sold.
func sell_equipment(item: EquipmentItem) -> int:
	if not profile.equipment.remove(item):
		return 0
	var price := equipment_rules.sell_price(item.data.rarity)
	profile.coins += price
	save()
	return price


func mark_seen(item: EquipmentItem) -> void:
	if item.is_new:
		item.is_new = false
		save()
