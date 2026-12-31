@abstract
class_name Ability
extends Node2D
## Base for everything a card (or an enemy) puts into the arena. Run reuses
## instances, so launch() in each subclass has to reset all of its state.

var run: Run
## Who gets credit for damage this ability deals. Empty = not tracked.
var damage_id: String = ""
var damage_name: String = ""
var damage_kind: DamageTracker.Kind = DamageTracker.Kind.CARD
var damage_icon: Texture2D


func remember_damage_source(id: String, display_name: String, kind: DamageTracker.Kind,
		icon: Texture2D) -> void:
	damage_id = id
	damage_name = display_name
	damage_kind = kind
	damage_icon = icon


func clear_damage_source() -> void:
	damage_id = ""
	damage_name = ""
	damage_kind = DamageTracker.Kind.CARD
	damage_icon = null


## Advances one step. Return false when the ability is over.
@abstract func tick(delta: float) -> bool
