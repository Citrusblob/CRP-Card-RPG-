extends TestCase

const STEP := 1.0 / 60.0


func _library(cards: Array[CardData]) -> CardLibrary:
	return CardLibrary.new(cards)


func _give_levels(run: Run, count: int) -> void:
	for i: int in count:
		run.experience.add(run.experience.needed() - run.experience.xp)


func test_xp_needed_grows() -> void:
	for level: int in range(1, 60):
		check(Game.balance.xp_for_next_level(level + 1) > Game.balance.xp_for_next_level(level),
				"level %d" % level)


func test_xp_carries_over_and_can_give_several_levels() -> void:
	var experience := Experience.new(Game.balance)
	var first := Game.balance.xp_for_next_level(1)
	var second := Game.balance.xp_for_next_level(2)
	experience.add(first - 1)
	check_equal(experience.level, 1, "level just below the limit")
	experience.add(1)
	check_equal(experience.level, 2, "level at the limit")
	check_equal(experience.xp, 0, "nothing left over")
	experience.add(second + Game.balance.xp_for_next_level(3) + 2)
	check_equal(experience.level, 4, "two levels at once")
	check_equal(experience.xp, 2, "rest is kept")
	check_equal(experience.pending_level_ups, 3, "level-ups to use")


func test_every_upgrade_level_changes_a_card() -> void:
	for card: CardData in Game.cards.all:
		check(card.upgrade_limit() >= 2, "%s limit" % card.id)
		for level: int in card.upgrade_limit():
			var changed := not card.describe_upgrade(level, level + 1).is_empty()
			var stepped := false
			for upgrade: CardUpgrade in card.upgrades:
				stepped = stepped or not is_equal_approx(
						upgrade.bonus_at(level + 1), upgrade.bonus_at(level))
			if stepped:
				check(changed, "%s level %d" % [card.id, level + 1])
			else:
				check(not changed, "%s level %d stays" % [card.id, level + 1])


func test_upgraded_card_leaves_the_original_alone() -> void:
	var card := Game.cards.get_card("ember_bolt")
	var original := card.effects[0] as ProjectileEffect
	var damage := original.damage
	var count := original.count
	var better := card.upgraded(4).effects[0] as ProjectileEffect
	check(better.damage > damage, "damage grows")
	check_equal(better.count, count + 2, "one more bolt every second level")
	check_near(original.damage, damage, 0.001, "damage of the original")
	check_equal(original.count, count, "count of the original")


func test_level_up_text_matches_the_upgraded_numbers() -> void:
	var card := Game.cards.get_card("ember_bolt")
	check_equal(card.describe_upgrade(0, 1), PackedStringArray(["Damage 16 → 20"]), "level 1")
	check_equal(card.describe_upgrade(1, 2),
			PackedStringArray(["Damage 20 → 24", "Bolts 3 → 4"]), "level 2")
	check(card.upgraded(2).get_description().contains("24 damage"), "description")
	check_equal(Game.cards.get_card("quickstep").describe_upgrade(0, 1),
			PackedStringArray(["Seconds 2.5 → 2.9", "Speed bonus 60% → 70%"]), "two effects")


func test_choices_are_different_cards_from_the_deck() -> void:
	var upgrades := RunUpgrades.new(Game.cards)
	var deck: Dictionary[String, int] = {"mend": 5, "ember_bolt": 5, "stasis": 1, "echo_rune": 2}
	var seen: Dictionary[String, bool] = {}
	for rng_seed: int in 40:
		var choices := upgrades.roll_choices(deck, 3, seeded_rng(rng_seed))
		var unique: Dictionary[String, bool] = {}
		for id: String in choices:
			unique[id] = true
			seen[id] = true
			check(deck.has(id), "%s is in the deck" % id)
		check_equal(unique.size(), 3, "different cards")
	check_equal(seen.size(), deck.size(), "every card can be offered")


func test_maxed_cards_are_not_offered() -> void:
	var upgrades := RunUpgrades.new(Game.cards)
	var deck: Dictionary[String, int] = {"mend": 5, "ember_bolt": 5}
	check_equal(upgrades.roll_choices(deck, 3, seeded_rng()).size(), 2, "two cards")
	for i: int in 5:
		check(upgrades.upgrade("mend"), "upgrade %d" % (i + 1))
	check(not upgrades.upgrade("mend"), "sixth upgrade")
	check_equal(upgrades.level("mend"), 5, "level")
	check_equal(upgrades.roll_choices(deck, 3, seeded_rng()), ["ember_bolt"] as Array[String],
			"only the other card is left")


func test_cards_without_upgrades_are_not_offered() -> void:
	var plain := Game.cards.get_card("mend").duplicate() as CardData
	plain.upgrades = []
	var upgrades := RunUpgrades.new(_library([plain]))
	check(upgrades.roll_choices({"mend": 5}, 3, seeded_rng()).is_empty(), "no choices")
	check(not upgrades.upgrade("mend"), "cannot be upgraded")


func test_upgrade_applies_to_every_copy() -> void:
	var run := start_run({"stone_ward": 5})
	run.player.vitals.invulnerable_time = 1000.0
	var levels := PackedInt32Array()
	run.card_played.connect(
			func(card: CardData, _echo: bool) -> void: levels.append(card.upgrade_level))
	# Two copies are discarded and three are in the draw pile at the upgrade.
	while levels.size() < 2:
		run.step(STEP, Vector2.ZERO)
	_give_levels(run, 1)
	run.step(STEP, Vector2.ZERO)
	run.choose_upgrade("stone_ward")
	# Twelve draws go through two reshuffles.
	while levels.size() < 14:
		run.step(STEP, Vector2.ZERO)
	check_equal(levels.slice(0, 2), PackedInt32Array([0, 0]), "before the upgrade")
	check_equal(levels.slice(2).count(1), 12, "upgraded draws")
	await end_run(run)


