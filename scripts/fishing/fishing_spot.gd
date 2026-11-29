extends Control
## Balik tutma dongusunun tamami.
##
## IDLE -> (basili tut) CHARGING -> (birak) FLYING -> WAITING
##      -> BITE -> (dokun) REELING -> RESULT -> IDLE
##
## Tek parmak kurali: her etkilesim ekranin herhangi bir yerine
## dokunmak ya da basili tutmaktir. Hicbir sey suruklemez.

enum State { IDLE, CHARGING, FLYING, WAITING, BITE, REELING, RESULT }

const ROD_TIP := Vector2(322, 524)
const DOCK_BOB := Vector2(296, 512)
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
var _time_button: Button

const TIME_NAMES := ["Sabah", "Gunduz", "Aksam", "Gece"]


func _ready() -> void:
	bobber.position = DOCK_BOB
	bobber.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_build_line_layer()
	_build_hud()
	_build_widgets()

	Game.money_changed.connect(func(_v): _refresh_hud())
	Game.bait_changed.connect(func(_v): _refresh_hud())
	Game.dex_updated.connect(func(_a, _b): _refresh_hud())
	_refresh_hud()
	_enter_idle("Dedenin golu. Basili tut, birak.")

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


func _build_line_layer() -> void:
	_line_layer = Control.new()
	_line_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_line_layer)
	_line_layer.draw.connect(_draw_line)


func _draw_line() -> void:
	if state in [State.IDLE, State.CHARGING]:
		return
	_line_layer.draw_line(ROD_TIP, bobber.position, Palette.CREAM, 1.0)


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

	_msg = _make_label(14, Palette.WHITE, Vector2(20, 236), 320,
			HORIZONTAL_ALIGNMENT_CENTER)
	_hint = _make_label(10, Palette.MAUVE, Vector2(20, 258), 320,
			HORIZONTAL_ALIGNMENT_CENTER)

	_bite_mark = _make_label(26, Palette.GOLD, Vector2.ZERO, 20,
			HORIZONTAL_ALIGNMENT_CENTER)
	_bite_mark.text = "!"
	_bite_mark.visible = false

	var journal_btn := Button.new()
	journal_btn.text = "Defter"
	journal_btn.position = Vector2(10, 592)
	journal_btn.size = Vector2(74, 34)
	journal_btn.pressed.connect(func(): _journal.open())
	add_child(journal_btn)

	var sell_btn := Button.new()
	sell_btn.text = "Canta sat"
	sell_btn.position = Vector2(92, 592)
	sell_btn.size = Vector2(88, 34)
	sell_btn.pressed.connect(_sell_satchel)
	add_child(sell_btn)

	var bait_btn := Button.new()
	bait_btn.text = "+Yem"
	bait_btn.position = Vector2(188, 592)
	bait_btn.size = Vector2(62, 34)
	bait_btn.pressed.connect(func():
		Game.bait += 10
		Game.bait_changed.emit(Game.bait))
	add_child(bait_btn)

	_time_button = Button.new()
	_time_button.position = Vector2(258, 592)
	_time_button.size = Vector2(92, 34)
	_time_button.pressed.connect(func():
		Game.time_band = (Game.time_band + 1) % 4
		Game.save_game()
		_refresh_hud())
	add_child(_time_button)


func _build_widgets() -> void:
	_reel = ReelMinigame.new()
	_reel.position = Vector2(252, 148)
	_reel.size = Vector2(94, 330)
	_reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.finished.connect(_on_reel_finished)
	add_child(_reel)

	_power = PowerMeter.new()
	_power.position = Vector2(40, 556)
	_power.size = Vector2(280, 16)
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
	_bait_label.text = "Yem: %d" % Game.bait
	var d := Game.dex_completion()
	_dex_label.text = "Defter: %d / %d" % [d.x, d.y]
	if _time_button != null:
		_time_button.text = TIME_NAMES[Game.time_band]


func _sell_satchel() -> void:
	if Game.satchel.is_empty():
		_msg.text = "Canta bos."
		return
	var total := 0
	for r in Game.satchel:
		total += int(r["value"])
	var count := Game.satchel.size()
	Game.satchel.clear()
	Game.add_money(total)
	Game.save_game()
	_msg.text = "%d balik, %d TL" % [count, total]
	_hint.text = "(dukkan gelince pismis fiyatina satacagiz)"


## ---------------------------------------------------------------- durumlar

func _enter_idle(message := "") -> void:
	state = State.IDLE
	_bite_mark.visible = false
	_reel.stop()
	bobber.position = DOCK_BOB
	if message != "":
		_msg.text = message
	_hint.text = "basili tut = guc,  birak = at"
	_line_layer.queue_redraw()


func _begin_charge() -> void:
	if Game.bait <= 0:
		_msg.text = "Yem bitti."
		_hint.text = "asagidan yem al"
		return
	state = State.CHARGING
	_msg.text = ""
	_hint.text = "birak"
	_power.begin()


func _release_cast() -> void:
	_cast_power = _power.finish()
	if not Game.spend_bait():
		_enter_idle("Yem bitti.")
		return
	state = State.FLYING
	var target := Vector2(
		lerpf(236.0, 56.0, _cast_power),
		lerpf(498.0, 326.0, _cast_power))
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(bobber, "position", target, 0.45)
	tween.finished.connect(_on_cast_landed)
	_msg.text = ""
	_hint.text = "bekle..."


func _on_cast_landed() -> void:
	if state != State.FLYING:
		return
	state = State.WAITING
	_hooked = Game.roll_fish(_cast_power)
	_timer = randf_range(WAIT_MIN, WAIT_MAX)


func _enter_bite() -> void:
	state = State.BITE
	_timer = BITE_WINDOW
	_bite_mark.position = bobber.position + Vector2(-10, -42)
	_bite_mark.visible = true
	_msg.text = ""
	_hint.text = "DOKUN!"
	Input.vibrate_handheld(60)


func _enter_reeling() -> void:
	state = State.REELING
	_bite_mark.visible = false
	_msg.text = ""
	_hint.text = "basili tut = yukari"
	_reel.start(_hooked, Game.bar_size())


func _on_reel_finished(success: bool, performance: float) -> void:
	if success:
		var record := Game.register_catch(_hooked, performance)
		state = State.RESULT
		_card.show_catch(record, _hooked)
	else:
		_enter_idle("Kacti.")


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
				_enter_idle("Kacirdi. Yem gitti.")


## ---------------------------------------------------------------- girdi

func _unhandled_input(event: InputEvent) -> void:
	if _journal.visible:
		return
	var down := false
	var up := false

	if event is InputEventScreenTouch:
		down = event.pressed
		up = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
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
				_enter_idle("Tekrar?")
