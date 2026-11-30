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
## Patates de artik gercek bir is: kaptan al, tezgaha koy, SOY, DOGRA.
## RAW = cubuklara ayrilmis, kizarmaya hazir (tezgahta ya da kevgirde).
enum ChipState { NONE, WHOLE, PEELED, RAW, FRYING_1, BLANCHED, FRYING_2,
		FRIED, PLATED }

const CHIP_FRY_1 := 9.0    ## haslama
const CHIP_FRY_2 := 7.0    ## kitirlastirma
const FISH_FRY := 11.0
const BURN_AFTER := 9.0    ## bu kadar fazladan beklerse kararmaya baslar
const CUT_NEEDED := 1.0
## Baligi ayirmak icin parmagin kat etmesi gereken toplam yol (piksel).
const CUT_LENGTH := 230.0
## Patatesin kabugunu almak ve cubuklara ayirmak icin ayni olcu.
## Soymak uzun ve monoton olmamali; dogramak bicak isi oldugu icin kisa.
const PEEL_LENGTH := 190.0
const CHOP_LENGTH := 150.0
## Yukseltmeler. Hicbiri daha cok para vermez; hepsi isi okunur kilar.
const UPGRADES := [
	{"id": "honed_knife", "name": "Honed knife", "price": 90,
	 "desc": "Cuts through in half the strokes."},
	{"id": "measured", "name": "Measured bottles", "price": 150,
	 "desc": "Shows how much you have poured, in words."},
	{"id": "timer_bell", "name": "Fryer timer", "price": 220,
	 "desc": "Marks the window where the chips are golden."},
]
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
var _peel := 0.0             ## 0-1, patatesin kabugu
var _chop := 0.0             ## 0-1, patatesin cubuklara ayrilmasi
var _fish_timer := 0.0
var _chip_timer := 0.0
var _skimmer_loaded := false ## kevgirde cips var mi

## --- siparis ve musteri ---
var order: Order
var _happy := 1.0            ## 1 = keyfi yerinde, 0 = sabri bitti
var _happy_frozen := false   ## tabaklama ani ve tarif karti sirasinda durur
var _asked := false          ## "Ne?" soruldu mu

## --- tabaga eklenenler (0-1, basili tuttukca artar) ---
var _salt := 0.0
var _vinegar := 0.0
var _sauce := 0.0
## Sosla tabaga cizilen sekil — tamamen ifade, puani etkilemez.
var _doodle: PackedVector2Array = PackedVector2Array()
## Cipsler tabaga konduklari anda ne kadar kizarmisti
var _chips_done := Order.Done.GOLDEN
## Musteriler arasi bosluk. Odeme satiri okunsun, tezgah bir an bos
## kalsin, sonraki musteri gelsin.
var _between := 0.0

## Gelistirici pilotu: tum tarifi kendi kendine oynar.
##   godot . res://scenes/kitchen.tscn ++ --demo
## Gercek dokunus yerine gecmez ama mantigi ve her asamanin gorunusunu
## dogrular.
var _demo := false
var _demo_step := 0
var _demo_wait := 0.0
var _demo_t := 0.0
var _panel_shot := false
var _shots_taken := {}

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
## Tezgah ikiye bolundu: solda balik, sagda patates. Ikisi de bastan
## orada duruyor, yani sirayi oyuncu seciyor. Cips 16 saniye kizariyor,
## balik 11; once patatese girmek dogru hamle ama kimse soylemiyor.
var _z_board_fish := Rect2()
var _z_board_spud := Rect2()
var _z_peeler_home := Rect2()
var _z_knife_home := Rect2()
var _z_skimmer_home := Rect2()
var _z_potato := Rect2()
var _z_plate := Rect2()
var _z_plate_fish := Rect2()
var _z_plate_chips := Rect2()
var _z_salt_home := Rect2()
var _z_vinegar_home := Rect2()

var _spr := {}
var _msg: Label
var _ticket: Label
var _money: Label
var _serve_btn: Button
var _back_btn: Button
var _what_btn: Button
var _recipe_btn: Button
var _recipe_panel: Control
var _upgrade_panel: Control
var _upgrade_btn: Button
var _customer_label: Label
var _request_label: Label
var _day_label: Label
var _day_panel: DayPanel


func _ready() -> void:
	_load_sprites()
	_build_ui()
	_layout()
	resized.connect(_layout)
	Audio.ambience("amb_shop")
	Audio.attach_click_sounds(self)
	_demo = OS.get_cmdline_user_args().has("--demo")
	if _demo:
		_stock_for_demo()
	# Dukkana girmek servisi acar. Aksam sayili musteri gelir; cok is
	# cikarmak degil, gelen uc dort tabaga ugrasmak esas.
	if Game.phase != Game.Phase.EVENING:
		Game.open_service()
	if Game.customers_left <= 0:
		_service_over()
	else:
		_new_order()
	set_process(true)


## Pilot icin tezgahi doldurur: dogrulama kaydin icindekine bagli olmasin.
func _stock_for_demo() -> void:
	while Game.satchel.size() < Game.SERVICE_CUSTOMERS + 1:
		var f: FishData = Game.all_fish[0]
		Game.satchel.append({
			"id": String(f.id), "name": f.display_name,
			"length_cm": 28.0, "stars": 2,
			"value": f.value_for(28.0, 2), "source": "demo",
		})


