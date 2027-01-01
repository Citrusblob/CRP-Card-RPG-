class_name MemoryEchoEffect
extends EquipmentEffect
## After two different cards in a row, the first of the pair is cast again.
## Playing the same card twice does nothing extra. The recast is an echo.

## Waiting recasts, oldest first.
var _pending: Array[String] = []
var _last_id: String = ""
var _casting_ghost: bool = false


func on_cast(_run: Run, card: CardData, is_echo: bool) -> void:
	if _casting_ghost and is_echo:
		return
	if not _last_id.is_empty() and card.id != _last_id and _pending.size() < 4:
		_pending.append(_last_id)
	_last_id = card.id


func tick(run: Run, _delta: float) -> void:
	if _casting_ghost or _pending.is_empty():
		return
	var id: String = _pending.pop_front()
	var card := run.upgrades.get_card(id)
	if card == null:
		return
	_casting_ghost = true
	run.play_card(card, true)
	_casting_ghost = false
