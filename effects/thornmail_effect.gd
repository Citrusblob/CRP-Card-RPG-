class_name ThornmailEffect
extends CardEffect
## For a few seconds, a hit on the player hurts nearby enemies.

@export var scene: PackedScene
@export var damage: float = 14.0
@export var radius: float = 100.0
@export var duration: float = 5.0


func cast(run: Run, card: CardData) -> void:
	run.player.buffs.add(card.id, BuffTracker.Stat.THORNS, damage, duration, run.casting_echo)
	var mail := run.spawn(scene, run.player.position) as Thornmail
	mail.launch(self)
