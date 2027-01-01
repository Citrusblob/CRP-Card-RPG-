extends TestCase
## Stats and special effects of equipment during a run, and picking pieces up.

const STEP := 1.0 / 60.0
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")
const HUSK: EnemyData = preload("res://data/enemies/husk.tres")

var _played := PackedStringArray()


## A run with the given pieces, in which nothing is drawn unless the test asks for it.
func _start(pieces: Array[String], deck: Dictionary[String, int] = {"mend": 5},
		roll: int = 100) -> Run:
	var items: Array[EquipmentItem] = []
	for id: String in pieces:
		items.append(make_item(id, roll))
	var run := start_run(deck, items)
	run.draw_timer = 1000.0
	run.player.vitals.invulnerable_time = 100000.0
	# High enough that kills do not lead to a level-up, which would stop the run.
	run.experience.level = 1000
	run.card_played.connect(func(card: CardData, is_echo: bool) -> void:
		_played.append(card.id + ("*" if is_echo else "")))
	return run


func _play(run: Run, id: String) -> void:
	run.play_card(run.upgrades.get_card(id))


func _wait(run: Run, seconds: float) -> void:
	for i: int in ceili(seconds / STEP):
		run.step(STEP, Vector2.ZERO)


func _active(run: Run, path: String) -> int:
	return run.get_abilities(load(path)).size()


func test_stats_change_the_player() -> void:
	var run := _start(["quilted_vest", "worn_boots", "swift_boots", "patched_trousers"])
	check_near(run.player.vitals.max_hp, 106.0, 0.001, "max HP")
	check_near(run.player.vitals.hp, 106.0, 0.001, "starts with full HP")
	check_near(run.pickup_radius(), run.balance.pickup_radius * 1.085, 0.001, "pickup range")
	var before := run.player.position
	run.step(STEP, Vector2.RIGHT)
	check_near(run.player.position.distance_to(before), run.balance.move_speed * 1.06 * STEP, 0.001,
			"move speed")
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(50.0)
	check_near(run.player.vitals.hp, 106.0 - 48.75, 0.001, "damage taken")
	await end_run(run)


func test_damage_adds_to_buffs_and_multiplies_upgrades() -> void:
	var run := _start(["work_gloves"])
	check_near(run.damage_multiplier(), 1.03, 0.001, "equipment")
	_play(run, "war_cry")
	check_near(run.damage_multiplier(), 1.63, 0.001, "with War Cry")
	_play(run, "stasis")
	check_near(run.damage_multiplier(), 2.13, 0.001, "with frozen enemies")
	run.upgrades.upgrade("boulder")
	var enemy := run.horde.spawn(WARDEN, Vector2(200, 0))
	run.step(STEP, Vector2.ZERO)
	var hp := enemy.hp
	_play(run, "boulder")
	_wait(run, 1.0)
	check_near(hp - enemy.hp, 165.0 * 2.13, 0.1, "upgraded card times all bonuses")
	await end_run(run)


func test_draw_time_adds_to_sacrifice_down_to_the_floor() -> void:
	var run := _start(["leather_cap"])
	check_near(run.draw_interval(), 1.96, 0.001, "equipment")
	_play(run, "healthy_sacrifice")
	check_near(run.draw_interval(), 1.86, 0.001, "with one sacrifice")
	check_near(run.player.vitals.max_hp, 80.0, 0.001, "max HP")
	for i: int in 30:
		_play(run, "healthy_sacrifice")
	check_near(run.draw_interval(), run.balance.min_draw_interval, 0.001, "floor")
	check_near(run.player.vitals.max_hp, run.balance.min_max_hp, 0.001, "max HP floor")
	await end_run(run)


func test_health_is_added_before_a_sacrifice_takes_it() -> void:
	var run := _start(["quilted_vest"])
	_play(run, "healthy_sacrifice")
	check_near(run.player.vitals.max_hp, 86.0, 0.001, "max HP")
	await end_run(run)


