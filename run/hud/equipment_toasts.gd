class_name EquipmentToasts
extends VBoxContainer
## Shows each piece for a few seconds after the player has picked it up.

const SHOW_TIME := 5.0

@export var toast_scene: PackedScene

@onready var _run: Run = owner as Run


func _ready() -> void:
	_run.equipment_found.connect(_on_equipment_found)


func _on_equipment_found(item: EquipmentItem) -> void:
	var toast := toast_scene.instantiate() as Control
	add_child(toast)
	(toast.get_node(^"%Info") as EquipmentInfo).show_item(item)
	toast.modulate.a = 0.0
	var tween := toast.create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.2)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5).set_delay(SHOW_TIME)
	tween.tween_callback(toast.queue_free)
