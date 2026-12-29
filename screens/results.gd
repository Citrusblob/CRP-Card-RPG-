extends Control
## Shows the last run. Its coins were already banked when the run ended.

@onready var _time_label: Label = %TimeLabel
@onready var _best_label: Label = %BestLabel
@onready var _kill_label: Label = %KillLabel
@onready var _earned_label: Label = %EarnedLabel
@onready var _total_label: Label = %TotalLabel
@onready var _again_button: Button = %AgainButton
@onready var _shop_button: Button = %ShopButton
@onready var _deck_button: Button = %DeckButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	_again_button.pressed.connect(Screens.go_to.bind(Screens.RUN))
	_shop_button.pressed.connect(Screens.go_to.bind(Screens.SHOP))
	_deck_button.pressed.connect(Screens.go_to.bind(Screens.DECK_EDITOR))
	_menu_button.pressed.connect(Screens.go_to.bind(Screens.MAIN_MENU))
	var summary := Game.last_run if Game.last_run != null else RunSummary.new()
	_time_label.text = RunSummary.format_time(summary.time)
	_best_label.text = "New best time!" if summary.is_best_time \
			else "Best %s" % RunSummary.format_time(Game.profile.best_time)
	_kill_label.text = str(summary.kills)
	_earned_label.text = "+%d" % summary.coins
	_again_button.grab_focus()
	Sfx.play(&"results_record" if summary.is_best_time else &"results")
	var before := Game.profile.coins - summary.coins
	create_tween().tween_method(_show_total, before, Game.profile.coins, 0.8).set_delay(0.3)
	_show_total(before)


func _show_total(amount: int) -> void:
	_total_label.text = str(amount)
