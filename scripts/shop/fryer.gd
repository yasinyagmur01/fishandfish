class_name Fryer
extends Control
## Fritoz. Oyunun tek "zaman baskisi" kaynagi — ama ceza yok.
##
## Patatesler kizarirken sen baligi hazirliyorsun. Kimse seni acele
## ettirmiyor; sadece kizarmis patatesi bekletmek istemiyorsun.
## Bu, sayacli bir gorevden cok daha nazik ve cok daha etkili.

signal became_ready

enum Contents { CHIPS, FISH }
enum Stage { EMPTY, FRYING, READY, DARKENING }

@export var contents: Contents = Contents.CHIPS
@export var cook_time := 22.0
@export var grace := 10.0     ## mukemmel kaldigi sure
@export var burn_time := 30.0 ## sonra kaliteyi dibe cektigi sure

var stage: Stage = Stage.EMPTY
var elapsed := 0.0
var _bubble := 0.0
var _announced := false

var _label: Label
var _sizzle: AudioStreamPlayer


func _ready() -> void:
	set_process(false)
	_sizzle = AudioStreamPlayer.new()
	_sizzle.bus = "SFX"
	_sizzle.volume_db = -16.0
	add_child(_sizzle)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 10)
	_label.add_theme_color_override("font_color", Palette.CREAM)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_refresh_label()


func _exit_tree() -> void:
	if _sizzle != null:
		_sizzle.stop()
		_sizzle.stream = null


func reset() -> void:
	stage = Stage.EMPTY
	elapsed = 0.0
	_announced = false
	_sizzle.stop()
	set_process(false)
	_refresh_label()
	queue_redraw()


func drop_in() -> void:
	if stage != Stage.EMPTY:
		return
	stage = Stage.FRYING
	elapsed = 0.0
	_announced = false
	Audio.play_varied("fry_drop", -3.0)
	var loop := Audio.stream("fry_loop")
	if loop != null:
		_sizzle.stream = loop
		_sizzle.pitch_scale = 1.0
		_sizzle.play()
	set_process(true)
	_refresh_label()


func is_busy() -> bool:
	return stage != Stage.EMPTY


## 0-1 arasi kalite. Cig de kotudur, fazla kizarmis da.
func quality() -> float:
	match stage:
		Stage.EMPTY:
			return 0.0
		Stage.FRYING:
			return lerpf(0.30, 1.0, clampf(elapsed / cook_time, 0.0, 1.0))
		Stage.READY:
			return 1.0
		Stage.DARKENING:
			var over := elapsed - cook_time - grace
			return lerpf(1.0, 0.35, clampf(over / burn_time, 0.0, 1.0))
	return 0.0


func _process(delta: float) -> void:
	elapsed += delta
	_bubble += delta

	if stage == Stage.FRYING and elapsed >= cook_time:
		stage = Stage.READY
		if not _announced:
			_announced = true
			became_ready.emit()
			Audio.play("ready_bell", -2.0)
			Audio.haptic(40)
		_refresh_label()
	elif stage == Stage.READY and elapsed >= cook_time + grace:
		stage = Stage.DARKENING
		# yag kizismaya basladi: cizirti biraz tizlesir
		_sizzle.pitch_scale = 1.12
		_refresh_label()

	queue_redraw()


func _refresh_label() -> void:
	_label.size = Vector2(size.x, 14)
	_label.position = Vector2(0, size.y + 2)
	var what := "Chips" if contents == Contents.CHIPS else "Fish"
	match stage:
		Stage.EMPTY:
			_label.text = "%s — tap to drop" % what
			_label.add_theme_color_override("font_color", Palette.MAUVE)
		Stage.FRYING:
			_label.text = "%s frying..." % what
			_label.add_theme_color_override("font_color", Palette.CREAM)
		Stage.READY:
			_label.text = "%s ready!" % what
			_label.add_theme_color_override("font_color", Palette.GOOD)
		Stage.DARKENING:
			_label.text = "%s going dark" % what
			_label.add_theme_color_override("font_color", Palette.BAD)


## ---------------------------------------------------------------- cizim

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)

	# fritoz haznesi
	draw_rect(r.grow(2), Palette.NIGHT0)
	draw_rect(r, Palette.WOOD0)
	var oil := Rect2(r.position + Vector2(3, 8), r.size - Vector2(6, 11))
	draw_rect(oil, Palette.GOLD.darkened(0.55))

	if stage != Stage.EMPTY:
		_draw_food(oil)
		_draw_bubbles(oil)

	# sepet kenari
	draw_rect(Rect2(r.position.x, r.position.y + 4, r.size.x, 3), Palette.WOOD2)

	# zaman cubugu
	var bar := Rect2(r.position.x, r.end.y - 5, r.size.x, 5)
	draw_rect(bar, Palette.NIGHT1)
	if stage != Stage.EMPTY:
		var frac := clampf(elapsed / cook_time, 0.0, 1.0)
		var col: Color = Palette.TEAL1
		if stage == Stage.READY:
			col = Palette.GOOD
		elif stage == Stage.DARKENING:
			col = Palette.BAD
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
		# mukemmel pencere isareti
		if stage != Stage.FRYING:
			var gx := bar.position.x + bar.size.x
			draw_rect(Rect2(gx - 2, bar.position.y - 2, 2, bar.size.y + 4), Palette.WHITE)


func _draw_food(oil: Rect2) -> void:
	var cook := clampf(elapsed / cook_time, 0.0, 1.4)
	var raw: Color = Palette.CREAM
	var done: Color = Palette.GOLD
	var dark: Color = Palette.WOOD0
	var col: Color = raw.lerp(done, minf(1.0, cook))
	if cook > 1.0:
		var over := clampf((elapsed - cook_time - grace) / burn_time, 0.0, 1.0)
		col = col.lerp(dark, over)

	if contents == Contents.CHIPS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1234
		for i in 14:
			var x := oil.position.x + 3 + rng.randf() * (oil.size.x - 10)
			var y := oil.position.y + 3 + rng.randf() * (oil.size.y - 12)
			var tall := rng.randf() < 0.5
			var w := 3.0 if tall else 9.0
			var h := 9.0 if tall else 3.0
			draw_rect(Rect2(x, y, w, h), col)
	else:
		var c := oil.get_center()
		draw_rect(Rect2(c.x - 16, c.y - 7, 32, 14), col)
		draw_rect(Rect2(c.x - 13, c.y - 10, 26, 4), col)
		draw_rect(Rect2(c.x - 13, c.y + 7, 26, 4), col)


func _draw_bubbles(oil: Rect2) -> void:
	for i in 7:
		var phase := fmod(_bubble * 1.6 + i * 0.37, 1.0)
		var x := oil.position.x + 5 + fmod(i * 13.7, maxf(1.0, oil.size.x - 10))
		var y := oil.end.y - 3 - phase * (oil.size.y - 6)
		var a := (1.0 - phase) * 0.5
		draw_circle(Vector2(x, y), 1.5, Color(Palette.WHITE, a))