func _load_sprites() -> void:
	for n in ["knife", "skimmer", "flour_tray", "batter_bowl", "plate",
			"sauce", "salt", "vinegar", "potato", "potato_peeled", "peeler",
			"chips", "fillet"]:
		var path := "res://assets/sprites/kitchen/%s.png" % n
		if ResourceLoader.exists(path):
			_spr[n] = load(path)
	# Arka plan COCUK DUGUM DEGIL: kok Control'un _draw() cagrisi
	# cocuklarinin altinda kalir, yani cocuk arka plan her seyi orterdi.
	if ResourceLoader.exists("res://assets/sprites/shop_bg.png"):
		_spr["bg"] = load("res://assets/sprites/shop_bg.png")


func _build_ui() -> void:
	_money = _label(13, Palette.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_customer_label = _label(11, Palette.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_request_label = _label(11, Palette.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_request_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket = _label(10, Palette.AQUA, HORIZONTAL_ALIGNMENT_LEFT)
	_day_label = _label(11, Palette.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
	_msg = _label(11, Palette.AQUA, HORIZONTAL_ALIGNMENT_CENTER)

	_what_btn = Button.new()
	_what_btn.text = "What?"
	_what_btn.add_theme_font_size_override("font_size", 11)
	_what_btn.pressed.connect(_ask_what)
	add_child(_what_btn)

	_recipe_btn = Button.new()
	_recipe_btn.text = "Recipe"
	_recipe_btn.add_theme_font_size_override("font_size", 11)
	_recipe_btn.pressed.connect(_toggle_recipe)
	add_child(_recipe_btn)

	_upgrade_btn = Button.new()
	_upgrade_btn.text = "Shop"
	_upgrade_btn.add_theme_font_size_override("font_size", 11)
	_upgrade_btn.pressed.connect(func():
		_upgrade_panel.visible = not _upgrade_panel.visible
		_refresh_upgrades())
	add_child(_upgrade_btn)

	_build_recipe_panel()
	_build_upgrade_panel()

	_serve_btn = Button.new()
	_serve_btn.text = "Serve it"
	_serve_btn.pressed.connect(_serve)
	_serve_btn.visible = false
	add_child(_serve_btn)

	# Servisi erken kapatmak oyuncunun hakki: satchel bosaldiysa ya da
	# bugun bu kadarsa, aksami kendisi bitirir.
	_back_btn = Button.new()
	_back_btn.text = "Call it a night"
	_back_btn.pressed.connect(_service_over)
	add_child(_back_btn)

	_day_panel = DayPanel.new()
	_day_panel.confirmed.connect(func():
		Game.close_service()
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	add_child(_day_panel)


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

	# --- baslik: musteri kendi agziyla konusur
	_money.position = Vector2(10, 4)
	_money.size = Vector2(150, 18)
	_day_label.position = Vector2(w - 176, 6)
	_day_label.size = Vector2(168, 16)
	_customer_label.position = Vector2(10, 20)
	_customer_label.size = Vector2(w - 150, 16)
	_request_label.position = Vector2(10, 34)
	_request_label.size = Vector2(w - 140, 46)
	_ticket.position = Vector2(10, 80)
	_ticket.size = Vector2(w - 20, 14)

	_what_btn.position = Vector2(w - 126, 24)
	_what_btn.size = Vector2(58, 26)
	_recipe_btn.position = Vector2(w - 64, 24)
	_recipe_btn.size = Vector2(56, 26)
	_upgrade_btn.position = Vector2(w - 64, 54)
	_upgrade_btn.size = Vector2(56, 24)

	# --- raf
	# Alet sayisi altiya cikti; raf tasarim genisligine (360) gore
	# olceklenerek bolunuyor, yoksa dar ekranda ust uste biniyorlar.
	var sx := w / 360.0
	var shelf_y := 104.0
	var shelf_h := 54.0
	_shelf = Rect2(0, shelf_y, w, shelf_h)
	_z_flour = Rect2(6 * sx, shelf_y + 10, 64 * sx, 40)
	_z_batter = Rect2(74 * sx, shelf_y + 8, 64 * sx, 44)
	_z_potato = Rect2(142 * sx, shelf_y + 10, 52 * sx, 40)
	_z_peeler_home = Rect2(202 * sx, shelf_y + 16, 46 * sx, 24)
	_z_knife_home = Rect2(252 * sx, shelf_y + 16, 52 * sx, 24)
	_z_skimmer_home = Rect2(308 * sx, shelf_y + 12, 46 * sx, 30)

	# --- fritoz
	var fry_y := shelf_y + shelf_h + 14.0
	var fry_h := maxf(94.0, h * 0.145)
	_z_fryer = Rect2(10, fry_y, w - 20, fry_h)
	var well_w := (_z_fryer.size.x - 26.0) * 0.5
	_z_well_chips = Rect2(_z_fryer.position.x + 8, fry_y + 16, well_w, fry_h - 24)
	_z_well_fish = Rect2(_z_fryer.position.x + 18 + well_w, fry_y + 16, well_w, fry_h - 24)

	# --- kesme tahtasi
	var board_y := _z_fryer.end.y + 14.0
	var board_h := maxf(94.0, h * 0.145)
	_z_board = Rect2(16, board_y, w - 32, board_h)
	var split := _z_board.size.x * 0.58
	_z_board_fish = Rect2(_z_board.position.x, board_y, split, board_h)
	_z_board_spud = Rect2(_z_board.position.x + split, board_y,
			_z_board.size.x - split, board_h)

	# --- tabak ve yanindaki baharat sutunu
	# Tabak kalan bosluga gore buyur: uzun ekranda ortada kocaman bos
	# tezgah kalmasin, kisa ekranda da mesajin uzerine binmesin.
	var plate_y := _z_board.end.y + 20.0
	var plate_h := clampf(h - BOTTOM_SAFE - 116.0 - plate_y, 78.0, 132.0)
	_z_plate = Rect2(28, plate_y, w - 136, plate_h)
	var pc := _z_plate.get_center()
	_z_plate_fish = Rect2(pc.x - 80, pc.y - 18, 76, 36)
	_z_plate_chips = Rect2(pc.x + 4, pc.y - 18, 76, 36)

	var col_x := _z_plate.end.x + 10.0
	_z_sauce_home = Rect2(col_x, plate_y + 4, 30, 50)
	_z_salt_home = Rect2(col_x + 36, plate_y + 10, 24, 38)
	_z_vinegar_home = Rect2(col_x + 68, plate_y + 2, 26, 52)

	_msg.position = Vector2(10, h - BOTTOM_SAFE - 104)
	_msg.size = Vector2(w - 20, 18)
	_serve_btn.position = Vector2(w * 0.5 - 70, h - BOTTOM_SAFE - 82)
	_serve_btn.size = Vector2(140, 36)
	_back_btn.position = Vector2(w * 0.5 - 85, h - BOTTOM_SAFE - 38)
	_back_btn.size = Vector2(170, 36)

	if _recipe_panel != null:
		_recipe_panel.position = Vector2(20, 110)
		_recipe_panel.size = Vector2(w - 40, h - 260)
	if _upgrade_panel != null:
		_upgrade_panel.position = Vector2(28, 140)
		_upgrade_panel.size = Vector2(w - 56, 300)


## Dedenin tarif karti. Serbestce acilir ve ACIKKEN MUSTERI BEKLEMEZ —
## referans oyunda da tarife bakmak musteriyi uzmuyor.
func _build_recipe_panel() -> void:
	_recipe_panel = PanelContainer.new()
	_recipe_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.NIGHT0, 0.97)
	style.border_color = Palette.WOOD1
	style.set_border_width_all(3)
	for m in ["content_margin_left", "content_margin_right",
			"content_margin_top", "content_margin_bottom"]:
		style.set(m, 14)
	_recipe_panel.add_theme_stylebox_override("panel", style)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_recipe_panel.add_child(col)

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Palette.GOLD)
	title.text = "Grandad's card"
	col.add_child(title)

	var body := Label.new()
	body.add_theme_font_size_override("font_size", 10)
	body.add_theme_color_override("font_color", Palette.CREAM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = """FISH
1. Knife along the board until it falls into two fillets.
2. Through the flour.
3. Into the beer batter.
4. Into the oil. Lift it out when it's golden.

CHIPS
1. Carry a spud from the bin to the right of the board.
2. Peeler along it until the skin is off.
3. Knife across it until it falls into chips.
4. Skimmer onto the board to scoop them, then into the oil —
   first fry, low, just to soften.
5. Lift it out, lower it back in — second fry, this is the one
   that crisps them.
6. Lift out soft for pale chips, late for crispy.

FINISH
Salt, vinegar, sauce on the plate. Hold the bottle to pour.
Nothing said about them means normal.
While both are plated, nobody is waiting — take your time."""
	col.add_child(body)

	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(_toggle_recipe)
	col.add_child(close)
	add_child(_recipe_panel)


func _build_upgrade_panel() -> void:
	_upgrade_panel = PanelContainer.new()
	_upgrade_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.NIGHT0, 0.97)
	style.border_color = Palette.WOOD1
	style.set_border_width_all(3)
	for m in ["content_margin_left", "content_margin_right",
			"content_margin_top", "content_margin_bottom"]:
		style.set(m, 12)
	_upgrade_panel.add_theme_stylebox_override("panel", style)

	var col := VBoxContainer.new()
	col.name = "List"
	col.add_theme_constant_override("separation", 8)
	_upgrade_panel.add_child(col)
	add_child(_upgrade_panel)


func _refresh_upgrades() -> void:
	var col: VBoxContainer = _upgrade_panel.get_node("List")
	for c in col.get_children():
		c.queue_free()

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Palette.GOLD)
	title.text = "Kit — %d g" % Game.money
	col.add_child(title)

	for up in UPGRADES:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		var owned: bool = Game.has_upgrade(up["id"])

		var name_label := Label.new()
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.add_theme_color_override("font_color",
				Palette.GOOD if owned else Palette.WHITE)
		name_label.text = "%s — %s" % [up["name"],
				"owned" if owned else "%d g" % up["price"]]
		row.add_child(name_label)

		var desc := Label.new()
		desc.add_theme_font_size_override("font_size", 10)
		desc.add_theme_color_override("font_color", Palette.MAUVE)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.text = up["desc"]
		row.add_child(desc)

		if not owned:
			var buy := Button.new()
			buy.text = "Buy"
			buy.disabled = Game.money < int(up["price"])
			buy.pressed.connect(func():
				if Game.buy_upgrade(up["id"], int(up["price"])):
					Audio.play("coin", -3.0)
					_refresh_money()
					_refresh_upgrades())
			row.add_child(buy)
		col.add_child(row)

	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): _upgrade_panel.visible = false)
	col.add_child(close)
	Audio.attach_click_sounds(col)


