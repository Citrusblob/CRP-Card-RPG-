class_name SacrificeEffect
extends CardEffect
## Trades maximum HP for faster draws until the run ends. Both have a floor in the
## balance file, so this can never kill the player.

## Seconds taken off every draw.
@export var seconds_saved: float = 0.1
@export var max_hp_cost: float = 20.0


func cast(run: Run, _card: CardData) -> void:
	run.player.lose_max_hp(max_hp_cost)
	run.speed_up_draws(seconds_saved)
	run.pulse(run.player.position, 100.0, Color("ff5a6e"))
