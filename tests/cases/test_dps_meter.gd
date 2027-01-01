extends TestCase
## Damage attribution for cards, echoes and equipment effects, and the meter totals.

const STEP := 1.0 / 60.0
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")


func _start(deck: Dictionary[String, int] = {"mend": 5},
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


func _tank(run: Run, at: Vector2 = Vector2(80, 0)) -> Enemy:
	var enemy := run.horde.spawn(WARDEN, at)
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	run.step(STEP, Vector2.ZERO)
	return enemy


func test_tracker_sorts_by_damage_and_computes_dps() -> void:
	var tracker := DamageTracker.new()
	tracker.record("mend", "Mend", DamageTracker.Kind.CARD, null, 0.0)
	tracker.record("ember_bolt", "Ember Bolt", DamageTracker.Kind.CARD, null, 40.0)
	tracker.record("chain_lightning", "Chain Lightning", DamageTracker.Kind.CARD, null, 90.0)
	tracker.record("bulwark_plate", "Bulwark Plate", DamageTracker.Kind.EQUIPMENT, null, 40.0)
	var rows := tracker.rows()
	check_equal(rows.size(), 3, "zero damage stays off")
	check_equal(rows[0].id, "chain_lightning", "highest first")
	check_equal(rows[1].id, "bulwark_plate", "ties break by name")
	check_equal(rows[2].id, "ember_bolt", "then the other tie")
	check_near(tracker.total_damage(), 170.0, 0.001, "sum")
	check_near(DamageTracker.dps(90.0, 3.0), 30.0, 0.001, "dps")
	check_near(DamageTracker.dps(90.0, 0.0), 0.0, 0.001, "dps before time")
	check(not tracker.has(DamageTracker.Kind.CARD, "mend"), "mend omitted")


func test_card_damage_is_tracked_and_support_cards_stay_off() -> void:
	var run := _start()
	var enemy := _tank(run)
	var hp := enemy.hp
	_play(run, "mend")
	_play(run, "war_cry")
	_play(run, "stone_ward")
	_wait(run, 0.2)
	check_equal(run.damage.rows().size(), 0, "support cards stay off")
	_play(run, "chain_lightning")
	var dealt := hp - enemy.hp
	check(dealt > 0.0, "lightning hit")
	check_near(run.damage.total_of(DamageTracker.Kind.CARD, "chain_lightning"), dealt, 0.01,
			"card total matches HP lost")
	check_equal(run.damage.rows().size(), 1, "only the damaging card")
	check_equal(run.damage.rows()[0].display_name, "Chain Lightning", "row name")
	await end_run(run)


func test_echo_damage_adds_to_the_same_card() -> void:
	var run := _start()
	_tank(run)
	_play(run, "chain_lightning")
	var once := run.damage.total_of(DamageTracker.Kind.CARD, "chain_lightning")
	run.echo_charges = 1
	_play(run, "chain_lightning")
	_wait(run, 0.5)
	var after := run.damage.total_of(DamageTracker.Kind.CARD, "chain_lightning")
	check(after > once * 2.0, "echo adds another cast")
	check_equal(run.damage.rows().size(), 1, "echo does not add a row")
	check(not run.damage.has(DamageTracker.Kind.CARD, "echo_rune"), "echo rune stays off")
	await end_run(run)


func test_unattributed_hits_are_not_listed() -> void:
	var run := _start()
	var enemy := _tank(run)
	run.hit(enemy, 25.0)
	check_equal(run.damage.rows().size(), 0, "a bare hit has no source")
	await end_run(run)


func test_phase_strike_belongs_to_the_boots_not_quickstep() -> void:
	var run := _start({"mend": 5}, ["windrunner_boots"])
	var enemy := _tank(run, Vector2(30, 0))
	var hp := enemy.hp
	_play(run, "quickstep")
	run.step(STEP, Vector2.ZERO)
	var dealt := hp - enemy.hp
	check(dealt > 0.0, "boots hit")
	check_near(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "windrunner_boots"), dealt, 0.01,
			"boots total")
	check(not run.damage.has(DamageTracker.Kind.CARD, "quickstep"), "quickstep stays off")
	await end_run(run)


