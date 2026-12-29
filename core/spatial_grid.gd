class_name SpatialGrid
extends RefCounted
## Buckets points into cells for fast neighbour lookups. It is rebuilt every
## frame around a moving centre. Points outside the grid go to its edge cells.

var _cell: float
var _columns: int
var _rows: int
var _origin: Vector2
## First point index per cell, then a linked list through _next. -1 ends it.
var _heads := PackedInt32Array()
var _next := PackedInt32Array()


func _init(cell_size: float, columns: int, rows: int) -> void:
	_cell = cell_size
	_columns = columns
	_rows = rows
	_heads.resize(columns * rows)
	_heads.fill(-1)


func begin(center: Vector2, count: int) -> void:
	_origin = center - Vector2(_columns, _rows) * _cell * 0.5
	_heads.fill(-1)
	if _next.size() < count:
		_next.resize(count + 128)


func insert(index: int, point: Vector2) -> void:
	var cell := cell_of(point)
	_next[index] = _heads[cell]
	_heads[cell] = index


func cell_of(point: Vector2) -> int:
	var x := clampi(int((point.x - _origin.x) / _cell), 0, _columns - 1)
	var y := clampi(int((point.y - _origin.y) / _cell), 0, _rows - 1)
	return y * _columns + x


## First index in a cell, or -1. Continue with next_in_cell().
func first_in_cell(cell: int) -> int:
	return _heads[cell]


func next_in_cell(index: int) -> int:
	return _next[index]


## Indices in all cells that touch the circle. Callers check exact distances.
func query(center: Vector2, radius: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var left := clampi(int((center.x - radius - _origin.x) / _cell), 0, _columns - 1)
	var right := clampi(int((center.x + radius - _origin.x) / _cell), 0, _columns - 1)
	var top := clampi(int((center.y - radius - _origin.y) / _cell), 0, _rows - 1)
	var bottom := clampi(int((center.y + radius - _origin.y) / _cell), 0, _rows - 1)
	for y: int in range(top, bottom + 1):
		for x: int in range(left, right + 1):
			var index := _heads[y * _columns + x]
			while index != -1:
				found.append(index)
				index = _next[index]
	return found
