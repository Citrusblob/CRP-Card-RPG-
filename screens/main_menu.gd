extends Control
## Start screen.

const FAN_ANGLE := 9.0
const FAN_STEP := 58.0

@export var card_scene: PackedScene

@onready var _start_button: Button = %StartButton
@onready var _deck_button: Button = %DeckButton
@onready var _equipment_button: Button = %EquipmentButton
@onready var _shop_button: Button = %ShopButton
@onready var _quit_button: Button = %QuitButton
@onready var _coin_label: Label = %CoinLabel
@onready var _stats_label: Label = %StatsLabel
@onready var _fan: Control = %CardFan


func _ready() -> void:
	_start_button.pressed.connect(Screens.go_to.bind(Screens.RUN))
	_deck_button.pressed.connect(Screens.go_to.bind(Screens.DECK_EDITOR))
	_equipment_button.pressed.connect(Screens.go_to.bind(Screens.EQUIPMENT))
	_shop_button.pressed.connect(Screens.go_to.bind(Screens.SHOP))
	_quit_button.pressed.connect(get_tree().quit)
	var profile := Game.profile
	_coin_label.text = str(profile.coins)
	_deck_button.text = "Deck (%d cards)" % DeckBuilder.total(profile.deck)
	var new_pieces := profile.equipment.count_new()
	if new_pieces > 0:
		_equipment_button.text = "Equipment (%d new)" % new_pieces
	_stats_label.text = "Best time %s   |   Runs %d   |   Kills %d" % [
			RunSummary.format_time(profile.best_time), profile.runs_played, profile.total_kills]
	_show_fan()
	_start_button.grab_focus()


## Shows the rarest cards of the deck, fanned out like a hand.
func _show_fan() -> void:
	var shown := Game.cards.all.filter(
			func(card: CardData) -> bool: return Game.profile.deck.has(card.id))
	shown = shown.slice(maxi(shown.size() - 5, 0))
	for i: int in shown.size():
		var view := card_scene.instantiate() as CardView
		_fan.add_child(view)
		view.show_card(shown[i])
		view.focus_mode = Control.FOCUS_NONE
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var from_middle := i - (shown.size() - 1) * 0.5
		view.pivot_offset = Vector2(view.custom_minimum_size.x * 0.5, 420.0)
		view.rotation_degrees = from_middle * FAN_ANGLE
		view.position = Vector2(from_middle * FAN_STEP, 0.0)
