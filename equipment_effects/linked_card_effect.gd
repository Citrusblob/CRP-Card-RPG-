class_name LinkedCardEffect
extends EquipmentEffect
## Casting one card also casts another one, with the upgrades it has in this run.
## The second card does not have to be in the deck. It is not drawn, so it uses no
## echo and does not change the draw pile.

@export var trigger: CardData
@export var casts: CardData
## Casts the second card on every nth cast of the trigger.
@export_range(1, 10) var every: int = 1

var _casts: int = 0


func on_cast(run: Run, card: CardData, _is_echo: bool) -> void:
	if card.id != trigger.id:
		return
	_casts += 1
	if _casts % every != 0:
		return
	var second := run.upgrades.get_card(casts.id)
	# The linked card is the damage source, not the equipment that cast it.
	run.push_card_damage(second)
	for effect: CardEffect in second.effects:
		effect.cast(run, second)
	run.pop_damage_source()
