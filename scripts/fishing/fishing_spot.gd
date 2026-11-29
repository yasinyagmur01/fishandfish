extends Control
## Balik tutma dongusunun tamami.
##
## IDLE -> (basili tut) CHARGING -> (birak) FLYING -> WAITING
##      -> BITE -> (dokun) REELING -> RESULT -> IDLE
##
## Tek parmak kurali: her etkilesim ekranin herhangi bir yerine
## dokunmak ya da basili tutmaktir. Hicbir sey suruklemez.

enum State { IDLE, CHARGING, FLYING, WAITING, BITE, REELING, RESULT }

## Arka plandaki iskelenin ust kenari, resim yuksekliginin orani olarak.
## Telefonlar 16:9'dan 20:9'a kadar degisiyor; mutlak piksel kullanirsak
## uzun ekranlarda her sey yanlis yere dusuyor.
const DOCK_TOP_FRAC := 0.8375

var _rod_tip := Vector2(322, 524)
var _dock_bob := Vector2(296, 512)
const BITE_WINDOW := 0.80
const WAIT_MIN := 1.4
const WAIT_MAX := 5.2

@onready var bobber: Sprite2D = $Bobber

var state: State = State.IDLE
var _timer := 0.0
var _hooked: FishData
var _cast_power := 0.0
var _bob_anim := 0.0
var _demo_mode := false

var _line_layer: Control
var _reel: ReelMinigame
var _power: PowerMeter
var _card: CatchCard
var _journal: Journal

var _msg: Label
var _hint: Label
var _bite_mark: Label
var _money_label: Label
var _bait_label: Label
var _dex_label: Label
var _satchel_label: Label
var _time_button: Button

const TIME_NAMES := ["Morning", "Day", "Evening", "Night"]


func _ready() -> void:
	bobber.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_build_line_layer()
	_build_hud()
	_build_widgets()

	_layout()
	resized.connect(_layout)

	Game.money_changed.connect(func(_v): _refresh_hud())
	Game.bait_changed.connect(func(_v): _refresh_hud())
	Game.dex_updated.connect(func(_a, _b): _refresh_hud())
	_refresh_hud()
	Audio.ambience("amb_lake")
	Audio.attach_click_sounds(self)
	_enter_idle("Grandad's lake. Hold, then let go.")

	# gelistirici kisayolu:  godot . ++ --demo
	if OS.get_cmdline_user_args().has("--demo"):
		_demo_mode = true
		var which := &"alabalik"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--fish="):
				which = StringName(a.substr(7))
		_hooked = Game.fish_by_id(which)
		_enter_reeling()
		_reel.autopilot = true


## Ekran oranina bagli her sey burada. Acilista ve her boyut
## degisiminde yeniden hesaplanir.
func _layout() -> void:
	var dock_y := size.y * DOCK_TOP_FRAC
	_rod_tip = Vector2(size.x * 0.90, dock_y - 10.0)
	_dock_bob = Vector2(size.x * 0.82, dock_y - 26.0)

	_reel.position = Vector2(size.x - 108.0, size.y * 0.21)
	_reel.size = Vector2(94.0, size.y * 0.50)

	_power.position = Vector2(40.0, size.y - 92.0)
	_power.size = Vector2(size.x - 80.0, 16.0)

	_msg.position = Vector2(20.0, size.y * 0.36)
	_msg.size.x = size.x - 40.0
	_hint.position = Vector2(20.0, size.y * 0.36 + 22.0)
	_hint.size.x = size.x - 40.0

	if state == State.IDLE:
		bobber.position = _dock_bob
	_line_layer.queue_redraw()


func _build_line_layer() -> void:
	_line_layer = Control.new()
	_line_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_line_layer)
	_line_layer.draw.connect(_draw_line)


func _draw_line() -> void:
	if state in [State.IDLE, State.CHARGING]:
		return
	_line_layer.draw_line(_rod_tip, bobber.position, Palette.CREAM, 1.0)


