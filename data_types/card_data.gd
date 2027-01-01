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
## The played copy leaves the deck until the run ends.
@export var leaves_deck: bool = false

@export_group("Upgrades")
## How often the card can be upgraded in one run.
@export_range(1, 20) var max_upgrade_level: int = 5
## What grows with each upgrade. Empty = the card cannot be upgraded.
@export var upgrades: Array[CardUpgrade] = []

## Above 0 on the copies made by upgraded().
var upgrade_level: int = 0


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


func upgrade_limit() -> int:
	return 0 if upgrades.is_empty() else max_upgrade_level


## Returns this card with the numbers of an upgrade level. The original stays
## unchanged, so always call this on the card from the library.
func upgraded(level: int) -> CardData:
	if level <= 0:
		return self
	var card := duplicate() as CardData
	card.upgrade_level = level
	card.effects = []
	for i: int in effects.size():
		var effect := effects[i].duplicate() as CardEffect
		for upgrade: CardUpgrade in upgrades:
			if upgrade.applies_to(i, effect):
				effect.set(upgrade.property, _upgraded_value(upgrade, effect, level))
		card.effects.append(effect)
	return card


## A copy with other effects, for things that change how a card works.
func with_effects(new_effects: Array[CardEffect], new_description: String = "") -> CardData:
	var card := duplicate() as CardData
	card.upgrade_level = upgrade_level
	card.effects = new_effects
	if not new_description.is_empty():
		card.description = new_description
	return card


## What changes between two upgrade levels, for example "Damage 16 → 20".
func describe_upgrade(from_level: int, to_level: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for upgrade: CardUpgrade in upgrades:
		for i: int in effects.size():
			if not upgrade.applies_to(i, effects[i]):
				continue
			var before := _upgraded_value(upgrade, effects[i], from_level)
			var after := _upgraded_value(upgrade, effects[i], to_level)
			var line := "%s %s → %s" % [upgrade.get_label(), _format_upgrade(upgrade, before),
					_format_upgrade(upgrade, after)]
			if not is_equal_approx(before, after) and not lines.has(line):
				lines.append(line)
	return lines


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
	if upgrades.has(null):
		problems.append("upgrades has an empty slot")
	if problems.is_empty():
		problems.append_array(_get_upgrade_problems())
	return problems


func _get_upgrade_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	for upgrade: CardUpgrade in upgrades:
		var is_used := false
		for i: int in effects.size():
			is_used = is_used or upgrade.applies_to(i, effects[i])
		if not is_used:
			problems.append("no effect has the upgrade property '%s'" % upgrade.property)
	var changed := false
	for level: int in range(1, upgrade_limit() + 1):
		if describe_upgrade(level - 1, level).is_empty():
			if _upgrade_steps_at(level):
				problems.append("upgrade level %d changes nothing" % level)
		else:
			changed = true
	if upgrade_limit() > 0 and not changed:
		problems.append("upgrades change nothing")
	return problems


## True when at least one upgrade adds its bonus on this level.
func _upgrade_steps_at(level: int) -> bool:
	for upgrade: CardUpgrade in upgrades:
		if not is_equal_approx(upgrade.bonus_at(level), upgrade.bonus_at(level - 1)):
			return true
	return false


func _upgraded_value(upgrade: CardUpgrade, effect: CardEffect, level: int) -> float:
	var base: Variant = effect.get(upgrade.property)
	var value := float(base) + upgrade.bonus_at(level)
	return roundf(value) if base is int else value


static func _format_upgrade(upgrade: CardUpgrade, value: float) -> String:
	return _format_number(value * 100.0) + "%" if upgrade.as_percent else _format_number(value)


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
	return String.num(number, 2)
