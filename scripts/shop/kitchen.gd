extends Control
## Dedenin mutfagi.
##
## Tasarim referansi: TapBlaze'in "Good Coffee, Great Coffee" mutfagi.
## Oradan alinan dersler:
##   - tek ekran, menu yok, her sey ayni anda gorunur
##   - nesneler IRI ve dogrudan tutulabilir
##   - bos yuvalar KESIKLI cerceveyle "buraya bir sey gelecek" der
##   - yapilmakta olan is tezgahta durur, gizlenmez
##
## Etkilesim: basili tut -> esya parmaga yapisir -> uygun yere surukle ->
## birak. Bos yere birakirsan esya yerine doner. Dokun-sec yok; her sey el.
##
## Tarif gercek: cips IKI KEZ kizar (once yumusasin diye dusuk, sonra
## kitirlasin diye yuksek), balik una bulanir, sonra birali hamura batar.

enum FishState { NONE, WHOLE, CUT, FLOURED, BATTERED, FRYING, FRIED, PLATED }
enum ChipState { NONE, RAW, FRYING_1, BLANCHED, FRYING_2, FRIED, PLATED }

const CHIP_FRY_1 := 9.0    ## haslama
const CHIP_FRY_2 := 7.0    ## kitirlastirma
const FISH_FRY := 11.0
const BURN_AFTER := 9.0    ## bu kadar fazladan beklerse kararmaya baslar
const CUT_NEEDED := 1.0
## Baligi ayirmak icin parmagin kat etmesi gereken toplam yol (piksel).
const CUT_LENGTH := 230.0
## Androidin gezinme cubugu ekranin en altinda duruyor; oraya konan
## buton dokunusu oyuna degil sisteme gider. Alt kenardan bosluk sart.
const BOTTOM_SAFE := 42.0


## Pismis yemek ham baligin kac katina satilir.
const DISH_MULTIPLIER := 3.2
const QUALITY_FLOOR := 0.55

const CUSTOMERS := [
	"Table by the window", "The regular", "Two lads from the yard",
	"Woman with the dog", "Lad on his lunch break", "The postman",
]

## --- durum ---
var fish_state: FishState = FishState.NONE
var chip_state: ChipState = ChipState.NONE
var _selected: Dictionary = {}
var _selected_fish: FishData

var _cut := 0.0              ## 0-1, bicakla kesme ilerlemesi
var _fish_timer := 0.0
var _chip_timer := 0.0
var _sauce := 0.0            ## 0-1, tabaga sikilan sos
var _skimmer_loaded := false ## kevgirde cips var mi
var _customer := ""

## Gelistirici pilotu: tum tarifi kendi kendine oynar.
##   godot . res://scenes/kitchen.tscn ++ --demo
## Gercek dokunus yerine gecmez ama mantigi ve her asamanin gorunusunu
## dogrular.
var _demo := false
var _demo_step := 0
var _demo_wait := 0.0
var _demo_t := 0.0

var _held := ""              ## "", "knife", "fillet", "skimmer", "sauce"
var _finger := Vector2.ZERO
var _held_from := Vector2.ZERO
var _last_cut := Vector2.ZERO
var _pointer_down := false
var _return_t := 0.0
var _return_what := ""
var _flash := {}             ## bolge adi -> parlama suresi

## --- yerlesim (hepsi _layout icinde hesaplanir) ---
var _shelf := Rect2()
var _z_flour := Rect2()
var _z_batter := Rect2()
var _z_sauce_home := Rect2()
var _z_fryer := Rect2()
var _z_well_chips := Rect2()
var _z_well_fish := Rect2()
var _z_board := Rect2()
var _z_knife_home := Rect2()
var _z_skimmer_home := Rect2()
var _z_potato := Rect2()
var _z_plate := Rect2()
var _z_plate_fish := Rect2()
var _z_plate_chips := Rect2()

var _spr := {}
var _msg: Label
var _ticket: Label
var _money: Label
var _serve_btn: Button
var _back_btn: Button


func _ready() -> void:
	_load_sprites()
	_build_ui()
	_layout()
	resized.connect(_layout)
	Audio.ambience("amb_shop")
	Audio.attach_click_sounds(self)
	_new_order()
	_demo = OS.get_cmdline_user_args().has("--demo")
	set_process(true)


