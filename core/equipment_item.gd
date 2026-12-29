class_name EquipmentItem
extends RefCounted
## One found equipment piece: which kind it is, and how well each stat rolled.

var piece_id: String = ""
## Null until EquipmentInventory.repair() has looked it up.
var data: EquipmentData
## Per stat of the data, from 0 (worst) to 100 (best). Saved instead of the values,
## so changed ranges also apply to pieces that were already found.
var rolls: Array[int] = []
## The player has not looked at it yet.
var is_new: bool = true


static func roll(piece: EquipmentData, rng: RandomNumberGenerator) -> EquipmentItem:
	var item := EquipmentItem.new()
	item.piece_id = piece.id
	item.data = piece
	for stat: EquipmentStat in piece.stats:
		item.rolls.append(rng.randi_range(0, 100))
	return item


func stat(type: EquipmentStat.Type) -> float:
	var sum := 0.0
	for i: int in data.stats.size():
		if data.stats[i].type == type:
			sum += data.stats[i].value_at(rolls[i])
	return sum


## For example "+8 max HP", one line per stat.
func describe_stats() -> PackedStringArray:
	var lines := PackedStringArray()
	for i: int in data.stats.size():
		lines.append(EquipmentStat.describe(data.stats[i].type, data.stats[i].value_at(rolls[i])))
	return lines


## Average of the rolls, from 0 to 100.
func quality() -> int:
	var sum := 0
	for value: int in rolls:
		sum += value
	return roundi(float(sum) / rolls.size()) if not rolls.is_empty() else 0


## Connects a loaded item with its data. Returns false when the piece is gone.
func resolve(library: EquipmentLibrary) -> bool:
	data = library.get_piece(piece_id)
	if data == null:
		return false
	# The piece may have more or fewer stats than when it was found.
	while rolls.size() < data.stats.size():
		rolls.append(50)
	rolls.resize(data.stats.size())
	return true
