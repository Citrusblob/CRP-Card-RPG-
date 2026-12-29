extends Control
## Edits the deck. Changes are kept when the player saves a valid deck.

@export var card_scene: PackedScene
@export var row_scene: PackedScene

var _builder: DeckBuilder
var _views: Array[CardView] = []

@onready var _grid: GridContainer = %CardGrid
@onready var _rows: VBoxContainer = %DeckRows
@onready var _count_label: Label = %CountLabel
@onready var _rules_label: Label = %RulesLabel
@onready var _message: Label = %Message
@onready var _save_button: Button = %SaveButton
@onready var _reset_button: Button = %ResetButton
@onready var _back_button: Button = %BackButton
@onready var _leave_dialog: Control = %LeaveDialog
@onready var _stay_button: Button = %StayButton
@onready var _discard_button: Button = %DiscardButton


func _ready() -> void:
	var rules := Game.deck_rules
	_rules_label.text = "%d to %d cards, up to %d copies of each" % [
			rules.min_size, rules.max_size, rules.max_copies]
	_save_button.pressed.connect(_save)
	_reset_button.pressed.connect(_reset)
	_back_button.pressed.connect(_leave)
	_stay_button.pressed.connect(_leave_dialog.hide)
	_discard_button.pressed.connect(Screens.go_to.bind(Screens.MAIN_MENU))
	for card: CardData in Game.cards.all:
		var view := card_scene.instantiate() as CardView
		_grid.add_child(view)
		view.show_card(card)
		view.pressed.connect(_add.bind(view))
		_views.append(view)
	_reset()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _leave_dialog.visible:
		_leave_dialog.hide()
	else:
		_leave()


func _add(view: CardView) -> void:
	match _builder.add(view.card.id):
		DeckBuilder.AddCheck.OK:
			view.pop()
			_message.text = ""
		DeckBuilder.AddCheck.NOT_OWNED:
			_message.text = "You do not own %s yet. Find it in booster packs." % view.card.display_name
		DeckBuilder.AddCheck.NO_MORE_COPIES:
			_message.text = "All your copies of %s are in the deck." % view.card.display_name
		DeckBuilder.AddCheck.COPY_LIMIT:
			_message.text = "A deck can hold %d copies of a card." % Game.deck_rules.max_copies
		DeckBuilder.AddCheck.DECK_FULL:
			_message.text = "The deck is full. Remove a card first."
	_refresh()


func _remove(id: String) -> void:
	_builder.remove(id)
	_message.text = ""
	_refresh()


func _save() -> void:
	Game.set_deck(_builder.counts)
	_message.text = "Deck saved."
	_refresh()


func _reset() -> void:
	_builder = DeckBuilder.new(Game.deck_rules, Game.profile.collection, Game.profile.deck)
	_message.text = "Click a card to add it. Click it in the deck to remove it."
	_refresh()


func _leave() -> void:
	if _has_changes():
		_leave_dialog.show()
		_stay_button.grab_focus()
	else:
		Screens.go_to(Screens.MAIN_MENU)


func _has_changes() -> bool:
	return _builder.counts != Game.profile.deck


func _refresh() -> void:
	for view: CardView in _views:
		var owned := Game.profile.owned(view.card.id)
		view.set_footer("In deck %d / %d owned" % [_builder.count(view.card.id), owned]
				if owned > 0 else "Not owned")
		view.set_dimmed(owned == 0)
	_refresh_rows()
	_count_label.text = "%d / %d" % [_builder.size(), Game.deck_rules.max_size]
	_count_label.modulate = Color.WHITE if _builder.is_valid() else Color("ff7a6b")
	_save_button.disabled = not _builder.is_valid() or not _has_changes()
	_reset_button.disabled = not _has_changes()
	if _builder.size() < Game.deck_rules.min_size:
		_message.text = "Add %d more to reach the minimum of %d cards." % [
				Game.deck_rules.min_size - _builder.size(), Game.deck_rules.min_size]


func _refresh_rows() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for card: CardData in Game.cards.all:
		if _builder.count(card.id) == 0:
			continue
		var row := row_scene.instantiate() as DeckRow
		_rows.add_child(row)
		row.show_entry(card, _builder.count(card.id))
		row.pressed.connect(_remove.bind(card.id))
