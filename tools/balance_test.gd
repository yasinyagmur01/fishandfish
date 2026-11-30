extends SceneTree
## Denge test araci.
##
## Her baligi N kez "mukemmele yakin oyuncu" (autopilot) ile simule eder ve
## yakalama orani / sure / ortalama ortusme basar. Tek tek elle oynamak
## varyans yuzunden yaniltici; bu tablo gercegi gosterir.
##
## Calistir:
##   Godot --headless --path . --script res://tools/balance_test.gd
##
## Beklenen egri: zorluk arttikca yakalama orani duzgun dusmeli.
## Bir balik komsusundan ters duruyorsa, davranis zorlugu eziyordur.

const TRIALS := 40
const DT := 1.0 / 60.0
const MAX_STEPS := 4200  ## 70 saniye — dovusler MIN_FIGHT ile uzadi
const ROD_SIZES := {"baslangic": 0.30, "gelismis": 0.38}
## Numune boyutlari: siradan av, orta, rekor.
const PRIZES := {"kucuk": 0.15, "orta": 0.50, "iri": 0.85}

const BEHAVIOUR_NAMES := ["duzgun", "karisik", "dipci", "yuzeyci", "firlayan"]

## ReelMinigame'i class_name ile yazarsak bu script Audio autoload'u
## hazir olmadan derlenmeye calisir ve patlar. Calisma aninda yukluyoruz.
var _reel_script: GDScript


func _initialize() -> void:
	_reel_script = load("res://scripts/fishing/reel_minigame.gd")
	var fish := _load_fish()
	if fish.is_empty():
		push_error("data/fish bos")
		quit(1)
		return

	for rod_name in ROD_SIZES:
		var bar: float = ROD_SIZES[rod_name]
		for prize_name in PRIZES:
			var prize: float = PRIZES[prize_name]
			print("")
			print("=== olta: %s (cubuk %.2f) | numune: %s (%.2f) ===" % [
				rod_name, bar, prize_name, prize])
			print("%-15s %5s %-10s %8s %9s" % [
				"balik", "zorl", "davranis", "yakalama", "ort.sure"])
			for f in fish:
				var wins := 0
				var time_sum := 0.0
				for i in TRIALS:
					var res := _simulate(f, bar, prize)
					if bool(res["success"]):
						wins += 1
						time_sum += float(res["time"])
				var rate := 100.0 * wins / float(TRIALS)
				var avg_time := (time_sum / wins) if wins > 0 else 0.0
				print("%-15s %5d %-10s %7.0f%% %8.1fs" % [
					f.display_name, f.difficulty,
					BEHAVIOUR_NAMES[f.behaviour], rate, avg_time])
	quit()


func _load_fish() -> Array:
	var out := []
	var dir := DirAccess.open("res://data/fish")
	if dir == null:
		return out
	for file in dir.get_files():
		var path := "res://data/fish/" + file.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var res = load(path)
		if res is FishData:
			out.append(res)
	out.sort_custom(func(a, b): return a.difficulty < b.difficulty)
	return out


func _simulate(f: FishData, bar: float, prize: float) -> Dictionary:
	var reel = _reel_script.new()
	reel.autopilot = true
	var state := {"success": false, "perf": 0.0, "time": 0.0, "fired": false}
	reel.finished.connect(func(ok: bool, perf: float, _perfect: bool):
		state["success"] = ok
		state["perf"] = perf
		state["fired"] = true)
	reel.start(f, bar, prize)

	var steps := 0
	while not state["fired"] and steps < MAX_STEPS:
		reel._process(DT)
		steps += 1
	state["time"] = steps * DT
	reel.free()
	return state
