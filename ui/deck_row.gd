class_name DeckRow
extends Button
## One line in the deck list: icon, name and number of copies.

@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %CardName
@onready var _count: Label = %Count


func show_entry(card: CardData, count: int) -> void:
	_icon.texture = card.icon
	_name.text = card.display_name
	_name.modulate = Rarity.color(card.rarity)
	_count.text = "x%d" % count
