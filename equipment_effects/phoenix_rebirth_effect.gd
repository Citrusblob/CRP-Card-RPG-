class_name PhoenixRebirthEffect
extends EquipmentEffect
## Phoenix Soul revives at full HP for longer, and the rebirth itself burns
## everything nearby. The extra blast belongs to this piece.

@export var card: CardData
@export var revive_hp: float = 1.0
@export var window_multiplier: float = 1.5
@export var blast_damage: float = 80.0
@export var blast_radius: float = 220.0

var _blast: bool = false


func change_card(_run: Run, cast_card: CardData, _is_echo: bool) -> CardData:
	if cast_card.id != card.id:
		return cast_card
	var effects: Array[CardEffect] = []
	for effect: CardEffect in cast_card.effects:
		var buff := effect.duplicate() as BuffEffect
		if buff != null and buff.stat == BuffTracker.Stat.REVIVE:
			buff.amount = revive_hp
			buff.duration *= window_multiplier
			effects.append(buff)
		else:
			effects.append(effect)
	return cast_card.with_effects(effects)


## Called while the player is dying, so the blast waits until tick().
func on_revive(_run: Run) -> void:
	_blast = true


func tick(run: Run, _delta: float) -> void:
	if not _blast:
		return
	_blast = false
	run.explode(run.player.position, blast_radius, blast_damage, Color("ff8a3d"))
