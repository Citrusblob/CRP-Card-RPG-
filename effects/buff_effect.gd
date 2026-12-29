class_name BuffEffect
extends CardEffect
## Gives the player a timed buff. Casting the card again refreshes it. An echo
## stacks, so both copies count while they overlap.

@export var stat: BuffTracker.Stat = BuffTracker.Stat.DAMAGE
## A share: 0.5 means 50%.
@export var amount: float = 0.5
@export var duration: float = 8.0


func cast(run: Run, card: CardData) -> void:
	run.player.buffs.add(card.id, stat, amount, duration, run.casting_echo)
