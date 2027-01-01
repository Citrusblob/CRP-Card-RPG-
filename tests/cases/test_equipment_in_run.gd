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
	check_near(run.damage_multiplier(), 1.43, 0.001, "with War Cry")
	_play(run, "stasis")
	check_near(run.damage_multiplier(), 1.73, 0.001, "with frozen enemies")
	run.upgrades.upgrade("boulder")
	var enemy := run.horde.spawn(WARDEN, Vector2(200, 0))
	run.step(STEP, Vector2.ZERO)
	var hp := enemy.hp
	_play(run, "boulder")
	_wait(run, 1.0)
	check_near(hp - enemy.hp, 165.0 * 1.73, 0.1, "upgraded card times all bonuses")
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
	check_near(enemy.hp, hp, 0.001, "nothing without Vampiric Step")
	run.upgrades.upgrade("quickstep")
	_play(run, "quickstep")
	run.step(STEP, Vector2.ZERO)
	check_near(hp - enemy.hp, 60.0, 0.01, "40 damage and 20 for the upgrade")
	_wait(run, 0.2)
	check_near(hp - enemy.hp, 60.0, 0.01, "not every frame")
	await end_run(run)


func test_crown_recasts_the_first_of_two_different_cards() -> void:
	var run := _start(["crown_of_echoes"])
	_play(run, "stone_ward")
	_play(run, "stone_ward")
	_wait(run, 0.2)
	check_equal(_played, PackedStringArray(["stone_ward", "stone_ward"]),
			"the same card twice is not recast")
	_play(run, "mend")
	_wait(run, 0.2)
	check_equal(_played[-1], "stone_ward*", "the earlier card is recast")
	check_equal(_played.count("stone_ward*"), 1, "one recast")
	await end_run(run)


func test_crown_recast_is_a_full_echo() -> void:
	var run := _start(["crown_of_echoes"], {"mend": 5}, 0)
	var max_hp := run.player.vitals.max_hp
	_play(run, "healthy_sacrifice")
	_play(run, "mend")
	_wait(run, 0.3)
	check(_played.has("healthy_sacrifice*"), "sacrifice is recast")
	check_near(max_hp - run.player.vitals.max_hp, 40.0, 0.001, "the recast costs HP too")
	_play(run, "boulder")
	var delay := run.draw_delay
	_play(run, "stone_ward")
	_wait(run, 0.3)
	check(run.draw_delay > delay, "the recast Boulder still delays the next draw")
	await end_run(run)


