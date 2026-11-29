class_name PrepMinigame
extends Control
## Baligi hazirlama: kesim cizgisi boyunca basparmakla kaydirma.
##
## Neden kaydirma: tek elle en dogal hareket bu. Surukle-birak degil,
## tek bir cizgiyi takip etmek — bicak cekmek gibi.
##
## Ceza yok. Elini cizgiden kaldirirsan o cekis bastan baslar, o kadar.
## Hassasiyet sadece yemegin kalitesini (ve parayi) etkiler.

signal finished(accuracy: float)

const BOARD_MARGIN := 14.0
const FISH_SCALE := 9.0        ## 32x20 sprite -> 288x180
const START_TOL := 34.0        ## cekise baslamak icin baslangica yakinlik
const MAX_DEV := 24.0          ## bu kadar sapma = sifir puan
const DONE_T := 0.96

var fish: FishData

var _steps: Array[int] = []
var _step_index := 0
var _strokes: Array = []       ## mevcut adimin cekisleri (piksel uzayinda)
var _stroke_index := 0
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _total_len := 0.0

var _t := 0.0                  ## bu cekiste ne kadar ilerledik (0-1)
var _dragging := false
var _finger := Vector2.ZERO
var _dev_sum := 0.0
var _dev_count := 0
var _stroke_scores: Array[float] = []
var _active := false
var _done := false
var _flash := 0.0

## Gelistirici: cizgiyi otomatik takip eder (hafif titremeyle).
## Zinciri test etmek ve his ayari icin.
var autopilot := false
var _auto_t := 0.0

var _title: Label
var _hint: Label
var _counter: Label


func _ready() -> void:
	visible = false
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_title = _label(15, Palette.WHITE, 8)
	_hint = _label(10, Palette.PEACH, 28)
	_counter = _label(10, Palette.AQUA, 42)


func _label(fsize: int, col: Color, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func start(f: FishData) -> void:
	fish = f
	_steps = f.prep_steps.duplicate()
	if _steps.is_empty():
		_steps = [FishData.Prep.GUT]
	_step_index = 0
	_stroke_scores.clear()
	_active = true
	_done = false
	visible = true
	set_process(true)
	_load_step()


func stop() -> void:
	_active = false
	visible = false
	set_process(false)


func _fish_rect() -> Rect2:
	var w := 32.0 * FISH_SCALE
	var h := 20.0 * FISH_SCALE
	return Rect2((size.x - w) * 0.5, 64.0 + (size.y - 64.0 - h) * 0.5, w, h)


func _load_step() -> void:
	var step: int = _steps[_step_index]
	var rect := _fish_rect()
	_strokes.clear()
	for norm_path in FishData.strokes_for(step):
		var pts := PackedVector2Array()
		for p in norm_path:
			pts.append(rect.position + Vector2(p.x * rect.size.x, p.y * rect.size.y))
		_strokes.append(pts)
	_stroke_index = 0
	_load_stroke()

	_title.size.x = size.x
	_hint.size.x = size.x
	_counter.size.x = size.x
	_title.text = FishData.step_name(step)
	_hint.text = FishData.step_hint(step)
	_update_counter()


func _update_counter() -> void:
	_counter.text = "step %d / %d    pass %d / %d" % [
		_step_index + 1, _steps.size(), _stroke_index + 1, _strokes.size()]


func _load_stroke() -> void:
	_t = 0.0
	_dev_sum = 0.0
	_dev_count = 0
	_dragging = false
	var pts: PackedVector2Array = _strokes[_stroke_index]
	_lengths = PackedFloat32Array()
	_total_len = 0.0
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		_lengths.append(seg)
		_total_len += seg
	queue_redraw()


## Yolun uzerindeki en yakin noktayi bulur. Doner: {t, dist}
func _closest(p: Vector2) -> Dictionary:
	var pts: PackedVector2Array = _strokes[_stroke_index]
	var best_dist := INF
	var best_t := 0.0
	var walked := 0.0
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var ab := b - a
		var len_sq := ab.length_squared()
		var u := 0.0 if len_sq < 0.001 else clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
		var proj := a + ab * u
		var d := p.distance_to(proj)
		if d < best_dist:
			best_dist = d
			best_t = (walked + _lengths[i] * u) / maxf(0.001, _total_len)
		walked += _lengths[i]
	return {"t": best_t, "dist": best_dist}


func _gui_input(event: InputEvent) -> void:
	if not _active:
		return

	var pos := Vector2.ZERO
	var press := -1  ## -1 yok, 1 basildi, 0 birakildi
	var moved := false

	if event is InputEventScreenTouch:
		pos = event.position
		press = 1 if event.pressed else 0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		press = 1 if event.pressed else 0
	elif event is InputEventScreenDrag:
		pos = event.position
		moved = true
	elif event is InputEventMouseMotion:
		pos = event.position
		moved = event.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
		if not moved:
			return
	else:
		return

	_finger = pos

	if press == 1:
		var pts: PackedVector2Array = _strokes[_stroke_index]
		if pos.distance_to(pts[0]) <= START_TOL:
			_dragging = true
			_t = 0.0
			_dev_sum = 0.0
			_dev_count = 0
		queue_redraw()
		return

	if press == 0:
		if _dragging and _t < DONE_T:
			# yarim birakildi: ceza yok, cekis bastan
			_load_stroke()
		_dragging = false
		queue_redraw()
		return

	if moved and _dragging:
		var hit := _closest(pos)
		_dev_sum += minf(float(hit["dist"]), MAX_DEV * 1.5)
		_dev_count += 1
		if float(hit["t"]) > _t:
			if float(hit["t"]) - _t > 0.004:
				Audio.play_varied("knife", -5.0, 0.14, 170)
			_t = float(hit["t"])
		if _t >= DONE_T:
			_complete_stroke()
		queue_redraw()


func _complete_stroke() -> void:
	var avg_dev := _dev_sum / maxf(1.0, _dev_count)
	_stroke_scores.append(clampf(1.0 - avg_dev / MAX_DEV, 0.0, 1.0))
	_dragging = false
	_flash = 1.0
	Audio.play("knife_done", -2.0)
	Audio.haptic(25)

	_stroke_index += 1
	if _stroke_index < _strokes.size():
		_load_stroke()
		_update_counter()
		return

	_step_index += 1
	if _step_index < _steps.size():
		_load_step()
		return

	var total := 0.0
	for s in _stroke_scores:
		total += s
	var accuracy := total / maxf(1.0, _stroke_scores.size())
	_active = false
	_done = true
	set_process(false)
	queue_redraw()
	finished.emit(accuracy)


func _process(delta: float) -> void:
	if autopilot and _active:
		_auto_drive(delta)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 2.5)
		queue_redraw()


