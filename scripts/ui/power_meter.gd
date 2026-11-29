class_name PowerMeter
extends Control
## Atis gucu olcer. Basili tutunca ileri geri gider, birakinca o deger kalir.
## Uzaga atmak = nadir balik sansi. Tek parmakla beceri gerektiren tek an.

const SPEED := 1.35  ## tam tur / saniye

var power := 0.0
var _dir := 1.0
var _running := false


func _ready() -> void:
	set_process(false)
	visible = false


func begin() -> void:
	power = 0.0
	_dir = 1.0
	_running = true
	visible = true
	set_process(true)


func finish() -> float:
	_running = false
	set_process(false)
	visible = false
	return power


func _process(delta: float) -> void:
	if not _running:
		return
	power += _dir * SPEED * delta
	if power >= 1.0:
		power = 1.0
		_dir = -1.0
	elif power <= 0.0:
		power = 0.0
		_dir = 1.0
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r.grow(2), Palette.NIGHT0)
	draw_rect(r, Palette.NIGHT1)

	# bolgeler: uzak atis sagda ve daha degerli
	draw_rect(Rect2(0, 0, size.x * 0.45, size.y), Palette.TEAL0)
	draw_rect(Rect2(size.x * 0.45, 0, size.x * 0.3, size.y), Palette.TEAL1)
	draw_rect(Rect2(size.x * 0.75, 0, size.x * 0.25, size.y), Palette.GOLD.darkened(0.25))

	# dolum
	draw_rect(Rect2(0, 0, size.x * power, size.y), Color(Palette.CREAM, 0.30))

	# imlec
	var x := size.x * power
	draw_rect(Rect2(x - 1.5, -3, 3, size.y + 6), Palette.WHITE)
