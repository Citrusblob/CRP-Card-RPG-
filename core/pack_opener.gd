class_name PackOpener
extends RefCounted
## Buys and opens booster packs.


## Pays for a pack and adds its cards to the profile. Returns the cards, or an
## empty array when the player cannot afford it.
static func buy(profile: PlayerProfile, pack: BoosterPack, library: CardLibrary,
		rng: RandomNumberGenerator) -> Array[CardData]:
	if not profile.spend(pack.price):
		return []
	var cards := roll(pack, library, rng)
	for card: CardData in cards:
		profile.add_card(card.id)
	profile.packs_opened += 1
	return cards


static func roll(pack: BoosterPack, library: CardLibrary,
		rng: RandomNumberGenerator) -> Array[CardData]:
	var cards: Array[CardData] = []
	for slot: int in pack.cards_per_pack:
		var pool := _pool_for(pack.odds_for_slot(slot).roll(rng), library)
		if not pool.is_empty():
			cards.append(pool[rng.randi_range(0, pool.size() - 1)])
	return cards


## Falls back to a lower rarity when no card has the rolled one.
static func _pool_for(tier: Rarity.Tier, library: CardLibrary) -> Array[CardData]:
	for lower: int in range(tier, -1, -1):
		var pool := library.with_rarity(lower as Rarity.Tier)
		if not pool.is_empty():
			return pool
	return library.all
