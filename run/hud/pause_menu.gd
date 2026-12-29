class_name PauseMenu
extends Control
## Opens with Esc and when the window loses focus.

@onready var _run: Run = owner as Run
@onready var _resume_button: Button = %ResumeButton
@onready var _end_button: Button = %EndButton


func _ready() -> void:
	_resume_button.pressed.connect(set_open.bind(false))
	_end_button.pressed.connect(_on_end_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		set_open(not visible)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		set_open(true)


func set_open(open: bool) -> void:
	if open and _run.is_over:
		return
	visible = open
	get_tree().paused = open
	if open:
		Sfx.play(&"pause")
		_end_button.text = "End run and keep %d coins" % _run.coins
		_resume_button.grab_focus()


func _on_end_pressed() -> void:
	set_open(false)
	_run.finish()