func test_war_cry_casts_chain_lightning() -> void:
	var run := _start(["stormcaller_hood"])
	var enemy := run.horde.spawn(WARDEN, Vector2(200, 0))
	run.step(STEP, Vector2.ZERO)
	run.upgrades.upgrade("chain_lightning")
	var damage := (run.upgrades.get_card("chain_lightning").effects[0] as ChainEffect).damage
	var hp := enemy.hp
	_play(run, "war_cry")
	check_near(enemy.hp, hp, 0.001, "nothing on the first War Cry")
	run.echo_charges = 1
	_play(run, "war_cry")
	check_near(hp - enemy.hp, damage * run.damage_multiplier(), 0.1, "upgraded lightning")
	hp = enemy.hp
	_wait(run, 0.5)
	check_near(enemy.hp, hp, 0.001, "not on the echo, which is the third War Cry")
	_play(run, "war_cry")
	check_near(hp - enemy.hp, damage * run.damage_multiplier(), 0.1, "again on the fourth")
	check_equal(_played, PackedStringArray(["war_cry", "war_cry", "war_cry*", "war_cry"]),
			"lightning was not drawn")
	await end_run(run)


func test_shield_throws_damage_back() -> void:
	var run := _start(["bulwark_plate"], {"mend": 5}, 0)
	var near := run.horde.spawn(WARDEN, Vector2(120, 0))
	var far := run.horde.spawn(WARDEN, Vector2(420, 0))
	run.step(STEP, Vector2.ZERO)
	var hp := [near.hp, far.hp]
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(10.0)
	run.step(STEP, Vector2.ZERO)
	check_near(near.hp, hp[0], 0.001, "nothing without a shield")
	_play(run, "stone_ward")
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(20.0)
	run.step(STEP, Vector2.ZERO)
	check_near(hp[0] - near.hp, 20.0 * 0.985 * 2.0, 0.01, "2 times the absorbed damage")
	check_near(far.hp, hp[1], 0.001, "far enemy")
	await end_run(run)


func test_knives_fly_in_all_directions() -> void:
	var run := _start(["juggler_gloves"])
	var enemies: Array[Enemy] = []
	for i: int in 11:
		enemies.append(run.horde.spawn(WARDEN, Vector2.from_angle(TAU * i / 11) * 260.0))
	run.step(STEP, Vector2.ZERO)
	var hp := enemies[0].hp
	_play(run, "knife_fan")
	check_equal(_active(run, "res://run/abilities/knife.tscn"), 11, "knives")
	_wait(run, 0.6)
	for enemy: Enemy in enemies:
		check(enemy.hp < hp, "enemy at %s was hit" % enemy.position)
	var original := Game.cards.get_card("knife_fan").effects[0] as ProjectileEffect
	check_equal(original.count, 7, "the card itself is unchanged")
	await end_run(run)


func test_mines_leave_clouds() -> void:
	var run := _start(["trapper_breeches"])
	_play(run, "spike_trap")
	_wait(run, 0.5)
	check_equal(_active(run, "res://run/abilities/poison_cloud.tscn"), 0, "clouds before")
	var mines := run.get_abilities(load("res://run/abilities/mine.tscn"))
	run.horde.spawn(WARDEN, mines[0].position)
	_wait(run, 0.05)
	var clouds := _active(run, "res://run/abilities/poison_cloud.tscn")
	check(clouds > 0, "a cloud per exploded mine")
	_wait(run, 3.2)
	check(_active(run, "res://run/abilities/poison_cloud.tscn") < 6, "clouds end")
	await end_run(run)


func test_quickstep_hurts_what_the_player_touches() -> void:
	var run := _start(["windrunner_boots"])
	var enemy := run.horde.spawn(WARDEN, Vector2(60, 0))
	_wait(run, 0.1)
	var hp := enemy.hp
	_wait(run, 0.1)
	check_near(enemy.hp, hp, 0.001, "nothing without Quickstep")
	run.upgrades.upgrade("quickstep")
	_play(run, "quickstep")
	run.step(STEP, Vector2.ZERO)
	check_near(hp - enemy.hp, 60.0, 0.01, "40 damage and 20 for the upgrade")
	_wait(run, 0.2)
	check_near(hp - enemy.hp, 60.0, 0.01, "not every frame")
	await end_run(run)


