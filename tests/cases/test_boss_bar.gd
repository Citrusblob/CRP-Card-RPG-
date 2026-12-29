extends TestCase

const STEP := 1.0 / 60.0


func _hud(run: Run) -> Hud:
	return run.get_node("Hud") as Hud


func test_boss_bar_appears_updates_and_disappears() -> void:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	await host.get_tree().process_frame
	var hud := _hud(run)
	check_equal(hud.shown_boss_bars().size(), 0, "no bar before a boss")

	var boss := run.horde.spawn(run.waves.boss, run.player.position + Vector2(220, 0))
	run.boss_spawned.emit(run.waves.boss)
	await host.get_tree().process_frame
	var bars := hud.shown_boss_bars()
	check_equal(bars.size(), 1, "one bar for one boss")
	check_equal(bars[0].get_node("%NameLabel").text, "The Warden", "boss name")
	check_equal(bars[0].get_node("%HpLabel").text,
			"%d / %d" % [ceili(boss.hp), ceili(boss.max_hp)], "full health")

	var before := boss.hp
	run.hit(boss, 80.0)
	await host.get_tree().process_frame
	bars = hud.shown_boss_bars()
	check_equal(bars.size(), 1, "bar stays while the boss lives")
	check(boss.hp < before, "boss took damage")
	check_equal(bars[0].get_node("%HpLabel").text,
			"%d / %d" % [ceili(boss.hp), ceili(boss.max_hp)], "updated health")
	check((bars[0].get_node("%Flash") as ColorRect).color.a > 0.0, "bar flashes on damage")

	run.hit(boss, 100000.0)
	await host.get_tree().process_frame
	check_equal(hud.shown_boss_bars().size(), 0, "bar gone after the boss dies")
	await end_run(run)


func test_two_bosses_show_two_bars() -> void:
	var run := start_run({"mend": 1})
	run.draw_timer = 1000.0
	await host.get_tree().process_frame
	run.horde.spawn(run.waves.boss_for(0), run.player.position + Vector2(220, 0))
	run.horde.spawn(run.waves.boss_for(1), run.player.position + Vector2(-220, 0))
	await host.get_tree().process_frame
	var bars := _hud(run).shown_boss_bars()
	check_equal(bars.size(), 2, "two bars for two bosses")
	check_equal(bars[0].get_node("%NameLabel").text, run.waves.boss_for(0).display_name, "first name")
	check_equal(bars[1].get_node("%NameLabel").text, run.waves.boss_for(1).display_name, "second name")
	await end_run(run)


func test_new_cards_are_in_the_library() -> void:
	for id: String in ["thornmail", "flamethrower", "ricochet_lance", "sentry"]:
		var card := Game.cards.get_card(id)
		check(card != null, id)
		check_equal(card.get_problems().size(), 0, id)
		check(card.cast_sound != null, "%s has a sound" % id)
