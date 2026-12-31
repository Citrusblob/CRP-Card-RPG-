class_name Hud
extends CanvasLayer
## Reads the state of the run every frame and shows it.

const RING_COLOR := Color("f2c14e")
const DELAYED_RING_COLOR := Color("d98a5a")

@export var buff_icon_scene: PackedScene
@export var small_card_scene: PackedScene
@export var boss_bar_scene: PackedScene

var _shown_seconds: int = -1
var _last_was_echo: bool = false

@onready var _run: Run = owner as Run
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_label: Label = %HpLabel
@onready var _shield_label: Label = %ShieldLabel
@onready var _buffs: HBoxContainer = %Buffs
@onready var _time_label: Label = %TimeLabel
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _level_label: Label = %LevelLabel
@onready var _coin_label: Label = %CoinLabel
@onready var _kill_label: Label = %KillLabel
@onready var _magnet_row: HBoxContainer = %MagnetRow
@onready var _magnet_label: Label = %MagnetLabel
@onready var _last_card: CardView = %LastCard
@onready var _earlier_cards: HBoxContainer = %EarlierCards
@onready var _echo_label: Label = %EchoLabel
@onready var _delay_label: Label = %DelayLabel
@onready var _timer_ring: TextureProgressBar = %TimerRing
@onready var _timer_label: Label = %TimerLabel
@onready var _pile_label: Label = %PileLabel
@onready var _announcement: Label = %Announcement
@onready var _hurt_flash: ColorRect = %HurtFlash
@onready var _stasis_tint: ColorRect = %StasisTint
@onready var _debug_label: Label = %DebugLabel
@onready var _hint: Label = %Hint
@onready var _boss_bars: VBoxContainer = %BossBars
@onready var _dps_panel: PanelContainer = %DpsPanel
@onready var _dps_meter: DpsMeter = %DpsMeter
@onready var _time_label_home := Vector2(_time_label.offset_top, _time_label.offset_bottom)
@onready var _level_label_home := Vector2(_level_label.offset_top, _level_label.offset_bottom)
@onready var _announcement_home := Vector2(_announcement.offset_top, _announcement.offset_bottom)


func _ready() -> void:
	await _run.ready
	_run.card_played.connect(_on_card_played)
	_run.boss_spawned.connect(_on_boss_spawned)
	_run.elite_spawned.connect(_on_elite_spawned)
	_run.shrine_spawned.connect(_on_shrine_spawned)
	_run.shrine_field.claimed.connect(_on_shrine_claimed)
	_run.player.damaged.connect(_on_player_damaged)
	_run.player.revived.connect(announce.bind("Reborn from the ashes!"))
	_run.magnet_field.dropped.connect(func() -> void: announce("A magnet dropped!"))
	_run.magnet_found.connect(func() -> void: announce("Magnet ready. Press Space."))
	_run.magnet_used.connect(func() -> void: announce("The magnet collected the loot!"))
	_run.finished.connect(_on_run_finished)
	_last_card.set_face_down(true)
	create_tween().tween_property(_hint, "modulate:a", 0.0, 1.0).set_delay(5.0)


func _process(_delta: float) -> void:
	if _run.player.vitals != null:
		_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		_debug_label.visible = not _debug_label.visible


func announce(text: String) -> void:
	_announcement.text = text
	_announcement.modulate.a = 1.0
	create_tween().tween_property(_announcement, "modulate:a", 0.0, 0.6).set_delay(2.0)


func _refresh() -> void:
	var vitals := _run.player.vitals
	_hp_bar.max_value = vitals.max_hp
	_hp_bar.value = vitals.hp
	_hp_label.text = "%d / %d" % [ceili(vitals.hp), roundi(vitals.max_hp)]
	_shield_label.visible = vitals.shield > 0.0
	_shield_label.text = "+%d shield" % ceili(vitals.shield)
	_xp_bar.max_value = _run.experience.needed()
	_xp_bar.value = _run.experience.xp
	_level_label.text = "Level %d" % _run.experience.level
	_coin_label.text = str(_run.coins)
	_kill_label.text = str(_run.kills)
	_magnet_row.visible = _run.magnets > 0
	_magnet_label.text = "x%d  Space" % _run.magnets
	if floori(_run.elapsed) != _shown_seconds:
		_shown_seconds = floori(_run.elapsed)
		_time_label.text = RunSummary.format_time(_run.elapsed)
	var wait := _run.draw_interval() + _run.draw_delay
	_timer_ring.max_value = wait
	_timer_ring.value = wait - _run.draw_timer
	_timer_ring.tint_progress = DELAYED_RING_COLOR if _run.draw_delay > 0.0 else RING_COLOR
	_delay_label.visible = _run.draw_delay > 0.0
	_delay_label.text = "Delayed +%.1f s" % _run.draw_delay
	_timer_label.text = "%.1f" % maxf(_run.draw_timer, 0.0)
	_pile_label.text = "Draw every %.1f s\nDraw pile %d\nDiscard %d" % [_run.draw_interval(),
			_run.pile.draw_count(), _run.pile.discard_count()]
	_echo_label.visible = _run.echo_charges > 0
	_echo_label.text = "Echo x%d" % _run.echo_charges
	_stasis_tint.visible = _run.horde.is_frozen()
	_refresh_buffs()
	_refresh_boss_bars()
	_refresh_dps()
	if _debug_label.visible:
		_debug_label.text = "%d FPS\n%d enemies" % [
				Engine.get_frames_per_second(), _run.horde.alive_count()]


