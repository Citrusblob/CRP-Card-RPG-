class_name Run
extends Node2D
## One run, from the first draw to death. Everything in the arena is advanced
## from step() in a fixed order, so tests can play a run without waiting.

signal card_played(card: CardData, is_echo: bool)
signal boss_spawned(data: EnemyData)
signal finished(summary: RunSummary)

## Longer frames are cut to this, so a stutter slows the game down instead of
## letting things jump through each other.
const MAX_STEP := 0.05
const DEATH_PAUSE := 1.4

@export var blast_scene: PackedScene
@export var revive_effect: NovaEffect
## Tests turn this off to stay in the scene.
@export var leave_when_finished: bool = true

## Tests can set this before the run enters the tree. Empty = the saved deck.
var deck_override: Dictionary[String, int] = {}

var rng := RandomNumberGenerator.new()
var pile: DrawPile
var elapsed: float = 0.0
var kills: int = 0
var coins: int = 0
## Casts left that get an echo.
var echo_charges: int = 0
var draw_timer: float = 0.0
var is_over: bool = false

var _director: WaveDirector
var _abilities: Array[Ability] = []
var _ability_pools: Dictionary[PackedScene, Array] = {}
var _echoes: Array[CardData] = []
var _echo_timer: float = 0.0

@onready var balance: GameBalance = Game.balance
@onready var waves: WaveTable = Game.wave_table
@onready var player: Player = %Player
@onready var horde: Horde = %Horde
@onready var coin_field: CoinField = %Coins
@onready var fx: Fx = %Fx
@onready var _ground: Sprite2D = %Ground
@onready var _ability_layer: Node2D = %Abilities


func _ready() -> void:
	pile = DrawPile.new(Game.profile.deck if deck_override.is_empty() else deck_override, rng)
	_director = WaveDirector.new(waves, rng)
	draw_timer = balance.first_draw_delay
	horde.run = self
	coin_field.run = self
	player.start(self)
	player.died.connect(finish)
	player.revived.connect(_on_player_revived)
	horde.enemy_died.connect(_on_enemy_died)
	coin_field.collected.connect(func(value: int) -> void: coins += value)


func _process(delta: float) -> void:
	step(minf(delta, MAX_STEP), Input.get_vector("move_left", "move_right", "move_up", "move_down"))


func _notification(what: int) -> void:
	# Closing the window in the middle of a run keeps its coins.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		finish()


func step(delta: float, move: Vector2) -> void:
	if is_over:
		fx.tick(delta)
		return
	elapsed += delta
	player.tick(delta, move)
	_ground.position = player.position.snapped(_ground.texture.get_size())
	_spawn_enemies(delta)
	horde.tick(delta)
	if is_over:
		return
	_tick_cards(delta)
	_tick_abilities(delta)
	coin_field.tick(delta)
	fx.tick(delta)


## Banks the result. Called on death, and when the player gives up.
func finish() -> void:
	if is_over:
		return
	is_over = true
	var summary := RunSummary.new()
	summary.time = elapsed
	summary.kills = kills
	summary.coins = coins
	Game.finish_run(summary)
	finished.emit(summary)
	if leave_when_finished:
		fx.sparks(player.position, Color("ffd9a0"), 40)
		player.hide()
		get_tree().create_timer(DEATH_PAUSE, false).timeout.connect(
				Screens.go_to.bind(Screens.RESULTS))


func play_card(card: CardData, is_echo: bool = false) -> void:
	for effect: CardEffect in card.effects:
		effect.cast(self, card)
	card_played.emit(card, is_echo)
	if is_echo or echo_charges == 0 or _is_echo_card(card):
		return
	echo_charges -= 1
	if _echoes.is_empty():
		_echo_timer = balance.echo_delay
	_echoes.append(card)


