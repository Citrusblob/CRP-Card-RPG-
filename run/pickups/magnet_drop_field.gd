class_name MagnetDropField
extends Node2D
## Owns magnets on the ground. The player walks over one to hold it, so an arrow
## points to magnets that are further away.

signal collected
signal dropped

const COLLECT_DISTANCE := 40.0
const ARROW_FROM := 230.0
const ARROW_DISTANCE := 74.0

@export var drop_scene: PackedScene

var run: Run

var _active: Array[MagnetDrop] = []


func count() -> int:
	return _active.size()


func drop(at: Vector2) -> void:
	var magnet := drop_scene.instantiate() as MagnetDrop
	add_child(magnet)
	magnet.setup(at)
	_active.append(magnet)
	run.fx.sparks(at, Rarity.color(Rarity.Tier.RARE), 24)
	dropped.emit()


func tick(delta: float) -> void:
	if _active.is_empty():
		return
	for i: int in range(_active.size() - 1, -1, -1):
		var magnet := _active[i]
		magnet.tick(delta)
		if magnet.position.distance_to(run.player.position) < COLLECT_DISTANCE:
			_active.remove_at(i)
			magnet.queue_free()
			run.pulse(magnet.position, 90.0, Rarity.color(Rarity.Tier.RARE))
			collected.emit()
	queue_redraw()


func _draw() -> void:
	for magnet: MagnetDrop in _active:
		var offset := magnet.position - run.player.position
		if offset.length() < ARROW_FROM:
			continue
		var forward := offset.normalized()
		var side := forward.orthogonal()
		var tip := run.player.position + forward * (ARROW_DISTANCE + 14.0)
		var back := run.player.position + forward * ARROW_DISTANCE
		var color := Rarity.color(Rarity.Tier.RARE)
		var points := PackedVector2Array([tip, back + side * 11.0, back + forward * 4.0,
				back - side * 11.0])
		draw_colored_polygon(points, color)
		points.append(tip)
		draw_polyline(points, Color("12151d"), 2.5, true)
