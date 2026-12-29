class_name EquipmentStat
extends Resource
## One stat of an equipment piece, with the range in which a found piece rolls it.

enum Type {
	MAX_HP, ## Flat HP at the start of a run.
	DAMAGE, ## +0.05 = 5% more damage.
	DRAW_TIME, ## Seconds taken off the time between draws.
	MOVE_SPEED, ## +0.05 = 5% faster.
	PROTECTION, ## 0.05 = 5% less damage taken.
	PICKUP_RANGE, ## +0.1 = coins and gems fly to the player from 10% further away.
}

const TYPES: Array[Type] = [Type.MAX_HP, Type.DAMAGE, Type.DRAW_TIME, Type.MOVE_SPEED,
		Type.PROTECTION, Type.PICKUP_RANGE]

const _LABELS: Dictionary[Type, String] = {
	Type.MAX_HP: "max HP",
	Type.DAMAGE: "damage",
	Type.DRAW_TIME: "between draws",
	Type.MOVE_SPEED: "move speed",
	Type.PROTECTION: "damage taken",
	Type.PICKUP_RANGE: "pickup range",
}

@export var type: Type = Type.MAX_HP
@export var minimum: float = 5.0
@export var maximum: float = 10.0


## The value for a roll from 0 (worst) to 100 (best), rounded to what is shown.
func value_at(roll: int) -> float:
	return snappedf(lerpf(minimum, maximum, roll / 100.0), step(type))


static func step(stat: Type) -> float:
	match stat:
		Type.MAX_HP: return 1.0
		Type.DRAW_TIME: return 0.01
		_: return 0.005


static func label(stat: Type) -> String:
	return _LABELS[stat]


## The label as the start of a line.
static func title(stat: Type) -> String:
	return label(stat)[0].to_upper() + label(stat).substr(1)


## For example "+8 max HP", "-0.05 s between draws" or "-3.5% damage taken".
static func describe(stat: Type, value: float) -> String:
	return "%s %s" % [format_bonus(stat, value), label(stat)]


## The value with its sign. Stats that lower something are shown as negative.
static func format_bonus(stat: Type, value: float) -> String:
	var shown := -value if stat == Type.DRAW_TIME or stat == Type.PROTECTION else value
	var number := format_value(stat, absf(shown))
	return ("-" if shown < 0.0 else "+") + number


static func format_value(stat: Type, value: float) -> String:
	match stat:
		Type.MAX_HP: return str(roundi(value))
		Type.DRAW_TIME: return "%.2f s" % value
	var percent := snappedf(value * 100.0, 0.1)
	return ("%d%%" if is_equal_approx(percent, roundf(percent)) else "%.1f%%") % percent
