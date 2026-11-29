extends Control
## Dedenin dukkani. Ikinci mekanik: tuttugun baligi yemege cevirmek.
##
## Akis:
##   cantadan balik sec -> patatesleri at -> balig i hazirla
##   -> baligi kizart -> servis et
##
## Zaman baskisi tek bir yerden gelir: patatesler kizariyor. Ceza yok,
## sayac yok. Oyuncu sadece kizarmis patatesi bekletmek istemez.
##
## EKONOMI KURALI: balik dogrudan para vermez, malzemedir.
## Para musluğu burasidir. Menuye girmeyen balik yan taraftaki
## balikciya ham satilir — pismisin cok altinda.

enum State { IDLE, PREP, FRY_FISH, READY_TO_SERVE, RESULT }

## Pismis yemek, ham baligin kac katina satilir.
const DISH_MULTIPLIER := 3.2
## En kotu servis bile bu orani alir — ceza degil, derecelendirme.
const QUALITY_FLOOR := 0.55

const CUSTOMERS := [
	"Table by the window", "The regular", "Two lads from the yard",
	"Woman with the dog", "Lad on his lunch break", "The postman",
]

var state: State = State.IDLE
var _selected: Dictionary = {}
var _selected_fish: FishData
var _prep_score := 0.0
var _customer := ""
var _demo := false

var _chips: Fryer
var _fish_fryer: Fryer
var _prep: PrepMinigame

var _money_label: Label
var _order_label: Label
var _dishes_label: Label
var _idle_hint: Label
var _msg: Label
var _serve_btn: Button
var _raw_btn: Button
var _satchel_box: HBoxContainer
var _result_panel: PanelContainer
var _result_title: Label
var _result_lines: Label
var _scroll: ScrollContainer
var _back_btn: Button
var _panel_header: ColorRect
var _panel_msg: ColorRect
var _panel_satchel: ColorRect
var _panel_fryer_labels: ColorRect
var _panel_prep_title: ColorRect


func _ready() -> void:
	_build_panels()
	_build_header()
	_build_fryers()
	_build_prep()
	_build_bottom()
	_build_result_panel()

	Game.money_changed.connect(func(_v): _refresh_header())
	_layout()
	resized.connect(_layout)
	Audio.ambience("amb_shop")
	Audio.attach_click_sounds(self)
	_new_order()
	_refresh_satchel()
	_refresh_header()

	# gelistirici:  godot . res://scenes/shop.tscn ++ --demo
	if OS.get_cmdline_user_args().has("--demo") and not Game.satchel.is_empty():
		_demo = true
		_select_fish(0)
		_chips.drop_in()
		_prep.autopilot = true


## ---------------------------------------------------------------- kurulum

func _panel(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Metin okunabilirligi icin koyu seritler. Arka plan dokusu guzel ama
## uzerine yazi yazilmaz.
func _build_panels() -> void:
	_panel_header = _panel(Color(Palette.NIGHT0, 0.80))
	_panel_fryer_labels = _panel(Color(Palette.NIGHT0, 0.62))
	_panel_prep_title = _panel(Color(Palette.NIGHT0, 0.58))
	_panel_msg = _panel(Color(Palette.NIGHT0, 0.55))
	_panel_satchel = _panel(Color(Palette.NIGHT0, 0.72))


func _label(fsize: int, col: Color, pos: Vector2, w: float,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Palette.NIGHT0)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.position = pos
	l.size = Vector2(w, fsize + 6)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _build_header() -> void:
	_money_label = _label(13, Palette.GOLD, Vector2(10, 5), 160)
	_order_label = _label(11, Palette.CREAM, Vector2(10, 24), 340)
	_dishes_label = _label(11, Palette.AQUA, Vector2(200, 5), 150,
			HORIZONTAL_ALIGNMENT_RIGHT)
	_msg = _label(11, Palette.AQUA, Vector2(10, 432), 340,
			HORIZONTAL_ALIGNMENT_CENTER)


func _build_fryers() -> void:
	_chips = Fryer.new()
	_chips.contents = Fryer.Contents.CHIPS
	_chips.cook_time = 22.0
	_chips.grace = 12.0
	_chips.burn_time = 30.0
	_chips.size = Vector2(104, 62)
	_chips.gui_input.connect(_on_chips_input)
	add_child(_chips)

	_fish_fryer = Fryer.new()
	_fish_fryer.contents = Fryer.Contents.FISH
	_fish_fryer.cook_time = 9.0
	_fish_fryer.grace = 8.0
	_fish_fryer.burn_time = 22.0
	_fish_fryer.size = Vector2(104, 62)
	_fish_fryer.gui_input.connect(_on_fish_fryer_input)
	add_child(_fish_fryer)


func _build_prep() -> void:
	_prep = PrepMinigame.new()
	_idle_hint = _label(12, Palette.CREAM, Vector2(10, 270), 340,
			HORIZONTAL_ALIGNMENT_CENTER)
	_prep.finished.connect(_on_prep_finished)
	add_child(_prep)


func _build_bottom() -> void:
	_serve_btn = Button.new()
	_serve_btn.text = "Serve it"
	_serve_btn.pressed.connect(_serve)
	_serve_btn.visible = false
	add_child(_serve_btn)

	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	_satchel_box = HBoxContainer.new()
	_satchel_box.add_theme_constant_override("separation", 6)
	_scroll.add_child(_satchel_box)

	_raw_btn = Button.new()
	_raw_btn.text = "Sell raw"
	_raw_btn.pressed.connect(_sell_raw)
	_raw_btn.visible = false
	add_child(_raw_btn)

	_back_btn = Button.new()
	_back_btn.text = "Back to the lake"
	_back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	add_child(_back_btn)


func _build_result_panel() -> void:
	_result_panel = PanelContainer.new()
	_result_panel.visible = false

	var style := StyleBoxFlat.new()
	style.bg_color = Palette.NIGHT1
	style.border_color = Palette.WOOD0
	style.set_border_width_all(3)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_result_panel.add_theme_stylebox_override("panel", style)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_result_panel.add_child(col)

	_result_title = Label.new()
	_result_title.add_theme_font_size_override("font_size", 16)
	_result_title.add_theme_color_override("font_color", Palette.GOLD)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_result_title)

	_result_lines = Label.new()
	_result_lines.add_theme_font_size_override("font_size", 11)
	_result_lines.add_theme_color_override("font_color", Palette.CREAM)
	_result_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_result_lines)

	var ok := Button.new()
	ok.text = "Next"
	ok.pressed.connect(_next_order)
	col.add_child(ok)

	add_child(_result_panel)


