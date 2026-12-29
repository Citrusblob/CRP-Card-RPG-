class_name ChainEffect
extends CardEffect
## Lightning that hits the nearest enemy and jumps on to others.

@export var scene: PackedScene
@export var damage: float = 26.0
@export var jumps: int = 7
@export var jump_range: float = 190.0
## Damage kept per jump.
@export_range(0.1, 1.0) var falloff: float = 0.92


func cast(run: Run, _card: CardData) -> void:
	var points := PackedVector2Array([run.player.position])
	var already_hit: Dictionary[int, bool] = {}
	var target := run.horde.nearest(run.player.position, run.balance.targeting_range)
	var current_damage := damage
	while target != null and already_hit.size() <= jumps:
		points.append(target.position)
		already_hit[target.serial] = true
		var from := target.position
		run.hit(target, current_damage)
		current_damage *= falloff
		target = run.horde.nearest(from, jump_range, already_hit)
	if points.size() == 1:
		points.append(run.player.position + run.player.facing * jump_range)
	var lightning := run.spawn(scene, Vector2.ZERO) as Lightning
	lightning.launch(points)
