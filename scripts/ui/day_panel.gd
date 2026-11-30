class_name DayPanel
extends Control
## Vardiya ve gun sonu karti.
##
## Gunun bir bitisi olmasi lazim: "gol sustu", "servis kapandi",
## "gun bitti". Ikisi de ayni kart, cunku oyuncu icin ikisi de ayni
## sey: bir seyin sonu ve sirada ne oldugu.

signal confirmed

var _title: Label
var _body: Label
var _button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(Palette.NIGHT0, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.NIGHT1
	style.border_color = Palette.WOOD1
	style.set_border_width_all(3)
	for m in ["content_margin_left", "content_margin_right",
			"content_margin_top", "content_margin_bottom"]:
		style.set(m, 18)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size.x = 232.0
	panel.add_child(col)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", Palette.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)

	_body = Label.new()
	_body.add_theme_font_size_override("font_size", 11)
	_body.add_theme_color_override("font_color", Palette.CREAM)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_body)

	_button = Button.new()
	_button.pressed.connect(_on_pressed)
	col.add_child(_button)


func open(title: String, lines: Array, button_text: String) -> void:
	_title.text = title
	_body.text = "\n".join(lines)
	_button.text = button_text
	visible = true
	Audio.play("ready_bell", -4.0)


## Pilotun da basabilmesi icin acikta.
func confirm() -> void:
	if not visible:
		return
	visible = false
	Audio.play("ui_tap")
	confirmed.emit()


func _on_pressed() -> void:
	confirm()
