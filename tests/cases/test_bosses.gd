extends TestCase

const STEP := 1.0 / 60.0


func test_four_bosses_rotate_with_their_own_mechanics() -> void:
	var table := Game.wave_table
	check(table.bosses.size() >= 4, "at least four bosses")
	var names: Dictionary[String, bool] = {}
	var mechanics: Dictionary[int, bool] = {}
	for i: int in table.bosses.size():
		var data := table.boss_for(i)
		check(data.is_boss, data.display_name)
		check(data.mechanic != EnemyData.Mechanic.NONE, "%s has a mechanic" % data.display_name)
		check(data.warning_time >= 0.6, "%s warns before it hits" % data.display_name)
		check_equal(data.equipment_drops, table.boss.equipment_drops, "%s uses the boss drops" % data.display_name)
		names[data.display_name] = true
		mechanics[data.mechanic] = true
		check_equal(table.boss_for(i + table.bosses.size()), data, "roster wraps")
	check_equal(names.size(), table.bosses.size(), "each boss has its own name")
	check_equal(mechanics.size(), table.bosses.size(), "each boss has its own mechanic")
	check(table.boss_for(1).max_hp != table.boss_for(0).max_hp
			or table.boss_for(1).speed != table.boss_for(0).speed, "stats differ")


func test_later_boss_has_more_health_from_time() -> void:
	var run := _quiet_run()
	var early := run.horde.spawn(run.waves.boss_for(0), Vector2(240, 0))
	run.elapsed = 120.0
	var later := run.horde.spawn(run.waves.boss_for(1), Vector2(-240, 0))
	check(later.max_hp > early.max_hp, "a later appearance has more health")
	check(later.max_hp > run.waves.boss_for(1).max_hp, "second appearance is scaled")
	await end_run(run)


func test_warden_charge_warns_then_hits() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(0), run.player.position + Vector2(320, 0))
	check_equal(boss.data.mechanic, EnemyData.Mechanic.CHARGE, "warden charges")
	_wait_phase(run, boss, 1)
	check_equal(boss.boss_phase, 1, "charge warning")
	check(run.fx.warning_count() > 0, "charge mark is drawn")
	var hp := run.player.vitals.hp
	_wait_phase(run, boss, 2)
	_steps(run, 40, Vector2.ZERO)
	check(run.player.vitals.hp < hp, "charge hits a player who stays")
	await end_run(run)


func test_warden_charge_misses_if_the_player_steps_aside() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(0), run.player.position + Vector2(320, 0))
	_wait_phase(run, boss, 1)
	var hp := run.player.vitals.hp
	_wait_phase(run, boss, 2)
	_steps(run, 28, Vector2.DOWN)
	check_equal(run.player.vitals.hp, hp, "stepping off the line avoids the charge")
	await end_run(run)


func test_anvil_slam_warns_then_hits() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(1), run.player.position + Vector2(200, 0))
	check_equal(boss.data.mechanic, EnemyData.Mechanic.SLAM, "anvil slams")
	_wait_phase(run, boss, 1)
	check_equal(boss.boss_phase, 1, "slam warning")
	check(run.fx.warning_count() > 0, "slam circle is drawn")
	var hp := run.player.vitals.hp
	_wait_phase(run, boss, 2)
	check(run.player.vitals.hp < hp, "slam hits a player who stays")
	await end_run(run)


func test_anvil_slam_misses_if_the_player_leaves_the_circle() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(1), run.player.position + Vector2(200, 0))
	_wait_phase(run, boss, 1)
	var hp := run.player.vitals.hp
	_steps(run, 70, Vector2.LEFT)
	_wait_phase(run, boss, 2)
	check_equal(run.player.vitals.hp, hp, "leaving the circle avoids the slam")
	await end_run(run)


func test_broodmother_warns_then_summons() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(2), run.player.position + Vector2(220, 0))
	check_equal(boss.data.mechanic, EnemyData.Mechanic.SUMMON, "broodmother summons")
	_wait_phase(run, boss, 1)
	check_equal(boss.boss_phase, 1, "summon warning")
	check(run.fx.warning_count() > 0, "summon ring is drawn")
	check_equal(run.horde.living_with(boss.data.summon_enemy).size(), 0,
			"minions wait for the warning to end")
	_wait_phase(run, boss, 2)
	run.step(STEP, Vector2.ZERO)
	check(run.horde.living_with(boss.data.summon_enemy).size() >= boss.data.summon_count,
			"minions appear")
	await end_run(run)


func test_prism_spread_warns_then_hits() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(3), run.player.position + Vector2(200, 0))
	check_equal(boss.data.mechanic, EnemyData.Mechanic.SPREAD, "prism spreads")
	_wait_phase(run, boss, 1)
	check_equal(boss.boss_phase, 1, "spread warning")
	check(run.fx.warning_count() > 0, "spread fan is drawn")
	var hp := run.player.vitals.hp
	_steps(run, 90, Vector2.ZERO)
	check(run.player.vitals.hp < hp, "spread hits a player who stays")
	await end_run(run)


func test_prism_spread_misses_if_the_player_steps_aside() -> void:
	var run := _quiet_run()
	var boss := run.horde.spawn(run.waves.boss_for(3), run.player.position + Vector2(200, 0))
	_wait_phase(run, boss, 1)
	var hp := run.player.vitals.hp
	_steps(run, 90, Vector2.DOWN)
	check_equal(run.player.vitals.hp, hp, "stepping out of the fan avoids the spread")
	await end_run(run)


func _quiet_run() -> Run:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	run.player.vitals.max_hp = 400.0
	run.player.vitals.hp = 400.0
	run.player.vitals.invulnerable_time = 0.0
	# Keep the director from adding a second boss or a crowd during the check.
	run.waves = run.waves.duplicate() as WaveTable
	run.waves.boss_interval = 0.0
	run.waves.max_alive = 0
	return run


func _wait_phase(run: Run, boss: Enemy, phase: int) -> void:
	for i: int in 240:
		if boss.boss_phase == phase:
			return
		run.step(STEP, Vector2.ZERO)
	check(false, "boss never reached phase %d" % phase)


func _steps(run: Run, count: int, move: Vector2) -> void:
	for i: int in count:
		run.step(STEP, move)
