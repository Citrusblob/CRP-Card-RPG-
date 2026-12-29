class_name DelayDrawEffect
extends CardEffect
## The price of a heavy card: the next timed draw comes later.

@export var seconds: float = 1.5


func cast(run: Run, _card: CardData) -> void:
	run.delay_next_draw(seconds)
