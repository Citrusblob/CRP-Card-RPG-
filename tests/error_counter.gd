class_name ErrorCounter
extends Logger
## Collects engine and script errors, so that tests can fail on them.

var errors := PackedStringArray()

var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	errors.append("%s (%s:%d in %s)" % [rationale if rationale else code, file, line, function])
	_mutex.unlock()


func take() -> PackedStringArray:
	_mutex.lock()
	var taken := errors.duplicate()
	errors.clear()
	_mutex.unlock()
	return taken