func test_shield_burst_belongs_to_the_plate() -> void:
	var run := _start({"mend": 5}, ["bulwark_plate"])
	var enemy := _tank(run, Vector2(80, 0))
	_play(run, "stone_ward")
	run.player.vitals.invulnerable_time = 0.0
	var hp := enemy.hp
	run.player.take_hit(20.0)
	run.step(STEP, Vector2.ZERO)
	var dealt := hp - enemy.hp
	check(dealt > 0.0, "burst hit")
	check_near(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "bulwark_plate"), dealt, 0.05,
			"plate total")
	check(not run.damage.has(DamageTracker.Kind.CARD, "stone_ward"), "stone ward stays off")
	await end_run(run)


func test_ice_swap_belongs_to_the_greaves() -> void:
	var run := _start({"mend": 5}, ["permafrost_greaves"])
	var warden := _tank(run, Vector2(80, 0))
	var husk := run.horde.spawn(preload("res://data/enemies/husk.tres"), Vector2(40, 0))
	husk.apply_slow(0.5, 5.0)
	run.step(STEP, Vector2.ZERO)
	var hp := warden.hp
	run.hit(husk, 1000.0)
	_wait(run, 0.2)
	var dealt := hp - warden.hp
	check(dealt > 0.0, "ice swap hit")
	check_near(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "permafrost_greaves"), dealt, 0.05,
			"greaves total")
	await end_run(run)


func test_linked_lightning_belongs_to_the_card() -> void:
	var run := _start({"mend": 5}, ["stormcaller_hood"])
	_tank(run)
	_play(run, "war_cry")
	_play(run, "war_cry")
	check(run.damage.total_of(DamageTracker.Kind.CARD, "chain_lightning") > 0.0, "linked cast")
	check(not run.damage.has(DamageTracker.Kind.EQUIPMENT, "stormcaller_hood"),
			"hood is not the damage source")
	check(not run.damage.has(DamageTracker.Kind.CARD, "war_cry"), "war cry stays off")
	await end_run(run)


func test_brands_belong_to_the_gauntlets() -> void:
	var run := _start({"mend": 5}, ["cinderfall_gauntlets"])
	for i: int in 8:
		_tank(run, Vector2.from_angle(TAU * i / 8.0) * 180.0)
	_play(run, "boulder")
	_play(run, "stasis")
	_wait(run, 2.6)
	check(run.damage.total_of(DamageTracker.Kind.CARD, "boulder") > 0.0, "boulder")
	check(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "cinderfall_gauntlets") > 0.0,
			"brand eruptions")
	check(not run.damage.has(DamageTracker.Kind.CARD, "meteor_storm"),
			"meteor storm was not cast")
	await end_run(run)


func test_phoenix_mantle_dive_belongs_to_the_mantle() -> void:
	var run := _start({"mend": 5}, ["phoenix_mantle"])
	_play(run, "phoenix_soul")
	_wait(run, 0.6)
	var enemy := _tank(run, Vector2(80, 0))
	var hp := enemy.hp
	var phoenix_before := run.damage.total_of(DamageTracker.Kind.CARD, "phoenix_soul")
	run.player.vitals.hp = 1.0
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(1000.0)
	_wait(run, 0.5)
	var phoenix := run.damage.total_of(DamageTracker.Kind.CARD, "phoenix_soul") - phoenix_before
	check(phoenix > 0.0, "revive blast stays on Phoenix Soul")
	check(enemy.hp < hp, "revive blast hit the nearby tank")
	_wait(run, 0.3)
	var mantle := run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "phoenix_mantle")
	check(mantle > 0.0, "mantle dive")
	await end_run(run)


func test_blood_debt_belongs_to_martyrs_heart() -> void:
	var run := _start({"mend": 5}, ["martyrs_heart"])
	var enemy := _tank(run, Vector2(80, 0))
	run.player.vitals.invulnerable_time = 0.0
	run.player.take_hit(20.0)
	_play(run, "mend")
	run.step(STEP, Vector2.ZERO)
	var dealt := 100000.0 - enemy.hp
	check(dealt > 0.0, "debt blast")
	check_near(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "martyrs_heart"), dealt, 0.05,
			"heart total")
	await end_run(run)


