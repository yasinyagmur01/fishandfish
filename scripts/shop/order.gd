class_name Order
extends RefCounted
## Bir musterinin siparisi.
##
## Referans oyundan alinan ders: siparisi dosya gibi degil, MUSTERININ
## AGZINDAN ver. Kimi dogrudan soyler, kimi lafi dolandirir, kimi hic
## soylemez. SOYLENMEYEN SEY NORMALDIR — yorumlama katmani budur.
##
## Kafasi karisan oyuncu "Ne?" diyebilir: sipariş aciga cikar ama
## musterinin keyfi biraz kacar.

enum Level { NONE, NORMAL, EXTRA }
enum Done { PALE, GOLDEN, DARK }

const LEVEL_NAMES := ["none", "normal", "extra"]
const DONE_NAMES := ["soft", "golden", "crispy"]

var customer := ""
var salt := Level.NORMAL
var vinegar := Level.NORMAL
var sauce := Level.NORMAL
var chips := Done.GOLDEN
var request := ""
## Mutlulugun sifira inmesi icin gecen sure. Karmasik siparis daha sabirli.
var patience := 70.0

const CUSTOMERS := [
	"Maggie", "The regular", "Dave from the yard", "Mrs Protheroe",
	"Lad on his lunch break", "The postman", "Two students", "Old Ron",
	"Woman with the dog", "Nurse off a night shift",
]

const GREETINGS := [
	"Alright?", "Afternoon.", "Evening, love.", "Hiya.", "Go on then.",
	"Right.", "Hello, duck.",
]

const CORE := [
	"Fish and chips, please.",
	"Usual, please.",
	"One fish supper.",
	"Fish and chips when you're ready.",
]

## Her ayar icin musterinin agzindan cikabilecek laflar.
const SALT_LINES := {
	Level.NONE: [
		"No salt — doctor's orders.",
		"Keep the salt off it.",
		"Me heart won't thank you for salt.",
	],
	Level.EXTRA: [
		"Salty as the sea, mind.",
		"Go heavy on the salt.",
		"Bury it in salt.",
	],
}
const VINEGAR_LINES := {
	Level.NONE: [
		"And no vinegar. Never understood it.",
		"Keep that vinegar well away.",
		"Dry, no vinegar.",
	],
	Level.EXTRA: [
		"Swimming in vinegar, please.",
		"Don't be shy with the vinegar.",
		"Vinegar till it's soggy.",
	],
}
const SAUCE_LINES := {
	Level.NONE: [
		"Nothing on it.",
		"No sauce, ta.",
		"Plain, no sauce.",
	],
	Level.EXTRA: [
		"Loads of sauce on that.",
		"Drown it in sauce.",
		"Extra sauce, go on.",
	],
}
const CHIP_LINES := {
	Done.PALE: [
		"Chips soft, not browned.",
		"Don't colour the chips.",
		"Pale chips for me.",
	],
	Done.DARK: [
		"Chips well done, proper crispy.",
		"Crispy chips, nearly burnt.",
		"Leave the chips in a bit longer.",
	],
}

## Hicbir sey belirtmeyen, lafi dolandiran siparisler.
const OBLIQUE := [
	"Same as always, you know me.",
	"Surprise me, chef.",
	"Whatever you'd have yourself.",
	"The works. Standard works, mind.",
]


static func make(rng: RandomNumberGenerator) -> Order:
	var o := Order.new()
	o.customer = CUSTOMERS[rng.randi() % CUSTOMERS.size()]

	# Cogu siparis sade olsun; her seferinde dort degisken birden
	# zorlanirsa oyun bulmacaya doner.
	var fussiness := rng.randf()
	var tweaks := 0
	if fussiness > 0.80:
		tweaks = 3
	elif fussiness > 0.52:
		tweaks = 2
	elif fussiness > 0.22:
		tweaks = 1

	var slots := [0, 1, 2, 3]
	for i in range(slots.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: int = slots[i]
		slots[i] = slots[j]
		slots[j] = t

	for k in tweaks:
		match slots[k]:
			0: o.salt = Level.NONE if rng.randf() < 0.5 else Level.EXTRA
			1: o.vinegar = Level.NONE if rng.randf() < 0.5 else Level.EXTRA
			2: o.sauce = Level.NONE if rng.randf() < 0.5 else Level.EXTRA
			3: o.chips = Done.PALE if rng.randf() < 0.5 else Done.DARK

	o.patience = 62.0 + 10.0 * tweaks
	o._compose(rng, tweaks)
	return o


func _compose(rng: RandomNumberGenerator, tweaks: int) -> void:
	var parts := PackedStringArray()
	parts.append(GREETINGS[rng.randi() % GREETINGS.size()])

	if tweaks == 0 and rng.randf() < 0.45:
		# Hicbir ozel istek yok: bazen lafi dolandirsin.
		parts.append(OBLIQUE[rng.randi() % OBLIQUE.size()])
		request = " ".join(parts)
		return

	parts.append(CORE[rng.randi() % CORE.size()])
	_maybe(parts, rng, SALT_LINES, salt, Level.NORMAL)
	_maybe(parts, rng, VINEGAR_LINES, vinegar, Level.NORMAL)
	_maybe(parts, rng, SAUCE_LINES, sauce, Level.NORMAL)
	_maybe(parts, rng, CHIP_LINES, chips, Done.GOLDEN)
	request = " ".join(parts)


func _maybe(parts: PackedStringArray, rng: RandomNumberGenerator,
		bank: Dictionary, value: int, normal: int) -> void:
	if value == normal or not bank.has(value):
		return
	var lines: Array = bank[value]
	parts.append(lines[rng.randi() % lines.size()])


## "Ne?" dedigimizde gorunen acik dokum.
func plain() -> String:
	return "salt %s · vinegar %s · sauce %s · chips %s" % [
		LEVEL_NAMES[salt], LEVEL_NAMES[vinegar], LEVEL_NAMES[sauce],
		DONE_NAMES[chips]]


## Kac ozel istek var — zor siparis daha cok oder.
func fussiness() -> int:
	var n := 0
	if salt != Level.NORMAL: n += 1
	if vinegar != Level.NORMAL: n += 1
	if sauce != Level.NORMAL: n += 1
	if chips != Done.GOLDEN: n += 1
	return n


## Tabagi siparisle karsilastirir.
## Doner: { "wrong": int, "notes": Array[String] }
func check(made_salt: int, made_vinegar: int, made_sauce: int,
		made_chips: int) -> Dictionary:
	var notes := []
	var wrong := 0
	if made_salt != salt:
		wrong += 1
		notes.append("salt %s, wanted %s" % [LEVEL_NAMES[made_salt], LEVEL_NAMES[salt]])
	if made_vinegar != vinegar:
		wrong += 1
		notes.append("vinegar %s, wanted %s" % [LEVEL_NAMES[made_vinegar], LEVEL_NAMES[vinegar]])
	if made_sauce != sauce:
		wrong += 1
		notes.append("sauce %s, wanted %s" % [LEVEL_NAMES[made_sauce], LEVEL_NAMES[sauce]])
	if made_chips != chips:
		wrong += 1
		notes.append("chips %s, wanted %s" % [DONE_NAMES[made_chips], DONE_NAMES[chips]])
	return {"wrong": wrong, "notes": notes}