func test_every_eighth_card_has_a_free_echo() -> void:
	var run := _start(["crown_of_echoes"])
	run.echo_charges = 1
	for i: int in 8:
		_play(run, "stone_ward")
	check_equal(run.echo_charges, 0, "the first card used the Echo Rune")
	run.echo_charges = 1
	for i: int in 7:
		_play(run, "echo_rune")
	_wait(run, 1.5)
	check_equal(_played.count("stone_ward*"), 2, "one echo from the rune, one from the crown")
	check_equal(_played.count("echo_rune*"), 0, "Echo Rune is never echoed")
	run.echo_charges = 5
	for i: int in 8:
		_play(run, "mend")
	check_equal(run.echo_charges, 0, "the free echo uses no charge")
	await end_run(run)


func test_echoes_do_not_delay_draws_with_the_crown() -> void:
	var run := _start(["crown_of_echoes"], {"mend": 5}, 0)
	run.echo_charges = 2
	var max_hp := run.player.vitals.max_hp
	var interval := run.draw_interval()
	_play(run, "healthy_sacrifice")
	_play(run, "boulder")
	_wait(run, 1.5)
	check_equal(_played.slice(2), PackedStringArray(["healthy_sacrifice*", "boulder*"]), "echoes")
	check_near(max_hp - run.player.vitals.max_hp, 40.0, 0.001, "the echoed sacrifice costs HP too")
	check_near(interval - run.draw_interval(), 0.2, 0.001, "faster draws twice")
	check_near(run.draw_delay, 1.5, 0.001, "delay only once")
	await end_run(run)


func test_sacrifices_give_damage_up_to_a_limit() -> void:
	var run := _start(["martyrs_heart"])
	var before := run.damage_multiplier()
	_play(run, "mend")
	check_near(run.damage_multiplier(), before, 0.001, "other cards")
	run.echo_charges = 1
	_play(run, "healthy_sacrifice")
	_wait(run, 0.5)
	check_near(run.damage_multiplier() - before, 0.06, 0.001, "the echo does not count")
	for i: int in 20:
		_play(run, "healthy_sacrifice")
	check_near(run.damage_multiplier() - before, 0.3, 0.001, "limit")
	await end_run(run)


func test_boulder_and_ember_bolt_call_meteors() -> void:
	var run := _start(["cinderfall_gauntlets"])
	var meteor := "res://run/abilities/meteor.tscn"
	run.horde.spawn(WARDEN, Vector2(200, 0))
	run.step(STEP, Vector2.ZERO)
	_play(run, "boulder")
	_wait(run, 0.75)
	check_equal(_active(run, meteor), 2, "meteors after Boulder")
	_wait(run, 1.2)
	check_equal(_active(run, meteor), 0, "meteors call no further meteors")
	var called := 0
	for i: int in 200:
		run.equipment.on_impact(run, Game.cards.get_card("ember_bolt").effects[0], Vector2.ZERO)
	called = _active(run, meteor)
	check(called > 0, "%d meteors for 200 bolts" % called)
	_wait(run, 1.0)
	# Enough bolts that a miss of every roll is very unlikely.
	for i: int in 80:
		run.horde.spawn(WARDEN, Vector2(150, 0)).hp = 100000.0
		_play(run, "ember_bolt")
		_wait(run, 0.05)
	_wait(run, 0.3)
	check(_active(run, meteor) > 0, "bolts that hit something call meteors")
	await end_run(run)


func test_slowed_enemies_shatter_and_set_off_others() -> void:
	var run := _start(["permafrost_greaves"])
	var warden := run.horde.spawn(WARDEN, Vector2(300, 0))
	var husks: Array[Enemy] = []
	for i: int in 6:
		husks.append(run.horde.spawn(HUSK, Vector2(300 - 70 * i, 0)))
	run.step(STEP, Vector2.ZERO)
	var hp := warden.hp
	run.hit(husks[0], 1000.0)
	_wait(run, 0.1)
	check_near(warden.hp, hp, 0.001, "nothing without slow")
	for enemy: Enemy in husks.slice(1):
		enemy.hp = 1.0
		enemy.apply_slow(0.5, 5.0)
	run.hit(husks[1], 1000.0)
	_wait(run, 0.3)
	check_equal(run.kills, 6, "the chain reaches every husk")
	check(warden.hp < hp, "bursts deal damage")
	await end_run(run)


