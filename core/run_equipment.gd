class_name RunEquipment
extends RefCounted
## What the worn equipment does in one run: the stat totals and the special effects.
## It is made when the run starts, so later changes to the profile do not matter.

## Extra share of damage that effects have earned in this run.
var bonus_damage: float = 0.0

var _totals: Dictionary[EquipmentStat.Type, float]
var _effects: Array[EquipmentEffect] = []
var _effect_ids: Array[String] = []
var _effect_names: Array[String] = []
var _effect_icons: Array[Texture2D] = []


func _init(items: Array[EquipmentItem], rules: EquipmentRules) -> void:
	_totals = rules.totals(items)
	for item: EquipmentItem in items:
		if item.data.effect != null:
			_effects.append(item.data.effect.duplicate() as EquipmentEffect)
			_effect_ids.append(item.data.id)
			_effect_names.append(item.data.display_name)
			_effect_icons.append(item.data.icon)


func stat(type: EquipmentStat.Type) -> float:
	return _totals[type]


func change_card(run: Run, card: CardData, is_echo: bool) -> CardData:
	for effect: EquipmentEffect in _effects:
		card = effect.change_card(run, card, is_echo)
	return card


func gives_echo(run: Run) -> bool:
	return _effects.any(func(effect: EquipmentEffect) -> bool: return effect.gives_echo(run))


func on_cast(run: Run, card: CardData, is_echo: bool) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].on_cast(run, card, is_echo)
		run.pop_damage_source()


func on_impact(run: Run, card_effect: CardEffect, at: Vector2) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].on_impact(run, card_effect, at)
		run.pop_damage_source()


func on_enemy_died(run: Run, enemy: Enemy) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].on_enemy_died(run, enemy)
		run.pop_damage_source()


func on_shield_hit(run: Run, absorbed: float) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].on_shield_hit(run, absorbed)
		run.pop_damage_source()


func on_revive(run: Run) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].on_revive(run)
		run.pop_damage_source()


func on_player_hit(run: Run, lost: float) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].on_player_hit(run, lost)
		run.pop_damage_source()


func tick(run: Run, delta: float) -> void:
	for i: int in _effects.size():
		_begin_damage(run, i)
		_effects[i].tick(run, delta)
		run.pop_damage_source()


func _begin_damage(run: Run, index: int) -> void:
	run.push_equipment_damage(_effect_ids[index], _effect_names[index], _effect_icons[index])
