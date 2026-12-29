class_name HealEffect
extends CardEffect
## Restores HP at once.

@export var amount: float = 15.0


func cast(run: Run, _card: CardData) -> void:
	run.player.heal(amount)
	run.fx.sparks(run.player.position, Color("7dff9b"), 14)
