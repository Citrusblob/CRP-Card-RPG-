class_name EquipmentRules
extends Resource
## Limits for all worn pieces together, and what a sold piece is worth.

@export_group("Limits")
## Most seconds that equipment can take off the time between draws. Cards can take
## off more, down to min_draw_interval in the balance file.
@export var max_draw_time: float = 0.3
## Largest share of incoming damage that equipment can block.
@export_range(0.0, 0.9) var max_protection: float = 0.25

@export_group("Coins for a sold piece")
@export var common_price: int = 5
@export var rare_price: int = 12
@export var super_rare_price: int = 30
@export var mythic_price: int = 60


func sell_price(tier: Rarity.Tier) -> int:
	match tier:
		Rarity.Tier.COMMON: return common_price
		Rarity.Tier.RARE: return rare_price
		Rarity.Tier.SUPER_RARE: return super_rare_price
		_: return mythic_price


## Adds up the stats of several pieces and applies the limits.
func totals(items: Array[EquipmentItem]) -> Dictionary[EquipmentStat.Type, float]:
	var sums: Dictionary[EquipmentStat.Type, float] = {}
	for type: EquipmentStat.Type in EquipmentStat.TYPES:
		sums[type] = 0.0
		for item: EquipmentItem in items:
			sums[type] += item.stat(type)
	sums[EquipmentStat.Type.DRAW_TIME] = minf(sums[EquipmentStat.Type.DRAW_TIME], max_draw_time)
	sums[EquipmentStat.Type.PROTECTION] = minf(
			sums[EquipmentStat.Type.PROTECTION], max_protection)
	return sums
