extends Control
## Shows the five slots and everything found. Pieces are worn, compared and sold here.

const BETTER := Color("7dff9b")
const WORSE := Color("ff7a6b")
const MUTED := Color("a9b4c2")
const ALL_SLOTS := -1

@export var tile_scene: PackedScene
@export var row_scene: PackedScene

var _selected: EquipmentItem
var _filter: int = ALL_SLOTS
## Rare finds need a second click to be sold.
var _sale_to_confirm: EquipmentItem
var _rows: Dictionary[EquipmentData.Slot, EquipmentSlotRow] = {}
var _filter_buttons: Dictionary[int, Button] = {}
var _tiles: Array[EquipmentTile] = []

@onready var _coin_label: Label = %CoinLabel
@onready var _message: Label = %Message
@onready var _back_button: Button = %BackButton
@onready var _slots: VBoxContainer = %Slots
@onready var _totals: GridContainer = %Totals
@onready var _filters: HBoxContainer = %Filters
@onready var _grid: HFlowContainer = %Grid
@onready var _empty: Label = %Empty
@onready var _details: Control = %Details
@onready var _nothing_selected: Label = %NothingSelected
@onready var _detail_tile: EquipmentTile = %DetailTile
@onready var _detail_name: Label = %DetailName
@onready var _detail_kind: Label = %DetailKind
@onready var _compare_title: Label = %CompareTitle
@onready var _comparison: GridContainer = %Comparison
@onready var _effect_title: Label = %EffectTitle
@onready var _effect: Label = %Effect
@onready var _worn_effect: Label = %WornEffect
@onready var _equip_button: Button = %EquipButton
@onready var _sell_button: Button = %SellButton


func _ready() -> void:
	_back_button.pressed.connect(Screens.go_to.bind(Screens.MAIN_MENU))
	_equip_button.pressed.connect(_toggle_equip)
	_sell_button.pressed.connect(_sell)
	for slot: EquipmentData.Slot in EquipmentData.SLOTS:
		var row := row_scene.instantiate() as EquipmentSlotRow
		_slots.add_child(row)
		row.pressed.connect(_select_worn.bind(slot))
		_rows[slot] = row
	_add_filter(ALL_SLOTS, "All")
	for slot: EquipmentData.Slot in EquipmentData.SLOTS:
		_add_filter(slot, EquipmentData.slot_label(slot))
	_message.text = "Changes count from the next run."
	_refresh()
	_back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Screens.go_to(Screens.MAIN_MENU)


func _add_filter(slot: int, text: String) -> void:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(_set_filter.bind(slot))
	_filters.add_child(button)
	_filter_buttons[slot] = button


func _set_filter(slot: int) -> void:
	_filter = slot
	_refresh()


func _select_worn(slot: EquipmentData.Slot) -> void:
	_select(Game.profile.equipment.in_slot(slot))


func _select(item: EquipmentItem) -> void:
	_selected = item
	_sale_to_confirm = null
	Game.mark_seen(item)
	_refresh_state()


func _toggle_equip() -> void:
	var item := _selected
	if Game.profile.equipment.is_equipped(item):
		Game.unequip(item.data.slot)
		_message.text = "%s taken off." % item.data.display_name
	else:
		Game.equip(item)
		Sfx.play(&"upgrade_choose")
		_message.text = "%s equipped." % item.data.display_name
	_sale_to_confirm = null
	_refresh_state()


func _sell() -> void:
	var item := _selected
	if item.data.rarity >= Rarity.Tier.SUPER_RARE and _sale_to_confirm != item:
		_sale_to_confirm = item
		_refresh_details()
		return
	var price := Game.sell_equipment(item)
	Sfx.play(&"coin")
	_message.text = "%s sold for %d coins." % [item.data.display_name, price]
	_selected = null
	_sale_to_confirm = null
	_refresh()
	_back_button.grab_focus()


func _refresh() -> void:
	for slot: int in _filter_buttons:
		_filter_buttons[slot].set_pressed_no_signal(slot == _filter)
	for tile: EquipmentTile in _tiles:
		_grid.remove_child(tile)
		tile.queue_free()
	_tiles.clear()
	var shown := Game.profile.equipment.items.filter(func(item: EquipmentItem) -> bool:
		return _filter == ALL_SLOTS or item.data.slot == _filter)
	shown.sort_custom(_sort_items)
	for item: EquipmentItem in shown:
		var tile := tile_scene.instantiate() as EquipmentTile
		_grid.add_child(tile)
		tile.show_item(item)
		tile.pressed.connect(_select.bind(item))
		_tiles.append(tile)
	_empty.visible = shown.is_empty()
	(%Scroll as Control).visible = not shown.is_empty()
	_empty.text = "Nothing found for this slot yet." if not Game.profile.equipment.items.is_empty() \
			else "No equipment yet.\nEvery boss drops a piece. Walk over it to pick it up."
	_refresh_state()


