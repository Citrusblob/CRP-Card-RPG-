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