func test_shatter_chain_through_a_full_horde_ends() -> void:
	var run := _start(["permafrost_greaves"])
	for i: int in 600:
		run.horde.spawn(HUSK, Vector2.from_angle(i) * (100.0 + i * 0.6)).hp = 1.0
	_play(run, "stasis")
	run.step(STEP, Vector2.ZERO)
	run.hit(run.horde.nearest(Vector2.ZERO, 1000.0), 1000.0)
	_wait(run, 3.0)
	check(run.kills > 100, "%d kills" % run.kills)
	await end_run(run)


func test_wolves_stay_and_the_pack_has_a_limit() -> void:
	var wolf := "res://run/abilities/spirit_wolf.tscn"
	var run := _start(["packleader_boots"])
	_play(run, "spirit_wolves")
	_wait(run, 20.0)
	check_equal(_active(run, wolf), 2, "wolves after 20 seconds")
	for i: int in 4:
		_play(run, "spirit_wolves")
		_wait(run, 0.6)
	check_equal(_active(run, wolf), 3, "wolves after four more casts")
	for i: int in 5:
		_play(run, "spirit_wolves")
	_wait(run, 0.6)
	check_equal(_active(run, wolf), 3, "wolves after casts without a pause")
	await end_run(run)
	run = _start([])
	_play(run, "spirit_wolves")
	_wait(run, 13.0)
	check_equal(_active(run, wolf), 0, "wolves leave without the boots")
	await end_run(run)


func test_mend_grants_a_shield() -> void:
	var run := _start(["mending_circlet"])
	_play(run, "mend")
	check_near(run.player.vitals.shield, 14.0, 0.001, "shield from Mend")
	_wait(run, 4.1)
	check_near(run.player.vitals.shield, 0.0, 0.001, "shield ends")
	await end_run(run)


func test_thornmail_lasts_longer_and_reaches_further() -> void:
	var run := _start(["bramble_vest"])
	# Base Thornmail reaches 100 + the Warden's 48. The vest grows that to 130 + 48.
	var near := run.horde.spawn(WARDEN, Vector2(160, 0))
	run.step(STEP, Vector2.ZERO)
	_play(run, "thornmail")
	var worn := run.equipment.change_card(run, run.upgrades.get_card("thornmail"), false)
	check_near((worn.effects[0] as ThornmailEffect).duration, 10.0, 0.001, "twice as long")
	check_near((worn.effects[0] as ThornmailEffect).radius, 130.0, 0.001, "wider ring")
	check_near((run.upgrades.get_card("thornmail").effects[0] as ThornmailEffect).duration, 5.0,
			0.001, "the card itself is unchanged")
	_wait(run, 5.2)
	check_equal(_active(run, "res://run/abilities/thornmail.tscn"), 1, "still up after 5 seconds")
	var hp := near.hp
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(10.0)
	run.step(STEP, Vector2.ZERO)
	check(near.hp < hp, "the wider ring still hits")
	run.player.vitals.invulnerable_time = 100000.0
	_wait(run, 5.0)
	check_equal(_active(run, "res://run/abilities/thornmail.tscn"), 0, "ends after twice as long")
	await end_run(run)


func test_returning_axe_throws_the_other_way() -> void:
	var run := _start(["twinthrow_gloves"])
	var front := run.horde.spawn(WARDEN, Vector2(180, 0))
	var back := run.horde.spawn(WARDEN, Vector2(-180, 0))
	run.step(STEP, Vector2.ZERO)
	var front_hp := front.hp
	var back_hp := back.hp
	_play(run, "returning_axe")
	check_equal(_active(run, "res://run/abilities/boomerang.tscn"), 2, "two axes")
	_wait(run, 1.2)
	check(front.hp < front_hp, "front enemy")
	check(back.hp < back_hp, "enemy behind")
	check_equal((Game.cards.get_card("returning_axe").effects[0] as BoomerangEffect).count, 1,
			"the card itself is unchanged")
	await end_run(run)