## Puts an ability into the arena, reusing a finished one when possible.
func spawn(scene: PackedScene, at: Vector2) -> Ability:
	var pool: Array = _ability_pools.get_or_add(scene, [])
	var ability: Ability
	if pool.is_empty():
		ability = scene.instantiate() as Ability
		ability.run = self
		ability.set_meta(&"pool", pool)
		_ability_layer.add_child(ability)
	else:
		ability = pool.pop_back()
	ability.position = at
	ability.rotation = 0.0
	ability.show()
	_abilities.append(ability)
	return ability


func hit(enemy: Enemy, amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if amount <= 0.0:
		horde.damage(enemy, 0.0, knockback)
		return
	var multiplier := 1.0 + player.buffs.total(BuffTracker.Stat.DAMAGE)
	if horde.is_frozen():
		multiplier += horde.frozen_bonus_damage
	var total := amount * multiplier
	var dealt := horde.damage(enemy, total, knockback)
	if dealt > 0.0:
		fx.number(enemy.position + Vector2(0.0, -enemy.radius), total)
		player.on_damage_dealt(dealt)


## Damages everything in a circle and shows a flash.
func explode(at: Vector2, radius: float, amount: float, color: Color) -> void:
	for enemy: Enemy in horde.in_radius(at, radius):
		hit(enemy, amount, (enemy.position - at).normalized() * 70.0)
	pulse(at, radius, color)


## An expanding flash without damage, to show that a card worked.
func pulse(at: Vector2, radius: float, color: Color) -> void:
	(spawn(blast_scene, at) as Blast).launch(radius, color)
	fx.sparks(at, color, 9)


## Direction to the nearest enemy, or where the player last walked.
func aim_direction(from: Vector2) -> Vector2:
	var target := horde.nearest(from, balance.targeting_range)
	return from.direction_to(target.position) if target != null else player.facing


func shake(strength: float) -> void:
	player.shake(strength)


## Just outside the visible area.
func spawn_distance() -> float:
	return get_viewport_rect().size.length() * 0.5 + 50.0


func random_spawn_point() -> Vector2:
	return player.position + Vector2.from_angle(rng.randf() * TAU) * spawn_distance()


func _tick_cards(delta: float) -> void:
	if not _echoes.is_empty():
		_echo_timer -= delta
		if _echo_timer <= 0.0:
			_echo_timer = balance.echo_delay
			play_card(_echoes.pop_front(), true)
	draw_timer -= delta
	if draw_timer <= 0.0:
		draw_timer += balance.draw_interval
		var card := Game.cards.get_card(pile.draw())
		if card != null:
			play_card(card)


func _tick_abilities(delta: float) -> void:
	for i: int in range(_abilities.size() - 1, -1, -1):
		var ability := _abilities[i]
		if ability.tick(delta):
			continue
		ability.hide()
		(ability.get_meta(&"pool") as Array).append(ability)
		# Abilities spawned during this loop are at the end, so i stays correct.
		_abilities.remove_at(i)


func _spawn_enemies(delta: float) -> void:
	for data: EnemyData in _director.tick(delta, elapsed, horde.alive_count()):
		horde.spawn(data, random_spawn_point())
		if data == waves.boss:
			boss_spawned.emit(data)


func _is_echo_card(card: CardData) -> bool:
	return card.effects.any(func(effect: CardEffect) -> bool: return effect is EchoEffect)


func _on_enemy_died(enemy: Enemy) -> void:
	kills += 1
	var data := enemy.data
	fx.sparks(enemy.position, data.death_color, 5)
	if rng.randf() < data.coin_chance:
		for i: int in data.coin_count:
			var offset := Vector2.from_angle(rng.randf() * TAU) * enemy.radius * rng.randf()
			var value := maxi(roundi(float(data.coin_value) / data.coin_count), 1)
			coin_field.drop(value, enemy.position + offset)
	if data.splits_into != null:
		for i: int in data.split_count:
			var offset := Vector2.from_angle(TAU * i / data.split_count) * enemy.radius
			horde.spawn(data.splits_into, enemy.position + offset)


func _on_player_revived() -> void:
	(spawn(revive_effect.scene, player.position) as Nova).launch(revive_effect)
	shake(10.0)
