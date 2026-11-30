class_name FishData
extends Resource
## Tek bir balik turunun tanimi. Yeni balik eklemek = yeni .tres dosyasi,
## kod degisikligi gerekmez.  (tools/gen_fish.py uretir)

enum Behaviour {
	SMOOTH,   ## yavas, tahmin edilebilir — yeni baslayan dostu
	MIXED,    ## rastgele, orta
	SINKER,   ## dibe cokmeyi sever
	FLOATER,  ## yuzeyde durmayi sever
	DARTER,   ## ani sicramalar, en sinir bozucu
}

enum TimeBand { MORNING, DAY, EVENING, NIGHT }

## Dukkanda baligi hazirlama adimlari. Pullu baliklar kazinir,
## derili baliklar yuzulur — tur basina farkli is.
enum Prep {
	SCALE,   ## pul kazima: kuyruktan basa, uc gecis
	GUT,     ## karin boyunca tek kesi
	FILLET,  ## sirt boyunca fileto
	SKIN,    ## deri yuzme: yan boyunca kavisli cekis
}

@export var id: StringName = &""
@export var display_name: String = "Fish"
@export_multiline var grandpa_note: String = ""
@export var sprite: Texture2D

@export_group("Hooking")
## 1-100. Baligin cubuktan kacma hizini ve ilerleme kaybini belirler.
@export_range(1, 100, 1) var difficulty: int = 30
@export var behaviour: Behaviour = Behaviour.MIXED

@export_group("Size and value")
@export var min_length_cm: float = 15.0
@export var max_length_cm: float = 45.0
## Ham satis fiyatinin temeli. Pismis yemek bunun cok ustunde satar.
@export var base_value: int = 20

@export_group("Spawning")
@export var regions: Array[StringName] = [&"dede_golu"]
@export var time_bands: Array[int] = [0, 1, 2, 3]
@export_range(0.0, 10.0, 0.1) var rarity_weight: float = 1.0
## Bu baligi yakalamak icin gereken minimum atis gucu (0-1).
@export_range(0.0, 1.0, 0.05) var min_cast_power: float = 0.0

@export_group("Kitchen")
@export var prep_steps: Array[int] = [Prep.GUT, Prep.FILLET]

@export_group("Traps")
## KURAL: kapan asla deftere yeni sayfa acmaz, rekor ya da yildiz vermez.
## Kapan dukkanin hammaddesini saglar, oltanin isini calmaz.
@export var trappable: bool = false
@export var trap_weight: float = 0.0


## --- Numune (specimen) sistemi ---
##
## Stardew'de boy ve kalite TEK bir sayidan gelir (fishSize). Biz de oyle
## yapiyoruz ve bir adim ileri goturuyoruz: ayni sayi dovusun ne kadar
## surecegini ve ne kadar zor olacagini da belirliyor.
##
##   prize 0.0  -> kucuk, yildizsiz, kisa ve kolay dovus
##   prize 1.0  -> rekor boy, 3 yildiz, uzun ve cetin dovus
##
## Boyu oyuncunun ne kadar iyi oynadigi BELIRLEMEZ — oltayi iyi sarmak
## baligi buyutmez. Iyi oynamak yildiz kazandirir (bkz. perfect bonusu).

func length_for(prize: float) -> float:
	return snappedf(lerpf(min_length_cm, max_length_cm, clampf(prize, 0.0, 1.0)), 0.1)


## Stardew esikleri: 0.33 alti normal, 0.66 alti gumus, ustu altin.
## "Perfect" (balik cubuktan hic cikmadi) bir kademe yukseltir.
func stars_for(prize: float, perfect: bool) -> int:
	var base := 0
	if prize >= 0.66:
		base = 2
	elif prize >= 0.33:
		base = 1
	if perfect and base >= 1:
		base += 1
	elif perfect:
		base = 1
	return clampi(base, 0, 3)


func value_for(length_cm: float, stars: int) -> int:
	var span := maxf(0.001, max_length_cm - min_length_cm)
	var norm := clampf((length_cm - min_length_cm) / span, 0.0, 1.0)
	var length_mult := lerpf(0.8, 1.7, norm)
	var star_mult := [1.0, 1.25, 1.55, 2.1][stars] as float
	return int(round(base_value * length_mult * star_mult))


## Hazirlik adiminin cizim yollari. Balik dikdortgeni icinde 0-1 normalize.
## Bir adim birden fazla cekis icerebilir (pul kazima uc gecis).
static func strokes_for(step: int) -> Array:
	match step:
		Prep.SCALE:
			return [
				PackedVector2Array([Vector2(0.86, 0.34), Vector2(0.16, 0.30)]),
				PackedVector2Array([Vector2(0.86, 0.52), Vector2(0.16, 0.50)]),
				PackedVector2Array([Vector2(0.86, 0.70), Vector2(0.18, 0.68)]),
			]
		Prep.GUT:
			return [PackedVector2Array([
				Vector2(0.24, 0.74), Vector2(0.48, 0.80), Vector2(0.74, 0.76)])]
		Prep.FILLET:
			return [PackedVector2Array([
				Vector2(0.18, 0.40), Vector2(0.50, 0.34), Vector2(0.84, 0.42)])]
		Prep.SKIN:
			return [PackedVector2Array([
				Vector2(0.16, 0.56), Vector2(0.38, 0.40),
				Vector2(0.62, 0.44), Vector2(0.86, 0.58)])]
	return []


static func step_name(step: int) -> String:
	match step:
		Prep.SCALE: return "Scale it"
		Prep.GUT: return "Gut it"
		Prep.FILLET: return "Fillet it"
		Prep.SKIN: return "Skin it"
	return "?"


static func step_hint(step: int) -> String:
	match step:
		Prep.SCALE: return "drag tail to head, three passes"
		Prep.GUT: return "one clean cut along the belly"
		Prep.FILLET: return "follow the spine"
		Prep.SKIN: return "peel along the side"
	return ""
