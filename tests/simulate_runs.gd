extends Node
## Plays whole runs with a simple bot and prints how long they last and what
## they earn. Use it after changing balance numbers or adding a card:
## godot --headless --path . res://tests/simulate_runs.tscn
## Add "-- strong" to the end to play only the decks with "strong" in the name.

const RUN_SCENE := preload("res://run/run.tscn")
const STEP := 1.0 / 30.0
const RUNS := 16
const TIME_LIMIT := 900.0


func _ready() -> void:
	Game.use_store(SaveStore.new("user://simulation_save.json"))
	print("deck          time (min / median / max)   median kills   median coins   median level")
	_report("starter", Game.deck_rules.starter_counts())
	# Named one by one, so the results stay comparable when cards are added.
	_report("mixed", _one_of_each(["ember_bolt", "frost_nova", "knife_fan", "mend", "quickstep",
			"returning_axe", "spike_trap", "stone_ward", "chain_lightning", "gravity_well",
			"orbit_blades", "spirit_wolves", "toxic_cloud", "war_cry"]))
	_report("strong", _one_of_each(["chain_lightning", "gravity_well", "orbit_blades",
			"spirit_wolves", "toxic_cloud", "war_cry", "crimson_pact", "echo_rune", "meteor_storm",
			"stasis", "phoenix_soul", "solar_beam"]))
	_report("new cards", _one_of_each(["ember_bolt", "chain_lightning", "orbit_blades",
			"spirit_wolves", "meteor_storm", "solar_beam", "echo_rune", "boulder", "inner_sight",
			"healthy_sacrifice"]))
	# Five copies of one card and the smallest deck around it.
	_report("5 ember", _five_of("ember_bolt"))
	_report("5 lightning", _five_of("chain_lightning"))
	_report("5 meteor", _five_of("meteor_storm"))
	_report("5 solar", _five_of("solar_beam"))
	_report("5 boulder", _five_of("boulder"))
	_report("5+5 mythic", {"solar_beam": 5, "phoenix_soul": 5})
	_report("5+5 sight", {"solar_beam": 5, "inner_sight": 5})
	_report("5+5 sacrifice", {"solar_beam": 5, "healthy_sacrifice": 5})
	DirAccess.remove_absolute("user://simulation_save.json")
	get_tree().quit()


func _one_of_each(ids: Array[String]) -> Dictionary[String, int]:
	var deck: Dictionary[String, int] = {}
	for id: String in ids:
		deck[id] = 1
	return deck


func _five_of(id: String) -> Dictionary[String, int]:
	var deck: Dictionary[String, int] = {"frost_nova": 2, "returning_axe": 2, "mend": 1}
	deck[id] = 5
	return deck


func _report(title: String, deck: Dictionary[String, int]) -> void:
	var filter := OS.get_cmdline_user_args()
	if not filter.is_empty() and not title.contains(filter[0]):
		return
	var times: Array[float] = []
	var kills: Array[int] = []
	var coins: Array[int] = []
	var levels: Array[int] = []
	for i: int in RUNS:
		var run := RUN_SCENE.instantiate() as Run
		run.deck_override = deck
		run.leave_when_finished = false
		run.rng.seed = i + 1
		add_child(run)
		run.set_process(false)
		var move := Vector2.RIGHT
		var steps := 0
		while not run.is_over and run.elapsed < TIME_LIMIT:
			if run.is_choosing:
				run.choose_upgrade(_choose_upgrade(run, deck))
			# Decides a few times per second, like a person.
			if steps % 6 == 0:
				move = _choose_direction(run)
			run.step(STEP, move)
			steps += 1
		times.append(run.elapsed)
		kills.append(run.kills)
		coins.append(run.coins)
		levels.append(run.experience.level)
		run.free()
	times.sort()
	kills.sort()
	coins.sort()
	levels.sort()
	@warning_ignore("integer_division")
	var middle := RUNS / 2
	print("%-13s %s / %s / %s %20d %14d %14d" % [title, RunSummary.format_time(times[0]),
			RunSummary.format_time(times[middle]), RunSummary.format_time(times[-1]),
			kills[middle], coins[middle], levels[middle]])


## Takes the card with the most copies, and keeps upgrading what it started.
func _choose_upgrade(run: Run, deck: Dictionary[String, int]) -> String:
	var best := ""
	var best_score := -1
	for id: String in run.get_offered():
		var score := deck[id] * 10 + run.upgrades.level(id)
		if score > best_score:
			best_score = score
			best = id
	return best


## Walks where the fewest enemies are close, with a pull towards coins and gems.
func _choose_direction(run: Run) -> Vector2:
	var best := Vector2.ZERO
	var best_score := -INF
	var here := run.player.position
	var coin := run.coin_field.nearest_position(here)
	var gem := run.gem_field.nearest_position(here)
	var goal := gem if coin == here or (gem != here
			and here.distance_to(gem) < here.distance_to(coin)) else coin
	for i: int in 12:
		var direction := Vector2.from_angle(TAU * i / 12)
		var score := 0.0
		for reach: float in [45.0, 110.0]:
			var at := run.player.position + direction * reach
			for enemy: Enemy in run.horde.in_radius(at, 95.0):
				score -= 100.0 / maxf(at.distance_to(enemy.position) - enemy.radius, 8.0)
		score += direction.dot(run.player.position.direction_to(goal)) * 1.5
		score += direction.dot(run.player.facing) * 0.6
		if score > best_score:
			best_score = score
			best = direction
	return best
