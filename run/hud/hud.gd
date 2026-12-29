class_name Hud
extends CanvasLayer
## Reads the state of the run every frame and shows it.

@export var buff_icon_scene: PackedScene

var _shown_seconds: int = -1

@onready var _run: Run = owner as Run
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_label: Label = %HpLabel
@onready var _shield_label: Label = %ShieldLabel
@onready var _buffs: HBoxContainer = %Buffs
@onready var _time_label: Label = %TimeLabel
@onready var _coin_label: Label = %CoinLabel
@onready var _kill_label: Label = %KillLabel
@onready var _last_card: CardView = %LastCard
@onready var _echo_label: Label = %EchoLabel
@onready var _timer_ring: TextureProgressBar = %TimerRing
@onready var _timer_label: Label = %TimerLabel
@onready var _pile_label: Label = %PileLabel
@onready var _announcement: Label = %Announcement
@onready var _hurt_flash: ColorRect = %HurtFlash
@onready var _stasis_tint: ColorRect = %StasisTint
@onready var _debug_label: Label = %DebugLabel
@onready var _hint: Label = %Hint


func _ready() -> void:
	await _run.ready
	_run.card_played.connect(_on_card_played)
	_run.boss_spawned.connect(_on_boss_spawned)
	_run.player.damaged.connect(_on_player_damaged)
	_run.player.revived.connect(announce.bind("Reborn from the ashes!"))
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
	_coin_label.text = str(_run.coins)
	_kill_label.text = str(_run.kills)
	if floori(_run.elapsed) != _shown_seconds:
		_shown_seconds = floori(_run.elapsed)
		_time_label.text = RunSummary.format_time(_run.elapsed)
	_timer_ring.max_value = _run.balance.draw_interval
	_timer_ring.value = _run.balance.draw_interval - _run.draw_timer
	_timer_label.text = "%.1f" % maxf(_run.draw_timer, 0.0)
	_pile_label.text = "Draw pile %d\nDiscard %d" % [
			_run.pile.draw_count(), _run.pile.discard_count()]
	_echo_label.visible = _run.echo_charges > 0
	_echo_label.text = "Echo x%d" % _run.echo_charges
	_stasis_tint.visible = _run.horde.is_frozen()
	_refresh_buffs()
	if _debug_label.visible:
		_debug_label.text = "%d FPS\n%d enemies\n%.1f ms script" % [
				Engine.get_frames_per_second(), _run.horde.alive_count(),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0]


func _refresh_buffs() -> void:
	var active := _run.player.buffs.active
	while _buffs.get_child_count() < active.size():
		_buffs.add_child(buff_icon_scene.instantiate())
	for i: int in _buffs.get_child_count():
		var icon := _buffs.get_child(i) as BuffIcon
		icon.visible = i < active.size()
		if icon.visible:
			icon.show_buff(Game.cards.get_card(active[i].source).icon, active[i].remaining)


func _on_card_played(card: CardData, is_echo: bool) -> void:
	_last_card.set_face_down(false)
	_last_card.show_card(card)
	_last_card.set_badge("ECHO" if is_echo else "")
	_last_card.pop()


func _on_boss_spawned(data: EnemyData) -> void:
	announce("%s approaches!" % data.display_name)


func _on_player_damaged() -> void:
	_hurt_flash.color.a = 0.28
	create_tween().tween_property(_hurt_flash, "color:a", 0.0, 0.25)


func _on_run_finished(_summary: RunSummary) -> void:
	_refresh()
	announce("The horde wins")