func _toggle_recipe() -> void:
	_recipe_panel.visible = not _recipe_panel.visible


## Musteri lafi dolandirdiysa acikca sor. Kucuk bir keyif bedeli var.
func _ask_what() -> void:
	if order == null or _asked:
		return
	_asked = true
	_happy = maxf(0.0, _happy - 0.08)
	_ticket.text = order.plain()
	_what_btn.disabled = true
	Audio.play("ui_tap")


## ---------------------------------------------------------------- siparis

func _new_order() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	order = Order.make(rng)

	fish_state = FishState.NONE
	chip_state = ChipState.NONE
	_cut = 0.0
	_peel = 0.0
	_chop = 0.0
	_fish_timer = 0.0
	_chip_timer = 0.0
	_salt = 0.0
	_vinegar = 0.0
	_sauce = 0.0
	_doodle = PackedVector2Array()
	_chips_done = Order.Done.GOLDEN
	_skimmer_loaded = false
	_held = ""
	_happy = 1.0
	_happy_frozen = false
	_asked = false
	_what_btn.disabled = false
	_serve_btn.visible = false
	_selected = {}
	_selected_fish = null

	_customer_label.text = order.customer
	_request_label.text = "\"%s\"" % order.request
	_ticket.text = ""
	_between = 0.0
	# Pilot her musteriyi bastan oynar.
	_demo_step = 0
	_demo_wait = 0.3

	if Game.satchel.is_empty():
		_msg.text = "Satchel is empty — call it a night."
	else:
		_selected = Game.satchel[0]
		_selected_fish = Game.fish_by_id(StringName(_selected["id"]))
		fish_state = FishState.WHOLE
		_msg.text = "Take the knife to the board."
	_refresh_money()