func _make_label(fsize: int, col: Color, pos: Vector2, w: float,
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


func _build_hud() -> void:
	_money_label = _make_label(12, Palette.GOLD, Vector2(10, 8), 110)
	_bait_label = _make_label(12, Palette.AQUA, Vector2(10, 24), 110)
	_dex_label = _make_label(12, Palette.CREAM, Vector2(10, 40), 150)
	_satchel_label = _make_label(12, Palette.PEACH, Vector2(10, 56), 150)

	_msg = _make_label(14, Palette.WHITE, Vector2(20, 236), 320,
			HORIZONTAL_ALIGNMENT_CENTER)
	_hint = _make_label(10, Palette.MAUVE, Vector2(20, 258), 320,
			HORIZONTAL_ALIGNMENT_CENTER)

	_bite_mark = _make_label(26, Palette.GOLD, Vector2.ZERO, 20,
			HORIZONTAL_ALIGNMENT_CENTER)
	_bite_mark.text = "!"
	_bite_mark.visible = false

	var journal_btn := _bottom_button("Journal", 10, 78)
	journal_btn.pressed.connect(func(): _journal.open())

	var shop_btn := _bottom_button("To the shop", 92, 108)
	shop_btn.pressed.connect(func():
		Game.save_game()
		get_tree().change_scene_to_file("res://scenes/shop.tscn"))

	var bait_btn := _bottom_button("+Bait", 206, 58)
	bait_btn.pressed.connect(func():
		Game.bait += 10
		Game.bait_changed.emit(Game.bait))

	_time_button = _bottom_button("", 272, 78)
	_time_button.pressed.connect(func():
		Game.time_band = (Game.time_band + 1) % 4
		Game.save_game()
		_refresh_hud())


## Alt kenara sabitlenmis buton. Ekran ne kadar uzun olursa olsun
## basparmagin altinda kalir.
func _bottom_button(label: String, x: float, w: float) -> Button:
	var b := Button.new()
	b.text = label
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = x
	b.offset_right = x + w
	b.offset_top = -48.0
	b.offset_bottom = -14.0
	add_child(b)
	return b


func _build_widgets() -> void:
	_reel = ReelMinigame.new()
	_reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.finished.connect(_on_reel_finished)
	add_child(_reel)

	_power = PowerMeter.new()
	_power.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_power)

	_card = CatchCard.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

	_journal = Journal.new()
	_journal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_journal)
	# defter acikken arkada oyun gorunmesin
	var bg := ColorRect.new()
	bg.color = Color(Palette.NIGHT0, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal.add_child(bg)
	_journal.move_child(bg, 0)


func _refresh_hud() -> void:
	_money_label.text = "%d TL" % Game.money
	_bait_label.text = "Bait: %d" % Game.bait
	var d := Game.dex_completion()
	_dex_label.text = "Journal: %d / %d" % [d.x, d.y]
	_satchel_label.text = "Satchel: %d" % Game.satchel.size()
	if _time_button != null:
		_time_button.text = TIME_NAMES[Game.time_band]


## ---------------------------------------------------------------- durumlar

func _enter_idle(message := "") -> void:
	state = State.IDLE
	_bite_mark.visible = false
	_reel.stop()
	bobber.position = _dock_bob
	if message != "":
		_msg.text = message
	_hint.text = "hold for power, release to cast"
	_line_layer.queue_redraw()


func _begin_charge() -> void:
	if Game.bait <= 0:
		_msg.text = "Out of bait."
		_hint.text = "grab some below"
		return
	state = State.CHARGING
	Audio.play("ui_tap")
	_msg.text = ""
	_hint.text = "release"
	_power.begin()


func _release_cast() -> void:
	_cast_power = _power.finish()
	if not Game.spend_bait():
		_enter_idle("Out of bait.")
		return
	state = State.FLYING
	Audio.play_varied("cast_whoosh", -3.0)
	var target := Vector2(
		lerpf(size.x * 0.66, size.x * 0.16, _cast_power),
		lerpf(size.y * 0.78, size.y * 0.51, _cast_power))
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(bobber, "position", target, 0.45)
	tween.finished.connect(_on_cast_landed)
	_msg.text = ""
	_hint.text = "waiting..."


func _on_cast_landed() -> void:
	if state != State.FLYING:
		return
	state = State.WAITING
	Audio.play_varied("plop")
	_hooked = Game.roll_fish(_cast_power)
	_timer = randf_range(WAIT_MIN, WAIT_MAX)


func _enter_bite() -> void:
	state = State.BITE
	_timer = BITE_WINDOW
	_bite_mark.position = bobber.position + Vector2(-10, -42)
	_bite_mark.visible = true
	_msg.text = ""
	_hint.text = "TAP!"
	Audio.play("bite")
	Audio.haptic(60)


func _enter_reeling() -> void:
	state = State.REELING
	Audio.play("ui_tap")
	_bite_mark.visible = false
	_msg.text = ""
	_hint.text = "hold to reel up"
	_reel.start(_hooked, Game.bar_size())


func _on_reel_finished(success: bool, performance: float) -> void:
	if success:
		var record := Game.register_catch(_hooked, performance)
		if bool(record.get("is_new", false)):
			Audio.play("dex_new")
			Audio.haptic(90)
		else:
			Audio.play("catch_success")
			Audio.haptic(40)
		state = State.RESULT
		_card.show_catch(record, _hooked)
	else:
		Audio.play("catch_fail")
		_enter_idle("It got away.")


## ---------------------------------------------------------------- dongu

func _process(delta: float) -> void:
	_bob_anim += delta
	if state in [State.WAITING, State.BITE]:
		bobber.position.y += sin(_bob_anim * 3.0) * 0.08
		_line_layer.queue_redraw()

	match state:
		State.WAITING:
			_timer -= delta
			if _timer <= 0.0:
				_enter_bite()
		State.BITE:
			_timer -= delta
			_bite_mark.visible = fmod(_timer, 0.2) > 0.08
			if _timer <= 0.0:
				Audio.play("catch_fail", -5.0)
				_enter_idle("Missed it. Lost the bait.")


## ---------------------------------------------------------------- girdi

func _unhandled_input(event: InputEvent) -> void:
	if _journal.visible:
		return
	var down := false
	var up := false

	# Yalnizca fare olayi dinleniyor. Godot dokunusu fareye cevirdigi icin
	# (emulate_mouse_from_touch) telefonda da calisir. Ikisini birden
	# dinlersek her dokunus iki kez tetiklenir ve isirma aninda makara
	# bastan baslar.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		down = event.pressed
		up = not event.pressed
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		down = event.pressed
		up = not event.pressed
	else:
		return

	match state:
		State.IDLE:
			if down:
				_begin_charge()
		State.CHARGING:
			if up:
				_release_cast()
		State.BITE:
			if down:
				_enter_reeling()
		State.REELING:
			if down:
				_reel.set_holding(true)
			elif up:
				_reel.set_holding(false)
		State.RESULT:
			if down:
				_card.dismiss()
				_enter_idle("Again?")
