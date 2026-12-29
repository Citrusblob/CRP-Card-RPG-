class_name HealEffect
extends CardEffect
## Restores HP at once.

@export var amount: float = 15.0


func cast(run: Run, _card: CardData) -> void:
	run.player.heal(amount)
	run.pulse(run.player.position, 60.0, Color("7dff9b"))
