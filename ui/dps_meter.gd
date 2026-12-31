class_name DpsMeter
extends VBoxContainer
## One row per damaging card or equipment effect: name, damage per second, total.

const MAX_HUD_ROWS := 8

@export var compact: bool = true

var _signature: String = ""


func show_rows(entries: Array[DamageTracker.Entry], elapsed: float) -> void:
	var signature := _make_signature(entries, elapsed)
	if signature == _signature:
		return
	_signature = signature
	visible = not entries.is_empty()
	_ensure_header()
	var shown := entries.size() if not compact else mini(entries.size(), MAX_HUD_ROWS)
	_ensure_row_count(shown)
	var index := 0
	for child: Node in get_children():
		if child.name == "Header":
			continue
		var row := child as HBoxContainer
		if row == null:
			continue
		if index >= shown:
			row.visible = false
			index += 1
			continue
		row.visible = true
		_fill_row(row, entries[index], elapsed)
		index += 1
	if compact and entries.size() > MAX_HUD_ROWS:
		_ensure_more()
		var more := get_node("More") as Label
		more.visible = true
		more.text = "+%d more" % (entries.size() - MAX_HUD_ROWS)
	elif has_node("More"):
		(get_node("More") as Label).visible = false


func shown_names() -> PackedStringArray:
	var names := PackedStringArray()
	for child: Node in get_children():
		var row := child as HBoxContainer
		if row == null or not row.visible or row.name == "Header":
			continue
		names.append((row.get_node("Name") as Label).text)
	return names


func _ensure_header() -> void:
	if has_node("Header"):
		return
	var header := HBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_label("Name", "Source", true))
	header.add_child(_label("Dps", "DPS", false))
	header.add_child(_label("Total", "Total", false))
	add_child(header)
	move_child(header, 0)


func _ensure_row_count(count: int) -> void:
	var rows := 0
	for child: Node in get_children():
		if child is HBoxContainer and child.name != "Header":
			rows += 1
	while rows < count:
		add_child(_make_row())
		rows += 1


func _ensure_more() -> void:
	if has_node("More"):
		return
	var more := Label.new()
	more.name = "More"
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.theme_type_variation = &"HudLabel" if compact else &"MutedLabel"
	more.add_theme_font_size_override("font_size", 13 if compact else 15)
	add_child(more)


func _make_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(18, 18) if compact else Vector2(22, 22)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.add_child(_label("Name", "", true))
	row.add_child(_label("Dps", "", false))
	row.add_child(_label("Total", "", false))
	return row


func _fill_row(row: HBoxContainer, entry: DamageTracker.Entry, elapsed: float) -> void:
	(row.get_node("Icon") as TextureRect).texture = entry.icon
	var name_label := row.get_node("Name") as Label
	name_label.text = entry.display_name
	if entry.kind == DamageTracker.Kind.EQUIPMENT:
		name_label.add_theme_color_override("font_color", Color("9ad7ff"))
	else:
		name_label.remove_theme_color_override("font_color")
	(row.get_node("Dps") as Label).text = DamageTracker.format_dps(
			DamageTracker.dps(entry.total, elapsed))
	(row.get_node("Total") as Label).text = DamageTracker.format_total(entry.total)


func _label(node_name: String, text: String, expand: bool) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = &"HudLabel" if compact else &"MutedLabel"
	label.add_theme_font_size_override("font_size", 13 if compact else 16)
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size = Vector2(150.0 if compact else 180.0, 0.0)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		label.custom_minimum_size = Vector2(52 if compact else 64, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label


func _make_signature(entries: Array[DamageTracker.Entry], elapsed: float) -> String:
	var parts := PackedStringArray()
	parts.append("%.2f" % elapsed)
	for entry: DamageTracker.Entry in entries:
		parts.append("%s:%.2f" % [entry.id, entry.total])
	return "|".join(parts)
