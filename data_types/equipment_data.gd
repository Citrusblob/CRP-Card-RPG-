class_name EquipmentData
extends Resource
## A kind of equipment. Every .tres of this type in res://data/equipment/ can drop.
## A found piece is an EquipmentItem: this data plus its own stat rolls.

enum Slot { HELM, CHEST, GLOVES, PANTS, BOOTS }

const SLOTS: Array[Slot] = [Slot.HELM, Slot.CHEST, Slot.GLOVES, Slot.PANTS, Slot.BOOTS]

const _SLOT_LABELS: Dictionary[Slot, String] = {
	Slot.HELM: "Helm",
	Slot.CHEST: "Chest",
	Slot.GLOVES: "Gloves",
	Slot.PANTS: "Pants",
	Slot.BOOTS: "Boots",
}

## Unique and permanent: saves refer to pieces by this id.
@export var id: String = ""
@export var display_name: String = ""
@export var slot: Slot = Slot.HELM
@export var rarity: Rarity.Tier = Rarity.Tier.COMMON
@export var icon: Texture2D
@export var stats: Array[EquipmentStat] = []
## Super rare and mythic pieces have one.
@export var effect: EquipmentEffect


static func slot_label(which: Slot) -> String:
	return _SLOT_LABELS[which]


## Returns a list of authoring mistakes. Empty when the piece is usable.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty():
		problems.append("id is empty")
	if display_name.is_empty():
		problems.append("display_name is empty")
	if icon == null:
		problems.append("icon is not set")
	if stats.is_empty() or stats.has(null):
		problems.append("stats is empty or has an empty slot")
	if effect != null and effect.get_description().is_empty():
		problems.append("effect has no description")
	if effect != null and effect.get_description().contains("{"):
		problems.append("effect description has an unknown {placeholder}")
	return problems
