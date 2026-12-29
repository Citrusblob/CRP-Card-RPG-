class_name RunEquipment
extends RefCounted
## What the worn equipment does in one run: the stat totals and the special effects.
## It is made when the run starts, so later changes to the profile do not matter.

## Extra share of damage that effects have earned in this run.
var bonus_damage: float = 0.0

var _totals: Dictionary[EquipmentStat.Type, float]
var _effects: Array[EquipmentEffect] = []


func _init(items: Array[EquipmentItem], rules: EquipmentRules) -> void:
	_totals = rules.totals(items)
	for item: EquipmentItem in items:
		if item.data.effect != null:
			_effects.append(item.data.effect.duplicate() as EquipmentEffect)


func stat(type: EquipmentStat.Type) -> float:
	return _totals[type]


func change_card(run: Run, card: CardData, is_echo: bool) -> CardData:
	for effect: EquipmentEffect in _effects:
		card = effect.change_card(run, card, is_echo)
	return card


func gives_echo(run: Run) -> bool:
	return _effects.any(func(effect: EquipmentEffect) -> bool: return effect.gives_echo(run))


func on_cast(run: Run, card: CardData, is_echo: bool) -> void:
	for effect: EquipmentEffect in _effects:
		effect.on_cast(run, card, is_echo)


func on_impact(run: Run, card_effect: CardEffect, at: Vector2) -> void:
	for effect: EquipmentEffect in _effects:
		effect.on_impact(run, card_effect, at)


func on_enemy_died(run: Run, enemy: Enemy) -> void:
	for effect: EquipmentEffect in _effects:
		effect.on_enemy_died(run, enemy)


func on_shield_hit(run: Run, absorbed: float) -> void:
	for effect: EquipmentEffect in _effects:
		effect.on_shield_hit(run, absorbed)


func tick(run: Run, delta: float) -> void:
	for effect: EquipmentEffect in _effects:
		effect.tick(run, delta)
