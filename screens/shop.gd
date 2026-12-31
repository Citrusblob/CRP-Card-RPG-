extends Control
## Sells booster packs and reveals their cards.

const FLIP_DELAY := 0.12
const REVEAL_SOUNDS: Dictionary[Rarity.Tier, StringName] = {
	Rarity.Tier.COMMON: &"reveal_common",
	Rarity.Tier.RARE: &"reveal_rare",
	Rarity.Tier.SUPER_RARE: &"reveal_super_rare",
	Rarity.Tier.MYTHIC: &"reveal_mythic",
}

@export var card_scene: PackedScene

var _is_opening: bool = false

@onready var _pack: BoosterPack = Game.booster_pack
@onready var _coin_label: Label = %CoinLabel
@onready var _pack_name: Label = %PackName
@onready var _pack_info: Label = %PackInfo
@onready var _pack_art: TextureRect = %PackArt
@onready var _buy_button: Button = %BuyButton
@onready var _odds_table: GridContainer = %OddsTable
@onready var _cards: HBoxContainer = %Cards
@onready var _message: Label = %Message
@onready var _deck_button: Button = %DeckButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_buy_button.pressed.connect(_open_pack)
	_deck_button.pressed.connect(Screens.go_to.bind(Screens.DECK_EDITOR))
	_back_button.pressed.connect(Screens.go_to.bind(Screens.MAIN_MENU))
	_pack_name.text = _pack.display_name
	_pack_info.text = "%d random cards" % _pack.cards_per_pack
	_fill_odds_table()
	for slot: int in _pack.cards_per_pack:
		_add_face_down_card()
	_refresh()
	_buy_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Screens.go_to(Screens.MAIN_MENU)


func _refresh() -> void:
	_coin_label.text = str(Game.profile.coins)
	var missing := _pack.price - Game.profile.coins
	_buy_button.disabled = _is_opening or missing > 0
	_buy_button.text = "Open pack for %d" % _pack.price
	if missing > 0 and not _is_opening:
		_buy_button.text = "%d more coins needed" % missing


func _open_pack() -> void:
	if _is_opening:
		return
	var owned_before := Game.profile.collection.duplicate()
	var opened := Game.buy_pack(_pack)
	if opened.is_empty():
		return
	_is_opening = true
	Sfx.play(&"pack_buy")
	Sfx.play(&"pack_open")
	_refresh()
	_message.text = ""
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()

	var views: Array[CardView] = []
	for card: CardData in opened:
		var view := _add_face_down_card()
		view.show_card(card)
		views.append(view)
	_pack_art.pivot_offset = _pack_art.size * 0.5
	var shake := create_tween()
	for angle: float in [5.0, -5.0, 4.0, -4.0, 0.0]:
		shake.tween_property(_pack_art, "rotation_degrees", angle, 0.05)
	await shake.finished

	var new_count := 0
	for view: CardView in views:
		Sfx.play(REVEAL_SOUNDS[view.card.rarity])
		await view.flip_up()
		view.highlight_pull()
		if not owned_before.has(view.card.id):
			view.set_badge("NEW")
			owned_before[view.card.id] = 1
			new_count += 1
		view.set_footer("You own %d" % Game.profile.owned(view.card.id))
		await get_tree().create_timer(FLIP_DELAY).timeout
	_message.text = "Added to your collection. %s" % (
			"%d new!" % new_count if new_count > 0 else "Duplicates are extra copies.")
	_is_opening = false
	_refresh()


func _add_face_down_card() -> CardView:
	var view := card_scene.instantiate() as CardView
	view.focus_mode = Control.FOCUS_NONE
	_cards.add_child(view)
	view.set_face_down(true)
	return view


func _fill_odds_table() -> void:
	var has_last := _pack.last_card_odds != null
	_add_cell("Rarity", Color.WHITE)
	_add_cell("Cards 1-%d" % (_pack.cards_per_pack - 1) if has_last else "Each card", Color.WHITE)
	_add_cell("Card %d" % _pack.cards_per_pack if has_last else "", Color.WHITE)
	for tier: Rarity.Tier in Rarity.TIERS:
		var color := Rarity.color(tier)
		_add_cell(Rarity.label(tier), color)
		_add_cell(_percent(_pack.odds.chance(tier)), color)
		_add_cell(_percent(_pack.last_card_odds.chance(tier)) if has_last else "", color)


func _add_cell(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_odds_table.add_child(label)


func _percent(chance: float) -> String:
	return "%s%%" % String.num(chance * 100.0, 1)
