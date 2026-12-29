class_name EchoEffect
extends CardEffect
## The next cards are cast twice. Does not apply to other echo cards.

@export var count: int = 3


func cast(run: Run, _card: CardData) -> void:
	run.echo_charges += count
	run.fx.sparks(run.player.position, Color("ff8df0"), 18)
