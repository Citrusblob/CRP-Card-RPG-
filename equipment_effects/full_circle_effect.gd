class_name FullCircleEffect
extends EquipmentEffect
## A card that throws a fan throws in all directions instead, with more projectiles.

@export var card: CardData
@export var count_multiplier: float = 1.5
## Text on the changed card.
@export_multiline var card_description: String = ""


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var projectiles := effect.duplicate() as ProjectileEffect
		if projectiles != null:
			projectiles.count = roundi(projectiles.count * count_multiplier)
			# The last projectile would fly on top of the first one at 360 degrees.
			projectiles.spread_degrees = 360.0 * (projectiles.count - 1) / projectiles.count
		effects.append(projectiles if projectiles != null else effect)
	return cast_card.with_effects(effects, card_description)