## Everything except the list of tiles, which only changes with the inventory.
func _refresh_state() -> void:
	var inventory := Game.profile.equipment
	_coin_label.text = str(Game.profile.coins)
	for slot: EquipmentData.Slot in _rows:
		_rows[slot].show_slot(slot, inventory.in_slot(slot))
	for tile: EquipmentTile in _tiles:
		var is_worn := inventory.is_equipped(tile.item)
		tile.set_badge("WORN" if is_worn else "NEW" if tile.item.is_new else "")
		tile.set_selected(tile.item == _selected)
	_refresh_totals()
	_refresh_details()


func _refresh_totals() -> void:
	_clear(_totals)
	var inventory := Game.profile.equipment
	var now := Game.equipment_rules.totals(inventory.worn())
	var after := now
	if _selected != null:
		after = Game.equipment_rules.totals(inventory.worn_with(_selected))
	for type: EquipmentStat.Type in EquipmentStat.TYPES:
		_add_cell(_totals, _player_stat_label(type), Color.WHITE, true)
		_add_cell(_totals, _player_stat(type, now[type]), Color.WHITE)
		if is_equal_approx(now[type], after[type]):
			_add_cell(_totals, "", Color.WHITE)
		else:
			_add_cell(_totals, "→ " + _player_stat(type, after[type]),
					BETTER if after[type] > now[type] else WORSE)


func _refresh_details() -> void:
	_details.visible = _selected != null
	_nothing_selected.visible = _selected == null
	if _selected == null:
		return
	var data := _selected.data
	var inventory := Game.profile.equipment
	var worn := inventory.in_slot(data.slot)
	var is_worn := worn == _selected
	_detail_tile.show_item(_selected)
	_detail_name.text = data.display_name
	_detail_name.modulate = Rarity.color(data.rarity)
	_detail_kind.text = "%s, %s, rolled %d%%" % [EquipmentData.slot_label(data.slot),
			Rarity.label(data.rarity).to_lower(), _selected.quality()]
	if is_worn:
		_compare_title.text = "You wear this piece."
	else:
		_compare_title.text = "Compared with %s" % worn.data.display_name if worn != null \
				else "You wear no %s." % EquipmentData.slot_label(data.slot).to_lower()
	_show_comparison(null if is_worn else worn)
	_effect_title.visible = data.effect != null
	_effect.visible = data.effect != null
	if data.effect != null:
		_effect.text = data.effect.get_description()
	_worn_effect.visible = not is_worn and worn != null and worn.data.effect != null
	if _worn_effect.visible:
		_worn_effect.text = "You would lose: " + worn.data.effect.get_description()
	_equip_button.text = "Take off" if is_worn else "Equip"
	_sell_button.disabled = is_worn
	var price := Game.equipment_rules.sell_price(data.rarity)
	if is_worn:
		_sell_button.text = "Take it off to sell it"
	elif _sale_to_confirm == _selected:
		_sell_button.text = "Click again to sell for %d" % price
	else:
		_sell_button.text = "Sell for %d coins" % price


func _show_comparison(worn: EquipmentItem) -> void:
	_clear(_comparison)
	for type: EquipmentStat.Type in EquipmentStat.TYPES:
		var value := _selected.stat(type)
		var other := worn.stat(type) if worn != null else 0.0
		if is_zero_approx(value) and is_zero_approx(other):
			continue
		_add_cell(_comparison, EquipmentStat.title(type), Color.WHITE, true)
		_add_cell(_comparison, EquipmentStat.format_bonus(type, value)
				if not is_zero_approx(value) else "none", Color.WHITE)
		if worn == null:
			_add_cell(_comparison, "", Color.WHITE)
		elif is_equal_approx(value, other):
			_add_cell(_comparison, "same", MUTED)
		else:
			_add_cell(_comparison, "%s %s" % ["better by" if value > other else "worse by",
					EquipmentStat.format_value(type, absf(value - other))],
					BETTER if value > other else WORSE)


## The number of the player at the start of a run, with the bonus included.
func _player_stat(type: EquipmentStat.Type, bonus: float) -> String:
	match type:
		EquipmentStat.Type.MAX_HP:
			return EquipmentStat.format_value(type, Game.balance.max_hp + bonus)
		EquipmentStat.Type.DRAW_TIME:
			return EquipmentStat.format_value(type,
					maxf(Game.balance.draw_interval - bonus, Game.balance.min_draw_interval))
		EquipmentStat.Type.PROTECTION:
			return EquipmentStat.format_value(type, 1.0 - bonus)
	return EquipmentStat.format_value(type, 1.0 + bonus)


func _player_stat_label(type: EquipmentStat.Type) -> String:
	return "Time between draws" if type == EquipmentStat.Type.DRAW_TIME \
			else EquipmentStat.title(type)


func _add_cell(grid: GridContainer, text: String, color: Color, expand: bool = false) -> void:
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.add_theme_font_size_override("font_size", 14)
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(label)


func _clear(container: Container) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


## The rarest first, then by slot, then the best roll.
static func _sort_items(a: EquipmentItem, b: EquipmentItem) -> bool:
	if a.data.rarity != b.data.rarity:
		return a.data.rarity > b.data.rarity
	if a.data.slot != b.data.slot:
		return a.data.slot < b.data.slot
	if a.piece_id != b.piece_id:
		return a.piece_id < b.piece_id
	return a.quality() > b.quality()
