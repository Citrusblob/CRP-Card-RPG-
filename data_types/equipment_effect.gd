@abstract
class_name EquipmentEffect
extends Resource
## What a super rare or mythic piece does during a run. Subclasses live in
## res://equipment_effects/ and override the hooks they need. Each run uses its own
## copy, so variables that are not exported can hold the state of a run.

## `{chance}` is replaced by the property with that name, `{chance%}` shows it as a
## percentage.
@export_multiline var description: String = ""


## Changes a card just before it is cast. Return a copy, never edit the card.
func change_card(_run: Run, card: CardData, _is_echo: bool) -> CardData:
	return card


## Asked once for every card that is not an echo. True = it gets an echo for free.
func gives_echo(_run: Run) -> bool:
	return false


## After the effects of a card, for echoes too.
func on_cast(_run: Run, _card: CardData, _is_echo: bool) -> void:
	pass


## When a projectile, mine or falling rock of a card explodes.
func on_impact(_run: Run, _effect: CardEffect, _at: Vector2) -> void:
	pass


## Can be called while the horde is being hit, so do further damage in tick().
func on_enemy_died(_run: Run, _enemy: Enemy) -> void:
	pass


## Can be called while the horde is moving, so do damage in tick().
func on_shield_hit(_run: Run, _absorbed: float) -> void:
	pass


## After Phoenix Soul brings the player back. Do damage in tick().
func on_revive(_run: Run) -> void:
	pass


## After a hit takes HP from the player. `lost` is the HP that was removed.
func on_player_hit(_run: Run, _lost: float) -> void:
	pass


func tick(_run: Run, _delta: float) -> void:
	pass


func get_description() -> String:
	var text := description
	var pattern := RegEx.create_from_string("\\{(\\w+)(%?)\\}")
	for found: RegExMatch in pattern.search_all(description):
		var value: Variant = get(found.get_string(1))
		if value == null:
			continue
		var number := float(value) * (100.0 if found.get_string(2) == "%" else 1.0)
		var is_whole := is_equal_approx(number, roundf(number))
		text = text.replace(found.get_string(),
				str(roundi(number)) if is_whole else String.num(number, 2))
	return text
