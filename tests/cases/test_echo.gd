extends TestCase
## An echo is a full second cast. Lasting effects keep the first copy and add
## the second, instead of refreshing or replacing it.

const STEP := 1.0 / 60.0
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")
const FLAME := "res://run/abilities/flamethrower.tscn"
const SENTRY := "res://run/abilities/sentry.tscn"
const MAIL := "res://run/abilities/thornmail.tscn"
const CLOUD := "res://run/abilities/poison_cloud.tscn"
const MINE := "res://run/abilities/mine.tscn"
const ORBIT := "res://run/abilities/orbit_blades.tscn"
const WOLF := "res://run/abilities/spirit_wolf.tscn"
const WELL := "res://run/abilities/gravity_well.tscn"
const BEAM := "res://run/abilities/solar_beam.tscn"


func _start(deck: Dictionary[String, int] = {"mend": 5, "stone_ward": 5},
		pieces: Array[String] = []) -> Run:
	var items: Array[EquipmentItem] = []
	for id: String in pieces:
		items.append(make_item(id, 100))
	var run := start_run(deck, items)
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	run.experience.level = 1000
	return run


func _play(run: Run, id: String) -> void:
	run.play_card(run.upgrades.get_card(id))


func _wait(run: Run, seconds: float) -> void:
	for i: int in ceili(seconds / STEP):
		run.step(STEP, Vector2.ZERO)


func _surround(run: Run, count: int = 12, distance: float = 70.0) -> Array[Enemy]:
	var enemies: Array[Enemy] = []
	for i: int in count:
		var enemy := run.horde.spawn(WARDEN, run.player.position
				+ Vector2.from_angle(TAU * i / count) * distance)
		enemy.hp = 100000.0
		enemy.max_hp = 100000.0
		enemies.append(enemy)
	run.step(STEP, Vector2.ZERO)
	return enemies


func _hp(enemies: Array[Enemy]) -> float:
	var total := 0.0
	for enemy: Enemy in enemies:
		total += enemy.hp
	return total


func _active(run: Run, path: String) -> int:
	return run.get_abilities(load(path)).size()


func _echo(run: Run, id: String) -> void:
	run.echo_charges = 1
	_play(run, id)
	_wait(run, 0.5)


func test_every_card_echo_is_a_second_cast() -> void:
	for card: CardData in Game.cards.all:
		await _check_echo(card.id)


func _check_echo(id: String) -> void:
	var once := await _measure(id, false)
	var echoed := await _measure(id, true)
	if id == "echo_rune":
		check_equal(echoed["plays"], once["plays"], "Echo Rune is never echoed")
		check_equal(echoed["charges"], once["charges"] + 1,
				"the unused charge stays when Echo Rune is played with a charge")
		return
	if id == "inner_sight":
		check(echoed["plays"] > once["plays"], "Inner Sight echo draws again")
	else:
		check(echoed["plays"] == once["plays"] + 1, "%s echo is a second cast" % id)
	check(_stronger(id, once, echoed),
			"%s echo has no extra effect: once %s echo %s" % [id, once, echoed])


func _measure(id: String, echo: bool) -> Dictionary:
	var deck: Dictionary[String, int] = {"mend": 5, "stone_ward": 5}
	var run := _start(deck)
	var enemies := _surround(run)
	run.player.vitals.hp = 40.0
	var hp_before := _hp(enemies)
	var plays: Array[int] = [0]
	run.card_played.connect(func(_card: CardData, _is_echo: bool) -> void: plays[0] += 1)
	if echo:
		run.echo_charges = 1
	_play(run, id)
	_wait(run, 1.6)
	var snapshot := {
		"plays": plays[0],
		"damage": hp_before - _hp(enemies),
		"player_hp": run.player.vitals.hp,
		"max_hp": run.player.vitals.max_hp,
		"shield": run.player.vitals.shield,
		"interval": run.draw_interval(),
		"delay": run.draw_delay,
		"freeze": run.horde.freeze_time,
		"frozen_bonus": run.horde.frozen_bonus_damage,
		"damage_buff": run.player.buffs.total(BuffTracker.Stat.DAMAGE),
		"speed": run.player.buffs.total(BuffTracker.Stat.MOVE_SPEED),
		"phase": run.player.buffs.total(BuffTracker.Stat.PHASE),
		"lifesteal": run.player.buffs.total(BuffTracker.Stat.LIFESTEAL),
		"thorns": run.player.buffs.total(BuffTracker.Stat.THORNS),
		"revive": run.player.buffs.total(BuffTracker.Stat.REVIVE),
		"charges": run.echo_charges,
		"abilities": _ability_total(run),
		"slow": enemies[0].slow_time,
	}
	await end_run(run)
	return snapshot


