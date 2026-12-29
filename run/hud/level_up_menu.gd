class_name LevelUpMenu
extends Control
## Offers card upgrades after a level-up. The run stands still while it is open.

@export var choice_scene: PackedScene

var _offered: Array[String] = []

@onready var _run: Run = owner as Run
@onready var _title: Label = %Title
@onready var _more: Label = %More
@onready var _choices: HBoxContainer = %Choices


func _ready() -> void:
	_run.level_up_offered.connect(_open)
	_run.finished.connect(func(_summary: RunSummary) -> void: hide())


func _unhandled_input(event: InputEvent) -> void:
	for i: int in _offered.size():
		if visible and event.is_action_pressed("choose_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			_choose(_offered[i])
			return


func _notification(what: int) -> void:
	# The pause menu took the focus while it was open on top of this one.
	if what == NOTIFICATION_UNPAUSED and visible and _choices.get_child_count() > 0:
		(_choices.get_child(0) as Control).grab_focus()


func _open(offered: Array[String]) -> void:
	_offered = offered
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for i: int in offered.size():
		var choice := choice_scene.instantiate() as UpgradeChoice
		_choices.add_child(choice)
		choice.show_choice(i + 1, Game.cards.get_card(offered[i]), _run.upgrades.level(offered[i]))
		choice.pressed.connect(_choose.bind(offered[i]))
	var waiting := _run.experience.pending_level_ups
	_title.text = "Level %d" % (_run.experience.level - waiting)
	_more.text = "Upgrades every copy of the card until the run ends."
	if waiting > 0:
		_more.text += " %d more to choose." % waiting
	show()
	(_choices.get_child(0) as Control).grab_focus()


func _choose(id: String) -> void:
	hide()
	# Opens this menu again when more level-ups are waiting.
	_run.choose_upgrade(id)
