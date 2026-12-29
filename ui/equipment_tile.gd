class_name EquipmentTile
extends Button
## An equipment piece as a framed icon.

## One style per rarity, in the order of Rarity.Tier.
@export var frame_styles: Array[StyleBox] = []

var item: EquipmentItem

@onready var _frame: Panel = %Frame
@onready var _icon: TextureRect = %Icon
@onready var _badge: Label = %Badge
@onready var _selection: Panel = %Selection


func show_item(new_item: EquipmentItem) -> void:
	item = new_item
	_icon.texture = item.data.icon
	_frame.add_theme_stylebox_override("panel", frame_styles[item.data.rarity])
	tooltip_text = "%s\n%s" % [item.data.display_name, "\n".join(item.describe_stats())]


func set_badge(badge: String) -> void:
	_badge.text = badge
	_badge.visible = not badge.is_empty()


func set_selected(selected: bool) -> void:
	_selection.visible = selected