func _refresh_money() -> void:
	_money.text = "%d g" % Game.money
	if _day_label != null:
		var left := Game.customers_left
		_day_label.text = "Day %d — evening — %s" % [Game.day,
				"%d to go" % left if left > 0 else "last one"]


## ---------------------------------------------------------------- dongu

func _process(delta: float) -> void:
	if _between > 0.0:
		_between = maxf(0.0, _between - delta)
		if _between <= 0.0:
			_new_order()
	if _demo:
		if _day_panel.visible:
			if not _panel_shot:
				_panel_shot = true
				Game.shot("service_over")
				return
			_day_panel.confirm()
			return
		if order != null:
			_demo_drive(delta)
	if _return_t > 0.0:
		_return_t = maxf(0.0, _return_t - delta * 4.0)

	for k in _flash.keys():
		_flash[k] = maxf(0.0, _flash[k] - delta * 2.5)

	# Tabaklama ani ve tarif karti aciklen musteri beklemez.
	_happy_frozen = _recipe_panel.visible or (
			fish_state == FishState.PLATED and chip_state == ChipState.PLATED)
	if order != null and not _happy_frozen and fish_state != FishState.NONE:
		_happy = maxf(0.0, _happy - delta / order.patience)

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
			_demo_wait = 0.3
		1:
			_swipe(_z_board_fish.get_center(), 70.0)
			if fish_state == FishState.CUT:
				_drop(_finger)
				_demo_step = 2
				_demo_wait = 0.4
		2:  # fileto -> un
			_carry_to("fillet", _z_board_fish.get_center(), _z_flour.get_center(), 3, 0.4)
		3:  # fileto -> hamur
			_carry_to("fillet", _z_board_fish.get_center(), _z_batter.get_center(), 4, 0.4)
		4:  # fileto -> yag
			_carry_to("fillet", _z_board_fish.get_center(), _z_well_fish.get_center(), 5, 0.5)
		5:  # patatesi kaptan tezgaha getir
			_carry_to("potato", _z_potato.get_center(), _z_board_spud.get_center(), 6, 0.4)
		6:  # soyacakla kabugunu al
			if _peel > 0.45:
				_demo_shot("peeling")
			if _held != "peeler":
				_finger = _z_peeler_home.get_center()
				_pick_up(_finger)
			_swipe(_z_board_spud.get_center(), 44.0)
			if chip_state == ChipState.PEELED:
				_drop(_finger)
				_demo_step = 7
				_demo_wait = 0.4
		7:  # bicakla cubuklara ayir
			if _chop > 0.45:
				_demo_shot("chopping")
			if _held != "knife":
				_finger = _z_knife_home.get_center()
				_pick_up(_finger)
			_swipe(_z_board_spud.get_center(), 44.0)
			if chip_state == ChipState.RAW:
				_drop(_finger)
				_demo_step = 8
				_demo_wait = 0.4
		8:  # kevgirle tezgahtan al
			_carry_to("skimmer", _z_skimmer_home.get_center(), _z_board_spud.get_center(), 9, 0.4)
		9:  # ilk kizartma
			_carry_to("skimmer", _z_skimmer_home.get_center(), _z_well_chips.get_center(), 10, 0.4)
		10: # haslama bitsin
			if chip_state == ChipState.BLANCHED:
				_demo_step = 11
		11: # YAGDAN CIKAR ve geri daldir — oyuncunun yapacagi hareket
			_carry_to("skimmer", _z_well_chips.get_center(), _z_well_chips.get_center(), 12, 0.4)
		12:
			if chip_state == ChipState.FRIED and fish_state == FishState.FRIED:
				_demo_step = 13
		13: # balik -> tabak
			_carry_to("fillet", _z_well_fish.get_center(), _z_plate_fish.get_center(), 14, 0.5)
		14: # cips -> tabak
			_carry_to("skimmer", _z_well_chips.get_center(), _z_plate_chips.get_center(), 15, 0.5)
		15: # baharatlari siparise gore koy
			_season_step()
		16:
			if _serve_btn.visible:
				_serve()
			_demo_step = 17


