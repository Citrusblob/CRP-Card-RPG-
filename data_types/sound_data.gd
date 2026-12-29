class_name SoundData
extends Resource
## One sound effect. Every .tres of this type in res://data/sounds/ can be played
## by its file name, for example Sfx.play(&"coin").

## One of these is picked at random each time.
@export var streams: Array[AudioStream] = []
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var volume_db: float = -6.0
## 0.05 = up to 5% lower or higher each time.
@export_range(0.0, 0.5, 0.01) var pitch_variation: float = 0.04

@export_group("Limits")
## How often this sound can overlap itself.
@export_range(1, 8) var max_voices: int = 2
## Seconds until it can start again.
@export_range(0.0, 2.0, 0.01, "suffix:s") var cooldown: float = 0.1
## Still plays when many other sounds are busy.
@export var important: bool = false


## Returns a list of authoring mistakes. Empty when the sound is usable.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if streams.is_empty():
		problems.append("streams is empty")
	if streams.has(null):
		problems.append("streams has an empty slot")
	return problems
