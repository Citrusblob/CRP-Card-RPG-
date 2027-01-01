extends TestCase
## Boulder, Inner Sight and Healthy Sacrifice: the cards that change drawing.

const STEP := 1.0 / 60.0

var _played := PackedStringArray()


## Starts a run in which nothing is drawn unless the test asks for it.
func _start(deck: Dictionary[String, int]) -> Run:
	var run := start_run(deck)
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	run.card_played.connect(func(card: CardData, is_echo: bool) -> void:
		_played.append(card.id + ("*" if is_echo else "")))
	return run


func _play(run: Run, id: String) -> void:
	run.play_card(run.upgrades.get_card(id))


func _wait(run: Run, seconds: float) -> void:
	for i: int in ceili(seconds / STEP):
		run.step(STEP, Vector2.ZERO)


func _draw_now(run: Run) -> void:
	run.draw_timer = 0.0
	run.step(STEP, Vector2.ZERO)


func _copies(run: Run) -> int:
	return run.pile.draw_count() + run.pile.discard_count()


func test_boulder_hits_an_area() -> void:
	var run := _start({"mend": 1})
	var center := Vector2(200, 0)
	var enemies: Array[Enemy] = []
	for i: int in 6:
		enemies.append(run.horde.spawn(preload("res://data/enemies/warden.tres"),
				center + Vector2.from_angle(TAU * i / 6) * 50.0))
	run.step(STEP, Vector2.ZERO)
	var hp := enemies[0].hp
	_play(run, "boulder")
	_wait(run, 1.0)
	for enemy: Enemy in enemies:
		check_near(hp - enemy.hp, 130.0, 0.01, "damage")
	await end_run(run)


func test_boulder_delays_only_the_next_draw() -> void:
	var run := start_run({"boulder": 1, "stone_ward": 9})
	run.player.vitals.invulnerable_time = 1000.0
	var times: Array[float] = []
	var ids: Array[String] = []
	run.card_played.connect(func(card: CardData, _echo: bool) -> void:
		times.append(run.elapsed)
		ids.append(card.id))
	# So high that the kills do not lead to a level-up, which would change the delay.
	run.experience.level = 1000
	while times.size() < 25:
		run.step(STEP, Vector2.ZERO)
	check(ids.slice(0, 24).has("boulder"), "boulder was drawn")
	for i: int in 24:
		check_near(times[i + 1] - times[i], 3.5 if ids[i] == "boulder" else 2.0, 0.03,
				"wait after %s" % ids[i])
	await end_run(run)


func test_delay_is_known_to_the_hud_until_the_next_draw() -> void:
	var run := _start({"boulder": 5})
	_draw_now(run)
	check_near(run.draw_delay, 1.5, 0.001, "added to the wait")
	check_near(run.draw_timer, 3.5, 0.03, "timer")
	_draw_now(run)
	check_near(run.draw_delay, 1.5, 0.001, "does not pile up")
	await end_run(run)


func test_inner_sight_plays_the_next_card_at_once() -> void:
	var run := _start({"stone_ward": 3})
	_play(run, "inner_sight")
	check_equal(_played, PackedStringArray(["inner_sight", "stone_ward"]), "cast order")
	check_equal(run.pile.discard_count(), 1, "the drawn card is discarded")
	check_near(run.draw_timer, 1000.0, 0.001, "the timer goes on as before")
	await end_run(run)


func test_inner_sight_draws_more_cards_when_upgraded() -> void:
	var run := _start({"stone_ward": 5})
	run.upgrades.upgrade("inner_sight")
	run.upgrades.upgrade("inner_sight")
	_play(run, "inner_sight")
	check_equal(_played.count("stone_ward"), 2, "cards")
	await end_run(run)


func test_inner_sight_chain_reaches_a_normal_card() -> void:
	var run := _start({"inner_sight": 2, "stone_ward": 1})
	for i: int in 10:
		_played.clear()
		_draw_now(run)
		check_equal(_played[-1], "stone_ward", "chain %d ends with the other card" % i)
	await end_run(run)


