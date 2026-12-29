class_name Experience
extends RefCounted
## XP and level within one run.

var level: int = 1
## XP collected since the last level-up.
var xp: int = 0
## Level-ups the player has not used yet.
var pending_level_ups: int = 0

var _balance: GameBalance


func _init(balance: GameBalance) -> void:
	_balance = balance


## XP needed to get from the current level to the next.
func needed() -> int:
	return _balance.xp_for_next_level(level)


func add(amount: int) -> void:
	xp += maxi(amount, 0)
	while xp >= needed():
		xp -= needed()
		level += 1
		pending_level_ups += 1
