class_name ShieldEffect
extends CardEffect
## Adds a shield that absorbs damage before HP.

@export var amount: float = 25.0
@export var duration: float = 8.0


func cast(run: Run, _card: CardData) -> void:
	run.player.vitals.add_shield(amount, duration)