## Ekran oranina bagli her sey burada. Telefonlar 16:9'dan 20:9'a kadar
## degisiyor; mutlak piksel kullanirsak uzun ekranda alt satir havada kalir.
func _layout() -> void:
	var w := size.x
	var h := size.y

	_panel_header.position = Vector2.ZERO
	_panel_header.size = Vector2(w, 44)
	_panel_fryer_labels.position = Vector2(0, 116)
	_panel_fryer_labels.size = Vector2(w, 22)
	_panel_prep_title.position = Vector2(0, 150)
	_panel_prep_title.size = Vector2(w, 52)

	_chips.position = Vector2(16, 56)
	_fish_fryer.position = Vector2(w - 120, 56)

	_prep.position = Vector2(10, 150)
	_prep.size = Vector2(w - 20, h - 340)

	_idle_hint.position = Vector2(10, h * 0.42)
	_idle_hint.size.x = w - 20

	_panel_msg.position = Vector2(0, h - 190)
	_panel_msg.size = Vector2(w, 24)
	_msg.position = Vector2(10, h - 186)
	_msg.size.x = w - 20

	_serve_btn.position = Vector2(w * 0.5 - 70, h - 162)
	_serve_btn.size = Vector2(140, 36)

	_panel_satchel.position = Vector2(6, h - 120)
	_panel_satchel.size = Vector2(w - 12, 66)
	_scroll.position = Vector2(10, h - 116)
	_scroll.size = Vector2(w - 20, 58)

	_raw_btn.position = Vector2(8, h - 48)
	_raw_btn.size = Vector2(104, 34)
	_back_btn.position = Vector2(124, h - 48)
	_back_btn.size = Vector2(160, 34)

	_result_panel.position = Vector2(w * 0.5 - 146, h * 0.30)
	_result_panel.size = Vector2(292, 200)


## ---------------------------------------------------------------- akis

func _new_order() -> void:
	_customer = CUSTOMERS[randi() % CUSTOMERS.size()]
	_order_label.text = "%s — one fish & chips" % _customer
	_selected = {}
	_selected_fish = null
	_prep_score = 0.0
	state = State.IDLE
	_chips.reset()
	_fish_fryer.reset()
	_prep.stop()
	_serve_btn.visible = false
	_raw_btn.visible = false
	if Game.satchel.is_empty():
		_msg.text = "Satchel is empty. Go and catch something."
		_idle_hint.text = "Nothing on the counter."
	else:
		_msg.text = "Pick a fish from the satchel below."
		_idle_hint.text = "Pick a fish to put on the board."
	_idle_hint.visible = true


func _refresh_header() -> void:
	_money_label.text = "%d TL" % Game.money
	_dishes_label.text = "served: %d" % Game.dishes_served


func _refresh_satchel() -> void:
	for c in _satchel_box.get_children():
		c.queue_free()
	for i in Game.satchel.size():
		var rec: Dictionary = Game.satchel[i]
		var b := Button.new()
		b.text = "%s\n%.0f cm" % [rec["name"], float(rec["length_cm"])]
		b.custom_minimum_size = Vector2(88, 48)
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(_select_fish.bind(i))
		_satchel_box.add_child(b)
	Audio.attach_click_sounds(_satchel_box)