func test_deck_of_only_inner_sight_does_not_loop() -> void:
	var limit := Game.balance.max_instant_draws
	for level: int in 3:
		var run := _start({"inner_sight": 5})
		for i: int in level:
			run.upgrades.upgrade("inner_sight")
		for i: int in 20:
			_played.clear()
			_draw_now(run)
			check_equal(_played.size(), 1 + limit, "cards in timed draw %d" % i)
		await end_run(run)


func test_echoed_inner_sights_do_not_loop() -> void:
	var limit := Game.balance.max_instant_draws
	var run := _start({"inner_sight": 5, "echo_rune": 5})
	for i: int in 30:
		_played.clear()
		run.draw_timer = 0.0
		_wait(run, 1.9)
		var drawn := 0
		for id: String in _played:
			drawn += 0 if id.ends_with("*") else 1
		check(drawn <= 1 + limit, "%d cards drawn" % drawn)
	await end_run(run)


func test_echoed_inner_sight_draws_another_card() -> void:
	var run := _start({"stone_ward": 3})
	run.echo_charges = 1
	_play(run, "inner_sight")
	_wait(run, 1.0)
	check_equal(_played, PackedStringArray(["inner_sight", "stone_ward", "inner_sight*",
			"stone_ward"]), "cast order")
	check_equal(run.echo_charges, 0, "Inner Sight used the charge, not the card it drew")
	await end_run(run)


func test_echoed_boulder_delays_twice() -> void:
	var run := _start({"boulder": 5})
	run.echo_charges = 1
	_draw_now(run)
	_wait(run, 0.5)
	check_equal(_played, PackedStringArray(["boulder", "boulder*"]), "casts")
	check_near(run.draw_delay, 3.0, 0.001, "added to the wait")
	await end_run(run)


func test_sacrifice_changes_the_run() -> void:
	var run := _start({"healthy_sacrifice": 1, "stone_ward": 9})
	run.play_card(Game.cards.get_card("healthy_sacrifice"))
	check_near(run.player.vitals.max_hp, 80.0, 0.001, "maximum HP")
	check_near(run.player.vitals.hp, 80.0, 0.001, "HP above the maximum is lost")
	check_near(run.draw_interval(), 1.9, 0.001, "time between draws")
	run.player.vitals.hp = 30.0
	run.play_card(Game.cards.get_card("healthy_sacrifice"))
	check_near(run.player.vitals.hp, 30.0, 0.001, "HP below the maximum stays")
	run.player.heal(1000.0)
	check_near(run.player.vitals.hp, 60.0, 0.001, "healing stops at the new maximum")
	await end_run(run)


func test_only_the_played_sacrifice_leaves_the_deck() -> void:
	var saved := Game.profile.to_dict().duplicate(true)
	var run := _start({"healthy_sacrifice": 3, "stone_ward": 7})
	var plays := 0
	while plays < 3:
		_played.clear()
		_draw_now(run)
		plays += _played.count("healthy_sacrifice")
		check_equal(_copies(run), 10 - plays, "cards in the deck")
	for i: int in 30:
		_draw_now(run)
	check_equal(_played.count("healthy_sacrifice"), 1, "not drawn again")
	check_equal(run.pile.remaining(), {"stone_ward": 7} as Dictionary[String, int], "rest")
	run.finish()
	check_equal(Game.profile.deck, saved["deck"], "saved deck")
	check_equal(Game.profile.collection, saved["collection"], "saved collection")
	await end_run(run)


func test_sacrifice_never_kills() -> void:
	var run := _start({"healthy_sacrifice": 5, "mend": 5})
	run.echo_charges = 5
	for i: int in 40:
		run.draw_timer = 0.0
		_wait(run, 0.5)
	check_equal(_played.count("healthy_sacrifice"), 5, "sacrifices")
	check(not run.is_over, "still alive")
	check_near(run.player.vitals.max_hp, run.balance.min_max_hp, 0.001, "maximum HP")
	check(run.player.vitals.hp > 0.0, "has HP")
	await end_run(run)


