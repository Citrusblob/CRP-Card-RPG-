extends Node
## Plays whole runs with a simple bot and prints how long they last and what
## they earn. Use it after changing balance numbers or adding a card:
## godot --headless --path . res://tests/simulate_runs.tscn

const RUN_SCENE := preload("res://run/run.tscn")
const STEP := 1.0 / 30.0
const RUNS := 8
const TIME_LIMIT := 900.0


func _ready() -> void:
	Game.use_store(SaveStore.new("user://simulation_save.json"))
	print("deck       time (min / median / max)   median kills   median coins")
	_report("starter", Game.deck_rules.starter_counts())
	_report("mixed", _deck([Rarity.Tier.COMMON, Rarity.Tier.RARE], 14))
	_report("strong", _deck([Rarity.Tier.RARE, Rarity.Tier.SUPER_RARE, Rarity.Tier.MYTHIC], 12))
	DirAccess.remove_absolute("user://simulation_save.json")
	get_tree().quit()


func _deck(tiers: Array[Rarity.Tier], size: int) -> Dictionary[String, int]:
	var pool := Game.cards.all.filter(
			func(card: CardData) -> bool: return tiers.has(card.rarity))
	var deck: Dictionary[String, int] = {}
	for i: int in size:
		var id: String = pool[i % pool.size()].id
		deck[id] = deck.get(id, 0) + 1
	return deck


func _report(title: String, deck: Dictionary[String, int]) -> void:
	var times: Array[float] = []
	var kills: Array[int] = []
	var coins: Array[int] = []
	for i: int in RUNS:
		var run := RUN_SCENE.instantiate() as Run
		run.deck_override = deck
		run.leave_when_finished = false
		run.set_process(false)
		run.rng.seed = i + 1
		add_child(run)
		var move := Vector2.RIGHT
		var steps := 0
		while not run.is_over and run.elapsed < TIME_LIMIT:
			# Decides a few times per second, like a person.
			if steps % 6 == 0:
				move = _choose_direction(run)
			run.step(STEP, move)
			steps += 1
		times.append(run.elapsed)
		kills.append(run.kills)
		coins.append(run.coins)
		run.free()
	times.sort()
	kills.sort()
	coins.sort()
	@warning_ignore("integer_division")
	var middle := RUNS / 2
	print("%-10s %s / %s / %s %20d %14d" % [title, RunSummary.format_time(times[0]),
			RunSummary.format_time(times[middle]), RunSummary.format_time(times[-1]),
			kills[middle], coins[middle]])


## Walks where the fewest enemies are close, with a pull towards coins.
func _choose_direction(run: Run) -> Vector2:
	var best := Vector2.ZERO
	var best_score := -INF
	var coin := run.coin_field.nearest_position(run.player.position)
	for i: int in 12:
		var direction := Vector2.from_angle(TAU * i / 12)
		var score := 0.0
		for reach: float in [45.0, 110.0]:
			var at := run.player.position + direction * reach
			for enemy: Enemy in run.horde.in_radius(at, 95.0):
				score -= 100.0 / maxf(at.distance_to(enemy.position) - enemy.radius, 8.0)
		score += direction.dot(run.player.position.direction_to(coin)) * 1.5
		score += direction.dot(run.player.facing) * 0.6
		if score > best_score:
			best_score = score
			best = direction
	return best
