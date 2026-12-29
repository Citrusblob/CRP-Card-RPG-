class_name CardView
extends Button
## Shows one card. Used in every screen and in the run HUD.

const FLIP_TIME := 0.13
const HOVER_LIFT := 6.0

## One style per rarity, in the order of Rarity.Tier.
@export var frame_styles: Array[StyleBox] = []
@export var hover_lift: bool = true

var card: CardData

@onready var _visual: Control = %Visual
@onready var _front: Panel = %Front
@onready var _back: Control = %Back
@onready var _name: Label = %CardName
@onready var _tint: ColorRect = %Tint
@onready var _icon: TextureRect = %Icon
@onready var _rarity: Label = %RarityLabel
@onready var _description: Label = %Description
@onready var _footer: Label = %Footer
@onready var _badge: Label = %Badge


func _ready() -> void:
	mouse_entered.connect(_lift.bind(HOVER_LIFT))
	mouse_exited.connect(_lift.bind(0.0))
	focus_entered.connect(_lift.bind(HOVER_LIFT))
	focus_exited.connect(_lift.bind(0.0))


func show_card(new_card: CardData) -> void:
	card = new_card
	_name.text = card.display_name
	_tint.color = card.tint
	_icon.texture = card.icon
	_rarity.text = Rarity.label(card.rarity)
	_rarity.modulate = Rarity.color(card.rarity)
	_description.text = card.get_description()
	_front.add_theme_stylebox_override("panel", frame_styles[card.rarity])


func set_footer(footer: String) -> void:
	_footer.text = footer
	_footer.visible = not footer.is_empty()


func set_badge(badge: String) -> void:
	_badge.text = badge
	_badge.visible = not badge.is_empty()


func set_dimmed(dimmed: bool) -> void:
	_front.modulate = Color(0.42, 0.44, 0.5) if dimmed else Color.WHITE


func set_face_down(face_down: bool) -> void:
	_back.visible = face_down
	_front.visible = not face_down
	if face_down:
		_badge.hide()


## Turns a face-down card over.
func flip_up() -> void:
	_visual.pivot_offset = size * 0.5
	var tween := create_tween()
	tween.tween_property(_visual, "scale:x", 0.0, FLIP_TIME)
	tween.tween_callback(set_face_down.bind(false))
	tween.tween_property(_visual, "scale:x", 1.0, FLIP_TIME)
	tween.tween_property(_visual, "scale", Vector2.ONE * 1.06, 0.08)
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.12)
	await tween.finished


## A short bounce, for a card that was just played or added.
func pop() -> void:
	_visual.pivot_offset = size * 0.5
	_visual.scale = Vector2.ONE * 1.12
	create_tween().tween_property(_visual, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT)


func _lift(height: float) -> void:
	if hover_lift:
		create_tween().tween_property(_visual, "position:y", -height, 0.08)
