class_name PackOdds
extends Resource
## Relative rarity weights for one card slot. They do not have to add up to 100.

@export var common: float = 70.0
@export var rare: float = 22.0
@export var super_rare: float = 6.5
@export var mythic: float = 1.5


func weight(tier: Rarity.Tier) -> float:
	match tier:
		Rarity.Tier.COMMON: return common
		Rarity.Tier.RARE: return rare
		Rarity.Tier.SUPER_RARE: return super_rare
		_: return mythic


## Probability of a tier, from 0 to 1.
func chance(tier: Rarity.Tier) -> float:
	var total := common + rare + super_rare + mythic
	return weight(tier) / total if total > 0.0 else 0.0


func roll(rng: RandomNumberGenerator) -> Rarity.Tier:
	var value := rng.randf()
	for tier: Rarity.Tier in Rarity.TIERS:
		value -= chance(tier)
		if value < 0.0:
			return tier
	return Rarity.Tier.COMMON