## Otomatik surucu: cizgi boyunca sabit hizda ilerler, biraz titrer.
func _auto_drive(delta: float) -> void:
	if not _dragging:
		_dragging = true
		_t = 0.0
		_dev_sum = 0.0
		_dev_count = 0
		_auto_t = 0.0
	_auto_t += delta
	_t = minf(1.0, _t + delta * 0.85)
	var path := _slice_path(_strokes[_stroke_index], _t)
	var at: Vector2 = path[path.size() - 1]
	_finger = at + Vector2(sin(_auto_t * 17.0) * 3.5, cos(_auto_t * 11.0) * 3.5)
	var hit := _closest(_finger)
	_dev_sum += minf(float(hit["dist"]), MAX_DEV * 1.5)
	_dev_count += 1
	if _t >= DONE_T:
		_complete_stroke()
	queue_redraw()


## ---------------------------------------------------------------- cizim

func _draw() -> void:
	if fish == null or _strokes.is_empty():
		return

	# kesme tahtasi
	var board := _fish_rect().grow(BOARD_MARGIN)
	var board_col: Color = Palette.CREAM.lerp(Palette.WOOD2, 0.42)
	draw_rect(board.grow(4), Palette.NIGHT0)
	draw_rect(board.grow(2), Palette.WOOD0)
	draw_rect(board, board_col)
	var y := board.position.y + 5
	while y < board.end.y:
		draw_rect(Rect2(board.position.x + 3, y, board.size.x - 6, 1),
				Color(Palette.WOOD0, 0.22))
		y += 9

	# balik
	var rect := _fish_rect()
	if fish.sprite != null:
		draw_texture_rect(fish.sprite, rect, false)

	if _done:
		for st in _strokes:
			draw_polyline(st, Color(Palette.CREAM, 0.38), 2.0)
		return

	var pts: PackedVector2Array = _strokes[_stroke_index]

	# tamamlanmis cekisler sonuk kalsin
	for i in _stroke_index:
		var done_pts: PackedVector2Array = _strokes[i]
		draw_polyline(done_pts, Color(Palette.CREAM, 0.30), 2.0)

	# rehber cizgi — kesikli
	_draw_dashed(pts, Color(Palette.NIGHT0, 0.55), 3.0)

	# kat edilen kisim
	if _t > 0.0:
		var travelled := _slice_path(pts, _t)
		if travelled.size() >= 2:
			draw_polyline(travelled, Palette.GOLD, 3.0)

	# baslangic isareti
	var start_col: Color = Palette.GOOD if _dragging else Palette.WHITE
	draw_circle(pts[0], 7.0, Color(start_col, 0.25))
	draw_circle(pts[0], 4.0, start_col)

	# bitis isareti
	draw_circle(pts[pts.size() - 1], 3.0, Color(Palette.CREAM, 0.7))

	# parmak
	if _dragging:
		var hit := _closest(_finger)
		var off: float = float(hit["dist"])
		var col: Color = Palette.GOOD if off < 10.0 else (
				Palette.GOLD if off < MAX_DEV else Palette.BAD)
		draw_circle(_finger, 6.0, Color(col, 0.35))
		draw_circle(_finger, 3.0, col)

	if _flash > 0.0:
		draw_rect(board.grow(3), Color(Palette.GOOD, _flash * 0.22))


func _draw_dashed(pts: PackedVector2Array, col: Color, w: float) -> void:
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var d := a.distance_to(b)
		var steps := maxi(1, int(d / 7.0))
		for s in steps:
			if s % 2 == 1:
				continue
			var t0 := float(s) / steps
			var t1 := float(s + 1) / steps
			draw_line(a.lerp(b, t0), a.lerp(b, t1), col, w)


func _slice_path(pts: PackedVector2Array, upto: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var target := upto * _total_len
	var walked := 0.0
	out.append(pts[0])
	for i in range(pts.size() - 1):
		if walked + _lengths[i] <= target:
			walked += _lengths[i]
			out.append(pts[i + 1])
		else:
			var remain := target - walked
			var u := remain / maxf(0.001, _lengths[i])
			out.append(pts[i].lerp(pts[i + 1], u))
			break
	return out
