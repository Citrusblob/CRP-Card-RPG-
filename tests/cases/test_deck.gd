extends TestCase


func _builder(deck: Dictionary[String, int]) -> DeckBuilder:
	var collection: Dictionary[String, int] = {
		"mend": 9, "ember_bolt": 3, "knife_fan": 3, "frost_nova": 3,
		"returning_axe": 3, "spike_trap": 3, "stone_ward": 3, "quickstep": 1,
	}
	return DeckBuilder.new(Game.deck_rules, collection, deck)


func test_draws_every_card_once_before_reshuffling() -> void:
	var pile := DrawPile.new({"a": 3, "b": 2, "c": 1}, seeded_rng())
	for cycle: int in 3:
		var drawn: Dictionary[String, int] = {}
		for i: int in 6:
			var id := pile.draw()
			drawn[id] = drawn.get(id, 0) + 1
		check_equal(drawn, {"a": 3, "b": 2, "c": 1} as Dictionary[String, int], "cycle %d" % cycle)
		check_equal(pile.draw_count(), 0, "draw pile is empty after a cycle")
		check_equal(pile.discard_count(), 6, "all cards are discarded")
	pile.draw()
	check_equal(pile.draw_count(), 5, "discard pile was shuffled back in")


func test_shuffle_depends_on_seed() -> void:
	var orders: Dictionary[String, bool] = {}
	for rng_seed: int in 8:
		var pile := DrawPile.new({"a": 3, "b": 3, "c": 3}, seeded_rng(rng_seed))
		var order := ""
		for i: int in 9:
			order += pile.draw()
		orders[order] = true
	check(orders.size() > 4, "different seeds give different orders")


func test_empty_pile_draws_nothing() -> void:
	check_equal(DrawPile.new({}, seeded_rng()).draw(), "", "empty deck")


func test_add_respects_limits() -> void:
	var builder := _builder({})
	check_equal(builder.add("solar_beam"), DeckBuilder.AddCheck.NOT_OWNED, "card not owned")
	check_equal(builder.add("quickstep"), DeckBuilder.AddCheck.OK, "first copy")
	check_equal(builder.add("quickstep"), DeckBuilder.AddCheck.NO_MORE_COPIES, "owns only one")
	for i: int in Game.deck_rules.max_copies:
		builder.add("mend")
	check_equal(builder.add("mend"), DeckBuilder.AddCheck.COPY_LIMIT, "copy limit")
	check_equal(builder.count("mend"), Game.deck_rules.max_copies, "copies after the limit")


func test_deck_cannot_grow_past_maximum() -> void:
	var builder := _builder({})
	for id: String in ["mend", "ember_bolt", "knife_fan", "frost_nova", "returning_axe",
			"spike_trap", "stone_ward"]:
		for i: int in 3:
			builder.add(id)
	check_equal(builder.size(), Game.deck_rules.max_size, "deck stops at the maximum")
	check_equal(builder.check_add("quickstep"), DeckBuilder.AddCheck.DECK_FULL, "full deck")
	check(builder.is_valid(), "full deck is valid")


func test_deck_below_minimum_is_invalid() -> void:
	var builder := _builder({"mend": 3, "ember_bolt": 3, "knife_fan": 3, "frost_nova": 1})
	check(builder.is_valid(), "ten cards are valid")
	check(builder.remove("frost_nova"), "card can be removed")
	check(not builder.counts.has("frost_nova"), "last copy removes the entry")
	check(not builder.is_valid(), "nine cards are too few")
	check(not builder.remove("frost_nova"), "removing a missing card does nothing")


func test_deck_can_hold_five_copies_but_not_six() -> void:
	var collection: Dictionary[String, int] = {"mend": 6, "ember_bolt": 6}
	check(DeckBuilder.is_valid_deck({"mend": 5, "ember_bolt": 5}, collection, Game.deck_rules),
			"five copies of each")
	check(not DeckBuilder.is_valid_deck({"mend": 6, "ember_bolt": 5}, collection,
			Game.deck_rules), "six copies")


func test_editing_does_not_touch_the_original() -> void:
	var deck: Dictionary[String, int] = {"mend": 3}
	_builder(deck).remove("mend")
	check_equal(deck["mend"], 3, "original deck")


func test_starter_deck_is_valid_and_common() -> void:
	var profile := new_profile()
	check(DeckBuilder.is_valid_deck(profile.deck, profile.collection, Game.deck_rules),
			"starter deck follows the rules")
	for id: String in profile.deck:
		check_equal(Game.cards.get_card(id).rarity, Rarity.Tier.COMMON, id)