## Ayni kareyi bir kez yazar.
func _demo_shot(tag: String) -> void:
	if _shots_taken.has(tag):
		return
	_shots_taken[tag] = true
	Game.shot(tag)


## Pilotun parmagi: verilen noktanin etrafinda ileri geri suruyor.
func _swipe(centre: Vector2, amplitude: float) -> void:
	_finger = centre + Vector2(sin(_demo_t * 11.0) * amplitude, 0.0)
	_drag(_finger)


const DEMO_TARGET := [0.0, 0.38, 0.80]  ## yok / normal / bol


## Pilot: siparişte ne isteniyorsa o kadar dokuyor.
func _season_step() -> void:
	var jobs := [
		["salt", _z_salt_home, _salt, order.salt],
		["vinegar", _z_vinegar_home, _vinegar, order.vinegar],
		["sauce", _z_sauce_home, _sauce, order.sauce],
	]
	for job in jobs:
		var want: float = DEMO_TARGET[int(job[3])]
		var have: float = job[2]
		if have < want - 0.01:
			if _held != job[0]:
				if _held != "":
					_drop(_z_plate.get_center())
				_finger = (job[1] as Rect2).get_center()
				_pick_up(_finger)
			_finger = _z_plate.get_center()
			_drag(_finger)
			return
	if _held != "":
		_drop(_z_plate.get_center())
	_demo_step = 16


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
	elif _z_peeler_home.grow(3).has_point(pos):
		_grab("peeler", _z_peeler_home.get_center())
	elif _z_potato.grow(3).has_point(pos) and chip_state == ChipState.NONE:
		_grab("potato", _z_potato.get_center())
	elif _z_skimmer_home.has_point(pos) or _skimmer_over(pos):
		if _skimmer_over(pos):
			# Yagdan cikariyoruz: cipsler artik kevgirde gorunsun.
			_skimmer_loaded = true
		_grab("skimmer", _z_skimmer_home.get_center())
	elif _z_sauce_home.grow(10).has_point(pos):
		_grab("sauce", _z_sauce_home.get_center())
	elif _z_salt_home.grow(10).has_point(pos):
		_grab("salt", _z_salt_home.get_center())
	elif _z_vinegar_home.grow(10).has_point(pos):
		_grab("vinegar", _z_vinegar_home.get_center())
	elif _z_board_fish.has_point(pos) and fish_state in [
			FishState.CUT, FishState.FLOURED, FishState.BATTERED]:
		_grab("fillet", _z_board_fish.get_center())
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


## Parmagin son olaydan beri kat ettigi yol. Kesmek, soymak ve
## dogramak OLAY SAYISINA degil MESAFEYE bagli: hizli ya da yavas
## cekmen fark etmesin.
func _stroke(pos: Vector2) -> float:
	if _last_cut == Vector2.ZERO:
		_last_cut = pos
	var moved := pos.distance_to(_last_cut)
	_last_cut = pos
	return moved


func _knife_need() -> float:
	return 0.5 if Game.has_upgrade("honed_knife") else 1.0


func _drag(pos: Vector2) -> void:
	var on_fish := _z_board_fish.has_point(pos)
	var on_spud := _z_board_spud.has_point(pos)

	if _held == "knife" and on_fish and fish_state == FishState.WHOLE:
		_cut = minf(CUT_NEEDED, _cut + _stroke(pos) / (CUT_LENGTH * _knife_need()))
		Audio.play_varied("knife", -5.0, 0.14, 150)
		if _cut >= CUT_NEEDED:
			fish_state = FishState.CUT
			Audio.play("knife_done", -1.0)
			Audio.haptic(45)
			_flash["board"] = 1.0
			_msg.text = "Two clean fillets. Flour them."
		return

	if _held == "peeler" and on_spud and chip_state == ChipState.WHOLE:
		_peel = minf(1.0, _peel + _stroke(pos) / PEEL_LENGTH)
		# Soyma sesi bicaktan tiz ve kisik: ayni ses, baska el.
		Audio.play_varied("knife", -11.0, 0.2, 110)
		if _peel >= 1.0:
			chip_state = ChipState.PEELED
			Audio.play("knife_done", -5.0)
			Audio.haptic(35)
			_flash["board"] = 1.0
			_msg.text = "Skin off. Now chop it."
		return

	if _held == "knife" and on_spud and chip_state == ChipState.PEELED:
		_chop = minf(1.0, _chop + _stroke(pos) / (CHOP_LENGTH * _knife_need()))
		Audio.play_varied("knife", -4.0, 0.14, 130)
		if _chop >= 1.0:
			chip_state = ChipState.RAW
			Audio.play("knife_done", -1.0)
			Audio.haptic(45)
			_flash["board"] = 1.0
			_msg.text = "Chips. Skimmer them into the oil."
		return

	if _z_plate.has_point(pos) and _plate_has_food():
		match _held:
			"sauce":
				_sauce = minf(1.0, _sauce + 0.018)
				# Sosla cizdigin sekil puani etkilemez — tamamen senin.
				if _doodle.is_empty() or _doodle[_doodle.size() - 1].distance_to(pos) > 4.0:
					if _doodle.size() < 140:
						_doodle.append(pos)
				Audio.play_varied("fry_drop", -16.0, 0.25, 110)
			"salt":
				_salt = minf(1.0, _salt + 0.022)
				Audio.play_varied("ui_tap", -14.0, 0.3, 130)
			"vinegar":
				_vinegar = minf(1.0, _vinegar + 0.020)
				Audio.play_varied("plop", -20.0, 1.5, 150)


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
		"knife", "peeler":
			pass  # alet her zaman yerine doner
		"potato":
			_drop_potato(pos)
		"skimmer":
			_drop_skimmer(pos)
		"fillet":
			_drop_fillet(pos)
		"sauce", "salt", "vinegar":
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
## Patatesi tezgaha koymak. Kaptan alip buraya getirmek, patatesin de
## bir is oldugunu soyleyen ilk hareket.
func _drop_potato(pos: Vector2) -> void:
	if _z_board_spud.grow(12).has_point(pos) and chip_state == ChipState.NONE:
		chip_state = ChipState.WHOLE
		_peel = 0.0
		_chop = 0.0
		Audio.play_varied("ui_tap", -2.0)
		Audio.haptic(20)
		_flash["board"] = 1.0
		_msg.text = "Peeler first, then the knife."
	else:
		_msg.text = "On the board, next to the fish."


