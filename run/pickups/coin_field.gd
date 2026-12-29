class_name CoinField
extends Node2D
## Owns all coins on the ground and pulls them in when the player is close.

signal collected(value: int)

const MAX_COINS := 250
const COLLECT_DISTANCE := 16.0

@export var coin_scene: PackedScene

var run: Run

var _active: Array[Coin] = []
var _pool: Array[Coin] = []


func drop(value: int, at: Vector2) -> void:
	if _active.size() >= MAX_COINS:
		# Adds the value to an existing coin, so none is lost.
		var other := _active[randi() % _active.size()]
		other.set_value(other.value + value)
		return
	var coin: Coin
	if _pool.is_empty():
		coin = coin_scene.instantiate() as Coin
		add_child(coin)
	else:
		coin = _pool.pop_back()
	coin.setup(value, at)
	_active.append(coin)


## Position of the closest coin, or the given position when there is none.
func nearest_position(from: Vector2) -> Vector2:
	var best := from
	var best_distance := INF
	for coin: Coin in _active:
		var distance := coin.position.distance_squared_to(from)
		if distance < best_distance:
			best_distance = distance
			best = coin.position
	return best


func tick(delta: float) -> void:
	var player_position := run.player.position
	var pickup := run.balance.pickup_radius * run.balance.pickup_radius
	for i: int in range(_active.size() - 1, -1, -1):
		var coin := _active[i]
		if not coin.attracted:
			coin.attracted = coin.position.distance_squared_to(player_position) < pickup
			continue
		coin.speed = minf(coin.speed + 1500.0 * delta, 900.0)
		coin.position = coin.position.move_toward(player_position, coin.speed * delta)
		if coin.position.distance_to(player_position) < COLLECT_DISTANCE:
			collected.emit(coin.value)
			coin.hide()
			_pool.append(coin)
			_active[i] = _active[_active.size() - 1]
			_active.pop_back()
