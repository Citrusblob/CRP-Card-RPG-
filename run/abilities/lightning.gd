class_name Lightning
extends Ability
## Shows a jagged line through the points. The damage is done by ChainEffect.

const DURATION := 0.4
const JAG := 11.0

@export var core: Line2D
@export var halo: Line2D

var _age: float


func launch(points: PackedVector2Array) -> void:
	_age = 0.0
	modulate.a = 1.0
	var jagged := PackedVector2Array()
	for i: int in points.size() - 1:
		var step := points[i + 1] - points[i]
		var side := step.orthogonal().normalized()
		var pieces := maxi(int(step.length() / 24.0), 1)
		for piece: int in pieces:
			var bend := randf_range(-JAG, JAG) if piece > 0 else 0.0
			jagged.append(points[i] + step * piece / pieces + side * bend)
		run.fx.sparks(points[i + 1], Color("8fe9ff"), 3)
	jagged.append(points[points.size() - 1])
	core.points = jagged
	halo.points = jagged


func tick(delta: float) -> bool:
	_age += delta
	modulate.a = minf(2.0 * (1.0 - _age / DURATION), 1.0)
	return _age < DURATION