func _drop_skimmer(pos: Vector2) -> void:
	# tezgahtan dogranmis cipsleri al
	var on_spud := _z_board_spud.grow(12).has_point(pos)
	if on_spud and chip_state == ChipState.RAW and not _skimmer_loaded:
		_skimmer_loaded = true
		Audio.play_varied("ui_tap")
		_msg.text = "First fry — low, just to soften them."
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
	if _z_plate.has_point(pos) and _skimmer_loaded \
			and chip_state in [ChipState.BLANCHED, ChipState.FRIED]:
		chip_state = ChipState.PLATED
		_chips_done = _chip_doneness()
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

## Siseden ne kadar doktugumuzu yok / normal / bol olarak okur.
func _level(amount: float) -> int:
	if amount < 0.15:
		return Order.Level.NONE
	if amount < 0.62:
		return Order.Level.NORMAL
	return Order.Level.EXTRA


## Cips tabaga konarken ne kadar kizarmisti.
## Tek kizartmayla alirsan yumusak kalir; ikinciden sonra bekletirsen kararir.
func _chip_doneness() -> int:
	if chip_state == ChipState.BLANCHED:
		return Order.Done.PALE
	if _chip_timer - CHIP_FRY_2 > 6.0:
		return Order.Done.DARK
	return Order.Done.GOLDEN


## Bir musteri gitti. Aksamda sayili musteri var; bitince servis kapanir.
func _next_customer(note: String) -> void:
	Game.customers_left = maxi(0, Game.customers_left - 1)
	Game.save_game()
	order = null
	fish_state = FishState.NONE
	chip_state = ChipState.NONE
	_held = ""
	_skimmer_loaded = false
	_serve_btn.visible = false
	_customer_label.text = ""
	_request_label.text = ""
	_ticket.text = ""
	_msg.text = note
	_refresh_money()
	if Game.customers_left <= 0:
		_service_over()
	else:
		_between = 2.4


## Servis kapandi: gunun hesabi. Gece gole son bir atis kaldi.
func _service_over() -> void:
	order = null
	_between = 0.0
	_serve_btn.visible = false
	_customer_label.text = ""
	_request_label.text = ""
	var lines := [
		"%d plates over the counter" % Game.day_dishes,
		"%d g in the till" % Game.day_takings,
		"%d g of it left as tips" % Game.day_tips,
	]
	if Game.day_dishes == 0:
		lines = ["Nobody got fed tonight.", "", "The satchel was empty."]
	_day_panel.open("Service over", lines, "Close up")


func _serve() -> void:
	if _selected_fish == null or order == null:
		return

	var res := order.check(_level(_salt), _level(_vinegar), _level(_sauce),
			_chips_done)
	var wrong := int(res["wrong"])

	var base := float(int(_selected["value"])) * DISH_MULTIPLIER
	# Zor siparis daha cok oder — titiz musteriyi memnun etmek is.
	base *= 1.0 + 0.12 * order.fussiness()

	Game.remove_from_satchel(_selected)

	# Iki ve uzeri hata: iade. Referans oyundaki en agir ceza bu ve
	# dogruluğu hizdan onemli kilan sey de bu.
	if wrong >= 2:
		Game.save_game()
		Audio.play("catch_fail")
		Audio.haptic(80)
		print("[kit] IADE wrong=%d  %s" % [wrong, ", ".join(res["notes"])])
		_next_customer("Sent back. %s" % ", ".join(res["notes"]))
		return

	var cook := 1.0 - clampf((_fish_timer - FISH_FRY) / BURN_AFTER, 0.0, 1.0) * 0.6
	var accuracy := 1.0 - wrong * 0.40
	var q := clampf(0.60 * accuracy + 0.40 * cook, 0.0, 1.0)
	var pay := int(round(base * (QUALITY_FLOOR + (1.0 - QUALITY_FLOOR) * q)))
	var tip := int(round(base * 0.35 * _happy))

	Game.dishes_served += 1
	Game.day_dishes += 1
	Game.day_takings += pay + tip
	Game.day_tips += tip
	Game.add_money(pay + tip)
	Game.save_game()
	Audio.play("coin")
	Audio.haptic(50)
	_refresh_money()

	print("[kit] SERVIS pay=%d tip=%d wrong=%d happy=%.2f  %s" % [
			pay, tip, wrong, _happy, ", ".join(res["notes"])])
	var line := "%s paid %d g" % [order.customer, pay]
	if tip > 0:
		line += " and left %d g tip" % tip
	if wrong == 1:
		line += " — %s" % res["notes"][0]
	_next_customer(line)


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
	_draw_header()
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


