class_name SolarBrandEffect
extends EquipmentEffect
## Solar Beam brands enemies it crosses. The next card detonates every brand.

@export var card: CardData
@export var damage: float = 24.0
@export var linger: float = 4.0

var _marks: Dictionary[int, float] = {}
var _detonate: bool = false


func on_cast(_run: Run, _cast_card: CardData, _is_echo: bool) -> void:
	if not _marks.is_empty():
		_detonate = true


func tick(run: Run, delta: float) -> void:
	var beam_card := run.upgrades.get_card(card.id)
	var effect := beam_card.effects[0] as BeamEffect
	if effect != null:
		for ability: Ability in run.get_abilities(effect.scene):
			var beam := ability as SolarBeam
			if beam == null:
				continue
			for enemy: Enemy in beam.enemies_in_beams():
				_marks[enemy.serial] = linger
	var expired: Array[int] = []
	for serial: int in _marks:
		_marks[serial] -= delta
		if _marks[serial] <= 0.0:
			expired.append(serial)
	for serial: int in expired:
		_marks.erase(serial)
	if not _detonate:
		return
	_detonate = false
	var marked := _marks.duplicate()
	_marks.clear()
	for enemy: Enemy in run.horde.in_radius(run.player.position, 900.0):
		if marked.has(enemy.serial):
			run.hit(enemy, damage)
			run.fx.sparks(enemy.position, Color("ffd27a"), 5)