func test_echo_uses_the_upgraded_card() -> void:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	var levels := PackedInt32Array()
	run.card_played.connect(
			func(card: CardData, _echo: bool) -> void: levels.append(card.upgrade_level))
	run.upgrades.upgrade("mend")
	run.play_card(run.upgrades.get_card("echo_rune"))
	run.play_card(run.upgrades.get_card("mend"))
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(levels, PackedInt32Array([0, 1, 1]), "rune, card, echo")
	await end_run(run)


func test_run_stands_still_during_a_choice() -> void:
	var run := start_run({"orbit_blades": 5, "mend": 5})
	run.play_card(Game.cards.get_card("orbit_blades"))
	var enemy := run.horde.spawn(preload("res://data/enemies/brute.tres"), Vector2(200, 0))
	run.step(STEP, Vector2.ZERO)
	_give_levels(run, 1)
	run.step(STEP, Vector2.ZERO)
	check(run.is_choosing, "choice is open")
	var before := [run.elapsed, run.draw_timer, enemy.position, enemy.hp, run.player.position]
	for i: int in 300:
		run.step(STEP, Vector2.RIGHT)
	check_equal([run.elapsed, run.draw_timer, enemy.position, enemy.hp, run.player.position],
			before, "time, draw timer, enemy and player")
	run.choose_upgrade("stasis")
	check(run.is_choosing, "a card that was not offered is refused")
	run.choose_upgrade("mend")
	run.step(STEP, Vector2.RIGHT)
	check(run.elapsed > before[0], "run goes on")
	await end_run(run)


func test_several_level_ups_are_offered_one_after_another() -> void:
	var run := start_run({"mend": 5, "ember_bolt": 5})
	var offers: Array[int] = []
	run.level_up_offered.connect(func(ids: Array[String]) -> void: offers.append(ids.size()))
	_give_levels(run, 3)
	run.step(STEP, Vector2.ZERO)
	for i: int in 3:
		check(run.is_choosing, "choice %d" % (i + 1))
		run.choose_upgrade("mend")
	check(not run.is_choosing, "all choices are used")
	check_equal(offers, [2, 2, 2] as Array[int], "two cards per offer")
	check_equal(run.upgrades.level("mend"), 3, "upgrade level")
	await end_run(run)


func test_fully_upgraded_deck_heals_instead() -> void:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	for i: int in 5:
		run.upgrades.upgrade("mend")
	run.player.vitals.hp = 40.0
	_give_levels(run, 2)
	run.step(STEP, Vector2.ZERO)
	check(not run.is_choosing, "no choice is shown")
	check_near(run.player.vitals.hp, 40.0 + 2.0 * Game.balance.maxed_level_heal, 0.001, "hp")
	await end_run(run)


func test_no_choice_after_death() -> void:
	var run := start_run({"mend": 5})
	_give_levels(run, 1)
	run.finish()
	run.step(STEP, Vector2.ZERO)
	check(not run.is_choosing, "no choice")
	await end_run(run)


func test_killing_enemies_gives_their_xp() -> void:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	run.experience.level = 10
	var data: EnemyData = preload("res://data/enemies/brute.tres")
	run.hit(run.horde.spawn(data, Vector2(60, 0)), 100000.0)
	check_equal(run.gem_field.count(), 1, "one gem")
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(run.gem_field.count(), 0, "gem is collected")
	check_equal(run.experience.xp, data.xp, "xp")
	await end_run(run)


func test_gem_out_of_reach_stays() -> void:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	run.gem_field.drop(1, Vector2(run.balance.pickup_radius + 20.0, 0))
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(run.gem_field.count(), 1, "gem on the ground")
	check_equal(run.experience.xp, 0, "xp")
	await end_run(run)


func test_full_field_keeps_the_value_of_every_gem() -> void:
	var run := start_run({"mend": 5})
	var total: Array[int] = [0]
	run.gem_field.collected.connect(func(value: int) -> void: total[0] += value)
	for i: int in 1000:
		run.gem_field.drop(1, Vector2.from_angle(i) * 300.0)
	check_equal(run.gem_field.count(), PickupField.MAX_PICKUPS, "gems on the ground")
	run.balance = run.balance.duplicate()
	run.balance.pickup_radius = 10000.0
	for i: int in 120:
		run.gem_field.tick(STEP)
	check_equal(total[0], 1000, "xp collected")
	await end_run(run)


func test_upgrades_are_gone_in_the_next_run() -> void:
	var before := Game.profile.to_dict().duplicate(true)
	var run := start_run({"ember_bolt": 5, "mend": 5})
	_give_levels(run, 1)
	run.step(STEP, Vector2.ZERO)
	run.choose_upgrade("ember_bolt")
	check_equal(run.upgrades.level("ember_bolt"), 1, "level in the first run")
	run.finish()
	await end_run(run)

	check_equal(Game.profile.deck, before["deck"], "saved deck")
	check_equal(Game.profile.collection, before["collection"], "saved collection")
	check(not FileAccess.get_file_as_string(TEST_SAVE).contains("upgrade"), "save file")
	var next := start_run({"ember_bolt": 5, "mend": 5})
	check_equal(next.experience.level, 1, "level")
	check_equal(next.experience.xp, 0, "xp")
	check_equal(next.upgrades.level("ember_bolt"), 0, "upgrade level")
	check_equal(next.upgrades.get_card("ember_bolt"), Game.cards.get_card("ember_bolt"), "card")
	await end_run(next)
