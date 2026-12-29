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
var _font: Font = ThemeDB.fallback_font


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
	queue_redraw()


func _draw() -> void:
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
