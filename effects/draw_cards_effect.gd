class_name DrawCardsEffect
extends CardEffect
## Draws and plays cards at once, without waiting for the timer. The balance file
## limits how many cards can be drawn this way between two timed draws.

@export var count: int = 1


func cast(run: Run, _card: CardData) -> void:
	run.pulse(run.player.position, 95.0, Color("b79bff"))
	for i: int in count:
		run.draw_instantly()
