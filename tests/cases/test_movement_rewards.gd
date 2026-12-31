extends TestCase
## Shrines, elite edge spawns, and the lower gold of normal enemies.

const STEP := 1.0 / 60.0
const HUSK: EnemyData = preload("res://data/enemies/husk.tres")
const GNAT: EnemyData = preload("res://data/enemies/gnat.tres")
const BRUTE: EnemyData = preload("res://data/enemies/brute.tres")
const HEXER: EnemyData = preload("res://data/enemies/hexer.tres")
const OOZE: EnemyData = preload("res://data/enemies/ooze.tres")
const OOZELING: EnemyData = preload("res://data/enemies/oozeling.tres")
const ELITE: EnemyData = preload("res://data/enemies/elite.tres")
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")


func _quiet_run() -> Run:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	run.experience.level = 1000
	return run


func _wait(run: Run, seconds: float) -> void:
	for i: int in ceili(seconds / STEP):
		run.step(STEP, Vector2.ZERO)


func _on_screen_edge(run: Run, at: Vector2) -> bool:
	var offset := at - run.player.position
	var half := run.get_viewport_rect().size * 0.5
	var inside := absf(offset.x) <= half.x + 1.0 and absf(offset.y) <= half.y + 1.0
	var near_edge := absf(offset.x) >= half.x - 50.0 or absf(offset.y) >= half.y - 50.0
	return inside and near_edge


func test_normal_gold_is_lower_than_before() -> void:
	check_near(HUSK.coin_chance, 0.25, 0.0001, "husk chance, was 0.5")
	check_equal(HUSK.coin_value, 1, "husk value")
	check_near(GNAT.coin_chance, 0.18, 0.0001, "gnat chance, was 0.35")
	check_equal(GNAT.coin_value, 1, "gnat value")
	check_near(BRUTE.coin_chance, 1.0, 0.0001, "brute chance")
	check_equal(BRUTE.coin_value, 2, "brute value, was 4")
	check_near(HEXER.coin_chance, 0.4, 0.0001, "hexer chance, was 0.8")
	check_equal(HEXER.coin_value, 2, "hexer value")
	check_near(OOZE.coin_chance, 0.25, 0.0001, "ooze chance, was 0.5")
	check_equal(OOZE.coin_value, 1, "ooze value")
	check_near(OOZELING.coin_chance, 0.1, 0.0001, "oozeling chance, was 0.2")
	check_equal(OOZELING.coin_value, 1, "oozeling value")
	check_equal(WARDEN.coin_value, 40, "boss gold stays")


func test_brute_now_drops_two_gold() -> void:
	var run := _quiet_run()
	run.hit(run.horde.spawn(BRUTE, run.player.position), 100000.0)
	_wait(run, 1.0)
	check_equal(run.coins, 2, "brute gold")
	await end_run(run)


func test_elite_is_tougher_and_pays_more() -> void:
	check(ELITE.is_elite, "elite flag")
	check(not ELITE.is_boss, "elite is not a boss")
	check(ELITE.max_hp > BRUTE.max_hp, "tougher than a brute")
	check(ELITE.xp > BRUTE.xp, "more xp than a brute")
	check(ELITE.coin_value > BRUTE.coin_value, "more gold than a brute")
	check(ELITE.xp > HUSK.xp, "more xp than a husk")
	check(ELITE.coin_value > HUSK.coin_value, "more gold than a husk")
	check_equal(Game.wave_table.elite, ELITE, "wave table elite")
	for entry: SpawnEntry in Game.wave_table.entries:
		check(entry.enemy != ELITE, "elites stay out of the normal waves")


func test_elite_kill_drops_more_xp_and_gold() -> void:
	var run := _quiet_run()
	run.hit(run.horde.spawn(ELITE, run.player.position), 100000.0)
	check_equal(run.gem_field.count(), 1, "one gem")
	_wait(run, 1.0)
	check_equal(run.experience.xp, ELITE.xp, "elite xp")
	check_equal(run.coins, ELITE.coin_value, "elite gold")
	check(run.coins > 2, "more gold than a brute")
	await end_run(run)


func test_elite_spawns_only_at_the_screen_edge() -> void:
	var run := _quiet_run()
	for i: int in 12:
		var elite := run.spawn_elite()
		check(elite.data.is_elite, "spawned an elite")
		check(_on_screen_edge(run, elite.position), "elite at the screen edge")
		check(elite.position.distance_to(run.player.position) < run.spawn_distance() - 20.0,
				"elite is not off-screen like a normal spawn")
		run.horde.damage(elite, 100000.0, Vector2.ZERO)
		run.horde.tick(STEP)
	await end_run(run)


