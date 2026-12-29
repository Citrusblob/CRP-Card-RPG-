class_name CardUpgrade
extends Resource
## One number of a card that grows when the card is upgraded during a run.

## Name of a property on the card's effects, for example "damage".
@export var property: String = ""
## Added to the property at each step.
@export var amount: float = 1.0
## A step happens every this many upgrade levels.
@export_range(1, 10) var every_levels: int = 1
## The effect to change. -1 = every effect of the card that has the property.
@export var effect_index: int = -1
## Name on the level-up screen. Empty = the name of the property.
@export var label: String = ""
## Shows 0.5 as 50% on the level-up screen.
@export var as_percent: bool = false


func bonus_at(level: int) -> float:
	@warning_ignore("integer_division")
	return amount * (level / every_levels)


func applies_to(index: int, effect: CardEffect) -> bool:
	return (effect_index < 0 or effect_index == index) and property in effect


func get_label() -> String:
	return property.capitalize() if label.is_empty() else label
