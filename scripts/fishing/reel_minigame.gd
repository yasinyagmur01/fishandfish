class_name ReelMinigame
extends Control
## Stardew tarzi makara minigame'i, tek parmak icin.
##
## Kural: ekrana basili tut -> cubuk yukari, birak -> asagi duser.
## Balik cubugun icindeyken ilerleme dolar, disindayken bosalir.
##
## Konum birimi: 0.0 = dibi, 1.0 = tepesi (normalize).
## Hissi ayarlamak icin asagidaki sabitleri oynat; baska yere dokunma.

signal finished(success: bool, performance: float, perfect: bool)

## --- his ayarlari ---
const LIFT := 3.6            ## basili tutarken yukari ivme
const GRAVITY := 2.10        ## birakinca asagi ivme
const MAX_SPEED := 1.70
const EDGE_BOUNCE := 0.22    ## kenara carpinca ne kadar geri seker

## EN KISA DOVUS. Bir saniyede biten dovus odul gibi hissetmiyor; en
## kotu baligi KUSURSUZ oynayan biri bile bu kadar ugrasir. FILL_RATE
## bu sureden geri hesaplanir:
##     FILL_RATE = (1 - START_PROGRESS) / (MIN_FIGHT * en_buyuk_fill_mult)
## Sabitleri oynatirsan burayi yeniden hesapla, yoksa taban kacar.
const MIN_FIGHT := 5.5
const START_PROGRESS := 0.20
const FILL_RATE := 0.125      ## saniyede dolum (cubuk baligin uzerindeyken)
const FILL_MULT_MAX := 1.16   ## en kucuk numune

## Dolum yavaslayinca bosalma da yavaslamali, yoksa hicbir balik
## tutulmaz. Onemli olan oran: dolum/bosalma ~3:1.
const DRAIN_BASE := 0.034
const DRAIN_PER_DIFFICULTY := 0.00050
## Uzayan mucadelede gerilim artar — berabere kalmayi onler.
const DRAIN_RAMP := 0.030
const FISH_SPEED_MIN := 0.38
const FISH_SPEED_MAX := 0.88

## Dovus boyunca cubuktan hic cikmamak 5+ saniyede neredeyse imkansiz;
## "kusursuz" artik "neredeyse hic kacirmadin" demek.
const PERFECT_RATIO := 0.92

const PROG_W := 9.0
const GAP := 5.0

var fish: FishData
var bar_size := 0.22

var _bar := 0.3
var _bar_vel := 0.0
var _fish_pos := 0.5
var _fish_target := 0.5
var _retarget_in := 0.0
var _fish_speed := 0.6
var _progress := START_PROGRESS
var _holding := false
var _active := false
var _overlap_time := 0.0
var _total_time := 0.0
var _hit_flash := 0.0
var _was_on_fish := false
## Numune: 0 kucuk ve kolay, 1 rekor boy ve cetin dovus.
var _prize := 0.0
var _fill_mult := 1.0
## Dovusun neredeyse tamamini cubukta gecirdiyse "perfect" — bir yildiz
## bonusu. Dovus uzadigi icin "hic cikmadi" sarti artik ulasilmaz.
var _perfect := true

## Gelistirici: acikken cubugu balik pesinde otomatik surer.
## His ayari yaparken "mukemmel oyuncu" referansi verir.
var autopilot := false
## Her dovusun suresini basar. Denge tablosu binlerce dovus donduruyor,
## orada kapali kalsin.
var verbose := false


func _ready() -> void:
	set_process(false)
	visible = false


func start(f: FishData, player_bar_size: float, prize := 0.0) -> void:
	fish = f
	bar_size = player_bar_size
	_prize = clampf(prize, 0.0, 1.0)
	# Iri numune: daha yavas dolan (uzun suren) ve daha hizli kacan balik.
	_fill_mult = lerpf(FILL_MULT_MAX, 0.74, _prize)
	_perfect = true
	_bar = 0.3
	_bar_vel = 0.0
	_fish_pos = 0.5
	_fish_target = 0.5
	_retarget_in = 0.0
	_fish_speed = lerpf(FISH_SPEED_MIN, FISH_SPEED_MAX, f.difficulty / 100.0)
	_fish_speed *= lerpf(0.85, 1.30, _prize)
	if f.behaviour == FishData.Behaviour.DARTER:
		_fish_speed *= 1.25
	_progress = START_PROGRESS
	_overlap_time = 0.0
	_total_time = 0.0
	_hit_flash = 0.0
	_holding = false
	_was_on_fish = false
	_active = true
	visible = true
	set_process(true)
	queue_redraw()


func stop() -> void:
	_active = false
	visible = false
	set_process(false)


func set_holding(value: bool) -> void:
	_holding = value


func _process(delta: float) -> void:
	if not _active:
		return
	_total_time += delta
	if autopilot:
		# ongorulu surucu: mevcut hizi hesaba katar, yoksa surekli asar.
		_holding = (_fish_pos - _bar) > _bar_vel * 0.38
	_step_bar(delta)
	_step_fish(delta)

	var half := bar_size * 0.5
	var caught := absf(_fish_pos - _bar) <= half
	if caught != _was_on_fish:
		# cubuk baligi yakaladi / kacirdi — cok kisik, sik duyulur
		Audio.play("reel_in" if caught else "reel_out", -7.0, 1.0, 110)
		_was_on_fish = caught
	if caught:
		_overlap_time += delta
		_progress += FILL_RATE * _fill_mult * delta
		_hit_flash = minf(1.0, _hit_flash + delta * 5.0)
	else:
		var drain := DRAIN_BASE + DRAIN_PER_DIFFICULTY * fish.difficulty
		drain *= 1.0 + _total_time * DRAIN_RAMP
		_progress -= drain * delta
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.0)

	_progress = clampf(_progress, 0.0, 1.0)
	# MIN_FIGHT garantisi. Matematik bunu zaten sagliyor; bu satir
	# "hicbir balik su sureden kisada tutulmasin" kuralinin kilidi,
	# ileride sabitler oynadiginda taban kendiliginden korunsun.
	if _total_time < MIN_FIGHT:
		_progress = minf(_progress, 0.995)

	# Denge testinde yuz binlerce adim donuyor; cizim kuyruguna
	# girmek gereksiz ve cok yavas.
	if not autopilot:
		queue_redraw()

	if _progress >= 1.0:
		_end(true)
	elif _progress <= 0.0:
		_end(false)


