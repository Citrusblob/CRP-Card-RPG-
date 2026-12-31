extends TestCase

const CARD_SCENE := preload("res://ui/card_view.tscn")


func test_common_and_rare_cards_are_not_highlighted() -> void:
	for id: String in ["mend", "boulder"]:
		var view := await _shown_card(id)
		view.highlight_pull()
		check(not view.is_pull_highlighted(), "%s stays plain" % id)
		check_equal(view.pull_highlight_tier(), Rarity.Tier.COMMON, "%s highlight tier" % id)
		check(not (view.get_node("%PullBanner") as Label).visible, "%s has no banner" % id)
		view.queue_free()
		await host.get_tree().process_frame


func test_super_rare_and_mythic_highlights_differ() -> void:
	var super_rare := await _shown_card("ricochet_lance")
	super_rare.highlight_pull()
	check(super_rare.is_pull_highlighted(), "super rare is highlighted")
	check_equal(super_rare.pull_highlight_tier(), Rarity.Tier.SUPER_RARE, "super rare tier")
	var super_banner := super_rare.get_node("%PullBanner") as Label
	check(super_banner.visible, "super rare banner")
	check_equal(super_banner.text, "SUPER RARE", "super rare banner text")

	var mythic := await _shown_card("sentry")
	mythic.highlight_pull()
	check(mythic.is_pull_highlighted(), "mythic is highlighted")
	check_equal(mythic.pull_highlight_tier(), Rarity.Tier.MYTHIC, "mythic tier")
	var mythic_banner := mythic.get_node("%PullBanner") as Label
	check(mythic_banner.visible, "mythic banner")
	check_equal(mythic_banner.text, "MYTHIC", "mythic banner text")
	check(super_banner.text != mythic_banner.text, "banners tell the rarities apart")

	super_rare.queue_free()
	mythic.queue_free()
	await host.get_tree().process_frame


func test_turning_a_card_face_down_clears_the_highlight() -> void:
	var view := await _shown_card("sentry")
	view.highlight_pull()
	view.set_face_down(true)
	check(not view.is_pull_highlighted(), "highlight hides with the face")
	check(not (view.get_node("%PullBanner") as Label).visible, "banner hides with the face")
	view.queue_free()
	await host.get_tree().process_frame


func test_shop_highlights_super_rare_and_mythic_pulls() -> void:
	var pack := Game.booster_pack
	var old_odds := pack.odds
	var old_last := pack.last_card_odds
	pack.odds = _only(Rarity.Tier.SUPER_RARE)
	pack.last_card_odds = _only(Rarity.Tier.MYTHIC)
	Game.profile.coins = pack.price * 2

	var shop := (load(Screens.SHOP) as PackedScene).instantiate()
	host.add_child(shop)
	await host.get_tree().process_frame
	(shop.get_node("%BuyButton") as Button).pressed.emit()
	await host.get_tree().create_timer(4.0).timeout
	check(not (shop.get_node("%BuyButton") as Button).disabled, "pack finished opening")

	var cards := shop.get_node("%Cards") as HBoxContainer
	check_equal(cards.get_child_count(), pack.cards_per_pack, "revealed cards")
	for i: int in cards.get_child_count():
		var view := cards.get_child(i) as CardView
		var special := view.card.rarity >= Rarity.Tier.SUPER_RARE
		check_equal(view.is_pull_highlighted(), special, "%s highlight" % view.card.id)
		if special:
			check_equal(view.pull_highlight_tier(), view.card.rarity, "%s highlight tier" % view.card.id)
			check_equal((view.get_node("%PullBanner") as Label).text,
					Rarity.label(view.card.rarity).to_upper(), "%s banner" % view.card.id)
		else:
			check(false, "forced pack rolled %s" % Rarity.label(view.card.rarity))
	check_equal((cards.get_child(cards.get_child_count() - 1) as CardView).card.rarity,
			Rarity.Tier.MYTHIC, "last card is mythic")

	shop.queue_free()
	pack.odds = old_odds
	pack.last_card_odds = old_last
	await host.get_tree().process_frame


func test_shop_leaves_common_and_rare_pulls_plain() -> void:
	var pack := Game.booster_pack
	var old_odds := pack.odds
	var old_last := pack.last_card_odds
	pack.odds = _only(Rarity.Tier.COMMON)
	pack.last_card_odds = _only(Rarity.Tier.RARE)
	Game.profile.coins = pack.price * 2

	var shop := (load(Screens.SHOP) as PackedScene).instantiate()
	host.add_child(shop)
	await host.get_tree().process_frame
	(shop.get_node("%BuyButton") as Button).pressed.emit()
	await host.get_tree().create_timer(4.0).timeout
	check(not (shop.get_node("%BuyButton") as Button).disabled, "pack finished opening")

	var cards := shop.get_node("%Cards") as HBoxContainer
	for i: int in cards.get_child_count():
		var view := cards.get_child(i) as CardView
		check(view.card.rarity <= Rarity.Tier.RARE, "%s is common or rare" % view.card.id)
		check(not view.is_pull_highlighted(), "%s stays plain" % view.card.id)
		check(not (view.get_node("%PullBanner") as Label).visible, "%s has no banner" % view.card.id)

	shop.queue_free()
	pack.odds = old_odds
	pack.last_card_odds = old_last
	await host.get_tree().process_frame


func _shown_card(id: String) -> CardView:
	var view := CARD_SCENE.instantiate() as CardView
	host.add_child(view)
	await host.get_tree().process_frame
	view.show_card(Game.cards.get_card(id))
	view.set_face_down(false)
	return view


func _only(tier: Rarity.Tier) -> PackOdds:
	var odds := PackOdds.new()
	odds.common = 0.0
	odds.rare = 0.0
	odds.super_rare = 0.0
	odds.mythic = 0.0
	match tier:
		Rarity.Tier.COMMON:
			odds.common = 1.0
		Rarity.Tier.RARE:
			odds.rare = 1.0
		Rarity.Tier.SUPER_RARE:
			odds.super_rare = 1.0
		_:
			odds.mythic = 1.0
	return odds
