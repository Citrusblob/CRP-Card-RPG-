extends TestCase


func test_shield_absorbs_before_hp() -> void:
	var vitals := Vitals.new(100.0)
	vitals.add_shield(20.0, 5.0)
	check(vitals.take_hit(15.0, 0.5), "hit counts")
	check_near(vitals.hp, 100.0, 0.001, "hp behind the shield")
	vitals.tick(0.6)
	vitals.take_hit(15.0, 0.5)
	check_near(vitals.hp, 90.0, 0.001, "hp after the shield broke")


func test_shield_expires() -> void:
	var vitals := Vitals.new(100.0)
	vitals.add_shield(20.0, 1.0)
	vitals.tick(1.1)
	check_near(vitals.shield, 0.0, 0.001, "shield")


func test_invulnerability_blocks_the_next_hit() -> void:
	var vitals := Vitals.new(100.0)
	vitals.take_hit(10.0, 0.5)
	check(not vitals.take_hit(10.0, 0.5), "second hit is ignored")
	vitals.tick(0.6)
	check(vitals.take_hit(10.0, 0.5), "third hit counts")
	check_near(vitals.hp, 80.0, 0.001, "hp")


func test_healing_stops_at_maximum() -> void:
	var vitals := Vitals.new(100.0)
	vitals.take_hit(5.0, 0.0)
	check_near(vitals.heal(50.0), 5.0, 0.001, "restored")
	check_near(vitals.hp, 100.0, 0.001, "hp")


func test_raising_maximum_hp_also_raises_current_hp() -> void:
	var vitals := Vitals.new(100.0)
	vitals.take_hit(40.0, 0.0)
	vitals.raise_max_hp(1.0)
	check_near(vitals.max_hp, 101.0, 0.001, "maximum HP")
	check_near(vitals.hp, 61.0, 0.001, "current HP")


func test_buffs_refresh_per_card_and_add_across_cards() -> void:
	var buffs := BuffTracker.new()
	buffs.add("war_cry", BuffTracker.Stat.DAMAGE, 0.5, 4.0)
	buffs.tick(3.0)
	buffs.add("war_cry", BuffTracker.Stat.DAMAGE, 0.5, 4.0)
	check_near(buffs.total(BuffTracker.Stat.DAMAGE), 0.5, 0.001, "same card does not stack")
	buffs.add("other", BuffTracker.Stat.DAMAGE, 0.25, 10.0)
	check_near(buffs.total(BuffTracker.Stat.DAMAGE), 0.75, 0.001, "different cards add up")
	buffs.tick(3.5)
	check_near(buffs.total(BuffTracker.Stat.DAMAGE), 0.75, 0.001, "refreshed buff still runs")
	buffs.tick(1.0)
	check_near(buffs.total(BuffTracker.Stat.DAMAGE), 0.25, 0.001, "buff ran out")
	check_near(buffs.consume(BuffTracker.Stat.DAMAGE), 0.25, 0.001, "consumed amount")
	check_near(buffs.total(BuffTracker.Stat.DAMAGE), 0.0, 0.001, "nothing left")


func test_waves_grow_and_respect_the_cap() -> void:
	var table := Game.wave_table
	check(table.spawn_rate(180.0) > table.spawn_rate(60.0), "spawn rate rises")
	check(table.hp_multiplier(180.0) > table.hp_multiplier(0.0), "hp rises")
	var director := WaveDirector.new(table, seeded_rng())
	var early := 0
	var late := 0
	for i: int in 600:
		early += director.tick(1.0 / 60.0, 5.0, 0).size()
		late += director.tick(1.0 / 60.0, 110.0, 0).size()
	check(late > early * 2, "more enemies later")
	check_equal(director.tick(5.0, 110.0, table.max_alive).size(), 0, "nothing at the cap")


func test_boss_comes_on_schedule() -> void:
	var table := Game.wave_table
	var director := WaveDirector.new(table, seeded_rng())
	var bosses := 0
	var time := 0.0
	var seen: Array[EnemyData] = []
	while time < table.boss_interval * 2.5:
		time += 0.5
		for data: EnemyData in director.tick(0.5, time, 0):
			if data.is_boss:
				bosses += 1
				seen.append(data)
	check_equal(bosses, 2, "bosses")
	check_equal(seen[0], table.boss_for(0), "first boss")
	check_equal(seen[1], table.boss_for(1), "second boss")


func test_spawn_entries_respect_their_time() -> void:
	var rng := seeded_rng()
	for time: float in [0.0, 30.0, 200.0]:
		for i: int in 200:
			var enemy := Game.wave_table.pick_enemy(time, rng)
			var allowed := Game.wave_table.entries.any(func(entry: SpawnEntry) -> bool:
				return entry.enemy == enemy and entry.is_active(time))
			if not allowed:
				check(false, "%s spawned at %s" % [enemy.display_name, time])
	check(true, "picked enemies")


func test_grid_finds_the_same_points_as_brute_force() -> void:
	var rng := seeded_rng(3)
	var points := PackedVector2Array()
	for i: int in 400:
		points.append(Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900)))
	# Smaller than the area, so that some points land in the edge cells.
	var grid := SpatialGrid.new(64.0, 20, 20)
	grid.begin(Vector2.ZERO, points.size())
	for i: int in points.size():
		grid.insert(i, points[i])
	for attempt: int in 60:
		var center := Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900))
		var radius := rng.randf_range(10.0, 300.0)
		var found := grid.query(center, radius)
		for i: int in points.size():
			if points[i].distance_to(center) < radius and not found.has(i):
				check(false, "point %d is missing" % i)
	check(true, "queries match")
