class_name RunSummary
extends RefCounted
## What happened in a finished run.

var time: float = 0.0
var kills: int = 0
var coins: int = 0
## Pieces picked up in the run. They are already in the profile.
var equipment: Array[EquipmentItem] = []
## Damaging cards and equipment effects, highest total first.
var damage: Array[DamageTracker.Entry] = []
var is_best_time: bool = false


static func format_time(seconds: float) -> String:
	var whole := floori(seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole / 60, whole % 60]
