class_name VoiceLimiter
extends RefCounted
## Decides whether a sound may start now, so that hundreds of enemies stay
## pleasant to listen to and cheap to mix.

const MAX_VOICES := 24
## Voices that only important sounds can use.
const RESERVED_VOICES := 6


class Voice:
	var sound: SoundData
	var end: float


var _voices: Array[Voice] = []
var _ready_at: Dictionary[SoundData, float] = {}


## Counts the sound as playing for the given length when it returns true. Times
## are in seconds.
func try_start(sound: SoundData, length: float, now: float) -> bool:
	if now < _ready_at.get(sound, 0.0):
		return false
	_drop_finished(now)
	var limit := MAX_VOICES if sound.important else MAX_VOICES - RESERVED_VOICES
	if _voices.size() >= limit or _count(sound) >= sound.max_voices:
		return false
	var voice := Voice.new()
	voice.sound = sound
	voice.end = now + length
	_voices.append(voice)
	_ready_at[sound] = now + sound.cooldown
	return true


func active_count(now: float) -> int:
	_drop_finished(now)
	return _voices.size()


func _count(sound: SoundData) -> int:
	var count := 0
	for voice: Voice in _voices:
		if voice.sound == sound:
			count += 1
	return count


func _drop_finished(now: float) -> void:
	for i: int in range(_voices.size() - 1, -1, -1):
		if _voices[i].end <= now:
			_voices.remove_at(i)
