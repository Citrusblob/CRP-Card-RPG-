class_name Run
extends Node2D
## One run, from the first draw to death. Everything in the arena is advanced
## from step() in a fixed order, so tests can play a run without waiting.

signal card_played(card: CardData, is_echo: bool)
signal boss_spawned(data: EnemyData)
signal elite_spawned(data: EnemyData)
signal shrine_spawned(shrine: Shrine)
## The run stands still until choose_upgrade() is called with one of the ids.
signal level_up_offered(ids: Array[String])
signal equipment_found(item: EquipmentItem)
signal magnet_found
signal magnet_used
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
## The same for equipment. Null = the pieces worn in the profile.
var equipment: RunEquipment

var rng := RandomNumberGenerator.new()
var pile: DrawPile
var experience: Experience
var upgrades: RunUpgrades
var damage := DamageTracker.new()
## Pieces picked up so far.
var found_equipment: Array[EquipmentItem] = []
var elapsed: float = 0.0
var kills: int = 0
var coins: int = 0
## Magnets held this run. Space uses one.
var magnets: int = 0
## Casts left that get an echo.
var echo_charges: int = 0
## True while an echo is resolving, so lasting effects can stack.
var casting_echo: bool = false
var draw_timer: float = 0.0
## Seconds that cards added to the current wait.
var draw_delay: float = 0.0
## Cards drawn without waiting since the last timed draw.
var instant_draws: int = 0
var is_over: bool = false
var is_choosing: bool = false

var _offered: Array[String] = []
var _draw_seconds_saved: float = 0.0
var _director: WaveDirector
## Apart from rng, so drops do not change how a seeded run plays out.
var _drop_rng := RandomNumberGenerator.new()
## Apart from the equipment drop rng, so magnet rolls leave those drops alone.
var _magnet_rng := RandomNumberGenerator.new()
var _abilities: Array[Ability] = []
var _ability_pools: Dictionary[PackedScene, Array] = {}
var _echoes: Array[CardData] = []
var _echo_timer: float = 0.0
var _next_shrine: float = 0.0
var _next_elite: float = 0.0
var _damage_ids: Array[String] = []
var _damage_names: Array[String] = []
var _damage_kinds: Array[DamageTracker.Kind] = []
var _damage_icons: Array[Texture2D] = []

@onready var balance: GameBalance = Game.balance
@onready var waves: WaveTable = Game.wave_table
@onready var player: Player = %Player
@onready var horde: Horde = %Horde
@onready var coin_field: PickupField = %Coins
@onready var gem_field: PickupField = %Gems
@onready var drop_field: EquipmentDropField = %Drops
@onready var magnet_field: MagnetDropField = %Magnets
@onready var shrine_field: ShrineField = %Shrines
@onready var fx: Fx = %Fx
@onready var _ground: Sprite2D = %Ground
@onready var _ability_layer: Node2D = %Abilities


func _ready() -> void:
	pile = DrawPile.new(Game.profile.deck if deck_override.is_empty() else deck_override, rng)
	experience = Experience.new(balance)
	upgrades = RunUpgrades.new(Game.cards)
	if equipment == null:
		equipment = RunEquipment.new(Game.profile.equipment.worn(), Game.equipment_rules)
	_director = WaveDirector.new(waves, rng)
	draw_timer = balance.first_draw_delay
	_next_shrine = balance.shrine_first_delay
	_next_elite = balance.elite_first_delay
	horde.run = self
	coin_field.run = self
	gem_field.run = self
	drop_field.run = self
	magnet_field.run = self
	shrine_field.run = self
	player.start(self)
	player.died.connect(finish)
	player.revived.connect(_on_player_revived)
	horde.enemy_died.connect(_on_enemy_died)
	coin_field.collected.connect(func(value: int) -> void: coins += value)
	gem_field.collected.connect(func(value: int) -> void: experience.add(value))
	drop_field.collected.connect(_on_equipment_collected)
	magnet_field.collected.connect(_on_magnet_collected)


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
	if is_choosing:
		return
	elapsed += delta
	player.tick(delta, move)
	_ground.position = player.position.snapped(_ground.texture.get_size())
	_spawn_enemies(delta)
	_spawn_elites()
	_spawn_shrines()
	horde.tick(delta)
	if is_over:
		return
	_tick_cards(delta)
	_tick_abilities(delta)
	equipment.tick(self, delta)
	coin_field.tick(delta)
	gem_field.tick(delta)
	drop_field.tick(delta)
	magnet_field.tick(delta)
	shrine_field.tick(delta)
	fx.tick(delta)
	_offer_level_up()


