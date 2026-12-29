class_name ToxicMinesEffect
extends EquipmentEffect
## Exploding mines leave a small cloud, with the upgrades the cloud card has.

## A card with a CloudEffect.
@export var cloud_card: CardData
## Share of the radius of the normal cloud.
@export var size: float = 0.6
@export var seconds: float = 3.0


func on_impact(run: Run, effect: CardEffect, at: Vector2) -> void:
	if not effect is MineEffect:
		return
	var cloud := run.upgrades.get_card(cloud_card.id).effects[0].duplicate() as CloudEffect
	cloud.radius *= size
	cloud.duration = seconds
	(run.spawn(cloud.scene, at) as PoisonCloud).launch(cloud)
