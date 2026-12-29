class_name MeteorImpactEffect
extends EquipmentEffect
## Impacts of other cards call down meteors, with the upgrades the meteor card has.

## A card with a MeteorEffect.
@export var meteor_card: CardData
## Chance per explosion of a bolt.
@export_range(0.0, 1.0) var bolt_chance: float = 0.05
## Meteors around the impact of a rock that falls on groups, like Boulder.
@export var boulder_meteors: int = 2
@export var scatter_radius: float = 150.0


func on_impact(run: Run, effect: CardEffect, at: Vector2) -> void:
	if effect is ProjectileEffect:
		if run.rng.randf() < bolt_chance:
			_call_meteor(run, at, 0.0)
	elif effect is MeteorEffect and (effect as MeteorEffect).aim_at_groups:
		var start_angle := run.rng.randf() * TAU
		for i: int in boulder_meteors:
			var offset := Vector2.from_angle(start_angle + TAU * i / boulder_meteors)
			_call_meteor(run, at + offset * scatter_radius, i * 0.15)


func _call_meteor(run: Run, at: Vector2, delay: float) -> void:
	var effect := run.upgrades.get_card(meteor_card.id).effects[0] as MeteorEffect
	(run.spawn(effect.scene, at) as Meteor).launch(effect, delay)
