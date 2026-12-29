class_name RunSummary
extends RefCounted
## What happened in a finished run.

var time: float = 0.0
var kills: int = 0
var coins: int = 0
var is_best_time: bool = false


static func format_time(seconds: float) -> String:
	var whole := floori(seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole / 60, whole % 60]
