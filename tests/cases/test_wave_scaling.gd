extends TestCase
## Enemy HP and spawn interval both grow with run time.

const HUSK: EnemyData = preload("res://data/enemies/husk.tres")
const ELITE: EnemyData = preload("res://data/enemies/elite.tres")
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")


func test_hp_and_spawn_interval_change_with_run_time() -> void:
	var table := Game.wave_table
	var times: Array[float] = [0.0, 120.0, 300.0]
	var previous_hp := 0.0
	var previous_interval := INF
	for time: float in times:
		var hp := HUSK.max_hp * table.hp_multiplier(time)
		var interval := 1.0 / table.spawn_rate(time)
		check(hp > previous_hp, "husk HP rises by %.0f s" % time)
		check(interval < previous_interval, "spawn interval falls by %.0f s" % time)
		previous_hp = hp
		previous_interval = interval
	check_near(HUSK.max_hp * table.hp_multiplier(0.0), 19.2, 0.001, "husk HP at 0:00")
	check_near(HUSK.max_hp * table.hp_multiplier(120.0), 29.952, 0.001, "husk HP at 2:00")
	check_near(HUSK.max_hp * table.hp_multiplier(300.0), 74.88, 0.001, "husk HP at 5:00")
	check_near(1.0 / table.spawn_rate(0.0), 1.0 / 1.1, 0.0001, "spawn interval at 0:00")
	check_near(1.0 / table.spawn_rate(120.0), 1.0 / 4.62, 0.0001, "spawn interval at 2:00")
	check_near(1.0 / table.spawn_rate(300.0), 1.0 / 15.6, 0.0001, "spawn interval at 5:00")


func test_spawned_normal_elite_and_boss_hp_rise_with_run_time() -> void:
	var run := start_run({"mend": 5})
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	run.waves = run.waves.duplicate() as WaveTable
	run.waves.boss_interval = 0.0
	run.waves.max_alive = 0

	run.elapsed = 0.0
	var husk_early := run.horde.spawn(HUSK, Vector2(200, 0))
	var elite_early := run.horde.spawn(ELITE, Vector2(240, 0))
	var boss_early := run.horde.spawn(WARDEN, Vector2(280, 0))

	run.elapsed = 120.0
	var husk_mid := run.horde.spawn(HUSK, Vector2(-200, 0))
	var elite_mid := run.horde.spawn(ELITE, Vector2(-240, 0))
	var boss_mid := run.horde.spawn(WARDEN, Vector2(-280, 0))

	run.elapsed = 300.0
	var husk_late := run.horde.spawn(HUSK, Vector2(0, 200))
	var elite_late := run.horde.spawn(ELITE, Vector2(0, 240))
	var boss_late := run.horde.spawn(WARDEN, Vector2(0, 280))

	check(husk_mid.max_hp > husk_early.max_hp, "normal HP rises by 2:00")
	check(husk_late.max_hp > husk_mid.max_hp, "normal HP rises by 5:00")
	check(elite_mid.max_hp > elite_early.max_hp, "elite HP rises by 2:00")
	check(elite_late.max_hp > elite_mid.max_hp, "elite HP rises by 5:00")
	check(boss_mid.max_hp > boss_early.max_hp, "boss HP rises by 2:00")
	check(boss_late.max_hp > boss_mid.max_hp, "boss HP rises by 5:00")
	check_near(husk_early.max_hp, 19.2, 0.001, "spawned husk HP at 0:00")
	check_near(husk_mid.max_hp, 29.952, 0.001, "spawned husk HP at 2:00")
	check_near(husk_late.max_hp, 74.88, 0.001, "spawned husk HP at 5:00")
	await end_run(run)


func test_later_run_time_spawns_more_enemies() -> void:
	var table := Game.wave_table
	var early := WaveDirector.new(table, seeded_rng())
	var late := WaveDirector.new(table, seeded_rng())
	var early_count := 0
	var late_count := 0
	for i: int in 600:
		early_count += early.tick(1.0 / 60.0, 0.0, 0).size()
		late_count += late.tick(1.0 / 60.0, 300.0, 0).size()
	check(late_count > early_count, "more enemies spawn at 5:00 than at 0:00")
	check(1.0 / table.spawn_rate(300.0) < 1.0 / table.spawn_rate(0.0),
			"spawn interval is shorter later")