func test_flamethrower_burns_slow() -> void:
	var run := _start(["cinder_treads"])
	var enemy := run.horde.spawn(WARDEN, Vector2(120, 0))
	run.step(STEP, Vector2.ZERO)
	_play(run, "flamethrower")
	_wait(run, 0.3)
	check(enemy.slow_time > 0.0, "burned enemy is slowed")
	check_near(enemy.slow, 0.35, 0.001, "slow amount")
	check_equal((Game.cards.get_card("flamethrower").effects[0] as ConeEffect).slow, 0.0,
			"the card itself is unchanged")
	await end_run(run)


func test_solar_beam_sweeps_a_cross() -> void:
	var run := _start(["helios_circlet"])
	var along := run.horde.spawn(WARDEN, Vector2(200, 0))
	var across := run.horde.spawn(WARDEN, Vector2(0, 200))
	run.step(STEP, Vector2.ZERO)
	var along_hp := along.hp
	var across_hp := across.hp
	_play(run, "solar_beam")
	_wait(run, 0.4)
	check(along.hp < along_hp, "beam along the aim")
	check(across.hp < across_hp, "beam across the aim")
	check_equal((Game.cards.get_card("solar_beam").effects[0] as BeamEffect).beam_count, 2,
			"the card itself is unchanged")
	await end_run(run)
	run = _start([])
	across = run.horde.spawn(WARDEN, Vector2(0, 220))
	run.horde.spawn(WARDEN, Vector2(140, 0))
	run.step(STEP, Vector2.ZERO)
	across_hp = across.hp
	_play(run, "solar_beam")
	_wait(run, 0.4)
	check_near(across.hp, across_hp, 0.001, "without the circlet the side enemy is safe")
	await end_run(run)


