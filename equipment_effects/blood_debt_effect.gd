class_name BloodDebtEffect
extends EquipmentEffect
## HP lost to hits is stored. The next card spends the store as a nova.

@export var cap: float = 50.0
@export var radius: float = 160.0

var _debt: float = 0.0
var _spend: bool = false


func on_player_hit(_run: Run, lost: float) -> void:
	_debt = minf(_debt + lost, cap)


func on_cast(_run: Run, _card: CardData, _is_echo: bool) -> void:
	if _debt > 0.0:
		_spend = true


func tick(run: Run, _delta: float) -> void:
	if not _spend or _debt <= 0.0:
		_spend = false
		return
	var amount := _debt
	_debt = 0.0
	_spend = false
	run.explode(run.player.position, radius, amount, Color("ff5a6e"))
