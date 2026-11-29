class_name FishData
extends Resource
## Tek bir balik turunun tanimi. Yeni balik eklemek = yeni .tres dosyasi,
## kod degisikligi gerekmez.

enum Behaviour {
	SMOOTH,   ## yavas, tahmin edilebilir — yeni baslayan dostu
	MIXED,    ## rastgele, orta
	SINKER,   ## dibe cokmeyi sever
	FLOATER,  ## yuzeyde durmayi sever
	DARTER,   ## ani sicramalar, en sinir bozucu
}

enum TimeBand { MORNING, DAY, EVENING, NIGHT }

@export var id: StringName = &""
@export var display_name: String = "Balik"
@export_multiline var grandpa_note: String = ""
@export var sprite: Texture2D

@export_group("Yakalama")
## 1-100. Baligin cubuktan kacma hizini ve ilerleme kaybini belirler.
@export_range(1, 100, 1) var difficulty: int = 30
@export var behaviour: Behaviour = Behaviour.MIXED

@export_group("Boy ve Deger")
@export var min_length_cm: float = 15.0
@export var max_length_cm: float = 45.0
## Ham satis fiyatinin temeli. Pismis yemek bunun cok ustunde satar.
@export var base_value: int = 20

@export_group("Gorunme")
@export var regions: Array[StringName] = [&"dede_golu"]
@export var time_bands: Array[int] = [0, 1, 2, 3]
@export_range(0.0, 10.0, 0.1) var rarity_weight: float = 1.0
## Bu baligi yakalamak icin gereken minimum atis gucu (0-1).
@export_range(0.0, 1.0, 0.05) var min_cast_power: float = 0.0


func roll_length(performance: float) -> float:
	## Boy, sansin ve oyuncunun ne kadar iyi oynadiginin karisimi.
	## Iyi oynamak daha buyuk balik getirir — rekor avini anlamli kilar.
	var t := clampf(randf() * 0.5 + performance * 0.5, 0.0, 1.0)
	return snappedf(lerpf(min_length_cm, max_length_cm, t), 0.1)


func stars_for(performance: float) -> int:
	if performance >= 0.92: return 3
	if performance >= 0.72: return 2
	if performance >= 0.45: return 1
	return 0


func value_for(length_cm: float, stars: int) -> int:
	var span := maxf(0.001, max_length_cm - min_length_cm)
	var norm := clampf((length_cm - min_length_cm) / span, 0.0, 1.0)
	var length_mult := lerpf(0.8, 1.7, norm)
	var star_mult := [1.0, 1.25, 1.55, 2.1][stars] as float
	return int(round(base_value * length_mult * star_mult))