func test_draw_interval_has_a_floor() -> void:
	var run := _start({"mend": 1})
	for i: int in 5:
		run.upgrades.upgrade("healthy_sacrifice")
	for i: int in 30:
		_play(run, "healthy_sacrifice")
	check_near(run.draw_interval(), run.balance.min_draw_interval, 0.001, "time between draws")
	check(run.draw_timer > 990.0, "the current wait is not shortened below the floor")
	await end_run(run)


func test_echoed_sacrifice_costs_twice_but_removes_one_copy() -> void:
	var run := _start({"healthy_sacrifice": 5})
	run.echo_charges = 1
	_draw_now(run)
	_wait(run, 0.5)
	check_equal(_played, PackedStringArray(["healthy_sacrifice", "healthy_sacrifice*"]), "casts")
	check_equal(_copies(run), 4, "copies left")
	check_near(run.player.vitals.max_hp, 60.0, 0.001, "maximum HP")
	check_near(run.draw_interval(), 1.8, 0.001, "time between draws")
	await end_run(run)


func test_used_up_sacrifice_is_not_offered() -> void:
	var run := _start({"healthy_sacrifice": 2, "stone_ward": 3})
	var offered := func() -> Array[String]:
		return run.upgrades.roll_choices(run.pile.remaining(), 3, run.rng)
	check((offered.call() as Array).has("healthy_sacrifice"), "offered with two copies")
	while run.pile.remaining().get("healthy_sacrifice", 0) > 0:
		_draw_now(run)
	run.experience.add(run.experience.needed())
	run.step(STEP, Vector2.ZERO)
	check_equal(run.get_offered(), ["stone_ward"] as Array[String], "choices without copies")
	await end_run(run)


func test_only_inner_sights_are_left_after_the_sacrifices() -> void:
	var run := _start({"healthy_sacrifice": 5, "inner_sight": 5})
	run.echo_charges = 20
	for i: int in 60:
		run.draw_timer = 0.0
		_wait(run, 0.8)
	check_equal(run.pile.remaining(), {"inner_sight": 5} as Dictionary[String, int], "deck")
	check(not run.is_over, "run goes on")
	await end_run(run)


func test_a_deck_can_become_empty() -> void:
	var run := _start({"healthy_sacrifice": 2})
	for i: int in 5:
		_draw_now(run)
	check_equal(_played.size(), 2, "cards played")
	run.experience.add(run.experience.needed())
	run.step(STEP, Vector2.ZERO)
	check(not run.is_choosing, "a level-up heals when no card is left")
	await end_run(run)


func test_next_run_has_the_full_deck_and_health() -> void:
	var deck: Dictionary[String, int] = {"healthy_sacrifice": 5, "mend": 5}
	var run := _start(deck)
	for i: int in 12:
		_draw_now(run)
	await end_run(run)
	var next := _start(deck)
	check_equal(next.pile.remaining(), deck, "deck")
	check_near(next.player.vitals.max_hp, next.balance.max_hp, 0.001, "maximum HP")
	check_near(next.draw_interval(), next.balance.draw_interval, 0.001, "time between draws")
	await end_run(next)


func test_new_cards_come_in_packs_at_their_rarity() -> void:
	var opener_rng := seeded_rng(4)
	var found: Dictionary[String, bool] = {}
	for i: int in 400:
		var profile := new_profile()
		profile.coins = Game.booster_pack.price
		for card: CardData in PackOpener.buy(profile, Game.booster_pack, Game.cards, opener_rng):
			found[card.id] = true
	for id: String in ["boulder", "inner_sight", "healthy_sacrifice"]:
		check(found.has(id), "%s is in packs" % id)
