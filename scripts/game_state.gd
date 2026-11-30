extends Node
## Tek kalici durum: envanter, deck, para, yem, olta.
## Autoload oldugu icin her yerden "Game." ile erisilir.

const SAVE_PATH := "user://fishandfish_save.json"
const SAVE_VERSION := 2

signal money_changed(amount: int)
signal bait_changed(amount: int)
signal dex_updated(fish_id: StringName, is_new: bool)
signal fish_caught(record: Dictionary)

## --- Oyuncu durumu ---
var money: int = 0
var bait: int = 15
var rod_level: int = 0            ## 0..3, cubuk boyunu buyutur
var current_region: StringName = &"dede_golu"
var time_band: int = FishData.TimeBand.EVENING
var dishes_served: int = 0

## Satin alinan mutfak yukseltmeleri. KURAL (oltayla ayni): yukseltme
## sayi buyutmez, isi KOLAYLASTIRIR. Olcekli siseler daha cok para
## kazandirmaz; ne kadar koydugunu gormeni saglar.
var upgrades: Dictionary = {}

## Yakalanan ama henuz dukkanda kullanilmamis baliklar.
## Her kayit: { id, name, length_cm, stars, value, source }
var satchel: Array[Dictionary] = []

## Deck: { fish_id: { count, best_cm, best_stars } }
var dex: Dictionary = {}

var all_fish: Array[FishData] = []

## Baslangic cubugu bilerek genis: yeni oyuncu balik tutabilmeli.
## Zorluk numuneden (prize) ve ileri bolgelerden gelsin, ilk oltadan degil.
const ROD_BAR_SIZE := [0.30, 0.34, 0.38, 0.44]
const ROD_NAMES := ["Grandad's old rod", "Bamboo rod", "Fibre rod", "The heirloom"]

## Nadiren cikan iri numune — "bugun bir sey yakaladim" ani.
const TROPHY_CHANCE := 0.09


func _ready() -> void:
	_load_fish_database()
	load_game()


func _load_fish_database() -> void:
	all_fish.clear()
	var dir := DirAccess.open("res://data/fish")
	if dir == null:
		push_warning("data/fish bulunamadi")
		return
	for file in dir.get_files():
		var path := "res://data/fish/" + file.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var res := load(path)
		if res is FishData:
			all_fish.append(res)
	all_fish.sort_custom(func(a, b): return a.difficulty < b.difficulty)
	print("[Game] %d fish loaded" % all_fish.size())


func fish_by_id(fish_id: StringName) -> FishData:
	for f in all_fish:
		if f.id == fish_id:
			return f
	return null


## Atis gucune, bolgeye ve saate gore bir balik secer.
func roll_fish(cast_power: float) -> FishData:
	var pool: Array[FishData] = []
	var weights: Array[float] = []
	var total := 0.0
	for f in all_fish:
		if not f.regions.has(current_region):
			continue
		if not f.time_bands.has(time_band):
			continue
		if cast_power < f.min_cast_power:
			continue
		## Uzaga atmak nadir baligi biraz daha olasi kilar.
		var w: float = f.rarity_weight * lerpf(1.0, 1.0 + f.min_cast_power * 2.0, cast_power)
		pool.append(f)
		weights.append(w)
		total += w
	if pool.is_empty():
		return all_fish[0] if not all_fish.is_empty() else null
	var pick := randf() * total
	for i in pool.size():
		pick -= weights[i]
		if pick <= 0.0:
			return pool[i]
	return pool[-1]


func bar_size() -> float:
	return ROD_BAR_SIZE[clampi(rod_level, 0, ROD_BAR_SIZE.size() - 1)]


func spend_bait() -> bool:
	if bait <= 0:
		return false
	bait -= 1
	bait_changed.emit(bait)
	return true


func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)


