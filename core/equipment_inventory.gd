class_name EquipmentInventory
extends RefCounted
## The equipment a player owns and wears.

## Everything owned, worn pieces included, in the order it was found.
var items: Array[EquipmentItem] = []
var equipped: Dictionary[EquipmentData.Slot, EquipmentItem] = {}


func add(item: EquipmentItem) -> void:
	items.append(item)


func in_slot(slot: EquipmentData.Slot) -> EquipmentItem:
	return equipped.get(slot)


func is_equipped(item: EquipmentItem) -> bool:
	return equipped.get(item.data.slot) == item


## Replaces what is worn in the slot of the item.
func equip(item: EquipmentItem) -> bool:
	if not items.has(item):
		return false
	equipped[item.data.slot] = item
	return true


func unequip(slot: EquipmentData.Slot) -> bool:
	return equipped.erase(slot)


## Worn pieces cannot be removed.
func remove(item: EquipmentItem) -> bool:
	if not items.has(item) or is_equipped(item):
		return false
	items.erase(item)
	return true


func worn() -> Array[EquipmentItem]:
	var result: Array[EquipmentItem] = []
	for slot: EquipmentData.Slot in EquipmentData.SLOTS:
		if equipped.has(slot):
			result.append(equipped[slot])
	return result


## What would be worn after equipping the item.
func worn_with(item: EquipmentItem) -> Array[EquipmentItem]:
	var result := worn().filter(
			func(other: EquipmentItem) -> bool: return other.data.slot != item.data.slot)
	result.append(item)
	return result


func count_new() -> int:
	return items.reduce(func(sum: int, item: EquipmentItem) -> int:
		return sum + (1 if item.is_new else 0), 0)


## Looks up the data of loaded items and drops pieces that no longer exist.
func repair(library: EquipmentLibrary) -> void:
	items = items.filter(func(item: EquipmentItem) -> bool: return item.resolve(library))
	for slot: EquipmentData.Slot in equipped.keys():
		var item := equipped[slot]
		if not items.has(item):
			equipped.erase(slot)
		elif item.data.slot != slot:
			equipped.erase(slot)
			equipped[item.data.slot] = item


func to_array() -> Array:
	var saved := []
	for item: EquipmentItem in items:
		var entry := {"piece": item.piece_id, "rolls": item.rolls}
		if equipped.values().has(item):
			entry["equipped"] = equipped.find_key(item)
		if item.is_new:
			entry["new"] = true
		saved.append(entry)
	return saved


static func from_variant(value: Variant) -> EquipmentInventory:
	var inventory := EquipmentInventory.new()
	if not value is Array:
		return inventory
	for entry: Variant in value as Array:
		if not entry is Dictionary or not (entry as Dictionary).get("piece") is String:
			continue
		var saved: Dictionary = entry
		var item := EquipmentItem.new()
		item.piece_id = saved["piece"]
		item.is_new = saved.get("new") == true
		if saved.get("rolls") is Array:
			for roll: Variant in saved["rolls"]:
				item.rolls.append(clampi(roundi(roll), 0, 100) if roll is float or roll is int else 50)
		inventory.items.append(item)
		var slot: Variant = saved.get("equipped")
		if (slot is float or slot is int) and EquipmentData.SLOTS.has(int(slot)) \
				and not inventory.equipped.has(int(slot)):
			inventory.equipped[int(slot) as EquipmentData.Slot] = item
	return inventory