## Banks the result. Called on death, and when the player gives up.
func finish() -> void:
	if is_over:
		return
	is_over = true
	var summary := RunSummary.new()
	summary.time = elapsed
	summary.kills = kills
	summary.coins = coins
	summary.equipment = found_equipment
	summary.damage = damage.snapshot()
	Game.finish_run(summary)
	finished.emit(summary)
	if leave_when_finished:
		fx.sparks(player.position, Color("ffd9a0"), 40)
		player.hide()
		get_tree().create_timer(DEATH_PAUSE, false).timeout.connect(
				Screens.go_to.bind(Screens.RESULTS))


## Ids of the cards in the current choice.
func get_offered() -> Array[String]:
	return _offered


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use_magnet"):
		if use_magnet():
			get_viewport().set_input_as_handled()


## Uses one held magnet. Collects every XP gem and coin currently on the map.
func use_magnet() -> bool:
	if magnets <= 0 or is_over or is_choosing:
		return false
	magnets -= 1
	coin_field.collect_all()
	gem_field.collect_all()
	pulse(player.position, 220.0, Rarity.color(Rarity.Tier.RARE))
	fx.sparks(player.position, Rarity.color(Rarity.Tier.RARE), 28)
	magnet_used.emit()
	_offer_level_up()
	return true


func choose_upgrade(id: String) -> void:
	if not is_choosing or not _offered.has(id):
		return
	is_choosing = false
	upgrades.upgrade(id)
	Sfx.play(&"upgrade_choose")
	pulse(player.position, 110.0, Color("7fd4ff"))
	_offer_level_up()


## An echo is a second full cast, with the drawbacks of the card. It is not a card
## from the deck, so it is never echoed again and no copy leaves the deck for it.
func play_card(card: CardData, is_echo: bool = false) -> void:
	var previous_echo := casting_echo
	casting_echo = is_echo
	card = equipment.change_card(self, card, is_echo)
	# Echoes and extra casts of the same card add to that card's row.
	push_card_damage(card)
	card_played.emit(card, is_echo)
	# Before the effects, because they can play further cards.
	if not is_echo and not _is_echo_card(card) and _takes_echo():
		if _echoes.is_empty():
			_echo_timer = balance.echo_delay
		_echoes.append(card)
	for effect: CardEffect in card.effects:
		effect.cast(self, card)
	equipment.on_cast(self, card, is_echo)
	pop_damage_source()
	casting_echo = previous_echo


## Seconds between timed draws. The time saved by equipment and by cards is added up.
func draw_interval() -> float:
	var saved := _draw_seconds_saved + equipment.stat(EquipmentStat.Type.DRAW_TIME)
	return maxf(balance.draw_interval - saved, balance.min_draw_interval)


## Makes timed draws faster until the run ends. Includes the current wait.
func speed_up_draws(seconds: float) -> void:
	var before := draw_interval()
	_draw_seconds_saved += seconds
	draw_timer -= before - draw_interval()


func delay_next_draw(seconds: float) -> void:
	draw_timer += seconds
	draw_delay += seconds


## Draws and plays a card now. The timer goes on as before.
func draw_instantly() -> void:
	if instant_draws >= balance.max_instant_draws:
		return
	instant_draws += 1
	_draw_card()


## A shrine card is a bonus draw. It does not count toward the Inner Sight cap.
func grant_bonus_card() -> void:
	_draw_card()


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
	_stamp_damage_source(ability)
	_abilities.append(ability)
	return ability


## Thornmail answers a hit on the player. Overlapping casts all strike.
func retaliate_thorns() -> void:
	for ability: Ability in _abilities:
		var mail := ability as Thornmail
		if mail != null:
			_push_ability_damage(mail)
			mail.retaliate()
			pop_damage_source()