## Musterinin sozleri karo duvarin uzerinde okunmaz; koyu serit sart.
## Altinda sabir cubugu: sayac degil, keyfi.
func _draw_header() -> void:
	draw_rect(Rect2(0, 0, size.x, 100), Color(Palette.NIGHT0, 0.88))
	draw_rect(Rect2(0, 100, size.x, 2), Color(Palette.WOOD2, 0.6))

	if order == null:
		return
	var bar := Rect2(10, 95, size.x - 20, 3)
	draw_rect(bar, Color(Palette.NIGHT1, 0.9))
	var col: Color = Palette.GOOD
	if _happy < 0.5:
		col = Palette.GOLD
	if _happy < 0.22:
		col = Palette.BAD
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _happy, bar.size.y)), col)
	if _happy_frozen:
		_tiny("no rush", Vector2(size.x - 54, 93), Color(Palette.AQUA, 0.95))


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
	if _held != "potato":
		_sprite("potato", _z_potato.get_center() + Vector2(-9, 0), 1.1)
	_sprite("potato", _z_potato.get_center() + Vector2(8, 4), 1.1)
	if _glow("spuds") > 0.0:
		_dashed(_z_potato, Color(Palette.GOOD, _glow("spuds")))

	if _held != "peeler":
		_sprite("peeler", _z_peeler_home.get_center(), 1.35)
	if _held != "knife":
		_sprite("knife", _z_knife_home.get_center(), 1.5)

	var lab := Color(Palette.MAUVE, 0.95)
	_tiny("flour", Vector2(_z_flour.position.x, _z_flour.end.y + 10), lab)
	_tiny("batter", Vector2(_z_batter.position.x, _z_batter.end.y + 10), lab)
	_tiny("spuds", Vector2(_z_potato.position.x, _z_potato.end.y + 10), lab)
	_tiny("peeler", Vector2(_z_peeler_home.position.x,
			_z_peeler_home.end.y + 16), lab)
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
	if Game.has_upgrade("timer_bell") and chip_state == ChipState.FRIED:
		var left := 6.0 - (_chip_timer - CHIP_FRY_2)
		var txt := "golden %.0fs" % maxf(0.0, left) if left > 0.0 else "going dark"
		_tiny(txt, _z_well_chips.position + Vector2(2, _z_well_chips.size.y + 11),
				Color(Palette.GOOD if left > 0.0 else Palette.BAD, 0.95))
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
	# Iki isin arasindaki cizgi: tezgahin solu balik, sagi patates.
	draw_rect(Rect2(_z_board_spud.position.x - 1, _z_board.position.y + 6,
			2, _z_board.size.y - 12), Color(Palette.WOOD0, 0.45))
	if _glow("board") > 0.0:
		draw_rect(_z_board, Color(Palette.GOOD, _glow("board") * 0.25))

	_draw_board_fish()
	_draw_board_spud()


func _draw_board_fish() -> void:
	var c := _z_board_fish.get_center()
	match fish_state:
		FishState.WHOLE:
			if _selected_fish != null and _selected_fish.sprite != null:
				var sz: Vector2 = _selected_fish.sprite.get_size() * 2.4
				draw_texture_rect(_selected_fish.sprite,
						Rect2(c - sz * 0.5, sz), false)
			_draw_cut_guide(c)
		FishState.CUT, FishState.FLOURED, FishState.BATTERED:
			_draw_fillets(c, 2.0, _fish_colour())
		FishState.NONE:
			_tiny("no fish", c - Vector2(18, 0), Color(Palette.MAUVE, 0.9))
		_:
			pass


## Patatesin uc hali tezgahta GORUNUR: kabuklu, soyulmus, dogranmis.
## Referanstan alinan ders buydu — hicbir asama gizlenmesin.
func _draw_board_spud() -> void:
	var c := _z_board_spud.get_center()
	match chip_state:
		ChipState.NONE:
			_tiny("spud here", c - Vector2(24, 0), Color(Palette.MAUVE, 0.75))
		ChipState.WHOLE:
			_draw_peeling(c)
		ChipState.PEELED:
			_sprite("potato_peeled", c, 2.2)
			_draw_chop_guide(c)
		ChipState.RAW:
			if not _skimmer_loaded:
				_sprite("chips", c, 1.5, FLOURED_C)
		_:
			pass


