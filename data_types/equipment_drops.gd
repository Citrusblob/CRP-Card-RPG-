class_name EquipmentDrops
extends Resource
## How often an enemy drops an equipment piece, and how rare the piece is.

## Chance per kill. 1/1500 ≈ 0.0667%, 1 = always.
@export_range(0.0, 1.0, 0.0001) var chance: float = 0.00066667
@export var odds: PackOdds


## Returns null when nothing drops.
func roll(library: EquipmentLibrary, rng: RandomNumberGenerator) -> EquipmentItem:
	if rng.randf() >= chance:
		return null
	var pool := library.pool_for(odds.roll(rng))
	if pool.is_empty():
		return null
	return EquipmentItem.roll(pool[rng.randi_range(0, pool.size() - 1)], rng)