func _ability_total(run: Run) -> int:
	var total := 0
	for path: String in [FLAME, SENTRY, MAIL, CLOUD, MINE, ORBIT, WOLF, WELL, BEAM]:
		total += _active(run, path)
	return total


func _stronger(id: String, once: Dictionary, echoed: Dictionary) -> bool:
	match id:
		"mend":
			return echoed["player_hp"] > once["player_hp"]
		"stone_ward":
			return echoed["shield"] > once["shield"]
		"quickstep":
			return echoed["speed"] > once["speed"] and echoed["phase"] > once["phase"]
		"war_cry":
			return echoed["damage_buff"] > once["damage_buff"]
		"crimson_pact":
			return echoed["lifesteal"] > once["lifesteal"]
		"stasis":
			return echoed["freeze"] > once["freeze"] + 1.0 \
					and echoed["frozen_bonus"] > once["frozen_bonus"]
		"thornmail":
			return echoed["thorns"] > once["thorns"] and echoed["abilities"] > once["abilities"]
		"phoenix_soul":
			return echoed["damage"] > once["damage"] and echoed["revive"] > once["revive"]
		"healthy_sacrifice":
			return echoed["max_hp"] < once["max_hp"] and echoed["interval"] < once["interval"]
		"boulder":
			return echoed["damage"] > once["damage"] and echoed["delay"] > once["delay"]
		"inner_sight":
			return echoed["plays"] > once["plays"]
		"frost_nova":
			return echoed["damage"] > once["damage"] and echoed["slow"] > once["slow"] + 1.5
		"echo_rune":
			return true
		_:
			return echoed["damage"] > once["damage"] * 1.3 \
					or echoed["abilities"] > once["abilities"]


func test_echoed_flamethrower_keeps_both_cones() -> void:
	var run := _start()
	var enemies := _surround(run, 10, 80.0)
	_play(run, "flamethrower")
	_wait(run, 0.2)
	check_equal(_active(run, FLAME), 1, "first cone")
	var after_one := _hp(enemies)
	run.echo_charges = 1
	_play(run, "flamethrower")
	_wait(run, 0.5)
	check_equal(_active(run, FLAME), 3, "first cone plus the second cast and its echo")
	_wait(run, 0.8)
	check(_hp(enemies) < after_one, "the extra cones still burn")
	await end_run(run)


func test_echoed_sentry_places_a_second_turret() -> void:
	var run := _start()
	_surround(run)
	_echo(run, "sentry")
	check_equal(_active(run, SENTRY), 2, "two sentries")
	var sentries := run.get_abilities(load(SENTRY))
	check(sentries[0].position.distance_to(sentries[1].position) > 8.0,
			"the echo sentry is not stacked on the first")
	await end_run(run)


func test_echoed_thornmail_retaliates_twice() -> void:
	var run := _start()
	var enemies := _surround(run, 8, 50.0)
	_echo(run, "thornmail")
	check_equal(_active(run, MAIL), 2, "two rings")
	check_near(run.player.buffs.total(BuffTracker.Stat.THORNS), 28.0, 0.001, "stacked thorns")
	var before := _hp(enemies)
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(5.0)
	check_near(before - _hp(enemies), 8.0 * 28.0, 0.1, "both rings strike")
	await end_run(run)


func test_echoed_lasting_abilities_stay_in_the_world() -> void:
	var cases := {
		"toxic_cloud": CLOUD,
		"orbit_blades": ORBIT,
		"solar_beam": BEAM,
		"gravity_well": WELL,
	}
	for id: String in cases:
		var run := _start()
		_surround(run)
		_echo(run, id)
		check_equal(_active(run, cases[id]), 2, "%s keeps both copies" % id)
		await end_run(run)
	var traps := _start()
	_echo(traps, "spike_trap")
	check_equal(_active(traps, MINE), 12, "two sets of mines")
	await end_run(traps)
	var wolves := _start()
	_surround(wolves)
	_echo(wolves, "spirit_wolves")
	check_equal(_active(wolves, WOLF), 4, "two packs")
	await end_run(wolves)


