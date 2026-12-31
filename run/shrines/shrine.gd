class_name Shrine
extends Node2D
## A shrine that appears away from the player. Walk onto it before it fades
## to take the reward shown above it.

enum Reward { COINS, CARD, BUFF }

const FADE_TIME := 2.0
const CLAIM_RADIUS := 42.0

@export var body: Sprite2D
@export var glow: Sprite2D
@export var reward_label: Label
@export var timer_label: Label

var reward: Reward = Reward.COINS
var remaining: float = 0.0
var lifetime: float = 0.0
var claimed: bool = false
var faded: bool = false

var _age: float = 0.0


func setup(new_reward: Reward, at: Vector2, duration: float, coin_amount: int) -> void:
	reward = new_reward
	position = at
	lifetime = duration
	remaining = duration
	claimed = false
	faded = false
	_age = 0.0
	modulate = Color.WHITE
	reward_label.text = reward_text(coin_amount)
	_refresh_timer()
	show()


func reward_text(coin_amount: int) -> String:
	match reward:
		Reward.COINS:
			return "%d coins" % coin_amount
		Reward.CARD:
			return "Card"
		_:
			return "Damage buff"


func tick(delta: float) -> void:
	if claimed or faded:
		return
	_age += delta
	remaining = maxf(remaining - delta, 0.0)
	body.position.y = -8.0 + sin(_age * 3.2) * 3.0
	glow.scale = Vector2.ONE * (0.85 + 0.08 * sin(_age * 4.0))
	_refresh_timer()
	if remaining <= FADE_TIME:
		modulate.a = remaining / FADE_TIME
	if remaining <= 0.0:
		faded = true
		hide()


func is_active() -> bool:
	return not claimed and not faded and remaining > 0.0


func _refresh_timer() -> void:
	timer_label.text = "%.1f s" % remaining
