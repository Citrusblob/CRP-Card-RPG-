class_name PhoenixDiveEffect
extends EquipmentEffect
## A Phoenix Soul revive drops the player onto the farthest enemy and burns it.

@export var damage: float = 70.0
@export var radius: float = 90.0
## Lets the Phoenix Soul revive blast finish where the player fell.
@export var delay: float = 0.45

var _dive_in: float = -1.0


func on_revive(_run: Run) -> void:
	_dive_in = delay


func tick(run: Run, delta: float) -> void:
	if _dive_in < 0.0:
		return
	_dive_in -= delta
	if _dive_in > 0.0:
		return
	_dive_in = -1.0
	var prey := run.horde.farthest(run.player.position)
	if prey == null:
		return
	run.player.position = prey.position
	run.explode(prey.position, radius, damage, Color("ff8a3d"))
	run.shake(8.0)
