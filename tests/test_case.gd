class_name TestCase
extends RefCounted
## Base for test files. Every method whose name starts with "test_" is run on a
## fresh instance. A test also fails when the engine logs an error during it.

const TEST_SAVE := "user://test_save.json"

## The runner node, for tests that need the scene tree.
var host: Node
var failures := PackedStringArray()
var check_count: int = 0


func check(condition: bool, message: String) -> void:
	check_count += 1
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance,
			"%s: expected about %s, got %s" % [message, expected, actual])


func seeded_rng(value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng


func new_profile() -> PlayerProfile:
	return PlayerProfile.create_new(Game.deck_rules)


## A run that only moves when the test calls step().
func start_run(deck: Dictionary[String, int], equipment: Array[EquipmentItem] = []) -> Run:
	var run := (load("res://run/run.tscn") as PackedScene).instantiate() as Run
	run.deck_override = deck
	if not equipment.is_empty():
		run.equipment = RunEquipment.new(equipment, Game.equipment_rules)
	run.leave_when_finished = false
	host.add_child(run)
	# Has to come after add_child(), because _ready() turns processing on.
	run.set_process(false)
	run.rng.seed = 11
	return run


func end_run(run: Run) -> void:
	run.queue_free()
	await host.get_tree().process_frame


## A piece on which every stat has the same roll, from 0 to 100.
func make_item(id: String, roll: int) -> EquipmentItem:
	var item := EquipmentItem.roll(Game.equipment.get_piece(id), seeded_rng())
	item.rolls.fill(roll)
	return item
