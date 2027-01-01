class_name Horde
extends Node2D
## Owns all enemies: pooling, movement, separation and lookups. Movement and
## hits use a grid instead of the physics engine to stay fast with hundreds.

signal enemy_died(enemy: Enemy)
## Only for hits that the enemy survives.
signal enemy_hit(enemy: Enemy)

const CELL_SIZE := 64.0
const GRID_COLUMNS := 48
const GRID_ROWS := 36
## Neighbour checks are spread over this many frames.
const SEPARATION_FRAMES := 3
const MAX_NEIGHBORS := 6
const HIT_FLASH_TIME := 0.09
const MAX_KNOCKBACK := 520.0
## The grid is one step old when abilities use it.
const GRID_SLACK := 10.0

@export var enemy_scene: PackedScene
@export var bolt_scene: PackedScene

var run: Run
var freeze_time: float = 0.0
var frozen_bonus_damage: float = 0.0

var _active: Array[Enemy] = []
var _pool: Array[Enemy] = []
var _grid := SpatialGrid.new(CELL_SIZE, GRID_COLUMNS, GRID_ROWS)
var _alive_count: int = 0
var _next_serial: int = 1
var _largest_radius: float = 0.0
var _frame: int = 0
var _time: float = 0.0
var _pending_summons: Array[EnemyData] = []
var _pending_summon_at: Array[Vector2] = []


func alive_count() -> int:
	return _alive_count


func is_frozen() -> bool:
	return freeze_time > 0.0


func freeze(duration: float, bonus_damage: float, stack: bool = false) -> void:
	if stack and freeze_time > 0.0:
		freeze_time += duration
		frozen_bonus_damage += bonus_damage
		return
	freeze_time = maxf(freeze_time, duration)
	frozen_bonus_damage = bonus_damage


func spawn(data: EnemyData, at: Vector2) -> Enemy:
	var enemy: Enemy
	if _pool.is_empty():
		enemy = enemy_scene.instantiate() as Enemy
		add_child(enemy)
	else:
		enemy = _pool.pop_back()
	enemy.setup(data, _next_serial, at,
			run.waves.hp_multiplier(run.elapsed), run.waves.damage_multiplier(run.elapsed))
	_next_serial += 1
	_active.append(enemy)
	_alive_count += 1
	_largest_radius = maxf(_largest_radius, data.radius)
	return enemy


## Returns the damage that was dealt.
func damage(enemy: Enemy, amount: float, knockback: Vector2) -> float:
	if not enemy.alive:
		return 0.0
	var dealt := minf(amount, enemy.hp)
	enemy.hp -= amount
	if amount > 0.0:
		enemy.hit_time = HIT_FLASH_TIME
	enemy.knockback = (enemy.knockback + knockback * 4.0
			* (1.0 - enemy.data.knockback_resistance)).limit_length(MAX_KNOCKBACK)
	if enemy.hp <= 0.0:
		enemy.alive = false
		_alive_count -= 1
		enemy.hide()
		enemy_died.emit(enemy)
	elif amount > 0.0:
		enemy_hit.emit(enemy)
	return dealt