func test_phoenix_revive_is_full_and_blasts() -> void:
	var run := _start(["phoenix_mantle"], {"mend": 5})
	run.play_card(run.upgrades.get_card("phoenix_soul"))
	_wait(run, 0.5)
	var buff := run.upgrades.get_card("phoenix_soul").effects[1] as BuffEffect
	check_near(buff.amount, 0.6, 0.001, "the card itself is unchanged")
	check_near(run.player.buffs.total(BuffTracker.Stat.REVIVE), 1.0, 0.001, "full HP revive")
	var enemy := run.horde.spawn(WARDEN, Vector2(80, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	var hp := enemy.hp
	run.player.vitals.hp = 1.0
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(1000.0)
	check(not run.is_over, "revived")
	check_near(run.player.vitals.hp, run.player.vitals.max_hp, 0.001, "revived at full HP")
	_wait(run, 0.6)
	check(enemy.hp < hp, "revive and mantle hit")
	await end_run(run)


func test_gravity_well_pulls_further_and_slows() -> void:
	var run := _start(["singularity_greaves"])
	var well := run.upgrades.get_card("gravity_well").effects[0] as GravityWellEffect
	check_near(well.pull_radius, 230.0, 0.001, "the card itself is unchanged")
	var changed := run.equipment.change_card(run, run.upgrades.get_card("gravity_well"), false)
	var boosted := changed.effects[0] as GravityWellEffect
	check_near(boosted.pull_radius, 320.0, 0.001, "pull radius")
	check_near(boosted.duration, 2.4, 0.001, "duration")
	var enemy := run.horde.spawn(WARDEN, Vector2(80, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	_play(run, "gravity_well")
	_wait(run, 2.6)
	check(enemy.slow_time > 0.0, "implosion slows survivors")
	check_near(enemy.slow, 0.5, 0.001, "slow amount")
	await end_run(run)


func test_sentry_places_two_longer_turrets() -> void:
	var run := _start(["twin_sentry_boots"])
	_play(run, "sentry")
	check_equal(_active(run, "res://run/abilities/sentry.tscn"), 2, "two turrets")
	_wait(run, 8.2)
	check_equal(_active(run, "res://run/abilities/sentry.tscn"), 2, "still up after 8 seconds")
	_wait(run, 3.2)
	check_equal(_active(run, "res://run/abilities/sentry.tscn"), 0, "ends after 1.4 times as long")
	check_equal((Game.cards.get_card("sentry").effects[0] as SentryEffect).count, 1,
			"the card itself is unchanged")
	await end_run(run)


func test_every_card_casts_with_every_effect() -> void:
	var pieces: Array[String] = []
	for piece: EquipmentData in Game.equipment.all:
		if piece.effect != null:
			pieces.append(piece.id)
	for card: CardData in Game.cards.all:
		var run := _start(pieces)
		for i: int in 20:
			run.horde.spawn(HUSK, Vector2.from_angle(i) * 150.0)
		run.step(STEP, Vector2.ZERO)
		run.echo_charges = 2
		_play(run, card.id)
		_play(run, card.id)
		_wait(run, 2.0)
		check(not run.is_over, card.id)
		await end_run(run)


func test_effects_do_not_leak_into_the_next_run() -> void:
	Game.profile.equipment = EquipmentInventory.new()
	var crown := make_item("crown_of_echoes", 50)
	var heart := make_item("martyrs_heart", 50)
	for item: EquipmentItem in [crown, heart]:
		Game.collect_equipment(item)
		Game.equip(item)
	var run := start_run({"mend": 5})
	run.play_card(Game.cards.get_card("healthy_sacrifice"))
	check(run.equipment.bonus_damage > 0.0, "bonus in the first run")
	await end_run(run)
	run = start_run({"mend": 5})
	run.draw_timer = 1000.0
	check_near(run.equipment.bonus_damage, 0.0, 0.001, "bonus in the next run")
	for i: int in 7:
		run.play_card(Game.cards.get_card("mend"))
	check(run.equipment.gives_echo(run), "the crown counts from zero")
	Game.unequip(EquipmentData.Slot.CHEST)
	check(run.equipment.stat(EquipmentStat.Type.MAX_HP) > 0.0, "a running run keeps its pieces")
	await end_run(run)
	Game.profile.equipment = EquipmentInventory.new()


func test_boss_drop_has_to_be_walked_over_and_is_kept() -> void:
	Game.profile.equipment = EquipmentInventory.new()
	var run := _start([])
	var found: Array[EquipmentItem] = []
	run.equipment_found.connect(func(item: EquipmentItem) -> void: found.append(item))
	run.hit(run.horde.spawn(WARDEN, Vector2(90, 0)), 100000.0)
	check_equal(run.drop_field.count(), 1, "one piece on the ground")
	_wait(run, 1.0)
	check_equal(run.drop_field.count(), 1, "it is not pulled in like a coin")
	for i: int in 30:
		run.step(STEP, Vector2.RIGHT)
	check_equal(run.drop_field.count(), 0, "picked up")
	check_equal(found.size(), 1, "announced")
	check(found[0].data.rarity >= Rarity.Tier.RARE, "boss drop is at least rare")
	check_equal(SaveStore.new(TEST_SAVE).load_profile().equipment.items.size(), 1,
			"saved before the run ends")
	run.finish()
	check_equal(Game.last_run.equipment, found, "in the summary")
	check_equal(Game.profile.equipment.items, found, "in the profile once")
	await end_run(run)
	Game.profile.equipment = EquipmentInventory.new()


func test_equipment_does_not_change_the_dice_of_a_run() -> void:
	var results: Array[Array] = []
	for pieces: Array[String] in [[] as Array[String], ["swift_boots"] as Array[String]]:
		var run := _start(pieces)
		run.rng.seed = 4
		for i: int in 300:
			run.hit(run.horde.spawn(HUSK, Vector2(500, 0)), 1000.0)
		results.append([run.coins, run.coin_field.count(), run.rng.state])
		await end_run(run)
	check_equal(results[0], results[1], "coins and random state")
