extends TestCase


func test_pack_costs_its_price_and_fills_the_collection() -> void:
	var profile := new_profile()
	var pack := Game.booster_pack
	profile.coins = pack.price + 7
	var owned_before := DeckBuilder.total(profile.collection)
	var cards := PackOpener.buy(profile, pack, Game.cards, seeded_rng())
	check_equal(cards.size(), pack.cards_per_pack, "cards in the pack")
	check_equal(profile.coins, 7, "coins left")
	check_equal(DeckBuilder.total(profile.collection), owned_before + cards.size(), "cards owned")
	check_equal(profile.packs_opened, 1, "packs opened")


func test_pack_needs_enough_coins() -> void:
	var profile := new_profile()
	profile.coins = Game.booster_pack.price - 1
	var before := profile.collection.duplicate()
	check(PackOpener.buy(profile, Game.booster_pack, Game.cards, seeded_rng()).is_empty(),
			"no cards")
	check_equal(profile.coins, Game.booster_pack.price - 1, "coins are kept")
	check_equal(profile.collection, before, "collection is unchanged")


func test_duplicates_count_as_copies() -> void:
	var profile := new_profile()
	var before := profile.owned("mend")
	profile.add_card("mend")
	profile.add_card("mend")
	check_equal(profile.owned("mend"), before + 2, "copies of Mend")


func test_rolls_match_the_listed_odds() -> void:
	var rng := seeded_rng(42)
	var rolls := 40000
	for odds: PackOdds in [Game.booster_pack.odds, Game.booster_pack.last_card_odds]:
		var counts: Dictionary[Rarity.Tier, int] = {}
		for i: int in rolls:
			var tier := odds.roll(rng)
			counts[tier] = counts.get(tier, 0) + 1
		var total := 0.0
		for tier: Rarity.Tier in Rarity.TIERS:
			total += odds.chance(tier)
			check_near(float(counts.get(tier, 0)) / rolls, odds.chance(tier), 0.01,
					Rarity.label(tier))
		check_near(total, 1.0, 0.0001, "chances add up")


func test_last_card_is_never_common() -> void:
	var rng := seeded_rng(5)
	for i: int in 300:
		var cards := PackOpener.roll(Game.booster_pack, Game.cards, rng)
		if cards[-1].rarity == Rarity.Tier.COMMON:
			check(false, "pack %d ends with a common card" % i)
	check(true, "300 packs opened")


func test_missing_rarity_falls_back() -> void:
	var pack := BoosterPack.new()
	pack.odds = PackOdds.new()
	pack.odds.common = 0.0
	pack.odds.rare = 0.0
	pack.odds.super_rare = 0.0
	pack.odds.mythic = 1.0
	var library := CardLibrary.new([Game.cards.get_card("mend")] as Array[CardData])
	check_equal(PackOpener.roll(pack, library, seeded_rng())[0].id, "mend", "fallback card")
