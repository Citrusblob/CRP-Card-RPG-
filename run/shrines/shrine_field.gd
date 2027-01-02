class_name ShrineField
extends Node2D
## Spawns shrines away from the player and pays a reward when the player
## stands in the circle long enough, before the shrine fades.

signal claimed(reward: Shrine.Reward)
signal faded

const SHRINE_SCENE := preload("res://run/shrines/shrine.tscn")

var run: Run

var _active: Shrine
var _pool: Array[Shrine] = []


func count() -> int:
	return 1 if _active != null and _active.is_active() else 0


func current() -> Shrine:
	return _active if _active != null and _active.is_active() else null


func spawn(reward: Shrine.Reward, at: Vector2) -> Shrine:
	if _active != null and _active.is_active():
		_retire(_active)
	var shrine: Shrine
	if _pool.is_empty():
		shrine = SHRINE_SCENE.instantiate() as Shrine
		add_child(shrine)
	else:
		shrine = _pool.pop_back()
	shrine.setup(reward, at, run.balance.shrine_lifetime, run.balance.shrine_coins,
			run.balance.shrine_circle_radius, run.balance.shrine_hold)
	_active = shrine
	return shrine


func tick(delta: float) -> void:
	if _active == null or not _active.is_active():
		return
	_active.tick(delta, run.player.position)
	if _active.faded:
		faded.emit()
		_retire(_active)
		return
	if _active.hold_complete():
		_claim(_active)


func _claim(shrine: Shrine) -> void:
	shrine.claimed = true
	shrine.hide()
	_grant(shrine.reward)
	claimed.emit(shrine.reward)
	_retire(shrine)


func _grant(reward: Shrine.Reward) -> void:
	match reward:
		Shrine.Reward.COINS:
			run.coins += run.balance.shrine_coins
			run.fx.number(run.player.position + Vector2(0.0, -36.0),
					float(run.balance.shrine_coins), Color("ffd966"))
			run.fx.sparks(run.player.position, Color("f2c14e"), 12)
		Shrine.Reward.CARD:
			run.grant_bonus_card()
			run.fx.sparks(run.player.position, Color("7fd4ff"), 12)
		Shrine.Reward.BUFF:
			run.player.buffs.add("shrine", BuffTracker.Stat.DAMAGE,
					run.balance.shrine_buff_amount, run.balance.shrine_buff_duration)
			run.fx.sparks(run.player.position, Color("ff8a4a"), 12)
			run.pulse(run.player.position, 90.0, Color("ff8a4a"))


func _retire(shrine: Shrine) -> void:
	shrine.hide()
	_pool.append(shrine)
	if _active == shrine:
		_active = null
