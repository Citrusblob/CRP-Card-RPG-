class_name PickupField
extends Node2D
## Owns all pickups of one kind and pulls them in when the player is close.

signal collected(value: int)

const MAX_PICKUPS := 250
const COLLECT_DISTANCE := 16.0

@export var pickup_scene: PackedScene
## What happens on a full field, when the pickup furthest away makes room for a
## new one. On = the new one gets its value too. Off = its value is lost.
@export var keeps_value: bool = true

var run: Run

var _active: Array[Pickup] = []
var _pool: Array[Pickup] = []


func count() -> int:
	return _active.size()


func drop(value: int, at: Vector2) -> void:
	if _active.size() >= MAX_PICKUPS:
		var furthest := _furthest_from(run.player.position)
		furthest.setup(value + (furthest.value if keeps_value else 0), at)
		return
	var pickup: Pickup
	if _pool.is_empty():
		pickup = pickup_scene.instantiate() as Pickup
		add_child(pickup)
	else:
		pickup = _pool.pop_back()
	pickup.setup(value, at)
	_active.append(pickup)


## Position of the closest pickup, or the given position when there is none.
func nearest_position(from: Vector2) -> Vector2:
	var best := from
	var best_distance := INF
	for pickup: Pickup in _active:
		var distance := pickup.position.distance_squared_to(from)
		if distance < best_distance:
			best_distance = distance
			best = pickup.position
	return best


func tick(delta: float) -> void:
	var player_position := run.player.position
	var reach := run.pickup_radius() * run.pickup_radius()
	for i: int in range(_active.size() - 1, -1, -1):
		var pickup := _active[i]
		if not pickup.attracted:
			pickup.attracted = pickup.position.distance_squared_to(player_position) < reach
			continue
		pickup.speed = minf(pickup.speed + 1500.0 * delta, 900.0)
		pickup.position = pickup.position.move_toward(player_position, pickup.speed * delta)
		if pickup.position.distance_to(player_position) < COLLECT_DISTANCE:
			_collect_at(i)


## Pulls pickups that the player is not already drawing in toward a point.
func drift_toward(toward: Vector2, radius: float, speed: float, delta: float) -> void:
	var reach := radius * radius
	for pickup: Pickup in _active:
		if pickup.attracted:
			continue
		if pickup.position.distance_squared_to(toward) < reach:
			pickup.position = pickup.position.move_toward(toward, speed * delta)


## Collects pickups closer than `radius` to a point. Returns how many were taken.
func collect_within(at: Vector2, radius: float) -> int:
	var taken := 0
	var reach := radius * radius
	for i: int in range(_active.size() - 1, -1, -1):
		if _active[i].position.distance_squared_to(at) < reach:
			_collect_at(i)
			taken += 1
	return taken


## Takes every pickup on the field at once, as if the player had walked over each.
func collect_all() -> void:
	for i: int in range(_active.size() - 1, -1, -1):
		_collect_at(i)


func _collect_at(index: int) -> void:
	var pickup := _active[index]
	collected.emit(pickup.value)
	pickup.hide()
	_pool.append(pickup)
	_active[index] = _active[_active.size() - 1]
	_active.pop_back()


func _furthest_from(point: Vector2) -> Pickup:
	var best := _active[0]
	var best_distance := -1.0
	for pickup: Pickup in _active:
		var distance := pickup.position.distance_squared_to(point)
		if distance > best_distance:
			best_distance = distance
			best = pickup
	return best
