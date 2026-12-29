class_name DrawPile
extends RefCounted
## The deck during a run: draw pile, discard pile, reshuffle when empty.

var _draw: Array[String] = []
var _discard: Array[String] = []
var _rng: RandomNumberGenerator


func _init(counts: Dictionary[String, int], rng: RandomNumberGenerator) -> void:
	_rng = rng
	for id: String in counts:
		for copy: int in counts[id]:
			_draw.append(id)
	_shuffle()


## Draws a card and puts it on the discard pile. Returns "" for an empty deck.
func draw() -> String:
	if _draw.is_empty():
		_draw = _discard
		_discard = []
		_shuffle()
	if _draw.is_empty():
		return ""
	var id: String = _draw.pop_back()
	_discard.append(id)
	return id


func draw_count() -> int:
	return _draw.size()


func discard_count() -> int:
	return _discard.size()


func _shuffle() -> void:
	for i: int in range(_draw.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swapped := _draw[i]
		_draw[i] = _draw[j]
		_draw[j] = swapped
