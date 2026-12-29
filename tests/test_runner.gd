extends Node
## Runs all tests in res://tests/cases/ and exits with 1 if any of them failed:
## godot --headless --path . res://tests/test_runner.tscn

const CASE_DIRECTORY := "res://tests/cases"


func _ready() -> void:
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	# Keeps the real save untouched.
	DirAccess.remove_absolute(TestCase.TEST_SAVE)
	Game.use_store(SaveStore.new(TestCase.TEST_SAVE))

	var passed := 0
	var failed := 0
	for file: String in ResourceLoader.list_directory(CASE_DIRECTORY):
		if not file.ends_with(".gd"):
			continue
		var script := load(CASE_DIRECTORY.path_join(file)) as GDScript
		print("\n%s" % file)
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test := script.new() as TestCase
			test.host = self
			counter.take()
			await test.call(method_name)
			for error: String in counter.take():
				test.failures.append("logged an error: " + error)
			if test.check_count == 0:
				test.failures.append("made no checks")
			if test.failures.is_empty():
				passed += 1
				print("  ok    %s" % method_name)
			else:
				failed += 1
				print("  FAIL  %s" % method_name)
				for failure: String in test.failures:
					print("        %s" % failure)

	print("\n%d passed, %d failed" % [passed, failed])
	OS.remove_logger(counter)
	DirAccess.remove_absolute(TestCase.TEST_SAVE)
	get_tree().quit(1 if failed > 0 or passed == 0 else 0)
