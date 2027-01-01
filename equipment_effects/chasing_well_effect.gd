class_name ChasingWellEffect
extends EquipmentEffect
## Gravity Well chases the nearest enemy. After it implodes, survivors are flung out.

@export var card: CardData
@export var chase_speed: float = 160.0
@export var fling_radius: float = 150.0
@export var fling_force: float = 280.0

var _seen: Dictionary[int, Vector2] = {}


func tick(run: Run, delta: float) -> void:
	var well_card := run.upgrades.get_card(card.id)
	var effect := well_card.effects[0] as GravityWellEffect
	if effect == null:
		return
	var alive: Dictionary[int, bool] = {}
	for ability: Ability in run.get_abilities(effect.scene):
		var well := ability as GravityWell
		if well == null:
			continue
		var prey := run.horde.nearest(well.position, 520.0)
		if prey != null:
			well.position = well.position.move_toward(prey.position, chase_speed * delta)
		var id := well.get_instance_id()
		_seen[id] = well.position
		alive[id] = true
	var gone: Array[int] = []
	for id: int in _seen:
		if alive.has(id):
			continue
		_fling(run, _seen[id])
		gone.append(id)
	for id: int in gone:
		_seen.erase(id)


func _fling(run: Run, at: Vector2) -> void:
	run.pulse(at, fling_radius, Color("b48cff"))
	for enemy: Enemy in run.horde.in_radius(at, fling_radius):
		var away := (enemy.position - at).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		run.hit(enemy, 0.0, away * fling_force)
