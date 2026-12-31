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
@onready var _pull_highlight: PullHighlight = %PullHighlight
@onready var _pull_banner: Label = %PullBanner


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
		clear_pull_highlight()


## True when this card is showing a super rare or mythic pack-pull highlight.
func is_pull_highlighted() -> bool:
	return _pull_highlight.visible


func pull_highlight_tier() -> Rarity.Tier:
	return _pull_highlight.tier


## Marks a just-revealed super rare or mythic card. Common and rare stay unchanged.
func highlight_pull() -> void:
	if card == null or card.rarity < Rarity.Tier.SUPER_RARE:
		clear_pull_highlight()
		return
	_pull_highlight.show_tier(card.rarity)
	_pull_banner.text = Rarity.label(card.rarity).to_upper()
	_style_pull_banner(card.rarity)
	_pull_banner.show()
	_visual.pivot_offset = size * 0.5
	var peak := 1.14 if card.rarity == Rarity.Tier.MYTHIC else 1.10
	_visual.scale = Vector2.ONE * peak
	create_tween().tween_property(_visual, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_OUT)


func clear_pull_highlight() -> void:
	_pull_highlight.clear()
	_pull_banner.hide()


func _style_pull_banner(tier: Rarity.Tier) -> void:
	var style := StyleBoxFlat.new()
	style.content_margin_left = 8.0
	style.content_margin_top = 2.0
	style.content_margin_right = 8.0
	style.content_margin_bottom = 2.0
	style.bg_color = Rarity.color(tier)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	if tier == Rarity.Tier.MYTHIC:
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color(1.0, 0.92, 0.55, 1)
		style.shadow_color = Color(1.0, 0.7, 0.25, 0.7)
		style.shadow_size = 8
	else:
		style.shadow_color = Color(0.83, 0.48, 1.0, 0.55)
		style.shadow_size = 6
	_pull_banner.add_theme_stylebox_override("normal", style)
	_pull_banner.add_theme_color_override("font_color",
			Color(0.12, 0.06, 0.02) if tier == Rarity.Tier.MYTHIC else Color(0.12, 0.04, 0.16))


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
