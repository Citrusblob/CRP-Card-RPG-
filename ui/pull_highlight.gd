class_name PullHighlight
extends Control
## Glow and rays behind a super rare or mythic card that was just pulled.

const SUPER_PULSE := 3.2
const MYTHIC_PULSE := 4.4
const CARD_INSET := 24.0

var tier: Rarity.Tier = Rarity.Tier.COMMON

var _time: float = 0.0


func show_tier(new_tier: Rarity.Tier) -> void:
	tier = new_tier
	visible = _is_special()
	_time = 0.0
	queue_redraw()


func clear() -> void:
	tier = Rarity.Tier.COMMON
	visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not _is_special():
		return
	var color := Rarity.color(tier)
	var mythic := tier == Rarity.Tier.MYTHIC
	var pulse := 0.55 + 0.45 * sin(_time * (MYTHIC_PULSE if mythic else SUPER_PULSE))
	var card := Rect2(Vector2(CARD_INSET, CARD_INSET), size - Vector2(CARD_INSET, CARD_INSET) * 2.0)
	if mythic:
		_draw_rays(card, color, pulse)
	_draw_glow(card, color, pulse, mythic)
	_draw_sparkles(card, color, pulse, mythic)


func _is_special() -> bool:
	return tier == Rarity.Tier.SUPER_RARE or tier == Rarity.Tier.MYTHIC


func _draw_glow(card: Rect2, color: Color, pulse: float, mythic: bool) -> void:
	var layers := 5 if mythic else 4
	for i: int in layers:
		var grow := 5.0 + float(i) * (5.0 if mythic else 4.0) + pulse * 3.0
		var glow := card.grow(grow)
		var box := StyleBoxFlat.new()
		var fill := color
		fill.a = (0.20 if mythic else 0.15) * pulse * (1.0 - float(i) / float(layers))
		box.bg_color = fill
		var edge := color
		edge.a = (0.9 if mythic else 0.75) * pulse * (1.0 - float(i) * 0.16)
		box.border_color = edge
		box.set_border_width_all(2 if mythic else 2)
		box.set_corner_radius_all(12)
		box.draw(get_canvas_item(), glow)


func _draw_rays(card: Rect2, color: Color, pulse: float) -> void:
	var center := card.get_center()
	var reach := card.size.length() * 0.62 + pulse * 8.0
	var spin := _time * 0.7
	for i: int in 12:
		var angle := spin + TAU * float(i) / 12.0
		var dir := Vector2.from_angle(angle)
		var side := Vector2.from_angle(angle + PI * 0.5) * (5.0 + pulse * 2.0)
		var tip := center + dir * reach
		var ray := color
		ray.a = 0.32 * pulse
		draw_colored_polygon(PackedVector2Array([center + side, tip, center - side]), ray)


func _draw_sparkles(card: Rect2, color: Color, pulse: float, mythic: bool) -> void:
	var count := 10 if mythic else 6
	var center := card.get_center()
	var radius := card.size.length() * 0.48
	for i: int in count:
		var angle := _time * (1.4 if mythic else 0.9) + TAU * float(i) / float(count)
		var at := center + Vector2.from_angle(angle) * (radius + pulse * 6.0)
		var spark := color.lightened(0.35)
		spark.a = 0.55 + 0.45 * pulse
		var arm := 3.5 + pulse * (2.5 if mythic else 1.5)
		draw_line(at + Vector2(-arm, 0), at + Vector2(arm, 0), spark, 1.5)
		draw_line(at + Vector2(0, -arm), at + Vector2(0, arm), spark, 1.5)
