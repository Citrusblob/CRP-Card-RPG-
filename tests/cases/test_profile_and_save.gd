extends TestCase

## Written by the version before levels, when a deck held up to 3 copies.
const OLD_SAVE := """{"best_time": 207.886659666689, "coins": 46, "collection": {
"ember_bolt": 3, "frost_nova": 3, "knife_fan": 2, "mend": 1, "phoenix_soul": 1,
"returning_axe": 3, "spike_trap": 1, "stone_ward": 2, "toxic_cloud": 1}, "deck": {
"ember_bolt": 3, "frost_nova": 2, "knife_fan": 2, "phoenix_soul": 1, "returning_axe": 2,
"spike_trap": 1, "stone_ward": 1, "toxic_cloud": 1}, "packs_opened": 1, "runs_played": 3,
"total_kills": 612, "version": 1}"""


func _write(text: String) -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(text)


func test_banking_a_run() -> void:
	var profile := new_profile()
	var first := RunSummary.new()
	first.time = 90.0
	first.kills = 40
	first.coins = 55
	profile.bank_run(first)
	var second := RunSummary.new()
	second.time = 60.0
	second.kills = 10
	second.coins = 5
	profile.bank_run(second)
	check_equal(profile.coins, 60, "coins")
	check_equal(profile.total_kills, 50, "kills")
	check_equal(profile.runs_played, 2, "runs")
	check_near(profile.best_time, 90.0, 0.001, "best time")
	check(first.is_best_time and not second.is_best_time, "only the first run is a record")


func test_cannot_overspend() -> void:
	var profile := new_profile()
	profile.coins = 10
	check(not profile.spend(11), "too expensive")
	check(not profile.spend(-5), "negative price")
	check(profile.spend(10), "exact price")
	check_equal(profile.coins, 0, "coins")


func test_save_round_trip() -> void:
	var profile := new_profile()
	profile.coins = 1234
	profile.best_time = 321.5
	profile.runs_played = 9
	profile.total_kills = 4321
	profile.packs_opened = 3
	profile.add_card("solar_beam")
	profile.deck["solar_beam"] = 1
	var store := SaveStore.new(TEST_SAVE)
	check_equal(store.save(profile), OK, "save")
	var loaded := store.load_profile()
	check_equal(loaded.to_dict(), profile.to_dict(), "loaded profile")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE))
	check_equal(int(raw["version"]), SaveStore.VERSION, "version in the file")
	check(not FileAccess.file_exists(TEST_SAVE + ".tmp"), "no temporary file is left")


func test_older_save_still_loads() -> void:
	_write(OLD_SAVE)
	var old: Dictionary = JSON.parse_string(OLD_SAVE)
	var profile := SaveStore.new(TEST_SAVE).load_profile()
	profile.repair(Game.cards, Game.deck_rules)
	check_equal(profile.coins, 46, "coins")
	check_equal(profile.runs_played, 3, "runs")
	check_equal(profile.collection.size(), 9, "different cards")
	for id: String in old["deck"]:
		check_equal(profile.deck.get(id, 0), int(old["deck"][id]), "%s in the deck" % id)


func test_missing_save_gives_nothing() -> void:
	check(SaveStore.new("user://does_not_exist.json").load_profile() == null, "no profile")


func test_unusable_saves_are_backed_up() -> void:
	for text: String in ["{ not json", "[1, 2]", "{\"coins\": 5}", "{\"version\": 999, \"coins\": 5}"]:
		_write(text)
		check(SaveStore.new(TEST_SAVE).load_profile() == null, "rejects %s" % text)
		check_equal(FileAccess.get_file_as_string(TEST_SAVE + ".bak"), text, "backup")
	DirAccess.remove_absolute(TEST_SAVE + ".bak")


func test_wrong_types_are_ignored() -> void:
	_write("{\"version\": 1, \"coins\": \"many\", \"deck\": 7, \"collection\": {\"mend\": null}}")
	var profile := SaveStore.new(TEST_SAVE).load_profile()
	profile.repair(Game.cards, Game.deck_rules)
	check_equal(profile.coins, 0, "coins")
	check_equal(profile.deck, Game.deck_rules.starter_counts(), "starter deck")


func test_repair_drops_unknown_cards() -> void:
	var profile := new_profile()
	profile.add_card("removed_card")
	profile.deck["removed_card"] = 1
	profile.repair(Game.cards, Game.deck_rules)
	check(not profile.collection.has("removed_card"), "collection")
	check(not profile.deck.has("removed_card"), "deck")
	check(DeckBuilder.is_valid_deck(profile.deck, profile.collection, Game.deck_rules), "deck")


func test_repair_keeps_a_valid_deck() -> void:
	var profile := new_profile()
	profile.deck.erase("mend")
	var before := profile.deck.duplicate()
	profile.repair(Game.cards, Game.deck_rules)
	check_equal(profile.deck, before, "deck")


func test_game_saves_after_every_change() -> void:
	Game.profile.coins = Game.booster_pack.price
	Game.buy_pack(Game.booster_pack)
	check_equal(SaveStore.new(TEST_SAVE).load_profile().packs_opened, Game.profile.packs_opened,
			"packs in the save")
	var deck := Game.profile.deck.duplicate()
	deck.erase("mend")
	Game.set_deck(deck)
	check_equal(SaveStore.new(TEST_SAVE).load_profile().deck, deck, "deck in the save")
