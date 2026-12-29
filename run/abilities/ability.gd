@abstract
class_name Ability
extends Node2D
## Base for everything a card (or an enemy) puts into the arena. Run reuses
## instances, so launch() in each subclass has to reset all of its state.

var run: Run


## Advances one step. Return false when the ability is over.
@abstract func tick(delta: float) -> bool
