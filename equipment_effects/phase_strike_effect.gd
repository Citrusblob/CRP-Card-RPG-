class_name PhaseStrikeEffect
extends EquipmentEffect
## While the player cannot be hurt because of a card, touching enemies hurts them.

## Gives the phase buff. Its upgrades raise the damage.
@export var card: CardData
@export var damage: float = 40.0
@export var damage_per_upgrade: float = 20.0
@export var radius: float = 46.0
## Seconds until the same enemy can be hit again.
@export var rehit_time: float = 0.5

## Run time at which an enemy can be hit again.
var _next_hit: Dictionary[int, float] = {}


func tick(run: Run, _delta: float) -> void:
	if run.player.buffs.total(BuffTracker.Stat.PHASE) <= 0.0:
		_next_hit.clear()
		return
	var amount := damage + damage_per_upgrade * run.upgrades.level(card.id)
	run.fx.sparks(run.player.position, Color("6ff0ff"), 2)
	for enemy: Enemy in run.horde.in_radius(run.player.position, radius):
		if run.elapsed < _next_hit.get(enemy.serial, 0.0):
			continue
		_next_hit[enemy.serial] = run.elapsed + rehit_time
		run.hit(enemy, amount, (enemy.position - run.player.position).normalized() * 90.0)
		run.fx.sparks(enemy.position, Color("6ff0ff"), 5)
