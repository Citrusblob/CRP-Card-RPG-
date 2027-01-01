class_name FetchPackEffect
extends EquipmentEffect
## While Spirit Wolves are alive, nearby coins and gems drift to the pack.
## A pickup that reaches a wolf is collected, and the wolf bites the nearest enemy.

## A card with a SummonEffect.
@export var card: CardData
@export var fetch_radius: float = 170.0
@export var fetch_speed: float = 280.0
@export var collect_radius: float = 22.0
@export var bite_range: float = 260.0


func tick(run: Run, delta: float) -> void:
	var wolves := run.get_abilities((card.effects[0] as SummonEffect).scene)
	if wolves.is_empty():
		return
	var bite := (run.upgrades.get_card(card.id).effects[0] as SummonEffect).damage
	for wolf: Ability in wolves:
		run.coin_field.drift_toward(wolf.position, fetch_radius, fetch_speed, delta)
		run.gem_field.drift_toward(wolf.position, fetch_radius, fetch_speed, delta)
		var taken := run.coin_field.collect_within(wolf.position, collect_radius)
		taken += run.gem_field.collect_within(wolf.position, collect_radius)
		if taken <= 0:
			continue
		var prey := run.horde.nearest(wolf.position, bite_range)
		if prey == null:
			continue
		run.hit(prey, bite * float(taken), wolf.position.direction_to(prey.position) * 40.0)
		run.fx.sparks(prey.position, Color("a9ecff"), 4)