func test_hits_are_stored_and_spent_by_the_next_card() -> void:
	var run := _start(["martyrs_heart"])
	var enemy := run.horde.spawn(WARDEN, Vector2(80, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	var hp := enemy.hp
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(20.0)
	run.step(STEP, Vector2.ZERO)
	check_near(enemy.hp, hp, 0.001, "nothing until a card is played")
	_play(run, "mend")
	run.step(STEP, Vector2.ZERO)
	var dealt := hp - enemy.hp
	check(dealt > 0.0, "the stored hit is spent")
	check(dealt <= 50.0 * run.damage_multiplier() + 0.1, "store is capped")
	hp = enemy.hp
	_play(run, "mend")
	run.step(STEP, Vector2.ZERO)
	check_near(enemy.hp, hp, 0.001, "the store is empty after it is spent")
	await end_run(run)


func test_impacts_brand_the_ground() -> void:
	var run := _start(["cinderfall_gauntlets"])
	var enemy := run.horde.spawn(WARDEN, Vector2(200, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	var hp := enemy.hp
	_play(run, "boulder")
	_wait(run, 0.8)
	check_near(enemy.hp, hp - 130.0 * run.damage_multiplier(), 1.0, "boulder hit, brand still waiting")
	_play(run, "stasis")
	_wait(run, 1.7)
	check(enemy.hp < hp - 130.0 * run.damage_multiplier(), "the brand erupted")
	await end_run(run)


func test_a_card_erupts_a_brand_an_enemy_stands_on() -> void:
	var run := _start(["cinderfall_gauntlets"])
	var enemy := run.horde.spawn(WARDEN, Vector2(40, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	run.equipment.on_impact(run, Game.cards.get_card("ember_bolt").effects[0], enemy.position)
	var hp := enemy.hp
	_play(run, "mend")
	run.step(STEP, Vector2.ZERO)
	check(enemy.hp < hp, "the brand erupted early")
	await end_run(run)


func test_slowed_deaths_swap_and_burst() -> void:
	var run := _start(["permafrost_greaves"])
	var slowed := run.horde.spawn(HUSK, Vector2(80, 0))
	var other := run.horde.spawn(WARDEN, Vector2(220, 0))
	other.hp = 100000.0
	other.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	var hp := other.hp
	run.hit(slowed, 1000.0)
	_wait(run, 0.1)
	check_near(other.hp, hp, 0.001, "nothing without slow")
	check(other.position.distance_to(Vector2(80, 0)) > 80.0, "no swap without slow")
	slowed = run.horde.spawn(HUSK, Vector2(80, 0))
	slowed.apply_slow(0.5, 5.0)
	run.step(STEP, Vector2.ZERO)
	hp = other.hp
	run.hit(slowed, 1000.0)
	_wait(run, 0.2)
	check(other.hp < hp, "ice burst")
	check(other.position.distance_to(Vector2(80, 0)) < 40.0, "the other enemy was swapped in")
	check(other.slow_time > 0.0, "the swapped enemy is slowed")
	await end_run(run)


func test_ice_swap_chain_through_a_full_horde_ends() -> void:
	var run := _start(["permafrost_greaves"])
	for i: int in 600:
		run.horde.spawn(HUSK, Vector2.from_angle(i) * (100.0 + i * 0.6)).hp = 1.0
	_play(run, "stasis")
	run.step(STEP, Vector2.ZERO)
	run.hit(run.horde.nearest(Vector2.ZERO, 1000.0), 1000.0)
	_wait(run, 3.0)
	check(run.kills > 100, "%d kills" % run.kills)
	await end_run(run)


func test_wolves_fetch_pickups_and_bite() -> void:
	var wolf := "res://run/abilities/spirit_wolf.tscn"
	var run := _start(["packleader_boots"])
	var enemy := run.horde.spawn(WARDEN, Vector2(90, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	_play(run, "spirit_wolves")
	run.step(STEP, Vector2.ZERO)
	check_equal(_active(run, wolf), 2, "wolves")
	var wolves := run.get_abilities(load(wolf))
	run.coin_field.drop(1, wolves[0].position + Vector2(40, 0))
	var hp := enemy.hp
	var coins := run.coins
	_wait(run, 0.4)
	check(run.coins > coins, "the wolf collected the coin")
	check(enemy.hp < hp, "the fetch bit an enemy")
	await end_run(run)
	run = _start([])
	_play(run, "spirit_wolves")
	_wait(run, 13.0)
	check_equal(_active(run, wolf), 0, "wolves leave without a lasting pack")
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


func test_solar_beam_brands_and_the_next_card_detonates() -> void:
	var run := _start(["helios_circlet"])
	var enemy := run.horde.spawn(WARDEN, Vector2(180, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	_play(run, "solar_beam")
	_wait(run, 0.5)
	var after_beam := enemy.hp
	check(after_beam < 100000.0, "the beam still hits")
	_play(run, "mend")
	run.step(STEP, Vector2.ZERO)
	check(enemy.hp < after_beam, "the brand detonated")
	check_equal((Game.cards.get_card("solar_beam").effects[0] as BeamEffect).beam_count, 2,
			"the card itself is unchanged")
	await end_run(run)


func test_phoenix_revive_dives_onto_the_farthest_enemy() -> void:
	var run := _start(["phoenix_mantle"], {"mend": 5})
	run.play_card(run.upgrades.get_card("phoenix_soul"))
	_wait(run, 0.5)
	var near := run.horde.spawn(WARDEN, Vector2(80, 0))
	var far := run.horde.spawn(WARDEN, Vector2(360, 0))
	near.hp = 100000.0
	near.max_hp = 100000.0
	far.hp = 100000.0
	far.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	var revive_hp := run.player.vitals.max_hp * 0.6
	run.player.vitals.hp = 1.0
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(1000.0)
	check(not run.is_over, "revived")
	check_near(run.player.vitals.hp, revive_hp, 0.001, "revive HP stays the card's share")
	_wait(run, 0.4)
	check(run.player.position.length() < 20.0, "revive blast happens before the dive")
	_wait(run, 0.3)
	check(run.player.position.length() > 100.0, "dropped onto a far enemy")
	check(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "phoenix_mantle") > 0.0, "the dive hit")
	await end_run(run)


func test_gravity_well_chases_and_flings() -> void:
	var run := _start(["singularity_greaves"])
	var well_effect := run.upgrades.get_card("gravity_well").effects[0] as GravityWellEffect
	check_near(well_effect.pull_radius, 230.0, 0.001, "the card itself is unchanged")
	var enemy := run.horde.spawn(WARDEN, Vector2(260, 0))
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	_play(run, "gravity_well")
	run.step(STEP, Vector2.ZERO)
	var wells := run.get_abilities(load("res://run/abilities/gravity_well.tscn"))
	check(not wells.is_empty(), "a well")
	var start := wells[0].position
	_wait(run, 0.4)
	wells = run.get_abilities(load("res://run/abilities/gravity_well.tscn"))
	check(not wells.is_empty(), "the well is still up")
	check(wells[0].position.distance_to(start) > 4.0, "the well chased the enemy")
	var before := enemy.position
	_wait(run, 1.8)
	check(enemy.position.distance_to(before) > 8.0, "survivors were flung")
	await end_run(run)


func test_sentries_orbit_and_fire_the_other_way() -> void:
	var run := _start(["twin_sentry_boots"])
	var front := run.horde.spawn(WARDEN, Vector2(150, 0))
	var back := run.horde.spawn(WARDEN, Vector2(-150, 0))
	front.hp = 100000.0
	front.max_hp = 100000.0
	back.hp = 100000.0
	back.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	_play(run, "sentry")
	check_equal(_active(run, "res://run/abilities/sentry.tscn"), 1, "one turret")
	var sentry := run.get_abilities(load("res://run/abilities/sentry.tscn"))[0]
	var start := sentry.position
	var back_hp := back.hp
	_wait(run, 0.6)
	check(sentry.position.distance_to(start) > 8.0, "the turret orbited")
	check(back.hp < back_hp, "the opposite shot hit")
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
	run.play_card(Game.cards.get_card("stone_ward"))
	run.play_card(Game.cards.get_card("mend"))
	run.step(1.0 / 60.0, Vector2.ZERO)
	check(run.equipment.gives_echo(run) == false, "the crown no longer grants a free echo")
	await end_run(run)
	run = start_run({"mend": 5})
	run.draw_timer = 1000.0
	check_near(run.equipment.bonus_damage, 0.0, 0.001, "bonus in the next run")
	var played := PackedStringArray()
	run.card_played.connect(func(card: CardData, is_echo: bool) -> void:
		played.append(card.id + ("*" if is_echo else "")))
	run.play_card(Game.cards.get_card("stone_ward"))
	run.play_card(Game.cards.get_card("mend"))
	run.step(1.0 / 60.0, Vector2.ZERO)
	check(played.has("stone_ward*"), "the crown starts empty in the next run")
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