func _select_fish(index: int) -> void:
	if state != State.IDLE:
		return
	if index < 0 or index >= Game.satchel.size():
		return
	_selected = Game.satchel[index]
	_selected_fish = Game.fish_by_id(StringName(_selected["id"]))
	if _selected_fish == null:
		return
	state = State.PREP
	Audio.play("ui_tap")
	_idle_hint.visible = false
	_raw_btn.visible = true
	_msg.text = "Chips take %d seconds. Drop them when you like." % int(_chips.cook_time)
	_prep.start(_selected_fish)


func _on_chips_input(event: InputEvent) -> void:
	if not _is_tap(event):
		return
	if _selected_fish == null:
		_msg.text = "Pick a fish first."
		return
	if _chips.is_busy():
		return
	_chips.drop_in()
	_msg.text = "Chips are in — about %d seconds." % int(_chips.cook_time)


func _on_fish_fryer_input(event: InputEvent) -> void:
	if not _is_tap(event):
		return
	if state != State.FRY_FISH:
		if state == State.PREP:
			_msg.text = "Not yet — clean it first."
		return
	if _fish_fryer.is_busy():
		return
	_fish_fryer.drop_in()
	_msg.text = "In the batter and in it goes."


func _is_tap(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	return false


func _on_prep_finished(accuracy: float) -> void:
	_prep_score = accuracy
	state = State.FRY_FISH
	var how := "Clean work." if accuracy > 0.75 else (
			"Good enough." if accuracy > 0.45 else "Rough, but it'll fry.")
	_msg.text = "%s Now into the fryer." % how
	_fish_fryer.became_ready.connect(_on_fish_ready, CONNECT_ONE_SHOT)
	if _demo:
		_fish_fryer.drop_in()


func _on_fish_ready() -> void:
	state = State.READY_TO_SERVE
	_serve_btn.visible = true
	_update_serve_button()
	if _demo:
		_serve()


## Patates hazir degilken de servis edilebilir — engel yok, sadece
## daha dusuk kalite. Oyuncuyu durdurmak yerine bilgilendiriyoruz.
func _update_serve_button() -> void:
	if state != State.READY_TO_SERVE:
		return
	match _chips.stage:
		Fryer.Stage.EMPTY:
			_serve_btn.text = "Serve (no chips!)"
			_msg.text = "You never dropped the chips."
		Fryer.Stage.FRYING:
			var left := int(ceil(_chips.cook_time - _chips.elapsed))
			_serve_btn.text = "Serve anyway"
			_msg.text = "Chips need about %d more seconds." % left
		Fryer.Stage.READY:
			_serve_btn.text = "Serve it"
			_msg.text = "Everything's up. Plate it."
		Fryer.Stage.DARKENING:
			_serve_btn.text = "Serve it"
			_msg.text = "Chips are going dark — get it out."


func _process(_delta: float) -> void:
	if state == State.READY_TO_SERVE:
		_update_serve_button()


func _serve() -> void:
	if _selected_fish == null:
		return
	var chips_q := _chips.quality()
	var fish_q := _fish_fryer.quality()
	var quality := 0.35 * _prep_score + 0.35 * chips_q + 0.30 * fish_q

	var raw_value := int(_selected["value"])
	var dish_value := int(round(raw_value * DISH_MULTIPLIER))
	var payout := int(round(dish_value * (QUALITY_FLOOR + (1.0 - QUALITY_FLOOR) * quality)))

	Audio.play("coin")
	Audio.haptic(50)
	Game.remove_from_satchel(_selected)
	Game.dishes_served += 1
	Game.add_money(payout)
	Game.save_game()

	state = State.RESULT
	_msg.text = ""
	_serve_btn.visible = false
	_raw_btn.visible = false
	_prep.stop()

	_result_title.text = "%d TL" % payout
	_result_lines.text = "%s\n\nknife %s    chips %s    fry %s\n\n%s" % [
		"%s & chips" % _selected_fish.display_name,
		_grade(_prep_score), _grade(chips_q), _grade(fish_q),
		_comment(quality)]
	_result_panel.visible = true
	_refresh_satchel()


func _grade(v: float) -> String:
	if v >= 0.85: return "***"
	if v >= 0.65: return "**-"
	if v >= 0.40: return "*--"
	return "---"


func _comment(quality: float) -> String:
	if quality >= 0.85:
		return "\"Best I've had all year.\""
	if quality >= 0.62:
		return "\"That's a proper plate, that.\""
	if quality >= 0.40:
		return "\"Cheers, love.\""
	return "\"...it's food, I suppose.\""


func _next_order() -> void:
	_result_panel.visible = false
	_new_order()
	_refresh_satchel()


func _sell_raw() -> void:
	if _selected.is_empty():
		return
	var raw := int(_selected["value"])
	Audio.play("coin", -8.0)
	Game.remove_from_satchel(_selected)
	Game.add_money(raw)
	Game.save_game()
	_msg.text = "Sold raw to the monger: %d TL. Cooking pays far more." % raw
	_new_order()
	_refresh_satchel()
