class_name CardData
extends Resource
## A card. Every .tres of this type in res://data/cards/ is picked up by the game.

## Unique and permanent: saves refer to cards by this id.
@export var id: String = ""
@export var display_name: String = ""
@export var rarity: Rarity.Tier = Rarity.Tier.COMMON
## Text on the card. `{damage}` is replaced by the first effect property with that
## name, `{1.damage}` reads it from the effect at index 1, and `{amount%}` shows
## a fraction as a percentage.
@export_multiline var description: String = ""
@export var icon: Texture2D
## Background colour of the card art.
@export var tint: Color = Color("3a4356")
## From res://data/sounds/. Empty = a general sound.
@export var cast_sound: SoundData
## Effects are cast in order, all at once.
@export var effects: Array[CardEffect] = []


func get_description() -> String:
	var text := description
	var pattern := RegEx.create_from_string("\\{(?:(\\d+)\\.)?(\\w+)(%?)\\}")
	for found: RegExMatch in pattern.search_all(description):
		var value: Variant = _find_value(found.get_string(1), found.get_string(2))
		if value == null:
			continue
		var number := float(value)
		if found.get_string(3) == "%":
			number *= 100.0
		text = text.replace(found.get_string(), _format_number(number))
	return text


## Returns a list of authoring mistakes. Empty when the card is usable.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty():
		problems.append("id is empty")
	if display_name.is_empty():
		problems.append("display_name is empty")
	if icon == null:
		problems.append("icon is not set")
	if effects.is_empty():
		problems.append("effects is empty")
	if effects.has(null):
		problems.append("effects has an empty slot")
	if get_description().contains("{"):
		problems.append("description has an unknown {placeholder}")
	return problems


func _find_value(effect_index: String, property: String) -> Variant:
	if not effect_index.is_empty():
		var index := effect_index.to_int()
		return effects[index].get(property) if index < effects.size() else null
	for effect: CardEffect in effects:
		if effect != null and property in effect:
			return effect.get(property)
	return null


static func _format_number(number: float) -> String:
	if is_equal_approx(number, roundf(number)):
		return str(roundi(number))
	return String.num(number, 1)
