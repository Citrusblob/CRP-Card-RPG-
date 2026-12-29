class_name UpgradeChoice
extends Button
## One card on the level-up screen, with what the upgrade changes.

@onready var _key: Label = %Key
@onready var _card_view: CardView = %CardView
@onready var _level: Label = %UpgradeLevel
@onready var _changes: Label = %Changes


func show_choice(number: int, card: CardData, level: int) -> void:
	_key.text = str(number)
	_card_view.show_card(card.upgraded(level))
	_level.text = "Upgrade %d → %d of %d" % [level, level + 1, card.upgrade_limit()]
	_changes.text = "\n".join(card.describe_upgrade(level, level + 1))