## Numuneyi oltayi atarken belirler. Stardew'in fishSize mantigi:
## uzaga atmak x olta seviyesi x sans. Dovusun zorlugu da buradan gelir,
## yani balik kancaya takildigi anda ne oldugu bellidir.
func roll_prize(cast_power: float) -> float:
	var skill := (rod_level * 2.0 + 3.0) / 9.0
	var luck := randf_range(0.80, 1.20)
	var prize := clampf(cast_power * skill * luck, 0.0, 1.0)
	if randf() < TROPHY_CHANCE:
		prize = maxf(prize, randf_range(0.62, 1.0))
	return prize


## Oltayla yakalama. Deftere SADECE buradan sayfa eklenir.
func register_catch(fish: FishData, prize: float, perfect: bool) -> Dictionary:
	var length := fish.length_for(prize)
	var stars := fish.stars_for(prize, perfect)
	var record := {
		"id": String(fish.id),
		"name": fish.display_name,
		"length_cm": length,
		"stars": stars,
		"value": fish.value_for(length, stars),
		"source": "rod",
	}
	satchel.append(record)

	var is_new := not dex.has(fish.id)
	var entry: Dictionary = dex.get(fish.id, {"count": 0, "best_cm": 0.0, "best_stars": -1})
	entry["count"] = int(entry["count"]) + 1
	var new_record := length > float(entry["best_cm"])
	entry["best_cm"] = maxf(float(entry["best_cm"]), length)
	entry["best_stars"] = maxi(int(entry["best_stars"]), stars)
	dex[fish.id] = entry

	record["is_new"] = is_new
	record["is_record"] = new_record and not is_new

	dex_updated.emit(fish.id, is_new)
	fish_caught.emit(record)
	save_game()
	return record


func has_upgrade(id: String) -> bool:
	return upgrades.get(id, false)


func buy_upgrade(id: String, price: int) -> bool:
	if has_upgrade(id) or money < price:
		return false
	money -= price
	upgrades[id] = true
	money_changed.emit(money)
	save_game()
	return true


func remove_from_satchel(record: Dictionary) -> void:
	var idx := satchel.find(record)
	if idx >= 0:
		satchel.remove_at(idx)


func dex_entry(fish_id: StringName) -> Dictionary:
	return dex.get(fish_id, {})


func is_discovered(fish_id: StringName) -> bool:
	return dex.has(fish_id)


func dex_completion() -> Vector2i:
	var total := 0
	var found := 0
	for f in all_fish:
		if not f.regions.has(current_region):
			continue
		total += 1
		if dex.has(f.id):
			found += 1
	return Vector2i(found, total)


## --- Kayit ---

func save_game() -> void:
	var dex_plain := {}
	for k in dex:
		dex_plain[String(k)] = dex[k]
	var data := {
		"version": SAVE_VERSION,
		"money": money,
		"bait": bait,
		"rod_level": rod_level,
		"region": String(current_region),
		"time_band": time_band,
		"dishes_served": dishes_served,
		"upgrades": upgrades,
		"satchel": satchel,
		"dex": dex_plain,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Kayit yazilamadi")
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	money = int(parsed.get("money", 0))
	bait = int(parsed.get("bait", 15))
	rod_level = int(parsed.get("rod_level", 0))
	current_region = StringName(parsed.get("region", "dede_golu"))
	time_band = int(parsed.get("time_band", FishData.TimeBand.EVENING))
	dishes_served = int(parsed.get("dishes_served", 0))
	upgrades.clear()
	for k in parsed.get("upgrades", {}):
		upgrades[k] = true
	satchel.clear()
	for r in parsed.get("satchel", []):
		satchel.append(r as Dictionary)
	dex.clear()
	for k in parsed.get("dex", {}):
		dex[StringName(k)] = parsed["dex"][k]


func reset_save() -> void:
	money = 0
	bait = 15
	rod_level = 0
	dishes_served = 0
	upgrades.clear()
	satchel.clear()
	dex.clear()
	save_game()
