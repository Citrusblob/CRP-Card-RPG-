class_name EquipmentInfo
extends HBoxContainer
## An equipment piece with its name and stats, for the run and the results screen.

@onready var _tile: EquipmentTile = %Tile
@onready var _name: Label = %PieceName
@onready var _kind: Label = %Kind
@onready var _stats: Label = %Stats


func show_item(item: EquipmentItem) -> void:
	_tile.show_item(item)
	_name.text = item.data.display_name
	_name.modulate = Rarity.color(item.data.rarity)
	_kind.text = "%s, %s" % [EquipmentData.slot_label(item.data.slot),
			Rarity.label(item.data.rarity).to_lower()]
	_stats.text = "\n".join(item.describe_stats())
