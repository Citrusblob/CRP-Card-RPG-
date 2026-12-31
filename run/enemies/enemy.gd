class_name Enemy
extends Sprite2D
## One enemy. It only holds state: Horde moves all enemies in a single loop,
## which is much cheaper than a script callback and physics body for each.

enum Look { NORMAL, SLOWED, FROZEN, HIT }

const _LOOK_COLORS: Dictionary[Look, Color] = {
	Look.NORMAL: Color.WHITE,
	Look.SLOWED: Color(0.6, 0.85, 1.3),
	Look.FROZEN: Color(0.45, 0.75, 1.6),
	Look.HIT: Color(2.6, 2.6, 2.6),
}

var data: EnemyData
var alive: bool = false
## Unique per spawn. Pooled nodes are reused, so hit lists store this.
var serial: int = 0
var hp: float
var max_hp: float
var radius: float
var damage_multiplier: float
var knockback: Vector2
## Velocity away from neighbours.
var push: Vector2
var slow: float
var slow_time: float
var hit_time: float
var attack_cooldown: float
var wobble: float
## Boss mechanic: 0 idle, 1 warning, 2 acting.
var boss_phase: int = 0
var boss_timer: float = 0.0
var boss_aim: Vector2 = Vector2.RIGHT
var boss_mark: Vector2 = Vector2.ZERO
var boss_hit_player: bool = false

var _look: Look = Look.NORMAL


func setup(enemy_data: EnemyData, new_serial: int, at: Vector2, hp_multiplier: float,
		new_damage_multiplier: float) -> void:
	data = enemy_data
	serial = new_serial
	position = at
	alive = true
	max_hp = data.max_hp * hp_multiplier
	hp = max_hp
	radius = data.radius
	damage_multiplier = new_damage_multiplier
	knockback = Vector2.ZERO
	push = Vector2.ZERO
	slow = 0.0
	slow_time = 0.0
	hit_time = 0.0
	attack_cooldown = data.attack_interval * randf_range(0.4, 1.0)
	wobble = randf() * TAU
	boss_phase = 0
	boss_timer = data.mechanic_interval * 0.45 if data.is_boss else 0.0
	boss_aim = Vector2.RIGHT
	boss_mark = at
	boss_hit_player = false
	texture = data.texture
	scale = Vector2.ONE * data.sprite_size / data.texture.get_width()
	_look = Look.HIT
	set_look(Look.NORMAL)
	show()


func apply_slow(amount: float, duration: float, extend: bool = false) -> void:
	slow = maxf(slow, amount) if slow_time > 0.0 else amount
	if extend and slow_time > 0.0:
		slow_time += duration
	else:
		slow_time = maxf(slow_time, duration)


func set_look(look: Look) -> void:
	if look != _look:
		_look = look
		modulate = _LOOK_COLORS[look]
		if look == Look.NORMAL and data != null and data.is_elite:
			modulate = Color(1.35, 1.18, 0.55)
