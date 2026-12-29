class_name BuffTracker
extends RefCounted
## Timed player buffs. The same buff from the same card refreshes instead of
## stacking; buffs from different cards add up.

enum Stat {
	MOVE_SPEED, ## +0.5 = 50% faster.
	DAMAGE, ## +0.5 = 50% more damage.
	LIFESTEAL, ## Share of the damage dealt that heals.
	PHASE, ## Any amount: immune to damage.
	REVIVE, ## Survive death once with this share of max HP.
	THORNS, ## Damage dealt to nearby enemies when the player is hit.
}


class Buff:
	var source: String
	var stat: Stat
	var amount: float
	var remaining: float
	var duration: float


var active: Array[Buff] = []


func add(source: String, stat: Stat, amount: float, duration: float) -> void:
	var buff := _find(source, stat)
	if buff == null:
		buff = Buff.new()
		buff.source = source
		buff.stat = stat
		active.append(buff)
	buff.amount = amount
	buff.duration = duration
	buff.remaining = maxf(buff.remaining, duration)


func total(stat: Stat) -> float:
	var sum := 0.0
	for buff: Buff in active:
		if buff.stat == stat:
			sum += buff.amount
	return sum


## Removes the first buff of this kind and returns its amount, or 0.
func consume(stat: Stat) -> float:
	for buff: Buff in active:
		if buff.stat == stat:
			active.erase(buff)
			return buff.amount
	return 0.0


func tick(delta: float) -> void:
	for i: int in range(active.size() - 1, -1, -1):
		active[i].remaining -= delta
		if active[i].remaining <= 0.0:
			active.remove_at(i)


func _find(source: String, stat: Stat) -> Buff:
	for buff: Buff in active:
		if buff.source == source and buff.stat == stat:
			return buff
	return null