func test_solar_brand_belongs_to_the_circlet() -> void:
	var run := _start({"mend": 5}, ["helios_circlet"])
	var enemy := _tank(run, Vector2(160, 0))
	_play(run, "solar_beam")
	_wait(run, 0.5)
	var before := enemy.hp
	_play(run, "mend")
	run.step(STEP, Vector2.ZERO)
	var dealt := before - enemy.hp
	check(dealt > 0.0, "brand detonated")
	check_near(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "helios_circlet"), dealt, 0.05,
			"circlet total")
	await end_run(run)


func test_fetch_bite_belongs_to_the_boots() -> void:
	var run := _start({"mend": 5}, ["packleader_boots"])
	var enemy := _tank(run, Vector2(90, 0))
	_play(run, "spirit_wolves")
	run.step(STEP, Vector2.ZERO)
	var wolves := run.get_abilities(load("res://run/abilities/spirit_wolf.tscn"))
	check(not wolves.is_empty(), "wolves")
	run.coin_field.drop(1, wolves[0].position)
	var before := enemy.hp
	_wait(run, 0.3)
	check(enemy.hp < before, "fetch bite")
	check(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "packleader_boots") > 0.0,
			"boots total")
	await end_run(run)


func test_opposite_sentry_shot_belongs_to_the_boots() -> void:
	var run := _start({"mend": 5}, ["twin_sentry_boots"])
	_tank(run, Vector2(150, 0))
	var back := _tank(run, Vector2(-150, 0))
	_play(run, "sentry")
	_wait(run, 0.6)
	check(run.damage.total_of(DamageTracker.Kind.CARD, "sentry") > 0.0, "sentry card")
	check(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "twin_sentry_boots") > 0.0,
			"opposite shot")
	check(back.hp < 100000.0, "back enemy was hit")
	await end_run(run)


func test_mine_clouds_belong_to_the_breeches() -> void:
	var run := _start({"mend": 5}, ["trapper_breeches"])
	_play(run, "spike_trap")
	_wait(run, 0.5)
	var mines := run.get_abilities(load("res://run/abilities/mine.tscn"))
	check(not mines.is_empty(), "mines")
	var enemy := _tank(run, mines[0].position)
	_wait(run, 1.2)
	check(run.damage.total_of(DamageTracker.Kind.CARD, "spike_trap") > 0.0, "mine")
	check(run.damage.total_of(DamageTracker.Kind.EQUIPMENT, "trapper_breeches") > 0.0, "cloud")
	check(not run.damage.has(DamageTracker.Kind.CARD, "toxic_cloud"), "cloud card was not cast")
	check(enemy.hp < 100000.0, "enemy was hit")
	await end_run(run)


func test_meter_dps_uses_run_time_and_results_keep_the_rows() -> void:
	var run := _start()
	_tank(run)
	_play(run, "chain_lightning")
	_wait(run, 2.0)
	var total := run.damage.total_of(DamageTracker.Kind.CARD, "chain_lightning")
	check_near(DamageTracker.dps(total, run.elapsed), total / run.elapsed, 0.001, "run dps")
	run.finish()
	check_equal(Game.last_run.damage.size(), 1, "summary rows")
	check_near(Game.last_run.damage[0].total, total, 0.01, "summary total")
	check_near(Game.last_run.time, run.elapsed, 0.001, "summary time")
	await end_run(run)


func test_hud_and_results_show_the_breakdown() -> void:
	var run := _start()
	_tank(run)
	_play(run, "mend")
	_play(run, "chain_lightning")
	_play(run, "frost_nova")
	_wait(run, 0.6)
	await host.get_tree().process_frame
	var hud := run.get_node("Hud") as Hud
	var names := hud.shown_dps_names()
	check(names.has("Chain Lightning"), "hud lists lightning")
	check(names.has("Frost Nova"), "hud lists nova")
	check(not names.has("Mend"), "hud hides mend")
	check(hud.shown_dps_names()[0] == run.damage.rows()[0].display_name, "hud sorted by damage")
	run.finish()
	await end_run(run)
	var results := (load("res://screens/results.tscn") as PackedScene).instantiate() as Control
	host.add_child(results)
	await host.get_tree().process_frame
	var meter := results.get_node("%DpsMeter") as DpsMeter
	var shown := meter.shown_names()
	check(shown.has("Chain Lightning"), "results lists lightning")
	check(shown.has("Frost Nova"), "results lists nova")
	check(not shown.has("Mend"), "results hides mend")
	results.queue_free()
	await host.get_tree().process_frame
