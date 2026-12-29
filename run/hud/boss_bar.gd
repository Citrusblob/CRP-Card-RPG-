class_name BossBar
extends VBoxContainer
## One boss: name, health bar and numbers. Flashes when the boss takes damage.

const FLASH_TIME := 0.18

@onready var _name: Label = %NameLabel
@onready var _bar: ProgressBar = %Bar
@onready var _hp: Label = %HpLabel
@onready var _flash: ColorRect = %Flash

var serial: int = 0
var _shown_hp: float = -1.0
var _flash_left: float = 0.0


func show_boss(enemy: Enemy) -> void:
	if serial != enemy.serial:
		serial = enemy.serial
		_shown_hp = enemy.hp
		_flash_left = 0.0
		_flash.color.a = 0.0
	elif enemy.hp < _shown_hp - 0.01:
		_flash_left = FLASH_TIME
	_shown_hp = enemy.hp
	_name.text = enemy.data.display_name
	_bar.max_value = enemy.max_hp
	_bar.value = maxf(enemy.hp, 0.0)
	_hp.text = "%d / %d" % [ceili(maxf(enemy.hp, 0.0)), ceili(enemy.max_hp)]


func tick(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	_flash.color.a = 0.55 * (_flash_left / FLASH_TIME)
