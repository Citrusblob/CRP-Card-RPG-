class_name EquipmentSlotRow
extends Button
## One worn slot on the equipment screen.

@onready var _tile: EquipmentTile = %Tile
@onready var _name: Label = %PieceName
@onready var _stats: Label = %Stats


func show_slot(slot: EquipmentData.Slot, item: EquipmentItem) -> void:
	_tile.visible = item != null
	disabled = item == null
	if item == null:
		_name.text = EquipmentData.slot_label(slot)
		_name.modulate = Color("6c7787")
		_stats.text = "Nothing worn"
		return
	_tile.show_item(item)
	_name.text = item.data.display_name
	_name.modulate = Rarity.color(item.data.rarity)
	_stats.text = ", ".join(item.describe_stats())
