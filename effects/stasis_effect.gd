class_name StasisEffect
extends CardEffect
## Freezes the whole horde. Frozen enemies take more damage.

@export var duration: float = 3.0
## +0.5 = 50% more damage while frozen.
@export var bonus_damage: float = 0.3


func cast(run: Run, _card: CardData) -> void:
	run.horde.freeze(duration, bonus_damage, run.casting_echo)
