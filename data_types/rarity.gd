class_name Rarity
extends RefCounted
## The four card rarities, with their display names and colours.

enum Tier { COMMON, RARE, SUPER_RARE, MYTHIC }

const TIERS: Array[Tier] = [Tier.COMMON, Tier.RARE, Tier.SUPER_RARE, Tier.MYTHIC]

const _LABELS: Dictionary[Tier, String] = {
	Tier.COMMON: "Common",
	Tier.RARE: "Rare",
	Tier.SUPER_RARE: "Super Rare",
	Tier.MYTHIC: "Mythic",
}

const _COLORS: Dictionary[Tier, Color] = {
	Tier.COMMON: Color("b4bfca"),
	Tier.RARE: Color("4fb0ff"),
	Tier.SUPER_RARE: Color("d47bff"),
	Tier.MYTHIC: Color("ff9440"),
}


static func label(tier: Tier) -> String:
	return _LABELS[tier]


static func color(tier: Tier) -> Color:
	return _COLORS[tier]
