class_name Journal
extends Control
## Dedenin defteri (fishdeck). Bir kontrol listesi degil, bir hatira defteri:
## her yeni balik dedenin o balik hakkindaki notunu acar.

signal closed

var _list: VBoxContainer
var _header: Label
var _rows: Array[Control] = []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	var panel := Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)

	_header = Label.new()
	_header.add_theme_font_size_override("font_size", 15)
	_header.add_theme_color_override("font_color", Palette.CREAM)
	_header.position = Vector2(18, 22)
	_header.size = Vector2(240, 20)
	add_child(_header)

	var close_btn := Button.new()
	close_btn.text = "x"
	close_btn.position = Vector2(312, 18)
	close_btn.size = Vector2(30, 28)
	close_btn.pressed.connect(close)
	add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 56)
	scroll.size = Vector2(332, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.custom_minimum_size = Vector2(332, 0)
	scroll.add_child(_list)


func open() -> void:
	_rebuild()
	visible = true
	Audio.attach_click_sounds(self)


func close() -> void:
	visible = false
	closed.emit()


func _rebuild() -> void:
	for r in _rows:
		r.queue_free()
	_rows.clear()

	var done := Game.dex_completion()
	_header.text = "Grandad's Journal   %d / %d" % [done.x, done.y]

	for fish in Game.all_fish:
		if not fish.regions.has(Game.current_region):
			continue
		var row := _make_row(fish)
		_list.add_child(row)
		_rows.append(row)


func _make_row(fish: FishData) -> Control:
	var found := Game.is_discovered(fish.id)
	var entry := Game.dex_entry(fish.id)

	var row := PanelContainer.new()
	row.custom_minimum_size = Vector2(320, 0)

	var style := StyleBoxFlat.new()
	style.bg_color = Palette.NIGHT1 if found else Palette.NIGHT0
	style.border_color = Palette.WOOD0
	style.set_border_width_all(2)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", style)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	row.add_child(box)

	var icon := TextureRect.new()
	icon.texture = fish.sprite
	icon.custom_minimum_size = Vector2(64, 40)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not found:
		icon.modulate = Color(0, 0, 0, 0.85)
	box.add_child(icon)

	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(col)

	var name_label := Label.new()
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color",
			Palette.WHITE if found else Palette.PLUM)
	name_label.text = fish.display_name if found else "? ? ?"
	col.add_child(name_label)

	var stat := Label.new()
	stat.add_theme_font_size_override("font_size", 10)
	stat.add_theme_color_override("font_color", Palette.AQUA)
	if found:
		var stars := int(entry.get("best_stars", 0))
		var star_text := ""
		for i in 3:
			star_text += "*" if i < stars else "-"
		stat.text = "best %.1f cm   %s   x%d" % [
			float(entry.get("best_cm", 0.0)), star_text, int(entry.get("count", 0))]
	else:
		stat.text = "not caught yet"
		stat.add_theme_color_override("font_color", Palette.PLUM)
	col.add_child(stat)

	var note := Label.new()
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_color_override("font_color", Palette.MAUVE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(228, 0)
	note.text = fish.grandpa_note if found else ""
	col.add_child(note)

	return row
