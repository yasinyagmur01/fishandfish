extends Node
## Ses ve titresim merkezi. Autoload: "Audio".
##
## Oyunun her yerinden: Audio.play("plop"), Audio.ambience("amb_lake"),
## Audio.haptic(40).
##
## Neden merkezi: ses seviyeleri tek yerden ayarlanir, ayni ses ust uste
## binip cirkin olmaz (cooldown), ve ileride ayarlar menusu tek noktaya
## baglanir.

const AUDIO_DIR := "res://assets/audio/"
const POOL_SIZE := 12
const LOOPING := ["amb_lake", "amb_shop", "fry_loop"]

## Ses listesi neden elle yazili: export edilmis pakette DirAccess ile
## res:// dizinini taramak guvenilir degil — telefonda hic ses yuklenmedi.
## tools/gen_audio.py yeni ses eklersen buraya da eklemen gerekir.
const SOUNDS := [
	"ui_tap", "cast_whoosh", "plop", "bite", "reel_in", "reel_out",
	"catch_success", "catch_fail", "dex_new", "knife", "knife_done",
	"fry_drop", "fry_loop", "ready_bell", "coin", "amb_lake", "amb_shop",
]

var sfx_enabled := true
var haptics_enabled := true

var _sounds: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_ms: Dictionary = {}

var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _amb_current := ""
var _amb_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_sounds()

	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)

	_amb_a = _make_ambience_player()
	_amb_b = _make_ambience_player()


func _make_ambience_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Ambience"
	p.volume_db = -80.0
	add_child(p)
	return p


func _load_sounds() -> void:
	for key in SOUNDS:
		var path: String = AUDIO_DIR + key + ".wav"
		if not ResourceLoader.exists(path):
			push_warning("[Audio] bulunamadi: " + path)
			continue
		var stream = load(path)
		if stream == null:
			continue
		if stream is AudioStreamWAV and LOOPING.has(key):
			# Dongu, import ayarindan degil koddan: .import dosyalariyla
			# ugrasmaya gerek kalmasin.
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = _frame_count(stream)
		_sounds[key] = stream

	if _sounds.is_empty():
		push_error("[Audio] hic ses yuklenemedi")
	print("[Audio] %d / %d sound loaded" % [_sounds.size(), SOUNDS.size()])


func _frame_count(s: AudioStreamWAV) -> int:
	var bytes := s.data.size()
	var per_frame := 1
	if s.format == AudioStreamWAV.FORMAT_16_BITS:
		per_frame = 2
	elif s.format == AudioStreamWAV.FORMAT_IMA_ADPCM:
		return maxi(0, bytes * 2 - 1)
	if s.stereo:
		per_frame *= 2
	return maxi(0, bytes / per_frame - 1)


## Bir ses calar.
##   volume_db : kisma/acma
##   pitch     : 1.0 normal; hafif rastgelelik tekrari gizler
##   cooldown  : ayni ses bu sure dolmadan tekrar calmaz (ms)
func play(sound: String, volume_db := 0.0, pitch := 1.0, cooldown := 0) -> void:
	if not sfx_enabled or not _sounds.has(sound):
		return
	if cooldown > 0:
		var now := Time.get_ticks_msec()
		if now - int(_last_ms.get(sound, -99999)) < cooldown:
			return
		_last_ms[sound] = now

	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _sounds[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


## Hafif perde oynamasiyla calar — ayni ses arka arkaya duyulunca
## mekanik hissetmesin diye.
func play_varied(sound: String, volume_db := 0.0, spread := 0.08,
		cooldown := 0) -> void:
	# Genis spread degerlerinde alt sinir sifirin altina duser ve Godot
	# sesi hic calmaz ("p_pitch_scale <= 0.0"). Tabanla.
	var lo := maxf(0.05, 1.0 - spread)
	play(sound, volume_db, randf_range(lo, 1.0 + spread), cooldown)


## Ortam sesini capraz gecisle degistirir.
func ambience(sound: String, fade := 1.5) -> void:
	if _amb_current == sound:
		return
	_amb_current = sound
	if not _sounds.has(sound):
		return

	var incoming := _amb_b if _amb_a.playing else _amb_a
	var outgoing := _amb_a if _amb_a.playing else _amb_b

	incoming.stream = _sounds[sound]
	incoming.volume_db = -40.0
	incoming.play()

	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = create_tween().set_parallel(true)
	_amb_tween.tween_property(incoming, "volume_db", 0.0, fade)
	if outgoing.playing:
		_amb_tween.tween_property(outgoing, "volume_db", -40.0, fade)
		_amb_tween.chain().tween_callback(outgoing.stop)


func stop_ambience(fade := 1.0) -> void:
	_amb_current = ""
	for p in [_amb_a, _amb_b]:
		if p.playing:
			var t := create_tween()
			t.tween_property(p, "volume_db", -40.0, fade)
			t.tween_callback(p.stop)


## Kapanista calan sesleri birak — yoksa motor cikista kaynak sizdirir.
func _exit_tree() -> void:
	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
	for p in [_amb_a, _amb_b]:
		if p != null:
			p.stop()
			p.stream = null
	for p in _pool:
		p.stop()
		p.stream = null
	_sounds.clear()


## Sahnedeki tum butonlara tiklama sesi bagla. Tek tek baglamak yerine
## bir kere cagrilir; yeni buton eklendiginde tekrar cagir.
func attach_click_sounds(root: Node) -> void:
	for node in root.find_children("*", "Button", true, false):
		var b := node as Button
		if not b.pressed.is_connected(_on_button_pressed):
			b.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play("ui_tap")


## Bir sesin akisini verir — kendi dongu oynaticisini kuran dugumler icin
## (ornegin fritozun surekli cizirtisi).
func stream(sound: String) -> AudioStream:
	return _sounds.get(sound, null)


## Telefonda kisa titresim. Masaustunde sessizce yok sayilir.
func haptic(ms: int) -> void:
	if not haptics_enabled:
		return
	Input.vibrate_handheld(ms)
