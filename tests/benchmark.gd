extends Node
## Keeps a full horde and a full field of gems and coins alive while every card is
## cast at its highest upgrade level with every special effect of equipment active,
## and prints frame times. Add "-- plain" to leave out the equipment.
## godot --path . res://tests/benchmark.tscn       (add --headless for scripts only)

const RUN_SCENE := preload("res://run/run.tscn")
const WARM_UP := 3.0
const DURATION := 20.0

var _run: Run
var _time: float = 0.0
var _step_times := PackedFloat32Array()
var _frame_times := PackedFloat32Array()


func _ready() -> void:
	Game.use_store(SaveStore.new("user://benchmark_save.json"))
	_run = RUN_SCENE.instantiate() as Run
	for card: CardData in Game.cards.all:
		_run.deck_override[card.id] = 1
	_run.leave_when_finished = false
	if not OS.get_cmdline_user_args().has("plain"):
		var worn: Array[EquipmentItem] = []
		for piece: EquipmentData in Game.equipment.all:
			if piece.effect != null:
				worn.append(EquipmentItem.roll(piece, RandomNumberGenerator.new()))
		_run.equipment = RunEquipment.new(worn, Game.equipment_rules)
	add_child(_run)
	# Has to come after add_child(), because _ready() turns processing on.
	_run.set_process(false)
	# Late in a run, so enemies are tough enough to stay on the field.
	_run.elapsed = 600.0
	for card: CardData in Game.cards.all:
		while _run.upgrades.upgrade(card.id):
			pass


func _process(delta: float) -> void:
	_time += delta
	var types := _run.waves.entries
	while _run.horde.alive_count() < _run.waves.max_alive:
		var angle := randf() * TAU
		var at := _run.player.position + Vector2.from_angle(angle) * randf_range(250.0, 750.0)
		_run.horde.spawn(types[randi() % types.size()].enemy, at)
	for field: PickupField in [_run.gem_field, _run.coin_field]:
		while field.count() < PickupField.MAX_PICKUPS:
			var offset := Vector2.from_angle(randf() * TAU) * randf_range(200.0, 750.0)
			field.drop(1, _run.player.position + offset)
	_run.player.vitals.invulnerable_time = 100.0
	var before := Time.get_ticks_usec()
	_run.step(minf(delta, Run.MAX_STEP), Vector2.from_angle(_time * 0.5))
	if _time > WARM_UP:
		_step_times.append((Time.get_ticks_usec() - before) / 1000.0)
		_frame_times.append(delta * 1000.0)
	if _time > WARM_UP + DURATION:
		_print_results()
		get_tree().quit()


func _print_results() -> void:
	_step_times.sort()
	_frame_times.sort()
	var middle := floori(_step_times.size() * 0.5)
	var slow := floori(_step_times.size() * 0.99)
	print("%d enemies, %d frames" % [_run.horde.alive_count(), _step_times.size()])
	print("game step:   median %.1f ms, 99%% under %.1f ms" % [
			_step_times[middle], _step_times[slow]])
	print("whole frame: median %.1f ms, 99%% under %.1f ms" % [
			_frame_times[middle], _frame_times[slow]])
	DirAccess.remove_absolute("user://benchmark_save.json")