func test_first_elite_appears_on_its_timer_at_the_edge() -> void:
	var run := _quiet_run()
	_wait(run, Game.balance.elite_first_delay - 0.2)
	check_equal(run.horde.living_elites().size(), 0, "no elite yet")
	_wait(run, 0.4)
	var elites := run.horde.living_elites()
	check_equal(elites.size(), 1, "one elite")
	check(_on_screen_edge(run, elites[0].position), "timed elite at the edge")
	await end_run(run)


func test_normal_enemies_still_spawn_off_screen() -> void:
	var run := _quiet_run()
	var point := run.random_spawn_point()
	check_near(point.distance_to(run.player.position), run.spawn_distance(), 0.01,
			"normal spawn distance")
	check(not _on_screen_edge(run, point), "normal spawn is outside the screen")
	await end_run(run)


func test_shrine_appears_away_from_the_player_with_timer_and_reward() -> void:
	var run := _quiet_run()
	_wait(run, Game.balance.shrine_first_delay - 0.2)
	check_equal(run.shrine_field.count(), 0, "no shrine yet")
	_wait(run, 0.4)
	var shrine := run.shrine_field.current()
	check(shrine != null, "a shrine appeared")
	check_near(shrine.position.distance_to(run.player.position), Game.balance.shrine_distance,
			0.01, "away from the player")
	check(shrine.reward_label.text.length() > 0, "reward is visible")
	check(shrine.timer_label.text.contains("s"), "timer is visible")
	check(shrine.remaining > 0.0, "timer is running")
	check(shrine.visible, "shrine is on screen")
	await end_run(run)


func test_reaching_a_coin_shrine_pays_coins() -> void:
	var run := _quiet_run()
	var shrine := run.spawn_shrine(Shrine.Reward.COINS, run.player.position)
	check_equal(shrine.reward_label.text, "%d coins" % Game.balance.shrine_coins, "coin reward shown")
	run.step(STEP, Vector2.ZERO)
	check_equal(run.coins, Game.balance.shrine_coins, "coins paid")
	check_equal(run.shrine_field.count(), 0, "shrine is gone")
	await end_run(run)


func test_reaching_a_card_shrine_draws_a_card() -> void:
	var run := _quiet_run()
	var before := run.pile.discard_count()
	var played: Array[String] = []
	run.card_played.connect(func(card: CardData, _echo: bool) -> void: played.append(card.id))
	run.spawn_shrine(Shrine.Reward.CARD, run.player.position)
	run.step(STEP, Vector2.ZERO)
	check_equal(played.size(), 1, "a card was played")
	check_equal(run.pile.discard_count(), before + 1, "drawn from the deck")
	check_equal(run.coins, 0, "no coins from a card shrine")
	await end_run(run)


func test_reaching_a_buff_shrine_gives_a_short_buff() -> void:
	var run := _quiet_run()
	run.spawn_shrine(Shrine.Reward.BUFF, run.player.position)
	run.step(STEP, Vector2.ZERO)
	check_near(run.player.buffs.total(BuffTracker.Stat.DAMAGE), Game.balance.shrine_buff_amount,
			0.001, "damage buff")
	check(run.damage_multiplier() > 1.0, "buff raises damage")
	_wait(run, Game.balance.shrine_buff_duration + 0.1)
	check_near(run.player.buffs.total(BuffTracker.Stat.DAMAGE), 0.0, 0.001, "buff ran out")
	await end_run(run)


func test_shrine_pays_nothing_if_it_fades() -> void:
	var run := _quiet_run()
	var shrine := run.spawn_shrine(Shrine.Reward.COINS,
			run.player.position + Vector2(Game.balance.shrine_distance, 0.0))
	check_equal(shrine.reward, Shrine.Reward.COINS, "coin shrine")
	_wait(run, Game.balance.shrine_lifetime + 0.1)
	check_equal(run.shrine_field.count(), 0, "faded")
	check_equal(run.coins, 0, "no coins after fade")
	check_equal(run.pile.discard_count(), 0, "no card after fade")
	check_near(run.player.buffs.total(BuffTracker.Stat.DAMAGE), 0.0, 0.001, "no buff after fade")
	await end_run(run)


func test_walking_to_a_shrine_before_it_fades_claims_it() -> void:
	var run := _quiet_run()
	var shrine := run.spawn_shrine(Shrine.Reward.COINS,
			run.player.position + Vector2(Game.balance.shrine_distance, 0.0))
	var steps := 0
	while run.shrine_field.count() > 0 and steps < 600:
		run.step(STEP, Vector2.RIGHT)
		steps += 1
	check(run.shrine_field.count() == 0, "claimed")
	check_equal(run.coins, Game.balance.shrine_coins, "paid after walking")
	check(shrine.claimed, "claimed flag")
	check(not shrine.faded, "did not fade")
	await end_run(run)