func _load_sprites() -> void:
	for n in ["knife", "skimmer", "flour_tray", "batter_bowl", "plate",
			"sauce", "salt", "vinegar", "potato", "chips", "fillet"]:
		var path := "res://assets/sprites/kitchen/%s.png" % n
		if ResourceLoader.exists(path):
			_spr[n] = load(path)
	# Arka plan COCUK DUGUM DEGIL: kok Control'un _draw() cagrisi
	# cocuklarinin altinda kalir, yani cocuk arka plan her seyi orterdi.
	if ResourceLoader.exists("res://assets/sprites/shop_bg.png"):
		_spr["bg"] = load("res://assets/sprites/shop_bg.png")


func _build_ui() -> void:
	_money = _label(13, Palette.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_ticket = _label(11, Palette.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_msg = _label(11, Palette.AQUA, HORIZONTAL_ALIGNMENT_CENTER)

	_serve_btn = Button.new()
	_serve_btn.text = "Serve it"
	_serve_btn.pressed.connect(_serve)
	_serve_btn.visible = false
	add_child(_serve_btn)

	_back_btn = Button.new()
	_back_btn.text = "Back to the lake"
	_back_btn.pressed.connect(func():
		Game.save_game()
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	add_child(_back_btn)


func _label(fsize: int, col: Color, align: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Palette.NIGHT0)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Referanstaki gibi: raf ustte, pisirme ortada, tezgah altta.
## Hepsi ekran oranina gore, cunku telefonlar 16:9'dan 20:9'a degisiyor.
func _layout() -> void:
	var w := size.x
	var h := size.y

	_money.position = Vector2(10, 5)
	_money.size = Vector2(150, 20)
	_ticket.position = Vector2(10, 24)
	_ticket.size = Vector2(w - 20, 18)

	# --- raf: malzemeler ve ALETLER bir sirada, hepsi gorunur ve iri
	var shelf_y := 52.0
	var shelf_h := 64.0
	_shelf = Rect2(0, shelf_y, w, shelf_h)
	_z_flour = Rect2(8, shelf_y + 12, 74, 42)
	_z_batter = Rect2(88, shelf_y + 10, 74, 46)
	_z_potato = Rect2(168, shelf_y + 12, 58, 42)
	_z_knife_home = Rect2(232, shelf_y + 18, 62, 26)
	_z_skimmer_home = Rect2(298, shelf_y + 14, 56, 32)

	# --- fritoz: ONDE ve BUYUK
	var fry_y := shelf_y + shelf_h + 22.0
	var fry_h := maxf(108.0, h * 0.15)
	_z_fryer = Rect2(10, fry_y, w - 20, fry_h)
	var well_w := (_z_fryer.size.x - 26.0) * 0.5
	_z_well_chips = Rect2(_z_fryer.position.x + 8, fry_y + 18, well_w, fry_h - 28)
	_z_well_fish = Rect2(_z_fryer.position.x + 18 + well_w, fry_y + 18, well_w, fry_h - 28)

	# --- kesme tahtasi
	var board_y := _z_fryer.end.y + 18.0
	var board_h := maxf(112.0, h * 0.16)
	_z_board = Rect2(16, board_y, w - 32, board_h)

	# --- tabak: kesikli yuvalar tabagin ICINDE
	var plate_y := _z_board.end.y + 20.0
	var plate_h := maxf(100.0, h * 0.13)
	_z_plate = Rect2(40, plate_y, w - 128, plate_h)
	var pc := _z_plate.get_center()
	_z_plate_fish = Rect2(pc.x - 92, pc.y - 20, 86, 40)
	_z_plate_chips = Rect2(pc.x + 6, pc.y - 20, 86, 40)
	# sos tabagin yaninda dursun — kullanildigi yere yakin
	_z_sauce_home = Rect2(w - 72, plate_y + 12, 34, 56)

	_msg.position = Vector2(10, h - BOTTOM_SAFE - 104)
	_msg.size = Vector2(w - 20, 18)
	_serve_btn.position = Vector2(w * 0.5 - 70, h - BOTTOM_SAFE - 82)
	_serve_btn.size = Vector2(140, 36)
	_back_btn.position = Vector2(w * 0.5 - 85, h - BOTTOM_SAFE - 38)
	_back_btn.size = Vector2(170, 36)


## ---------------------------------------------------------------- siparis

func _new_order() -> void:
	_customer = CUSTOMERS[randi() % CUSTOMERS.size()]
	fish_state = FishState.NONE
	chip_state = ChipState.NONE
	_cut = 0.0
	_fish_timer = 0.0
	_chip_timer = 0.0
	_sauce = 0.0
	_skimmer_loaded = false
	_held = ""
	_serve_btn.visible = false
	_selected = {}
	_selected_fish = null

	if Game.satchel.is_empty():
		_ticket.text = "%s — but the satchel is empty." % _customer
		_msg.text = "Go and catch something first."
	else:
		_selected = Game.satchel[0]
		_selected_fish = Game.fish_by_id(StringName(_selected["id"]))
		fish_state = FishState.WHOLE
		_ticket.text = "%s — one %s & chips" % [
			_customer, _selected_fish.display_name if _selected_fish else "fish"]
		_msg.text = "Take the knife to the board."
	_refresh_money()


func _refresh_money() -> void:
	_money.text = "%d g" % Game.money


## ---------------------------------------------------------------- dongu

func _process(delta: float) -> void:
	if _demo:
		_demo_drive(delta)
	if _return_t > 0.0:
		_return_t = maxf(0.0, _return_t - delta * 4.0)

	for k in _flash.keys():
		_flash[k] = maxf(0.0, _flash[k] - delta * 2.5)

	if fish_state == FishState.FRYING:
		_fish_timer += delta
		if _fish_timer >= FISH_FRY:
			fish_state = FishState.FRIED
			_pling("The fish is up.")
	elif fish_state == FishState.FRIED:
		_fish_timer += delta

	if chip_state == ChipState.FRYING_1:
		_chip_timer += delta
		if _chip_timer >= CHIP_FRY_1:
			chip_state = ChipState.BLANCHED
			_pling("Chips are soft. Lift them out to rest.")
	elif chip_state == ChipState.FRYING_2:
		_chip_timer += delta
		if _chip_timer >= CHIP_FRY_2:
			chip_state = ChipState.FRIED
			_pling("Chips are golden.")
	elif chip_state in [ChipState.BLANCHED, ChipState.FRIED]:
		_chip_timer += delta

	_update_serve()
	queue_redraw()


## Pilot: elle yapilacak her hareketi sirayla yapar.
func _demo_drive(delta: float) -> void:
	_demo_t += delta
	_demo_wait -= delta
	if _demo_wait > 0.0:
		return

	match _demo_step:
		0:  # bicagi al ve baligi kes
			_finger = _z_knife_home.get_center()
			_pick_up(_finger)
			_demo_step = 1
			_demo_wait = 0.4
		1:
			var c := _z_board.get_center()
			_finger = c + Vector2(sin(_demo_t * 11.0) * 70.0, 0)
			_drag(_finger)
			if fish_state == FishState.CUT:
				_drop(_finger)
				_demo_step = 2
				_demo_wait = 0.6
		2:  # fileto -> un
			_carry_to("fillet", _z_board.get_center(), _z_flour.get_center(), 3, 0.5)
		3:  # fileto -> hamur
			_carry_to("fillet", _z_board.get_center(), _z_batter.get_center(), 4, 0.5)
		4:  # fileto -> yag
			_carry_to("fillet", _z_board.get_center(), _z_well_fish.get_center(), 5, 0.6)
		5:  # kevgir -> patates
			_carry_to("skimmer", _z_skimmer_home.get_center(), _z_potato.get_center(), 6, 0.5)
		6:  # kevgir -> ilk kizartma
			_carry_to("skimmer", _z_skimmer_home.get_center(), _z_well_chips.get_center(), 7, 0.4)
		7:  # haslama bitsin
			if chip_state == ChipState.BLANCHED:
				_demo_step = 8
		8:  # YAGDAN CIKAR ve geri daldir — oyuncunun yapacagi hareket
			_carry_to("skimmer", _z_well_chips.get_center(), _z_well_chips.get_center(), 9, 0.4)
		9:
			if chip_state == ChipState.FRIED and fish_state == FishState.FRIED:
				_demo_step = 10
		10: # balik -> tabak
			_carry_to("fillet", _z_well_fish.get_center(), _z_plate_fish.get_center(), 11, 0.5)
		11: # cips -> tabak
			_carry_to("skimmer", _z_well_chips.get_center(), _z_plate_chips.get_center(), 12, 0.5)
		12: # sos
			_finger = _z_sauce_home.get_center()
			_pick_up(_finger)
			_demo_step = 13
			_demo_wait = 0.3
		13:
			_finger = _z_plate.get_center()
			_drag(_finger)
			if _sauce >= 0.9:
				_drop(_finger)
				_demo_step = 14
				_demo_wait = 1.5
		14:
			if _serve_btn.visible:
				_serve()
			_demo_step = 15


func _carry_to(what: String, from: Vector2, to: Vector2, next: int,
		pause: float) -> void:
	_finger = from
	_pick_up(_finger)
	if _held != what:
		_demo_step = next
		return
	_finger = to
	_drop(_finger)
	_demo_step = next
	_demo_wait = pause


func _pling(text: String) -> void:
	_msg.text = text
	Audio.play("ready_bell", -3.0)
	Audio.haptic(40)


func _update_serve() -> void:
	var ready := fish_state == FishState.PLATED and chip_state == ChipState.PLATED
	if ready != _serve_btn.visible:
		_serve_btn.visible = ready
		if ready:
			_msg.text = "Sauce it if you like, then serve."


## ---------------------------------------------------------------- girdi

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var press := -1
	var moved := false

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		press = 1 if event.pressed else 0
		_pointer_down = event.pressed
	elif event is InputEventMouseMotion:
		pos = event.position
		# button_mask dokunmatik emulasyonunda her zaman dolu gelmiyor;
		# basili olup olmadigini kendimiz takip ediyoruz.
		moved = _pointer_down
		if not moved:
			return
	else:
		return

	_finger = pos
	if press == 1:
		_pick_up(pos)
	elif press == 0:
		_drop(pos)
	elif moved and _held != "":
		_drag(pos)
	queue_redraw()


func _pick_up(pos: Vector2) -> void:
	if _held != "":
		return
	if _z_knife_home.has_point(pos):
		_grab("knife", _z_knife_home.get_center())
	elif _z_skimmer_home.has_point(pos) or _skimmer_over(pos):
		if _skimmer_over(pos):
			# Yagdan cikariyoruz: cipsler artik kevgirde gorunsun.
			_skimmer_loaded = true
		_grab("skimmer", _z_skimmer_home.get_center())
	elif _z_sauce_home.has_point(pos):
		_grab("sauce", _z_sauce_home.get_center())
	elif _z_board.has_point(pos) and fish_state in [
			FishState.CUT, FishState.FLOURED, FishState.BATTERED]:
		_grab("fillet", _z_board.get_center())
	elif _z_well_fish.grow(12).has_point(pos) and fish_state == FishState.FRIED:
		_grab("fillet", _z_well_fish.get_center())
	else:
		# Bos ele dokunmak: referans oyundaki gibi sessizce hicbir sey olmaz.
		_msg.text = "Nothing to pick up there."


func _skimmer_over(pos: Vector2) -> bool:
	## Kevgir yagin icindeyse oradan da alinabilir.
	return chip_state in [ChipState.BLANCHED, ChipState.FRIED] \
			and _z_well_chips.has_point(pos)


func _grab(what: String, from: Vector2) -> void:
	print("[kit] grab %s  fish=%d chips=%d" % [what, fish_state, chip_state])
	_held = what
	_held_from = from
	_last_cut = Vector2.ZERO
	Audio.play("ui_tap")
	Audio.haptic(18)


func _drag(pos: Vector2) -> void:
	if _held == "knife" and _z_board.has_point(pos) and fish_state == FishState.WHOLE:
		# Kesme parmagin KAT ETTIGI YOLA bagli, olay sayisina degil:
		# hizli ya da yavas cekmen fark etmesin, mesafe onemli olsun.
		if _last_cut == Vector2.ZERO:
			_last_cut = pos
		var moved_px := pos.distance_to(_last_cut)
		_last_cut = pos
		_cut = minf(CUT_NEEDED, _cut + moved_px / CUT_LENGTH)
		Audio.play_varied("knife", -5.0, 0.14, 150)
		if _cut >= CUT_NEEDED:
			fish_state = FishState.CUT
			Audio.play("knife_done", -1.0)
			Audio.haptic(45)
			_flash["board"] = 1.0
			_msg.text = "Two clean fillets. Flour them."
	elif _held == "sauce" and _z_plate.has_point(pos) and _plate_has_food():
		_sauce = minf(1.0, _sauce + 0.02)
		Audio.play_varied("fry_drop", -16.0, 0.2, 120)


func _plate_has_food() -> bool:
	return fish_state == FishState.PLATED or chip_state == ChipState.PLATED


func _drop(pos: Vector2) -> void:
	if _held == "":
		return
	var what := _held
	print("[kit] drop %s at %s  plate=%s  fish=%d chips=%d" % [
		what, pos, _z_plate.has_point(pos), fish_state, chip_state])
	_held = ""

	match what:
		"knife":
			pass  # bicak her zaman yerine doner
		"skimmer":
			_drop_skimmer(pos)
		"fillet":
			_drop_fillet(pos)
		"sauce":
			pass

	_return_what = what
	_return_t = 1.0


## Kevgir mantigi.
##
## Kural: kevgir ya BOS ya DOLU. Yaga indirmek onu bosaltir (cipsler yagda
## kalir), yagdan almak doldurur. Iki kizartma arasindaki "cikar ve geri
## daldir" hareketi boylece dogal calisir.
##
## Onceki surumde yagdan cikarinca kevgir dolu kaliyor ama geri birakinca
## "zaten elinde" deyip ikinci kizartmayi baslatmiyordu: cips sonsuza kadar
## yagda kaliyordu.
func _drop_skimmer(pos: Vector2) -> void:
	# patates kabindan cig cips al
	if _z_potato.grow(12).has_point(pos) and chip_state == ChipState.NONE:
		chip_state = ChipState.RAW
		_skimmer_loaded = true
		Audio.play_varied("ui_tap")
		_msg.text = "Raw chips. First fry — low, just to soften them."
		return

	# yaga indir
	if _z_well_chips.grow(12).has_point(pos):
		if not _skimmer_loaded:
			_msg.text = "The skimmer is empty."
			return
		match chip_state:
			ChipState.RAW:
				chip_state = ChipState.FRYING_1
				_chip_timer = 0.0
				_skimmer_loaded = false
				Audio.play_varied("fry_drop", -2.0)
				Audio.haptic(30)
				_msg.text = "Blanching..."
			ChipState.BLANCHED:
				chip_state = ChipState.FRYING_2
				_chip_timer = 0.0
				_skimmer_loaded = false
				Audio.play_varied("fry_drop", -2.0)
				Audio.haptic(30)
				_msg.text = "Second fry — this is the one that crisps them."
			ChipState.FRIED:
				_msg.text = "They are done. Take them to the plate."
			_:
				pass
		return

	# tabaga bosalt
	if _z_plate.has_point(pos) and chip_state == ChipState.FRIED 			and _skimmer_loaded:
		chip_state = ChipState.PLATED
		_skimmer_loaded = false
		Audio.play_varied("ui_tap", 1.0)
		Audio.haptic(25)
		_flash["plate"] = 1.0
		_msg.text = "Chips on the plate."
		return

	# baska bir yere birakildi: kevgir icindekiyle birlikte yerine doner
	if _skimmer_loaded and chip_state == ChipState.BLANCHED:
		_msg.text = "Blanched. Lower them back in to crisp them up."
	elif _skimmer_loaded and chip_state == ChipState.FRIED:
		_msg.text = "Golden. They want a plate."


func _drop_fillet(pos: Vector2) -> void:
	if _z_flour.grow(12).has_point(pos) and fish_state == FishState.CUT:
		fish_state = FishState.FLOURED
		Audio.play_varied("ui_tap", -2.0, 0.2)
		_flash["flour"] = 1.0
		_msg.text = "Floured. Now into the batter."
		return
	if _z_batter.grow(12).has_point(pos) and fish_state == FishState.FLOURED:
		fish_state = FishState.BATTERED
		Audio.play_varied("plop", -6.0, 1.3)
		_flash["batter"] = 1.0
		_msg.text = "Battered. Into the oil."
		return
	if _z_well_fish.grow(12).has_point(pos) and fish_state == FishState.BATTERED:
		fish_state = FishState.FRYING
		_fish_timer = 0.0
		Audio.play_varied("fry_drop", -1.0)
		Audio.haptic(35)
		_msg.text = "Frying..."
		return
	if _z_plate.has_point(pos) and fish_state == FishState.FRIED:
		fish_state = FishState.PLATED
		Audio.play_varied("ui_tap", 1.0)
		Audio.haptic(25)
		_flash["plate"] = 1.0
		_msg.text = "Fish on the plate."
		return


## ---------------------------------------------------------------- servis

func _quality() -> float:
	var fish_q := 1.0 - clampf((_fish_timer - FISH_FRY) / BURN_AFTER, 0.0, 1.0) * 0.6
	var chip_q := 1.0 - clampf((_chip_timer - CHIP_FRY_2) / BURN_AFTER, 0.0, 1.0) * 0.6
	var sauce_q := 0.6 + 0.4 * _sauce
	return clampf(0.40 * fish_q + 0.40 * chip_q + 0.20 * sauce_q, 0.0, 1.0)


func _serve() -> void:
	if _selected_fish == null:
		return
	var q := _quality()
	var raw_value := int(_selected["value"])
	var dish := int(round(raw_value * DISH_MULTIPLIER))
	var payout := int(round(dish * (QUALITY_FLOOR + (1.0 - QUALITY_FLOOR) * q)))

	Game.remove_from_satchel(_selected)
	Game.dishes_served += 1
	Game.add_money(payout)
	Game.save_game()
	Audio.play("coin")
	Audio.haptic(50)
	_refresh_money()
	_msg.text = "%s paid %d g." % [_customer, payout]
	_new_order()


## ---------------------------------------------------------------- cizim
##
## Her sey tek ekranda ve her sey gorunur. Hicbir asama menude saklanmaz;
## oyuncu baligin hangi halde oldugunu bakarak anlar.

const FLESH := Color("e8c9a8")
const FLOURED_C := Color("f5efdc")
const BATTER_C := Color("e8c87c")
const FRIED_C := Color("c98f3f")
const BURNT_C := Color("7a5236")
const STEEL_BODY := Color("4a5260")
const STEEL_EDGE := Color("8a94a3")
const OIL_HOT := Color("8a6a2d")
const OIL_COLD := Color("6f5626")


func _draw() -> void:
	_draw_background()
	_draw_shelf()
	_draw_fryer()
	_draw_board()
	_draw_plate()
	if _held != "":
		_draw_targets()
		_draw_held()


func _draw_background() -> void:
	if _spr.has("bg"):
		draw_texture_rect(_spr["bg"], Rect2(Vector2.ZERO, size), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT1)


func _panel(r: Rect2, fill: Color, border := Palette.WOOD0) -> void:
	draw_rect(r.grow(2), border)
	draw_rect(r, fill)


func _dashed(r: Rect2, col: Color, dash := 6.0) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var d := a.distance_to(b)
		var steps := maxi(1, int(d / dash))
		for s in steps:
			if s % 2 == 1:
				continue
			draw_line(a.lerp(b, float(s) / steps),
					a.lerp(b, float(s + 1) / steps), col, 2.0)


func _sprite(key: String, centre: Vector2, scale := 1.0,
		tint := Color.WHITE) -> void:
	if not _spr.has(key):
		return
	var tex: Texture2D = _spr[key]
	var sz: Vector2 = tex.get_size() * scale
	draw_texture_rect(tex, Rect2(centre - sz * 0.5, sz), false, tint)


func _glow(key: String) -> float:
	return float(_flash.get(key, 0.0))


func _tiny(text: String, at: Vector2, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)


func _draw_shelf() -> void:
	draw_rect(Rect2(0, _shelf.position.y - 6, size.x, _shelf.size.y + 10),
			Color(Palette.NIGHT0, 0.55))
	draw_rect(Rect2(0, _shelf.end.y + 4, size.x, 3), Palette.WOOD1)

	_sprite("flour_tray", _z_flour.get_center(), 1.8)
	if _glow("flour") > 0.0:
		_dashed(_z_flour, Color(Palette.GOOD, _glow("flour")))

	_sprite("batter_bowl", _z_batter.get_center(), 1.8)
	if _glow("batter") > 0.0:
		_dashed(_z_batter, Color(Palette.GOOD, _glow("batter")))

	_panel(_z_potato, Palette.WOOD1)
	_sprite("potato", _z_potato.get_center() + Vector2(-11, 0), 1.15)
	_sprite("potato", _z_potato.get_center() + Vector2(9, 4), 1.15)

	if _held != "knife":
		_sprite("knife", _z_knife_home.get_center(), 1.55)

	var lab := Color(Palette.MAUVE, 0.95)
	_tiny("flour", Vector2(_z_flour.position.x, _z_flour.end.y + 10), lab)
	_tiny("batter", Vector2(_z_batter.position.x, _z_batter.end.y + 10), lab)
	_tiny("spuds", Vector2(_z_potato.position.x, _z_potato.end.y + 10), lab)
	if _held != "skimmer":
		_sprite("skimmer", _z_skimmer_home.get_center(), 1.3)


func _draw_fryer() -> void:
	_panel(_z_fryer, STEEL_BODY)
	draw_rect(Rect2(_z_fryer.position.x, _z_fryer.position.y,
			_z_fryer.size.x, 5), STEEL_EDGE)

	_draw_well(_z_well_chips, _chip_oil_colour(), _chip_bubbles())
	_draw_well(_z_well_fish, _fish_oil_colour(),
			fish_state == FishState.FRYING)

	if chip_state in [ChipState.FRYING_1, ChipState.FRYING_2,
			ChipState.BLANCHED, ChipState.FRIED] and not _skimmer_loaded:
		_sprite("chips", _z_well_chips.get_center(), 1.5, _chip_colour())
	if fish_state in [FishState.FRYING, FishState.FRIED]:
		_draw_fillets(_z_well_fish.get_center(), 1.7, _fish_colour())

	var lab := Color(Palette.CREAM, 0.85)
	_tiny("chips", _z_well_chips.position + Vector2(2, -4), lab)
	_tiny("fish", _z_well_fish.position + Vector2(2, -4), lab)


func _draw_well(r: Rect2, oil: Color, bubbling: bool) -> void:
	draw_rect(r.grow(2), Color("2b3038"))
	draw_rect(r, oil)
	if not bubbling:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in 9:
		var phase := fmod(t * 1.5 + i * 0.31, 1.0)
		var x := r.position.x + 6 + fmod(i * 17.3, maxf(1.0, r.size.x - 12))
		var y := r.end.y - 3 - phase * (r.size.y - 6)
		draw_circle(Vector2(x, y), 1.6, Color(Palette.WHITE, (1.0 - phase) * 0.5))


func _chip_bubbles() -> bool:
	return chip_state in [ChipState.FRYING_1, ChipState.FRYING_2]


func _chip_oil_colour() -> Color:
	return OIL_HOT if _chip_bubbles() else OIL_COLD


func _fish_oil_colour() -> Color:
	return OIL_HOT if fish_state == FishState.FRYING else OIL_COLD


func _chip_colour() -> Color:
	match chip_state:
		ChipState.RAW:
			return FLOURED_C
		ChipState.FRYING_1:
			return FLOURED_C.lerp(BATTER_C, clampf(_chip_timer / CHIP_FRY_1, 0.0, 1.0))
		ChipState.BLANCHED:
			return BATTER_C
		ChipState.FRYING_2:
			return BATTER_C.lerp(FRIED_C, clampf(_chip_timer / CHIP_FRY_2, 0.0, 1.0))
		_:
			var over := clampf((_chip_timer - CHIP_FRY_2) / BURN_AFTER, 0.0, 1.0)
			return FRIED_C.lerp(BURNT_C, over)


func _fish_colour() -> Color:
	match fish_state:
		FishState.CUT:
			return FLESH
		FishState.FLOURED:
			return FLOURED_C
		FishState.BATTERED:
			return BATTER_C
		FishState.FRYING:
			return BATTER_C.lerp(FRIED_C, clampf(_fish_timer / FISH_FRY, 0.0, 1.0))
		_:
			var over := clampf((_fish_timer - FISH_FRY) / BURN_AFTER, 0.0, 1.0)
			return FRIED_C.lerp(BURNT_C, over)


## Iki fileto yan yana — oyuncu baligin parcalandigini GORSUN.
func _draw_fillets(centre: Vector2, scale: float, tint: Color) -> void:
	_sprite("fillet", centre + Vector2(-2, -7 * scale * 0.5), scale, tint)
	_sprite("fillet", centre + Vector2(3, 7 * scale * 0.5), scale, tint)


func _draw_board() -> void:
	draw_rect(_z_board.grow(4), Palette.NIGHT0)
	draw_rect(_z_board.grow(2), Palette.WOOD0)
	draw_rect(_z_board, Palette.CREAM.lerp(Palette.WOOD2, 0.42))
	var y := _z_board.position.y + 6
	while y < _z_board.end.y:
		draw_rect(Rect2(_z_board.position.x + 4, y, _z_board.size.x - 8, 1),
				Color(Palette.WOOD0, 0.20))
		y += 10
	if _glow("board") > 0.0:
		draw_rect(_z_board, Color(Palette.GOOD, _glow("board") * 0.25))

	var c := _z_board.get_center()
	match fish_state:
		FishState.WHOLE:
			if _selected_fish != null and _selected_fish.sprite != null:
				var sz: Vector2 = _selected_fish.sprite.get_size() * 3.6
				draw_texture_rect(_selected_fish.sprite,
						Rect2(c - sz * 0.5, sz), false)
			_draw_cut_guide(c)
		FishState.CUT, FishState.FLOURED, FishState.BATTERED:
			_draw_fillets(c, 2.8, _fish_colour())
		FishState.NONE:
			_tiny("nothing to prep", c - Vector2(40, 0),
					Color(Palette.MAUVE, 0.9))
		_:
			pass


## Kesme cizgisi: nereden nereye cekecegini gosterir, ilerledikce dolar.
func _draw_cut_guide(c: Vector2) -> void:
	var a := c + Vector2(-52, 0)
	var b := c + Vector2(52, 0)
	for s in 16:
		if s % 2 == 1:
			continue
		draw_line(a.lerp(b, float(s) / 16.0), a.lerp(b, float(s + 1) / 16.0),
				Color(Palette.NIGHT0, 0.55), 2.0)
	if _cut > 0.0:
		draw_line(a, a.lerp(b, _cut), Palette.BAD, 2.5)
	draw_circle(a, 5.0, Color(Palette.WHITE, 0.30))
	draw_circle(a, 3.0, Palette.WHITE)


func _draw_plate() -> void:
	var pscale: float = minf(_z_plate.size.x / 76.0, _z_plate.size.y / 30.0) * 0.92
	_sprite("plate", _z_plate.get_center(), pscale)
	if _held != "sauce":
		_sprite("sauce", _z_sauce_home.get_center(), 1.4)
	if _glow("plate") > 0.0:
		draw_rect(_z_plate, Color(Palette.GOOD, _glow("plate") * 0.18))

	if fish_state == FishState.PLATED:
		_draw_fillets(_z_plate_fish.get_center(), 1.9, _fish_colour())
	else:
		_dashed(_z_plate_fish, Color(Palette.PLUM, 0.55))
	if chip_state == ChipState.PLATED:
		_sprite("chips", _z_plate_chips.get_center(), 1.6, _chip_colour())
	else:
		_dashed(_z_plate_chips, Color(Palette.PLUM, 0.55))

	if _sauce > 0.0:
		var c := _z_plate.get_center()
		var n := int(_sauce * 22)
		for i in n:
			var t := float(i) / 22.0
			var p := c + Vector2(sin(t * 9.0) * 54.0, cos(t * 6.0) * 16.0)
			draw_circle(p, 2.2, Palette.BAD)


## Tasidigin sey nereye gidebilir: kesikli cerceve soyler.
func _draw_targets() -> void:
	var col := Color(Palette.GOLD, 0.9)
	match _held:
		"fillet":
			if fish_state == FishState.CUT:
				_dashed(_z_flour, col)
			elif fish_state == FishState.FLOURED:
				_dashed(_z_batter, col)
			elif fish_state == FishState.BATTERED:
				_dashed(_z_well_fish, col)
			elif fish_state == FishState.FRIED:
				_dashed(_z_plate_fish, col)
		"skimmer":
			if chip_state == ChipState.NONE:
				_dashed(_z_potato, col)
			elif chip_state in [ChipState.RAW, ChipState.BLANCHED]:
				_dashed(_z_well_chips, col)
			elif chip_state == ChipState.FRIED:
				_dashed(_z_plate_chips, col)
		"knife":
			if fish_state == FishState.WHOLE:
				_dashed(_z_board, col)
		"sauce":
			if _plate_has_food():
				_dashed(_z_plate, col)


## Tutulan esya parmagin USTUNDE cizilir — basparmak onu kapatmasin.
func _draw_held() -> void:
	var at := _finger + Vector2(0, -34)
	match _held:
		"knife":
			_sprite("knife", at, 1.3)
		"sauce":
			_sprite("sauce", at, 1.3)
		"skimmer":
			_sprite("skimmer", at, 1.2)
			if _skimmer_loaded:
				_sprite("chips", at + Vector2(-8, -7), 1.0, _chip_colour())
		"fillet":
			_draw_fillets(at, 1.9, _fish_colour())
