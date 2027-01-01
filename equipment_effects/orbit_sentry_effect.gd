class_name OrbitSentryEffect
extends EquipmentEffect
## Sentries orbit the player. Each one also fires at the enemy opposite its shot.

@export var card: CardData
@export var orbit_radius: float = 150.0
@export var orbit_speed: float = 1.15
@export var shot_damage: float = 16.0

var _next_shot: Dictionary[int, float] = {}


func tick(run: Run, _delta: float) -> void:
	var sentry_card := run.upgrades.get_card(card.id)
	var effect := sentry_card.effects[0] as SentryEffect
	if effect == null:
		return
	var sentries := run.get_abilities(effect.scene)
	if sentries.is_empty():
		_next_shot.clear()
		return
	var count := sentries.size()
	for i: int in count:
		var sentry := sentries[i] as Sentry
		if sentry == null:
			continue
		var angle := run.elapsed * orbit_speed + TAU * float(i) / float(count)
		sentry.position = run.player.position + Vector2.from_angle(angle) * orbit_radius
		var id := sentry.get_instance_id()
		if run.elapsed < _next_shot.get(id, 0.0):
			continue
		_next_shot[id] = run.elapsed + maxf(effect.fire_interval, 0.12)
		var opposite := run.player.position * 2.0 - sentry.position
		var prey := run.horde.nearest(opposite, effect.range)
		if prey == null:
			continue
		run.hit(prey, shot_damage, opposite.direction_to(prey.position) * 30.0)
		run.fx.sparks(prey.position, Color("ffd27a"), 3)
