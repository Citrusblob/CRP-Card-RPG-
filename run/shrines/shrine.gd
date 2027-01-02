class_name Shrine
extends Node2D
## A shrine that appears away from the player. Stand inside its circle until
## the hold finishes, before it fades, to take the reward shown above it.

enum Reward { COINS, CARD, BUFF }

const FADE_TIME := 2.0
const CIRCLE_FILL := Color(0.95, 0.78, 0.28, 0.18)
const CIRCLE_EDGE := Color(0.95, 0.78, 0.28, 0.92)
const HOLD_EDGE := Color(1.0, 0.93, 0.55, 1.0)

@export var body: Sprite2D
@export var glow: Sprite2D
@export var reward_label: Label
@export var timer_label: Label

var reward: Reward = Reward.COINS
var remaining: float = 0.0
var lifetime: float = 0.0
var circle_radius: float = 64.0
var hold_duration: float = 3.0
var hold_progress: float = 0.0
var claimed: bool = false
var faded: bool = false

var _age: float = 0.0


func setup(new_reward: Reward, at: Vector2, duration: float, coin_amount: int,
		radius: float, hold: float) -> void:
	reward = new_reward
	position = at
	lifetime = duration
	remaining = duration
	circle_radius = radius
	hold_duration = hold
	hold_progress = 0.0
	claimed = false
	faded = false
	_age = 0.0
	modulate = Color.WHITE
	reward_label.text = reward_text(coin_amount)
	_refresh_timer()
	show()
	queue_redraw()


func reward_text(coin_amount: int) -> String:
	match reward:
		Reward.COINS:
			return "%d coins" % coin_amount
		Reward.CARD:
			return "Card"
		_:
			return "Damage buff"


func tick(delta: float, player_at: Vector2) -> void:
	if claimed or faded:
		return
	_age += delta
	remaining = maxf(remaining - delta, 0.0)
	body.position.y = -8.0 + sin(_age * 3.2) * 3.0
	glow.scale = Vector2.ONE * (0.85 + 0.08 * sin(_age * 4.0))
	if contains(player_at):
		hold_progress = minf(hold_progress + delta, hold_duration)
	else:
		hold_progress = 0.0
	_refresh_timer()
	if remaining <= FADE_TIME:
		modulate.a = remaining / FADE_TIME
	if remaining <= 0.0:
		faded = true
		hide()
	queue_redraw()


func contains(player_at: Vector2) -> bool:
	return player_at.distance_to(position) <= circle_radius


func hold_complete() -> bool:
	return hold_duration > 0.0 and hold_progress >= hold_duration


func is_active() -> bool:
	return not claimed and not faded and remaining > 0.0


func _refresh_timer() -> void:
	timer_label.text = "%.1f s" % remaining


func _draw() -> void:
	if not visible:
		return
	draw_circle(Vector2.ZERO, circle_radius, CIRCLE_FILL)
	draw_arc(Vector2.ZERO, circle_radius, 0.0, TAU, 64, CIRCLE_EDGE, 3.0, true)
	if hold_progress > 0.0 and hold_duration > 0.0:
		var sweep := TAU * (hold_progress / hold_duration)
		draw_arc(Vector2.ZERO, circle_radius - 6.0, -PI * 0.5, -PI * 0.5 + sweep, 64,
				HOLD_EDGE, 5.0, true)
