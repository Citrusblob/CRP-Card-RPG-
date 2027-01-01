class_name EchoEffect
extends CardEffect
## The next cards are cast twice. Does not apply to other echo cards.

@export var count: int = 1


func cast(run: Run, _card: CardData) -> void:
	run.echo_charges += count
	run.pulse(run.player.position, 80.0, Color("ff8df0"))
