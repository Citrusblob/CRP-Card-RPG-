class_name EquipmentDropField
extends Node2D
## Owns the equipment on the ground. The player has to walk over it, so an arrow
## points to pieces that are further away.

signal collected(item: EquipmentItem)
signal dropped(item: EquipmentItem)

const COLLECT_DISTANCE := 40.0
const ARROW_FROM := 230.0
const ARROW_DISTANCE := 74.0

@export var drop_scene: PackedScene

var run: Run

var _active: Array[EquipmentDrop] = []


func count() -> int:
	return _active.size()


func drop(item: EquipmentItem, at: Vector2) -> void:
	var piece := drop_scene.instantiate() as EquipmentDrop
	add_child(piece)
	piece.setup(item, at)
	_active.append(piece)
	run.fx.sparks(at, Rarity.color(item.data.rarity), 24)
	dropped.emit(item)


## Position of the closest piece, or the given position when there is none.
func nearest_position(from: Vector2) -> Vector2:
	var best := from
	var best_distance := INF
	for piece: EquipmentDrop in _active:
		var distance := piece.position.distance_squared_to(from)
		if distance < best_distance:
			best_distance = distance
			best = piece.position
	return best


func tick(delta: float) -> void:
	if _active.is_empty():
		return
	for i: int in range(_active.size() - 1, -1, -1):
		var piece := _active[i]
		piece.tick(delta)
		if piece.position.distance_to(run.player.position) < COLLECT_DISTANCE:
			_active.remove_at(i)
			piece.queue_free()
			run.pulse(piece.position, 90.0, Rarity.color(piece.item.data.rarity))
			collected.emit(piece.item)
	queue_redraw()


func _draw() -> void:
	for piece: EquipmentDrop in _active:
		var offset := piece.position - run.player.position
		if offset.length() < ARROW_FROM:
			continue
		var forward := offset.normalized()
		var side := forward.orthogonal()
		var tip := run.player.position + forward * (ARROW_DISTANCE + 14.0)
		var back := run.player.position + forward * ARROW_DISTANCE
		var points := PackedVector2Array([tip, back + side * 11.0, back + forward * 4.0,
				back - side * 11.0])
		draw_colored_polygon(points, Rarity.color(piece.item.data.rarity))
		points.append(tip)
		draw_polyline(points, Color("12151d"), 2.5, true)