func in_radius(center: Vector2, radius: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for index: int in _grid.query(center, radius + _largest_radius + GRID_SLACK):
		var enemy := _active[index]
		var reach := radius + enemy.radius
		if enemy.alive and enemy.position.distance_squared_to(center) < reach * reach:
			found.append(enemy)
	return found


func any_in_radius(center: Vector2, radius: float) -> bool:
	return not in_radius(center, radius).is_empty()


## Living enemies of one type, oldest first.
func living_with(data: EnemyData) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in _active:
		if enemy.alive and enemy.data == data:
			found.append(enemy)
	return found


## Living bosses, oldest first. Used for the boss health bars.
func living_bosses() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in _active:
		if enemy.alive and enemy.data.is_boss:
			found.append(enemy)
	return found


## Living elites, oldest first.
func living_elites() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in _active:
		if enemy.alive and enemy.data.is_elite:
			found.append(enemy)
	return found


## Living enemy farthest from a point, or null when the horde is empty.
func farthest(from: Vector2) -> Enemy:
	var best: Enemy = null
	var best_distance := -1.0
	for enemy: Enemy in _active:
		if not enemy.alive:
			continue
		var distance := enemy.position.distance_squared_to(from)
		if distance > best_distance:
			best_distance = distance
			best = enemy
	return best


func nearest(from: Vector2, max_distance: float,
		excluded: Dictionary[int, bool] = {}) -> Enemy:
	var best: Enemy = null
	var best_distance := max_distance * max_distance
	for enemy: Enemy in _active:
		if not enemy.alive:
			continue
		var distance := enemy.position.distance_squared_to(from)
		if distance < best_distance and not excluded.has(enemy.serial):
			best_distance = distance
			best = enemy
	return best


func random_enemy_near(center: Vector2, max_distance: float) -> Enemy:
	var candidates := in_radius(center, max_distance)
	if candidates.is_empty():
		return null
	return candidates[run.rng.randi_range(0, candidates.size() - 1)]


## Centre of a thick group near the player. Checks a few random enemies, which
## is good enough and stays cheap in a large horde.
func densest_point(max_distance: float) -> Vector2:
	var candidates := in_radius(run.player.position, max_distance)
	if candidates.is_empty():
		return run.player.position + run.player.facing * 140.0
	var best := Vector2.ZERO
	var best_count := -1
	for attempt: int in mini(candidates.size(), 10):
		var center := candidates[run.rng.randi_range(0, candidates.size() - 1)].position
		var neighbors := _grid.query(center, 80.0).size()
		if neighbors > best_count:
			best_count = neighbors
			best = center
	return best


func tick(delta: float) -> void:
	_frame += 1
	_time += delta
	_recycle_dead()
	_rebuild_grid()
	freeze_time = maxf(freeze_time - delta, 0.0)
	if is_frozen():
		_hold_still(delta)
	else:
		_move_all(delta)
		_release_summons()


func _recycle_dead() -> void:
	for i: int in range(_active.size() - 1, -1, -1):
		if not _active[i].alive:
			_pool.append(_active[i])
			_active[i] = _active[_active.size() - 1]
			_active.pop_back()


func _rebuild_grid() -> void:
	_grid.begin(run.player.position, _active.size())
	for i: int in _active.size():
		_grid.insert(i, _active[i].position)


func _hold_still(delta: float) -> void:
	for enemy: Enemy in _active:
		enemy.hit_time -= delta
		enemy.set_look(Enemy.Look.HIT if enemy.hit_time > 0.0 else Enemy.Look.FROZEN)


func _move_all(delta: float) -> void:
	var player_position := run.player.position
	var player_radius := run.balance.radius
	var leash := run.spawn_distance() * 1.5
	var knockback_decay := exp(-9.0 * delta)
	for i: int in _active.size():
		var enemy := _active[i]
		var data := enemy.data
		var at := enemy.position
		var to_player := player_position - at
		var distance := to_player.length()
		if distance > leash and enemy.boss_phase == 0:
			enemy.position = run.screen_edge_spawn_point() if data.is_elite \
					else run.random_spawn_point()
			continue
		if (i + _frame) % SEPARATION_FRAMES == 0:
			enemy.push = _separation(i, enemy, at)

		var direction := to_player / maxf(distance, 0.001)
		var velocity := direction * data.speed
		if data.is_boss and data.mechanic != EnemyData.Mechanic.NONE:
			velocity = _boss_velocity(enemy, direction, distance, delta)
		elif data.behavior == EnemyData.Behavior.RANGED:
			velocity *= _ranged_drive(enemy, direction, distance, delta)
		if enemy.slow_time > 0.0:
			enemy.slow_time -= delta
			velocity *= 1.0 - enemy.slow
		enemy.position = at + (velocity + enemy.push + enemy.knockback) * delta
		enemy.knockback *= knockback_decay

		if distance < enemy.radius + player_radius:
			if enemy.boss_phase == 2 and data.mechanic == EnemyData.Mechanic.CHARGE:
				if not enemy.boss_hit_player:
					enemy.boss_hit_player = true
					run.player.take_hit(data.mechanic_damage * enemy.damage_multiplier)
			else:
				run.player.take_hit(data.contact_damage * enemy.damage_multiplier)

		enemy.flip_h = to_player.x < 0.0
		enemy.rotation = sin(_time * 7.0 + enemy.wobble) * 0.09
		enemy.hit_time -= delta
		if enemy.hit_time > 0.0:
			enemy.set_look(Enemy.Look.HIT)
		else:
			enemy.set_look(Enemy.Look.SLOWED if enemy.slow_time > 0.0 else Enemy.Look.NORMAL)


func _release_summons() -> void:
	for i: int in _pending_summons.size():
		spawn(_pending_summons[i], _pending_summon_at[i])
	_pending_summons.clear()
	_pending_summon_at.clear()


## Chase, unless a boss is warning or acting. Warnings stay readable because the
## boss stands still while the mark is on the ground.
func _boss_velocity(enemy: Enemy, direction: Vector2, distance: float, delta: float) -> Vector2:
	var data := enemy.data
	if enemy.boss_phase == 0:
		enemy.boss_timer -= delta
		if enemy.boss_timer <= 0.0 and distance < data.mechanic_range * 3.2:
			_begin_warning(enemy, direction)
		return direction * data.speed
	enemy.boss_timer -= delta
	if enemy.boss_phase == 1:
		if enemy.boss_timer <= 0.0:
			_begin_action(enemy)
		return Vector2.ZERO
	if data.mechanic == EnemyData.Mechanic.CHARGE:
		if enemy.boss_timer <= 0.0:
			_end_mechanic(enemy)
			return Vector2.ZERO
		return enemy.boss_aim * data.charge_speed
	if enemy.boss_timer <= 0.0:
		_end_mechanic(enemy)
	return Vector2.ZERO


func _begin_warning(enemy: Enemy, direction: Vector2) -> void:
	var data := enemy.data
	enemy.boss_phase = 1
	enemy.boss_timer = data.warning_time
	enemy.boss_aim = direction
	enemy.boss_hit_player = false
	enemy.boss_mark = run.player.position
	var color := Color("ffb15a")
	match data.mechanic:
		EnemyData.Mechanic.CHARGE:
			run.fx.warn_line(enemy.position, direction, data.charge_speed * data.charge_time,
					enemy.radius * 1.6, data.warning_time, Color("ff6b5a"))
		EnemyData.Mechanic.SLAM:
			run.fx.warn_circle(enemy.boss_mark, data.mechanic_range, data.warning_time, color)
		EnemyData.Mechanic.SUMMON:
			run.fx.warn_circle(enemy.position, data.mechanic_range, data.warning_time, Color("9be07a"))
		EnemyData.Mechanic.SPREAD:
			run.fx.warn_fan(enemy.position, direction, data.mechanic_range, data.spread_degrees,
					data.warning_time, Color("c9a6ff"))


func _begin_action(enemy: Enemy) -> void:
	var data := enemy.data
	enemy.boss_phase = 2
	match data.mechanic:
		EnemyData.Mechanic.CHARGE:
			enemy.boss_timer = data.charge_time
		EnemyData.Mechanic.SLAM:
			enemy.boss_timer = 0.18
			run.pulse(enemy.boss_mark, data.mechanic_range, Color("ffb15a"))
			if run.player.position.distance_to(enemy.boss_mark) <= data.mechanic_range + run.balance.radius:
				run.player.take_hit(data.mechanic_damage * enemy.damage_multiplier)
		EnemyData.Mechanic.SUMMON:
			enemy.boss_timer = 0.2
			run.pulse(enemy.position, data.mechanic_range, Color("9be07a"))
			if data.summon_enemy != null:
				for i: int in data.summon_count:
					var offset := Vector2.from_angle(TAU * i / data.summon_count) * data.mechanic_range * 0.7
					_pending_summons.append(data.summon_enemy)
					_pending_summon_at.append(enemy.position + offset)
		EnemyData.Mechanic.SPREAD:
			enemy.boss_timer = 0.2
			var count := maxi(data.spread_count, 1)
			var spread := deg_to_rad(data.spread_degrees)
			var start := enemy.boss_aim.angle() - spread * 0.5
			for i: int in count:
				var angle := start if count == 1 else start + spread * i / (count - 1)
				var bolt := run.spawn(bolt_scene, enemy.position) as EnemyBolt
				bolt.launch(Vector2.from_angle(angle) * data.bolt_speed,
						data.mechanic_damage * enemy.damage_multiplier)
		_:
			enemy.boss_timer = 0.0


func _end_mechanic(enemy: Enemy) -> void:
	enemy.boss_phase = 0
	enemy.boss_timer = enemy.data.mechanic_interval
	enemy.boss_hit_player = false


## Share of its speed at which a ranged enemy walks. Negative is backwards.
func _ranged_drive(enemy: Enemy, direction: Vector2, distance: float, delta: float) -> float:
	var data := enemy.data
	enemy.attack_cooldown -= delta
	if distance > data.attack_range:
		return 1.0
	if enemy.attack_cooldown <= 0.0:
		enemy.attack_cooldown = data.attack_interval
		var bolt := run.spawn(bolt_scene, enemy.position) as EnemyBolt
		bolt.launch(direction * data.bolt_speed, data.bolt_damage * enemy.damage_multiplier)
	return -0.5 if distance < data.attack_range * 0.6 else 0.0


func _separation(index: int, enemy: Enemy, at: Vector2) -> Vector2:
	var result := Vector2.ZERO
	var checked := 0
	var other_index := _grid.first_in_cell(_grid.cell_of(at))
	while other_index != -1 and checked < MAX_NEIGHBORS:
		if other_index != index:
			checked += 1
			var other := _active[other_index]
			var away := at - other.position
			var wanted := (enemy.radius + other.radius) * 0.95
			var distance_squared := away.length_squared()
			if distance_squared < 0.01:
				result += Vector2.from_angle(enemy.wobble) * wanted
			elif distance_squared < wanted * wanted:
				var distance := sqrt(distance_squared)
				result += away / distance * (wanted - distance)
		other_index = _grid.next_in_cell(other_index)
	return (result * 5.0).limit_length(130.0) * (1.0 - enemy.data.knockback_resistance)
