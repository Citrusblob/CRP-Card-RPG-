class_name Fx
extends Node2D
## Sparks and damage numbers. One node draws all of them, so a busy fight does
## not create nodes.

const MAX_SPARKS := 260
const MAX_NUMBERS := 45
const SPARK_TIME := 0.45
const NUMBER_TIME := 0.6
const NUMBER_SIZE := 17


class Spark:
	var at: Vector2
	var velocity: Vector2
	var color: Color
	var size: float
	var left: float


class Number:
	var at: Vector2
	var text: String
	var color: Color
	var left: float


var _sparks: Array[Spark] = []
var _numbers: Array[Number] = []
var _marks: Array[Mark] = []
var _font: Font = ThemeDB.fallback_font


class Mark:
	enum Kind { CIRCLE, LINE, FAN }
	var kind: Kind
	var at: Vector2
	var direction: Vector2
	var radius: float
	var width: float
	var spread: float
	var color: Color
	var left: float
	var duration: float


func sparks(at: Vector2, color: Color, count: int) -> void:
	for i: int in mini(count, MAX_SPARKS - _sparks.size()):
		var spark := Spark.new()
		spark.at = at
		spark.velocity = Vector2.from_angle(randf() * TAU) * randf_range(50.0, 210.0)
		spark.color = color
		spark.size = randf_range(3.0, 7.0)
		spark.left = SPARK_TIME * randf_range(0.6, 1.0)
		_sparks.append(spark)


func number(at: Vector2, amount: float, color: Color = Color.WHITE) -> void:
	if _numbers.size() >= MAX_NUMBERS:
		return
	var entry := Number.new()
	entry.at = at + Vector2(randf_range(-10.0, 10.0), 0.0)
	entry.text = str(maxi(roundi(amount), 1))
	entry.color = color
	entry.left = NUMBER_TIME
	_numbers.append(entry)


func warn_circle(at: Vector2, radius: float, duration: float, color: Color) -> void:
	var mark := Mark.new()
	mark.kind = Mark.Kind.CIRCLE
	mark.at = at
	mark.radius = radius
	mark.color = color
	mark.left = duration
	mark.duration = duration
	_marks.append(mark)


func warn_line(at: Vector2, direction: Vector2, length: float, width: float,
		duration: float, color: Color) -> void:
	var mark := Mark.new()
	mark.kind = Mark.Kind.LINE
	mark.at = at
	mark.direction = direction.normalized()
	mark.radius = length
	mark.width = width
	mark.color = color
	mark.left = duration
	mark.duration = duration
	_marks.append(mark)


func warn_fan(at: Vector2, direction: Vector2, reach: float, spread_degrees: float,
		duration: float, color: Color) -> void:
	var mark := Mark.new()
	mark.kind = Mark.Kind.FAN
	mark.at = at
	mark.direction = direction.normalized()
	mark.radius = reach
	mark.spread = deg_to_rad(spread_degrees)
	mark.color = color
	mark.left = duration
	mark.duration = duration
	_marks.append(mark)


func warning_count() -> int:
	return _marks.size()


func tick(delta: float) -> void:
	for i: int in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[i]
		spark.left -= delta
		spark.at += spark.velocity * delta
		spark.velocity *= 1.0 - 4.0 * delta
		if spark.left <= 0.0:
			_sparks[i] = _sparks[_sparks.size() - 1]
			_sparks.pop_back()
	for i: int in range(_numbers.size() - 1, -1, -1):
		var entry := _numbers[i]
		entry.left -= delta
		entry.at.y -= 46.0 * delta
		if entry.left <= 0.0:
			_numbers.remove_at(i)
	for i: int in range(_marks.size() - 1, -1, -1):
		_marks[i].left -= delta
		if _marks[i].left <= 0.0:
			_marks.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for mark: Mark in _marks:
		_draw_mark(mark)
	for spark: Spark in _sparks:
		var size := spark.size * spark.left / SPARK_TIME
		draw_rect(Rect2(spark.at - Vector2(size, size) * 0.5, Vector2(size, size)), spark.color)
	for entry: Number in _numbers:
		var alpha := minf(entry.left / 0.25, 1.0)
		var at := entry.at + Vector2(-6.0 * entry.text.length() * 0.8, 0.0)
		draw_string_outline(_font, at, entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, 5,
				Color(0.05, 0.06, 0.1, alpha))
		draw_string(_font, at, entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE,
				Color(entry.color, alpha))


func _draw_mark(mark: Mark) -> void:
	var pulse := 0.35 + 0.35 * (0.5 + 0.5 * sin(mark.left * 18.0))
	var fill := Color(mark.color, pulse * 0.45)
	var edge := Color(mark.color, minf(pulse + 0.35, 1.0))
	match mark.kind:
		Mark.Kind.CIRCLE:
			draw_circle(mark.at, mark.radius, fill)
			draw_arc(mark.at, mark.radius, 0.0, TAU, 48, edge, 3.0)
		Mark.Kind.LINE:
			var side := mark.direction.orthogonal() * mark.width * 0.5
			var tip := mark.at + mark.direction * mark.radius
			draw_colored_polygon(PackedVector2Array([
				mark.at + side, tip + side, tip - side, mark.at - side]), fill)
			draw_line(mark.at, tip, edge, 3.0)
		Mark.Kind.FAN:
			var points := PackedVector2Array([mark.at])
			var start := mark.direction.angle() - mark.spread * 0.5
			for i: int in 13:
				points.append(mark.at + Vector2.from_angle(start + mark.spread * i / 12.0) * mark.radius)
			draw_colored_polygon(points, fill)
			draw_arc(mark.at, mark.radius, start, start + mark.spread, 16, edge, 3.0)