func _end(success: bool) -> void:
	var performance := 0.0
	if _total_time > 0.01:
		performance = clampf(_overlap_time / _total_time, 0.0, 1.0)
	_perfect = success and performance >= PERFECT_RATIO
	if verbose:
		print("[reel] %-14s diff=%3d prize=%.2f  %5.2fs  overlap=%.2f  %s" % [
				fish.display_name, fish.difficulty, _prize, _total_time,
				performance, "TUTTU" if success else "KACTI"])
	stop()
	finished.emit(success, performance, _perfect)


func _step_bar(delta: float) -> void:
	_bar_vel += (LIFT if _holding else -GRAVITY) * delta
	_bar_vel = clampf(_bar_vel, -MAX_SPEED, MAX_SPEED)
	_bar += _bar_vel * delta

	var half := bar_size * 0.5
	if _bar < half:
		_bar = half
		_bar_vel = maxf(0.0, -_bar_vel * EDGE_BOUNCE)
	elif _bar > 1.0 - half:
		_bar = 1.0 - half
		_bar_vel = minf(0.0, -_bar_vel * EDGE_BOUNCE)


func _step_fish(delta: float) -> void:
	_retarget_in -= delta
	if _retarget_in <= 0.0:
		_pick_target()
	_fish_pos = move_toward(_fish_pos, _fish_target, _fish_speed * delta)


## Zorluk hizi, siçrama mesafesini ve karar sikligini belirler.
## Davranis SADECE karakteri degistirir — zorlugu degil.
## (Yoksa "kolay ama darter" bir balik "zor ama sinker"dan zor olur.)
func _pick_target() -> void:
	var d := fish.difficulty / 100.0
	var jump := lerpf(0.26, 0.92, d)
	var interval := lerpf(1.40, 0.38, d)
	var bias_to := -1.0
	var bias_amount := 0.0

	match fish.behaviour:
		FishData.Behaviour.SMOOTH:
			jump *= 0.60
			interval *= 1.35
		FishData.Behaviour.MIXED:
			pass
		FishData.Behaviour.SINKER:
			bias_to = 0.20
			bias_amount = 0.38
			interval *= 0.95
		FishData.Behaviour.FLOATER:
			bias_to = 0.80
			bias_amount = 0.38
			interval *= 0.95
		FishData.Behaviour.DARTER:
			jump *= 1.15
			interval *= 0.80

	var target := _fish_pos + randf_range(-jump, jump)
	if bias_to >= 0.0:
		target = lerpf(target, bias_to, bias_amount)
	_fish_target = clampf(target, 0.06, 0.94)
	_retarget_in = interval * randf_range(0.75, 1.25)


## ---------------------------------------------------------------- cizim

func _draw() -> void:
	if fish == null:
		return
	var track_w := size.x - PROG_W - GAP
	var track := Rect2(0, 0, track_w, size.y)

	# oluk
	draw_rect(track.grow(2), Palette.NIGHT0)
	draw_rect(track, Palette.DEEP)

	# su dokusu — yatay cizgiler
	var line_col := Palette.TEAL0
	var y := 3.0
	while y < size.y:
		draw_rect(Rect2(track.position.x + 2, y, track.size.x - 4, 1), line_col)
		y += 7.0

	# cubuk
	var bar_h := bar_size * track.size.y
	var bar_y := (1.0 - _bar) * track.size.y - bar_h * 0.5
	var bar_rect := Rect2(track.position.x + 1, bar_y, track.size.x - 2, bar_h)
	var bar_col: Color = Palette.GOLD if _hit_flash > 0.3 else Palette.TEAL1
	draw_rect(bar_rect, Color(bar_col, 0.42))
	draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x, 2)), bar_col)
	draw_rect(Rect2(bar_rect.position + Vector2(0, bar_rect.size.y - 2),
			Vector2(bar_rect.size.x, 2)), bar_col)

	# balik
	var fish_y := (1.0 - _fish_pos) * track.size.y
	if fish.sprite != null:
		# Numune irilestikce ikon da buyur: oyuncu dovusun basinda
		# ne yakaladigini gorur.
		var isize: Vector2 = fish.sprite.get_size() * lerpf(0.85, 1.45, _prize)
		draw_texture_rect(fish.sprite, Rect2(
				track.position.x + (track.size.x - isize.x) * 0.5,
				fish_y - isize.y * 0.5, isize.x, isize.y), false)
	else:
		draw_rect(Rect2(track.position.x + 8, fish_y - 5, 16, 10), Palette.CREAM)

	# ilerleme sutunu
	var prog_x := size.x - PROG_W
	draw_rect(Rect2(prog_x - 2, -2, PROG_W + 4, size.y + 4), Palette.NIGHT0)
	draw_rect(Rect2(prog_x, 0, PROG_W, size.y), Palette.NIGHT1)
	var fill_h := _progress * size.y
	var fill_col: Color = Palette.BAD.lerp(Palette.GOOD, _progress)
	draw_rect(Rect2(prog_x, size.y - fill_h, PROG_W, fill_h), fill_col)
