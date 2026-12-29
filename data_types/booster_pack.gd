class_name BoosterPack
extends Resource
## A booster pack in the shop.

@export var display_name: String = ""
@export var price: int = 100
@export_range(1, 5) var cards_per_pack: int = 5
@export var odds: PackOdds
## Optional better odds for the last card of the pack.
@export var last_card_odds: PackOdds


func odds_for_slot(slot: int) -> PackOdds:
	if slot == cards_per_pack - 1 and last_card_odds != null:
		return last_card_odds
	return odds