func _refresh_buffs() -> void:
	var active := _run.player.buffs.active
	while _buffs.get_child_count() < active.size():
		_buffs.add_child(buff_icon_scene.instantiate())
	for i: int in _buffs.get_child_count():
		var icon := _buffs.get_child(i) as BuffIcon
		icon.visible = i < active.size()
		if icon.visible:
			icon.show_buff(_buff_icon(active[i].source), active[i].remaining)


func _on_card_played(card: CardData, is_echo: bool) -> void:
	_remember_last_card()
	_last_card.set_face_down(false)
	_show_card(_last_card, card, is_echo)
	_last_was_echo = is_echo
	_last_card.pop()


## Cards that were drawn instantly would replace each other within a frame, so the
## ones before the last card stay visible next to it until the next timed draw.
func _remember_last_card() -> void:
	if _run.instant_draws == 0:
		for child: Control in _earlier_cards.get_children():
			child.hide()
		return
	var small: Control
	if _earlier_cards.get_child_count() <= _run.balance.max_instant_draws:
		small = small_card_scene.instantiate() as Control
		_earlier_cards.add_child(small)
	else:
		small = _earlier_cards.get_child(-1) as Control
	# Newest first, right next to the last card.
	_earlier_cards.move_child(small, 0)
	small.show()
	_show_card(small.get_node(^"%CardView") as CardView, _last_card.card, _last_was_echo)


func _show_card(view: CardView, card: CardData, is_echo: bool) -> void:
	view.show_card(card)
	var badges := PackedStringArray()
	if is_echo:
		badges.append("ECHO")
	if card.upgrade_level > 0:
		badges.append("+%d" % card.upgrade_level)
	view.set_badge(" ".join(badges))


func shown_dps_names() -> PackedStringArray:
	return _dps_meter.shown_names() if _dps_meter != null else PackedStringArray()


func shown_boss_bars() -> Array[BossBar]:
	var bars: Array[BossBar] = []
	for child: Node in _boss_bars.get_children():
		var bar := child as BossBar
		if bar != null and bar.visible:
			bars.append(bar)
	return bars


func _refresh_dps() -> void:
	_dps_meter.show_rows(_run.damage.rows(), _run.elapsed)
	_dps_panel.visible = _dps_meter.visible
	if _dps_panel.visible:
		_dps_panel.size = Vector2(340.0, _dps_panel.get_combined_minimum_size().y)


func _refresh_boss_bars() -> void:
	var bosses := _run.horde.living_bosses()
	while _boss_bars.get_child_count() < bosses.size():
		_boss_bars.add_child(boss_bar_scene.instantiate())
	for i: int in _boss_bars.get_child_count():
		var bar := _boss_bars.get_child(i) as BossBar
		bar.visible = i < bosses.size()
		if bar.visible:
			bar.show_boss(bosses[i])
			bar.tick(get_process_delta_time())
	_boss_bars.visible = not bosses.is_empty()
	var shift := 0.0
	if not bosses.is_empty():
		shift = 18.0 + bosses.size() * 42.0
	_time_label.offset_top = _time_label_home.x + shift
	_time_label.offset_bottom = _time_label_home.y + shift
	_level_label.offset_top = _level_label_home.x + shift
	_level_label.offset_bottom = _level_label_home.y + shift
	_announcement.offset_top = _announcement_home.x + shift
	_announcement.offset_bottom = _announcement_home.y + shift


func _buff_icon(source: String) -> Texture2D:
	if source == "shrine":
		return preload("res://assets/world/shrine.svg")
	var card := Game.cards.get_card(source)
	return card.icon if card != null else preload("res://assets/world/shrine.svg")


func _on_boss_spawned(data: EnemyData) -> void:
	announce("%s approaches!" % data.display_name)


func _on_elite_spawned(data: EnemyData) -> void:
	announce("%s at the edge!" % data.display_name)


func _on_shrine_spawned(shrine: Shrine) -> void:
	announce("A shrine: %s" % shrine.reward_label.text)


func _on_shrine_claimed(reward: Shrine.Reward) -> void:
	match reward:
		Shrine.Reward.COINS:
			announce("Shrine: %d coins" % _run.balance.shrine_coins)
		Shrine.Reward.CARD:
			announce("Shrine: a card")
		Shrine.Reward.BUFF:
			announce("Shrine: damage buff")


func _on_player_damaged() -> void:
	_hurt_flash.color.a = 0.16
	create_tween().tween_property(_hurt_flash, "color:a", 0.0, 0.25)


func _on_run_finished(_summary: RunSummary) -> void:
	_refresh()
	announce("The horde wins")
