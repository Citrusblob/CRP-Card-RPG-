extends TestCase
## Rare magnet consumable: drops, holding, using, and ordinary pickups.

const STEP := 1.0 / 60.0
const HUSK: EnemyData = preload("res://data/enemies/husk.tres")
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")


func _start() -> Run:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	run.experience.level = 1000
	return run


func test_listed_drop_chances() -> void:
	check_near(Game.balance.magnet_chance_normal, 1.0 / 800.0, 0.00001, "normal enemies")
	check_near(Game.balance.magnet_chance_boss, 0.4, 0.0001, "bosses")
	check(Game.balance.magnet_chance_boss > Game.balance.magnet_chance_normal,
			"bosses drop magnets more often")


func test_normal_enemies_and_bosses_use_their_chances() -> void:
	var run := _start()
	run.balance = run.balance.duplicate()
	run.balance.magnet_chance_normal = 1.0
	run.balance.magnet_chance_boss = 0.0
	run.hit(run.horde.spawn(HUSK, Vector2(400, 0)), 100000.0)
	check_equal(run.magnet_field.count(), 1, "a normal enemy can drop a magnet")
	run.hit(run.horde.spawn(WARDEN, Vector2(-400, 0)), 100000.0)
	check_equal(run.magnet_field.count(), 1, "a boss uses the boss chance")
	run.balance.magnet_chance_normal = 0.0
	run.balance.magnet_chance_boss = 1.0
	run.hit(run.horde.spawn(HUSK, Vector2(500, 0)), 100000.0)
	check_equal(run.magnet_field.count(), 1, "normal chance 0 drops nothing")
	run.hit(run.horde.spawn(WARDEN, Vector2(-500, 0)), 100000.0)
	check_equal(run.magnet_field.count(), 2, "a boss can drop a magnet")
	await end_run(run)


func test_walking_over_a_magnet_holds_it() -> void:
	var run := _start()
	run.magnet_field.drop(run.player.position)
	run.step(STEP, Vector2.ZERO)
	check_equal(run.magnet_field.count(), 0, "picked up")
	check_equal(run.magnets, 1, "held")
	await end_run(run)


func test_magnet_out_of_reach_stays() -> void:
	var run := _start()
	run.magnet_field.drop(Vector2(200, 0))
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(run.magnet_field.count(), 1, "magnet on the ground")
	check_equal(run.magnets, 0, "not held")
	await end_run(run)


func test_magnet_collects_all_xp_and_gold_on_the_map() -> void:
	var run := _start()
	run.gem_field.drop(3, Vector2(400, 0))
	run.gem_field.drop(5, Vector2(-350, 80))
	run.coin_field.drop(2, Vector2(0, 420))
	run.coin_field.drop(4, Vector2(280, -300))
	run.magnets = 1
	check(run.use_magnet(), "used")
	check_equal(run.magnets, 0, "consumed")
	check_equal(run.gem_field.count(), 0, "no gems left")
	check_equal(run.coin_field.count(), 0, "no coins left")
	check_equal(run.experience.xp, 8, "xp granted")
	check_equal(run.coins, 6, "gold granted")
	await end_run(run)


func test_magnet_can_level_up() -> void:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	var needed := run.experience.needed()
	run.gem_field.drop(needed, Vector2(500, 0))
	run.magnets = 1
	check(run.use_magnet(), "used")
	check_equal(run.experience.level, 2, "level")
	check(run.is_choosing, "upgrade choice")
	await end_run(run)


func test_using_without_a_magnet_does_nothing() -> void:
	var run := _start()
	run.gem_field.drop(2, Vector2(400, 0))
	run.coin_field.drop(3, Vector2(-400, 0))
	check(not run.use_magnet(), "refused")
	check_equal(run.gem_field.count(), 1, "gem stays")
	check_equal(run.coin_field.count(), 1, "coin stays")
	check_equal(run.experience.xp, 0, "xp")
	check_equal(run.coins, 0, "gold")
	await end_run(run)


func test_magnet_does_not_collect_other_magnets_or_equipment() -> void:
	var run := _start()
	run.magnet_field.drop(Vector2(300, 0))
	run.drop_field.drop(make_item("leather_cap", 50), Vector2(-300, 0))
	run.gem_field.drop(1, Vector2(0, 300))
	run.magnets = 1
	check(run.use_magnet(), "used")
	check_equal(run.magnet_field.count(), 1, "ground magnet stays")
	check_equal(run.drop_field.count(), 1, "equipment stays")
	check_equal(run.gem_field.count(), 0, "gem collected")
	await end_run(run)


func test_ordinary_pickups_still_work() -> void:
	var run := _start()
	run.gem_field.drop(2, Vector2(40, 0))
	run.coin_field.drop(3, Vector2(-40, 0))
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(run.gem_field.count(), 0, "gem collected by walking")
	check_equal(run.coin_field.count(), 0, "coin collected by walking")
	check_equal(run.experience.xp, 2, "xp")
	check_equal(run.coins, 3, "gold")
	run.gem_field.drop(1, Vector2(run.balance.pickup_radius + 40.0, 0))
	run.coin_field.drop(1, Vector2(-(run.balance.pickup_radius + 40.0), 0))
	for i: int in 60:
		run.step(STEP, Vector2.ZERO)
	check_equal(run.gem_field.count(), 1, "far gem stays")
	check_equal(run.coin_field.count(), 1, "far coin stays")
	check_equal(run.experience.xp, 2, "xp unchanged")
	check_equal(run.coins, 3, "gold unchanged")
	await end_run(run)


func test_magnets_are_not_saved() -> void:
	var before := Game.profile.to_dict().duplicate(true)
	var run := _start()
	run.magnets = 2
	run.finish()
	await end_run(run)
	check_equal(Game.profile.deck, before["deck"], "saved deck")
	check(not FileAccess.get_file_as_string(TEST_SAVE).contains("magnet"), "save file")
