extends TestCase

const STEP := 1.0 / 60.0


func _surround(run: Run, count: int, distance: float) -> void:
	for i: int in count:
		var at := Vector2.from_angle(TAU * i / count) * distance * (1.0 + 0.4 * (i % 3))
		run.horde.spawn(preload("res://data/enemies/brute.tres"), run.player.position + at)


func _total_hp(run: Run) -> float:
	var total := 0.0
	for enemy: Enemy in run.horde.in_radius(run.player.position, 5000.0):
		total += enemy.hp
	return total


func test_cards_have_the_planned_rarities() -> void:
	check_equal(Game.cards.all.size(), 27, "cards")
	check_equal(Game.cards.with_rarity(Rarity.Tier.COMMON).size(), 9, "common")
	check_equal(Game.cards.with_rarity(Rarity.Tier.RARE).size(), 8, "rare")
	check_equal(Game.cards.with_rarity(Rarity.Tier.SUPER_RARE).size(), 6, "super rare")
	check_equal(Game.cards.with_rarity(Rarity.Tier.MYTHIC).size(), 4, "mythic")


func test_card_data_is_complete() -> void:
	for card: CardData in Game.cards.all:
		check_equal(card.get_problems().size(), 0, card.id)
		check_equal(card.id, card.resource_path.get_file().get_basename(), "id matches file name")


func test_every_card_casts_at_every_upgrade_level() -> void:
	for card: CardData in Game.cards.all:
		for level: int in card.upgrade_limit() + 1:
			await _check_cast(card.upgraded(level))


func _check_cast(card: CardData) -> void:
	var run := start_run({"stone_ward": 1})
	run.draw_timer = 1000.0
	_surround(run, 24, 90.0)
	run.step(STEP, Vector2.ZERO)
	run.player.vitals.hp = 50.0
	var enemy_hp := _total_hp(run)
	run.play_card(card)
	var changed_player := run.player.vitals.shield > 0.0 or run.player.vitals.hp > 50.0 \
			or not run.player.buffs.active.is_empty() or run.echo_charges > 0 \
			or run.player.vitals.max_hp < run.balance.max_hp
	run.player.vitals.invulnerable_time = 100.0
	var was_frozen := run.horde.is_frozen()
	for i: int in 240:
		run.step(STEP, Vector2.ZERO)
	check(changed_player or was_frozen or _total_hp(run) < enemy_hp or run.kills > 0,
			"%s +%d has no effect" % [card.id, card.upgrade_level])
	await end_run(run)


func test_every_card_casts_without_enemies() -> void:
	for card: CardData in Game.cards.all:
		var run := start_run({"mend": 1})
		run.draw_timer = 1000.0
		run.play_card(card)
		for i: int in 30:
			run.step(STEP, Vector2.RIGHT)
		check(not run.is_over, card.id)
		await end_run(run)


func test_card_is_drawn_every_two_seconds() -> void:
	var run := start_run({"stone_ward": 10})
	run.player.vitals.invulnerable_time = 1000.0
	var times := PackedFloat32Array()
	run.card_played.connect(
			func(_card: CardData, _echo: bool) -> void: times.append(run.elapsed))
	while times.size() < 6:
		run.step(STEP, Vector2.ZERO)
	for i: int in range(1, times.size()):
		check_near(times[i] - times[i - 1], 2.0, 0.03, "interval %d" % i)
	await end_run(run)


func test_echo_repeats_the_next_cards() -> void:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	var played := PackedStringArray()
	run.card_played.connect(func(card: CardData, is_echo: bool) -> void:
		played.append(card.id + ("*" if is_echo else "")))
	run.play_card(Game.cards.get_card("echo_rune"))
	for id: String in ["mend", "echo_rune", "stone_ward"]:
		run.play_card(Game.cards.get_card(id))
		for i: int in 60:
			run.step(STEP, Vector2.ZERO)
	check_equal(played, PackedStringArray(["echo_rune", "mend", "mend*", "echo_rune",
			"stone_ward", "stone_ward*"]), "cast order")
	check_equal(run.echo_charges, 0, "charges left")
	await end_run(run)


func test_phoenix_revives_once() -> void:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	run.play_card(Game.cards.get_card("phoenix_soul"))
	run.player.take_hit(1000.0)
	check(not run.is_over, "first death is prevented")
	check(run.player.vitals.hp > 0.0, "has hp again")
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(1000.0)
	check(run.is_over, "second death ends the run")
	await end_run(run)


func test_stasis_stops_the_horde() -> void:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	var enemy := run.horde.spawn(preload("res://data/enemies/husk.tres"), Vector2(200, 0))
	run.play_card(Game.cards.get_card("stasis"))
	run.step(STEP, Vector2.ZERO)
	var before := enemy.position
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(enemy.position, before, "frozen position")
	for i: int in 240:
		run.step(STEP, Vector2.ZERO)
	check(enemy.position.distance_to(before) > 20.0, "moves again afterwards")
	await end_run(run)


func test_death_banks_the_coins_once() -> void:
	var run := start_run({"mend": 1})
	var before := Game.profile.coins
	run.coins = 33
	run.finish()
	run.finish()
	check_equal(Game.profile.coins, before + 33, "coins in the profile")
	check_equal(SaveStore.new(TEST_SAVE).load_profile().coins, before + 33, "coins in the save")
	await end_run(run)


## Plays with all cards against a full horde for a while.
func test_long_run_with_every_card() -> void:
	var deck: Dictionary[String, int] = {}
	for card: CardData in Game.cards.all:
		deck[card.id] = 1
	var run := start_run(deck)
	run.level_up_offered.connect(
			func(ids: Array[String]) -> void: run.choose_upgrade.call_deferred(ids[0]))
	run.elapsed = 300.0
	for i: int in 60 * 60:
		run.player.vitals.hp = 100.0
		run.step(STEP, Vector2.from_angle(i * 0.01))
		if run.is_choosing:
			await host.get_tree().process_frame
	check(not run.is_over, "still running")
	check(run.kills > 100, "killed %d" % run.kills)
	check(run.coins > 0, "collected coins")
	await end_run(run)
