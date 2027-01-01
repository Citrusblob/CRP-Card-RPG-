class_name Player
extends Node2D
## The player: movement, HP and buffs. Attacks come from cards.

signal damaged
signal died
signal revived

@export var body: Sprite2D
@export var shield_bubble: Sprite2D
@export var aura: Sprite2D
@export var health_bar: ProgressBar
@export var camera: Camera2D

var run: Run
var vitals: Vitals
var buffs := BuffTracker.new()
var facing := Vector2.RIGHT

var _time: float = 0.0
var _shake: float = 0.0
var _lifesteal_budget: float = 0.0


func start(new_run: Run) -> void:
	run = new_run
	vitals = Vitals.new(run.balance.max_hp + run.equipment.stat(EquipmentStat.Type.MAX_HP))
	_update_look(Vector2.ZERO)


func tick(delta: float, direction: Vector2) -> void:
	_time += delta
	vitals.tick(delta)
	buffs.tick(delta)
	var cap := run.balance.lifesteal_cap_per_second
	_lifesteal_budget = minf(_lifesteal_budget + cap * delta, cap)
	if direction != Vector2.ZERO:
		facing = direction.normalized()
	var speed := run.balance.move_speed * (1.0 + buffs.total(BuffTracker.Stat.MOVE_SPEED)
			+ run.equipment.stat(EquipmentStat.Type.MOVE_SPEED))
	position += direction.limit_length() * speed * delta
	_shake = move_toward(_shake, 0.0, 28.0 * delta)
	camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	_update_look(direction)


func take_hit(amount: float) -> void:
	if buffs.total(BuffTracker.Stat.PHASE) > 0.0:
		return
	var shield_before := vitals.shield
	var hp_before := vitals.hp
	var reduced := amount * (1.0 - run.equipment.stat(EquipmentStat.Type.PROTECTION))
	if not vitals.take_hit(reduced, run.balance.hit_invulnerability):
		return
	if vitals.shield < shield_before:
		run.equipment.on_shield_hit(run, shield_before - vitals.shield)
	if vitals.hp < hp_before:
		run.equipment.on_player_hit(run, hp_before - vitals.hp)
	shake(5.0)
	damaged.emit()
	run.retaliate_thorns()
	if not vitals.is_dead():
		return
	var revive := buffs.consume(BuffTracker.Stat.REVIVE)
	if revive > 0.0:
		vitals.hp = vitals.max_hp * minf(revive, 1.0)
		vitals.invulnerable_time = run.balance.revive_invulnerability
		revived.emit()
	else:
		died.emit()


func heal(amount: float) -> void:
	var healed := vitals.heal(amount)
	if healed >= 1.0:
		run.fx.number(position + Vector2(0, -30), healed, Color("7dff9b"))


func lose_max_hp(amount: float) -> void:
	var lost := vitals.lower_max_hp(amount, run.balance.min_max_hp)
	if lost > 0.0:
		run.fx.number(position + Vector2(0, -30), lost, Color("ff5a6e"))


func gain_max_hp(amount: float) -> void:
	if amount <= 0.0:
		return
	vitals.raise_max_hp(amount)
	run.fx.number(position + Vector2(0, -30), amount, Color("ff8aa0"))


func on_damage_dealt(amount: float) -> void:
	var healed := minf(amount * buffs.total(BuffTracker.Stat.LIFESTEAL), _lifesteal_budget)
	if healed > 0.0:
		_lifesteal_budget -= healed
		vitals.heal(healed)


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _update_look(direction: Vector2) -> void:
	var walking := direction != Vector2.ZERO
	body.position.y = -absf(sin(_time * 11.0)) * 5.0 if walking else sin(_time * 3.0) * 1.2
	body.rotation = sin(_time * 11.0) * 0.07 if walking else 0.0
	if direction.x != 0.0:
		body.flip_h = direction.x < 0.0
	var phasing := buffs.total(BuffTracker.Stat.PHASE) > 0.0
	var blinking := vitals.invulnerable_time > 0.0 and fmod(_time, 0.14) < 0.07
	body.modulate = Color(0.6, 1.2, 1.3, 0.55) if phasing else Color.WHITE
	if blinking:
		body.modulate = Color(1.8, 0.7, 0.7)
	shield_bubble.visible = vitals.shield > 0.0
	shield_bubble.modulate.a = clampf(vitals.shield_time, 0.25, 1.0)
	aura.visible = true
	if buffs.total(BuffTracker.Stat.REVIVE) > 0.0:
		aura.modulate = Color(1.0, 0.6, 0.15, 0.75)
	elif buffs.total(BuffTracker.Stat.LIFESTEAL) > 0.0 \
			or buffs.total(BuffTracker.Stat.KILL_MAX_HP) > 0.0:
		aura.modulate = Color(1.0, 0.15, 0.3, 0.7)
	elif buffs.total(BuffTracker.Stat.DAMAGE) > 0.0:
		aura.modulate = Color(1.0, 0.45, 0.2, 0.6)
	elif buffs.total(BuffTracker.Stat.THORNS) > 0.0:
		aura.modulate = Color(0.85, 0.75, 0.35, 0.65)
	else:
		aura.visible = false
	health_bar.max_value = vitals.max_hp
	health_bar.value = vitals.hp
	health_bar.visible = vitals.hp < vitals.max_hp