func test_echoed_buffs_and_stasis_stack() -> void:
	var run := _start()
	_surround(run)
	_echo(run, "war_cry")
	check_near(run.player.buffs.total(BuffTracker.Stat.DAMAGE), 1.2, 0.001, "war cry")
	_echo(run, "quickstep")
	check_near(run.player.buffs.total(BuffTracker.Stat.MOVE_SPEED), 1.2, 0.001, "quickstep speed")
	check_near(run.player.buffs.total(BuffTracker.Stat.PHASE), 2.0, 0.001, "quickstep phase")
	_echo(run, "crimson_pact")
	check_near(run.player.buffs.total(BuffTracker.Stat.LIFESTEAL), 0.12, 0.001, "crimson pact")
	_echo(run, "phoenix_soul")
	check_near(run.player.buffs.total(BuffTracker.Stat.REVIVE), 1.2, 0.001, "phoenix")
	_play(run, "stasis")
	var freeze := run.horde.freeze_time
	run.echo_charges = 1
	_play(run, "stasis")
	_wait(run, 0.5)
	check(run.horde.freeze_time > freeze + 2.0, "stasis freeze adds")
	check_near(run.horde.frozen_bonus_damage, 1.0, 0.001, "stasis bonus stacks")
	await end_run(run)


func test_echoed_frost_nova_extends_slow() -> void:
	var run := _start()
	var enemies := _surround(run)
	_play(run, "frost_nova")
	_wait(run, 0.4)
	check(enemies[0].slow_time > 1.5, "first nova slowed")
	run.echo_charges = 1
	_play(run, "frost_nova")
	_wait(run, 0.9)
	# A refresh cannot leave more than the 2.5 s slow. A stacked echo can.
	check(enemies[0].slow_time > 3.0, "echo slow adds duration")
	check_near(enemies[0].slow, 0.5, 0.001, "slow amount stays at 50%")
	await end_run(run)


func test_recast_without_echo_still_refreshes_slow() -> void:
	var run := _start()
	var enemies := _surround(run)
	_play(run, "frost_nova")
	_wait(run, 0.4)
	_play(run, "frost_nova")
	_wait(run, 0.4)
	check(enemies[0].slow_time < 2.6, "a later Frost Nova still refreshes the slow")
	check_near(enemies[0].slow, 0.5, 0.001, "slow amount stays at 50%")
	await end_run(run)


func test_recast_without_echo_still_refreshes_buffs() -> void:
	var run := _start()
	_play(run, "war_cry")
	_play(run, "war_cry")
	check_near(run.player.buffs.total(BuffTracker.Stat.DAMAGE), 0.6, 0.001,
			"a later draw of the same card still refreshes")
	await end_run(run)


func test_echoed_healthy_sacrifice_still_costs_health() -> void:
	var run := _start({"healthy_sacrifice": 5})
	_echo(run, "healthy_sacrifice")
	check_near(run.player.vitals.max_hp, 60.0, 0.001, "echo costs HP too")
	check_near(run.draw_interval(), 1.8, 0.001, "draws speed up twice")
	await end_run(run)


func test_echoed_inner_sight_respects_the_instant_draw_limit() -> void:
	var run := _start({"inner_sight": 5})
	run.echo_charges = 20
	var plays: Array[int] = [0]
	run.card_played.connect(func(_card: CardData, _is_echo: bool) -> void: plays[0] += 1)
	run.draw_timer = 0.0
	run.step(STEP, Vector2.ZERO)
	_wait(run, 1.9)
	check(run.instant_draws <= Game.balance.max_instant_draws, "instant draws stay capped")
	check(plays[0] > 1, "echoed Inner Sight still drew")
	await end_run(run)


func test_crown_echo_keeps_its_own_rules() -> void:
	var run := _start({"healthy_sacrifice": 5, "inner_sight": 5, "boulder": 5},
			["crown_of_echoes"])
	var played := PackedStringArray()
	run.card_played.connect(func(card: CardData, is_echo: bool) -> void:
		played.append(card.id + ("*" if is_echo else "")))
	for i: int in 7:
		_play(run, "mend")
	var max_hp := run.player.vitals.max_hp
	_play(run, "healthy_sacrifice")
	_wait(run, 0.5)
	check_equal(played[-1], "healthy_sacrifice*", "crown echo")
	check_near(max_hp - run.player.vitals.max_hp, 40.0, 0.001, "echoed sacrifice still costs HP")
	check_near(run.draw_delay, 0.0, 0.001, "crown echo of sacrifice does not delay")
	for i: int in 7:
		_play(run, "mend")
	played.clear()
	_play(run, "inner_sight")
	_wait(run, 0.5)
	check(played.has("inner_sight*"), "inner sight was echoed")
	check_equal(played.count("inner_sight*"), 1, "one echo")
	var drawn_after_echo := 0
	var saw_echo := false
	for id: String in played:
		if id == "inner_sight*":
			saw_echo = true
		elif saw_echo and not id.ends_with("*"):
			drawn_after_echo += 1
	check_equal(drawn_after_echo, 0, "crown echo of Inner Sight draws no extra card")
	await end_run(run)
