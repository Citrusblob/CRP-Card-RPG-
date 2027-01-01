extends Node
## Plays whole runs with a simple bot and prints how long they last and what
## they earn. Use it after changing balance numbers or adding a card:
## godot --headless --path . res://tests/simulate_runs.tscn
## Add "-- strong" to the end to play only the decks with "strong" in the name,
## and a number after that to play more runs per deck: "-- strong 40".
## "-- worn" plays the comparison of equipment sets, with average rolls.

const RUN_SCENE := preload("res://run/run.tscn")
const STEP := 1.0 / 30.0
const TIME_LIMIT := 900.0
const STRONG: Dictionary[String, int] = {"chain_lightning": 1, "gravity_well": 1,
		"orbit_blades": 1, "spirit_wolves": 1, "toxic_cloud": 1, "war_cry": 1, "crimson_pact": 1,
		"echo_rune": 1, "meteor_storm": 1, "stasis": 1, "phoenix_soul": 1, "solar_beam": 1}

var _runs := 16
var _filter := ""


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() > 0:
		_filter = arguments[0]
	if arguments.size() > 1:
		_runs = maxi(arguments[1].to_int(), 1)
	# One file per process, so several can run at the same time.
	var save_path := "user://simulation_save_%d.json" % OS.get_process_id()
	Game.use_store(SaveStore.new(save_path))
	print("deck                       time (min / median / max)   median kills   median coins   median level")
	_report("starter", Game.deck_rules.starter_counts())
	# Named one by one, so the results stay comparable when cards are added.
	_report("mixed", _one_of_each(["ember_bolt", "frost_nova", "knife_fan", "mend", "quickstep",
			"returning_axe", "spike_trap", "stone_ward", "chain_lightning", "gravity_well",
			"orbit_blades", "spirit_wolves", "toxic_cloud", "war_cry"]))
	_report("strong", STRONG)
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
	_compare_equipment("starter", Game.deck_rules.starter_counts())
	_compare_equipment("strong", STRONG)
	_compare_equipment("wolves", _five_of("spirit_wolves"))
	_compare_equipment("boulder", _five_of("boulder"))
	_compare_equipment("sacrifice", {"solar_beam": 5, "healthy_sacrifice": 5})
	DirAccess.remove_absolute(save_path)
	get_tree().quit()


## The same runs without equipment and with a full set of each kind.
func _compare_equipment(title: String, deck: Dictionary[String, int]) -> void:
	_report(title + ", nothing worn", deck)
	for tier: Rarity.Tier in Rarity.TIERS:
		var items: Array[EquipmentItem] = []
		for slot: EquipmentData.Slot in EquipmentData.SLOTS:
			for piece: EquipmentData in Game.equipment.with_rarity(tier):
				if piece.slot != slot:
					continue
				var item := EquipmentItem.roll(piece, RandomNumberGenerator.new())
				item.rolls.fill(50)
				items.append(item)
				break
		_report("%s, %s worn" % [title, Rarity.label(tier).to_lower()], deck, items)


func _one_of_each(ids: Array[String]) -> Dictionary[String, int]:
	var deck: Dictionary[String, int] = {}
	for id: String in ids:
		deck[id] = 1
	return deck


func _five_of(id: String) -> Dictionary[String, int]:
	var deck: Dictionary[String, int] = {"frost_nova": 2, "returning_axe": 2, "mend": 1}
	deck[id] = 5
	return deck


func _report(title: String, deck: Dictionary[String, int],
		worn: Array[EquipmentItem] = []) -> void:
	if not title.contains(_filter):
		return
	var times: Array[float] = []
	var kills: Array[int] = []
	var coins: Array[int] = []
	var levels: Array[int] = []
	for i: int in _runs:
		var run := RUN_SCENE.instantiate() as Run
		run.deck_override = deck
		run.equipment = RunEquipment.new(worn, Game.equipment_rules)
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
	var middle := _runs / 2
	print("%-26s %s / %s / %s %20d %14d %14d" % [title, RunSummary.format_time(times[0]),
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