## Soyma: kabuk SOLDAN SAGA siyriliyor. Cizim tek bir silme, yani
## oyuncu parmagini her gezdirdiginde kabugun geri cekildigini gorur.
func _draw_peeling(c: Vector2) -> void:
	if not _spr.has("potato") or not _spr.has("potato_peeled"):
		return
	var tex: Texture2D = _spr["potato"]
	var sz: Vector2 = tex.get_size() * 2.2
	var at := Rect2(c - sz * 0.5, sz)
	_sprite("potato_peeled", c, 2.2)
	var keep := 1.0 - _peel
	if keep > 0.0:
		var src := Rect2(tex.get_size().x * _peel, 0.0,
				tex.get_size().x * keep, tex.get_size().y)
		var dst := Rect2(at.position.x + sz.x * _peel, at.position.y,
				sz.x * keep, sz.y)
		draw_texture_rect_region(tex, dst, src)
	# siyrilan kabuklar tezgaha dusuyor
	var n := int(_peel * 7.0)
	for i in n:
		var px := c.x - 26.0 + i * 8.0
		var py := c.y + sz.y * 0.5 + 4.0 + (i % 2) * 4.0
		draw_line(Vector2(px, py), Vector2(px + 6, py + 2),
				Color(Palette.WOOD2, 0.85), 2.0)


## Dograma: cizgiler once kilavuz, sonra gercek kesik.
func _draw_chop_guide(c: Vector2) -> void:
	var w := 52.0
	var h := 20.0
	for i in range(1, 6):
		var x := c.x - w * 0.5 + w * i / 6.0
		var done := float(i) / 6.0 <= _chop
		var col: Color = Palette.NIGHT0 if done else Color(Palette.NIGHT0, 0.35)
		draw_line(Vector2(x, c.y - h), Vector2(x, c.y + h), col,
				2.0 if done else 1.0)
	if _chop <= 0.0:
		_tiny("knife across", Vector2(c.x - 30, c.y + h + 14),
				Color(Palette.MAUVE, 0.8))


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

	# Sosla cizdigin sekil: puana etkisi yok, sadece senin.
	if _doodle.size() >= 2:
		draw_polyline(_doodle, Palette.BAD, 3.0)
	elif _doodle.size() == 1:
		draw_circle(_doodle[0], 2.5, Palette.BAD)

	# tuz ve sirke izleri
	if _salt > 0.02:
		var rngs := RandomNumberGenerator.new()
		rngs.seed = 99
		var c2 := _z_plate.get_center()
		for i in int(_salt * 40):
			var p2 := c2 + Vector2(rngs.randf_range(-84, 84), rngs.randf_range(-22, 22))
			draw_circle(p2, 1.0, Palette.WHITE)
	if _vinegar > 0.02:
		draw_rect(_z_plate.grow(-6), Color(Palette.MOSS2, _vinegar * 0.18))

	# siseler yerinde
	if _held != "salt":
		_sprite("salt", _z_salt_home.get_center(), 1.4)
	if _held != "vinegar":
		_sprite("vinegar", _z_vinegar_home.get_center(), 1.3)

	_draw_levels()


## Her baharatin ne kadar gittigini uc nokta ile goster: yok / normal / bol.
## Oyuncu "ne kadar koydum" diye tahmin etmek zorunda kalmasin.
func _draw_levels() -> void:
	var rows := [
		["salt", _salt, _z_salt_home],
		["vin", _vinegar, _z_vinegar_home],
		["sauce", _sauce, _z_sauce_home],
	]
	for row in rows:
		var amount: float = row[1]
		var r: Rect2 = row[2]
		var lvl := _level(amount)
		for i in 3:
			var at := Vector2(r.position.x + 2 + i * 7, r.end.y + 6)
			var on := (lvl == Order.Level.NORMAL and i < 2) 					or (lvl == Order.Level.EXTRA) 					or (lvl == Order.Level.NONE and false)
			draw_circle(at, 2.5, Palette.GOLD if on else Color(Palette.PLUM, 0.7))
		if Game.has_upgrade("measured"):
			_tiny(Order.LEVEL_NAMES[lvl], Vector2(r.position.x - 2, r.end.y + 20),
					Color(Palette.CREAM, 0.95))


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
		"potato":
			if chip_state == ChipState.NONE:
				_dashed(_z_board_spud, col)
		"peeler":
			if chip_state == ChipState.WHOLE:
				_dashed(_z_board_spud, col)
		"skimmer":
			if chip_state == ChipState.RAW and not _skimmer_loaded:
				_dashed(_z_board_spud, col)
			elif _skimmer_loaded and chip_state != ChipState.FRIED:
				_dashed(_z_well_chips, col)
			elif chip_state == ChipState.FRIED:
				_dashed(_z_plate_chips, col)
		"knife":
			if fish_state == FishState.WHOLE:
				_dashed(_z_board_fish, col)
			if chip_state == ChipState.PEELED:
				_dashed(_z_board_spud, col)
		"sauce":
			if _plate_has_food():
				_dashed(_z_plate, col)


## Tutulan esya parmagin USTUNDE cizilir — basparmak onu kapatmasin.
func _draw_held() -> void:
	var at := _finger + Vector2(0, -34)
	match _held:
		"knife":
			_sprite("knife", at, 1.3)
		"peeler":
			_sprite("peeler", at, 1.3)
		"potato":
			_sprite("potato", at, 1.6)
		"sauce":
			_sprite("sauce", at, 1.3)
		"salt":
			_sprite("salt", at, 1.4)
		"vinegar":
			_sprite("vinegar", at, 1.3)
		"skimmer":
			_sprite("skimmer", at, 1.2)
			if _skimmer_loaded:
				_sprite("chips", at + Vector2(-8, -7), 1.0, _chip_colour())
		"fillet":
			_draw_fillets(at, 1.9, _fish_colour())
