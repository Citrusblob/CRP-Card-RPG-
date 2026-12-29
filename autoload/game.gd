extends Node
## Autoload. Holds the game data and the player's profile, and saves it.

const CARD_DIRECTORY := "res://data/cards"

var balance: GameBalance
var deck_rules: DeckRules
var wave_table: WaveTable
var booster_pack: BoosterPack

var cards: CardLibrary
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
	cards = CardLibrary.load_from(CARD_DIRECTORY)
	use_store(SaveStore.new())


## Loads the profile from a store. Tests use this to stay away from the real save.
func use_store(store: SaveStore) -> void:
	_store = store
	profile = store.load_profile()
	if profile == null:
		profile = PlayerProfile.create_new(deck_rules)
	profile.repair(cards, deck_rules)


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