func hit(enemy: Enemy, amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if amount <= 0.0:
		horde.damage(enemy, 0.0, knockback)
		return
	var total := amount * damage_multiplier()
	var dealt := horde.damage(enemy, total, knockback)
	if dealt > 0.0:
		_record_damage(dealt)
		fx.number(enemy.position + Vector2(0.0, -enemy.radius), total)
		player.on_damage_dealt(dealt)


func push_card_damage(card: CardData) -> void:
	_push_damage(card.id, card.display_name, DamageTracker.Kind.CARD, card.icon)


func push_equipment_damage(id: String, display_name: String, icon: Texture2D) -> void:
	_push_damage(id, display_name, DamageTracker.Kind.EQUIPMENT, icon)


func pop_damage_source() -> void:
	if _damage_ids.is_empty():
		return
	_damage_ids.pop_back()
	_damage_names.pop_back()
	_damage_kinds.pop_back()
	_damage_icons.pop_back()


## Applies to all damage the player deals. The bonuses are added up.
func damage_multiplier() -> float:
	var multiplier := 1.0 + player.buffs.total(BuffTracker.Stat.DAMAGE)
	multiplier += equipment.stat(EquipmentStat.Type.DAMAGE) + equipment.bonus_damage
	if horde.is_frozen():
		multiplier += horde.frozen_bonus_damage
	return multiplier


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


## Coins and XP gems closer than this fly to the player.
func pickup_radius() -> float:
	return balance.pickup_radius * (1.0 + equipment.stat(EquipmentStat.Type.PICKUP_RANGE))


## Active abilities made from a scene, the oldest first.
func get_abilities(scene: PackedScene) -> Array[Ability]:
	var pool: Array = _ability_pools.get(scene, [])
	return _abilities.filter(func(ability: Ability) -> bool:
		return is_same(ability.get_meta(&"pool"), pool))


func shake(strength: float) -> void:
	player.shake(strength)


## Just outside the visible area.
func spawn_distance() -> float:
	return get_viewport_rect().size.length() * 0.5 + 50.0


func random_spawn_point() -> Vector2:
	return player.position + Vector2.from_angle(rng.randf() * TAU) * spawn_distance()


## Distance from the player to the visible edge of the screen in this direction.
func screen_edge_distance(direction: Vector2) -> float:
	var half := get_viewport_rect().size * 0.5
	var dir := direction.normalized()
	var along_x := INF if is_zero_approx(dir.x) else half.x / absf(dir.x)
	var along_y := INF if is_zero_approx(dir.y) else half.y / absf(dir.y)
	return minf(along_x, along_y)


## On the visible edge of the screen, inset so the sprite stays readable.
func screen_edge_spawn_point() -> Vector2:
	var direction := Vector2.from_angle(rng.randf() * TAU)
	var inset := 36.0
	return player.position + direction * maxf(screen_edge_distance(direction) - inset, 80.0)


## Away from the player, usually still on screen.
func shrine_spawn_point() -> Vector2:
	return player.position + Vector2.from_angle(rng.randf() * TAU) * balance.shrine_distance


func spawn_shrine(reward: Shrine.Reward = Shrine.Reward.COINS, at: Vector2 = Vector2.INF) -> Shrine:
	var place := shrine_spawn_point() if at == Vector2.INF else at
	var shrine := shrine_field.spawn(reward, place)
	shrine_spawned.emit(shrine)
	return shrine


func spawn_elite(at: Vector2 = Vector2.INF) -> Enemy:
	if waves.elite == null:
		return null
	var place := screen_edge_spawn_point() if at == Vector2.INF else at
	var enemy := horde.spawn(waves.elite, place)
	elite_spawned.emit(waves.elite)
	return enemy


func _tick_cards(delta: float) -> void:
	if not _echoes.is_empty():
		_echo_timer -= delta
		if _echo_timer <= 0.0:
			_echo_timer = balance.echo_delay
			var echoed: CardData = _echoes.pop_front()
			play_card(upgrades.get_card(echoed.id), true)
	draw_timer -= delta
	if draw_timer <= 0.0:
		draw_timer += draw_interval()
		draw_delay = 0.0
		instant_draws = 0
		_draw_card()


func _draw_card() -> void:
	var card := upgrades.get_card(pile.draw())
	if card == null:
		return
	if card.leaves_deck:
		pile.remove_last_drawn()
	play_card(card)


func _offer_level_up() -> void:
	while experience.pending_level_ups > 0 and not is_over:
		experience.pending_level_ups -= 1
		_offered = upgrades.roll_choices(pile.remaining(), balance.upgrade_choices, rng)
		if not _offered.is_empty():
			is_choosing = true
			level_up_offered.emit(_offered)
			return
		player.heal(balance.maxed_level_heal)
		pulse(player.position, 110.0, Color("7dff9b"))


func _tick_abilities(delta: float) -> void:
	for i: int in range(_abilities.size() - 1, -1, -1):
		var ability := _abilities[i]
		_push_ability_damage(ability)
		var still_going := ability.tick(delta)
		pop_damage_source()
		if still_going:
			continue
		ability.hide()
		(ability.get_meta(&"pool") as Array).append(ability)
		# Abilities spawned during this loop are at the end, so i stays correct.
		_abilities.remove_at(i)


func _spawn_enemies(delta: float) -> void:
	for data: EnemyData in _director.tick(delta, elapsed, horde.alive_count()):
		horde.spawn(data, random_spawn_point())
		if data.is_boss:
			boss_spawned.emit(data)


func _spawn_elites() -> void:
	if waves.elite == null:
		return
	var spawned := false
	while elapsed >= _next_elite:
		_next_elite += balance.elite_interval
		if spawned or horde.alive_count() >= waves.max_alive:
			continue
		spawn_elite()
		spawned = true


func _spawn_shrines() -> void:
	var due := false
	while elapsed >= _next_shrine:
		_next_shrine += balance.shrine_interval
		due = true
	if not due or shrine_field.count() > 0:
		return
	var reward := rng.randi_range(0, 2) as Shrine.Reward
	spawn_shrine(reward)


## An echo from equipment comes first, so it does not use up a charge.
func _takes_echo() -> bool:
	if equipment.gives_echo(self):
		return true
	if echo_charges == 0:
		return false
	echo_charges -= 1
	return true


func _is_echo_card(card: CardData) -> bool:
	return card.effects.any(func(effect: CardEffect) -> bool: return effect is EchoEffect)


func _on_enemy_died(enemy: Enemy) -> void:
	kills += 1
	player.gain_max_hp(player.buffs.total(BuffTracker.Stat.KILL_MAX_HP))
	var data := enemy.data
	fx.sparks(enemy.position, data.death_color, 5)
	if data.xp > 0:
		gem_field.drop(data.xp, enemy.position)
	if rng.randf() < data.coin_chance:
		for i: int in data.coin_count:
			var offset := Vector2.from_angle(rng.randf() * TAU) * enemy.radius * rng.randf()
			var value := maxi(roundi(float(data.coin_value) / data.coin_count), 1)
			coin_field.drop(value, enemy.position + offset)
	equipment.on_enemy_died(self, enemy)
	if data.equipment_drops != null:
		var item := data.equipment_drops.roll(Game.equipment, _drop_rng)
		if item != null:
			drop_field.drop(item, enemy.position)
	var magnet_chance := balance.magnet_chance_boss if data.is_boss else balance.magnet_chance_normal
	if _magnet_rng.randf() < magnet_chance:
		magnet_field.drop(enemy.position)
	if data.splits_into != null:
		for i: int in data.split_count:
			var offset := Vector2.from_angle(TAU * i / data.split_count) * enemy.radius
			horde.spawn(data.splits_into, enemy.position + offset)


func _on_equipment_collected(item: EquipmentItem) -> void:
	found_equipment.append(item)
	Game.collect_equipment(item)
	equipment_found.emit(item)


func _on_magnet_collected() -> void:
	magnets += 1
	magnet_found.emit()


func _on_player_revived() -> void:
	var phoenix := upgrades.get_card("phoenix_soul")
	if phoenix != null:
		push_card_damage(phoenix)
	(spawn(revive_effect.scene, player.position) as Nova).launch(revive_effect)
	if phoenix != null:
		pop_damage_source()
	equipment.on_revive(self)
	shake(10.0)


func _push_damage(id: String, display_name: String, kind: DamageTracker.Kind,
		icon: Texture2D) -> void:
	_damage_ids.append(id)
	_damage_names.append(display_name)
	_damage_kinds.append(kind)
	_damage_icons.append(icon)


func _stamp_damage_source(ability: Ability) -> void:
	if _damage_ids.is_empty():
		ability.clear_damage_source()
		return
	ability.remember_damage_source(_damage_ids[-1], _damage_names[-1], _damage_kinds[-1],
			_damage_icons[-1])


func _push_ability_damage(ability: Ability) -> void:
	if ability.damage_id.is_empty():
		_push_damage("", "", DamageTracker.Kind.CARD, null)
		return
	_push_damage(ability.damage_id, ability.damage_name, ability.damage_kind, ability.damage_icon)


func _record_damage(dealt: float) -> void:
	if _damage_ids.is_empty() or _damage_ids[-1].is_empty():
		return
	damage.record(_damage_ids[-1], _damage_names[-1], _damage_kinds[-1], _damage_icons[-1], dealt)
