class_name Vitals
extends RefCounted
## Player HP, shield and invulnerability.

var max_hp: float
var hp: float
var shield: float = 0.0
var shield_time: float = 0.0
var invulnerable_time: float = 0.0


func _init(maximum: float) -> void:
	max_hp = maximum
	hp = maximum


func tick(delta: float) -> void:
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	shield_time = maxf(shield_time - delta, 0.0)
	if shield_time <= 0.0:
		shield = 0.0


func is_dead() -> bool:
	return hp <= 0.0


## Returns true when the hit counted, even if the shield took all of it.
func take_hit(amount: float, invulnerability: float) -> bool:
	if invulnerable_time > 0.0 or is_dead() or amount <= 0.0:
		return false
	invulnerable_time = invulnerability
	var absorbed := minf(shield, amount)
	shield -= absorbed
	hp = maxf(hp - (amount - absorbed), 0.0)
	return true


## Returns the HP that was actually restored.
func heal(amount: float) -> float:
	var before := hp
	hp = minf(hp + maxf(amount, 0.0), max_hp)
	return hp - before


## Raises the maximum and current HP by the same amount, so the extra health is usable at once.
func raise_max_hp(amount: float) -> void:
	var gained := maxf(amount, 0.0)
	max_hp += gained
	hp += gained


## Lowers the maximum, but not below the floor. HP above the new maximum is lost.
## Returns how much the maximum went down.
func lower_max_hp(amount: float, lowest: float) -> float:
	var before := max_hp
	max_hp = clampf(max_hp - amount, minf(lowest, max_hp), max_hp)
	hp = minf(hp, max_hp)
	return before - max_hp


## Shields add up. The longest remaining duration applies to all of it.
func add_shield(amount: float, duration: float) -> void:
	shield += amount
	shield_time = maxf(shield_time, duration)
