class_name CatchCard
extends Control
## Yakalama karti: siluet degil, dogrudan odul ani.
## Yeni bir balikta dedenin notu burada acilir — oyunun duygusal yuku bu.

signal dismissed

const CARD_W := 280.0
const CARD_H := 230.0

var _record: Dictionary = {}
var _fish: FishData
var _reveal := 0.0

var _name_label: Label
var _detail_label: Label
var _note_label: Label
var _badge_label: Label
var _tap_label: Label


func _ready() -> void:
	visible = false
	set_process(false)
	# Dokunus alttaki _unhandled_input'a gitsin: ekranin her yeri kapatir.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_badge_label = _make_label(14, Palette.GOLD)
	_name_label = _make_label(18, Palette.WHITE)
	_detail_label = _make_label(12, Palette.CREAM)
	_note_label = _make_label(11, Palette.MAUVE)
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tap_label = _make_label(10, Palette.PLUM)
	_tap_label.text = "tap to continue"


func _make_label(fsize: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func show_catch(record: Dictionary, fish: FishData) -> void:
	_record = record
	_fish = fish
	_reveal = 0.0
	visible = true
	set_process(true)

	var is_new: bool = record.get("is_new", false)
	var is_record: bool = record.get("is_record", false)
	if is_new:
		_badge_label.text = "NEW PAGE IN THE JOURNAL"
		_badge_label.add_theme_color_override("font_color", Palette.GOLD)
	elif is_record:
		_badge_label.text = "NEW RECORD"
		_badge_label.add_theme_color_override("font_color", Palette.AQUA)
	else:
		_badge_label.text = ""

	_name_label.text = str(record["name"])
	var stars := int(record["stars"])
	var star_text := ""
	for i in 3:
		star_text += "*" if i < stars else "-"
	_detail_label.text = "%.1f cm   %s   %d TL" % [
		float(record["length_cm"]), star_text, int(record["value"])]
	_note_label.text = fish.grandpa_note if is_new else ""
	_layout()


func _layout() -> void:
	var cx := size.x * 0.5
	var top := (size.y - CARD_H) * 0.5
	var w := CARD_W - 24.0

	_badge_label.size = Vector2(w, 18)
	_badge_label.position = Vector2(cx - w * 0.5, top + 12)

	_name_label.size = Vector2(w, 24)
	_name_label.position = Vector2(cx - w * 0.5, top + 92)

	_detail_label.size = Vector2(w, 16)
	_detail_label.position = Vector2(cx - w * 0.5, top + 120)

	_note_label.size = Vector2(w, 60)
	_note_label.position = Vector2(cx - w * 0.5, top + 146)

	_tap_label.size = Vector2(w, 14)
	_tap_label.position = Vector2(cx - w * 0.5, top + CARD_H - 22)


func _process(delta: float) -> void:
	if _reveal < 1.0:
		_reveal = minf(1.0, _reveal + delta * 3.5)
		queue_redraw()


func dismiss() -> void:
	visible = false
	set_process(false)
	dismissed.emit()


func _draw() -> void:
	if _fish == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.NIGHT0, 0.72))

	var card := Rect2((size.x - CARD_W) * 0.5, (size.y - CARD_H) * 0.5, CARD_W, CARD_H)
	draw_rect(card.grow(3), Palette.WOOD0)
	draw_rect(card, Palette.NIGHT1)
	draw_rect(Rect2(card.position + Vector2(4, 4), card.size - Vector2(8, 8)), Palette.NIGHT0)

	# balik, yukselerek beliriyor
	if _fish.sprite != null:
		var t := ease(_reveal, 0.35)
		var tex := _fish.sprite
		var scale := 3.0
		var w := tex.get_size().x * scale
		var h := tex.get_size().y * scale
		var pos := Vector2(card.position.x + (CARD_W - w) * 0.5,
				card.position.y + 36 + (1.0 - t) * 14.0)
		draw_texture_rect(tex, Rect2(pos, Vector2(w, h)), false,
				Color(1, 1, 1, t))

	# yildizlar
	var stars := int(_record.get("stars", 0))
	for i in 3:
		var sx := card.position.x + CARD_W * 0.5 - 22 + i * 16
		var sy := card.position.y + CARD_H - 44
		var col: Color = Palette.GOLD if i < stars else Palette.PLUM
		draw_rect(Rect2(sx, sy, 10, 10), col)
