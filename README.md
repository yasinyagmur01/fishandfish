# Fish & Fish

Mobil, dikey, pixel art, cosy balık tutma oyunu. Godot 4.7.

Dedenden kalan defteri dolduruyorsun, dedenden kalan fish & chips dükkânını
işletiyorsun.

**Oyunun dili İngilizce.** Kod yorumları Türkçe.

**Şu anki durum:** tam oynanış döngüsü çalışıyor — tut, taşı, temizle,
kızart, servis et. Bölgeler, kapanlar ve gerçek sanat henüz yok.

---

## Telefonda çalıştırma

Kurulum bir kere yapıldı. Tekrar derleyip kurmak için:

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --export-debug "Android" "build/fishandfish.apk"
```

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\fishandfish.apk
```

Ya da Godot açıkken sağ üstteki telefon simgesi.

Telefon arada `unauthorized` durumuna düşüyor; o zaman telefonun ekranındaki
izin kutusunu onayla ve komutu tekrar çalıştır.

Cihaz logu (hata ayıklamanın asıl yeri):

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" logcat -s godot:V
```

### Telefonda girdi testi

Otomatik pilot girdi yolunu hiç çalıştırmaz. Gerçek dokunuşu test etmek için:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell input swipe 540 1100 540 1100 900
```

900 ms basılı tutar — yani bir atış. Durum geçişlerini `logcat` ile izle.
Telefonun bildirim paneli açıksa dokunuşlar oyuna ulaşmaz; önce
`adb shell cmd statusbar collapse`.

### Android kurulumunda öğrenilenler

- **ETC2/ASTC** açık olmak zorunda (`rendering/textures/vram_compression/import_etc2_astc`).
  Sprite'lar kayıpsız (`compress/mode=0`) içe aktarıldığı için pixel art
  bundan etkilenmiyor.
- **`project.godot` içinde `#` ile yorum yazma.** Godot config formatı `;`
  kullanıyor; `#` kendinden sonraki satırı da yutuyor ve ayar sessizce
  okunmuyor.
- **Alt kenar Android'in gezinme bölgesi.** Butonları ekranın en altına
  koyarsan dokunuş oyuna değil sisteme gider. `BOTTOM_SAFE` sabiti (42 px)
  bu yüzden var.
- **Titreşim izni** export ön ayarında açık olmalı (`permissions/vibrate`),
  yoksa `Audio.haptic()` telefonda sessizce hiçbir şey yapmaz.

---

## Masaüstünde çalıştırma

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path .
```

Masaüstünde fare ve boşluk tuşu dokunma yerine geçer.

---

## Gün döngüsü

Oyunun bir **şekli** var. Dave the Diver mantığı: gündüz malzemeyi
topla, akşam dükkânı aç, gece kapat.

```
  SABAH ──────────▶ ÖĞLEN ──────────▶ AKŞAM ──────────▶ GECE ──────┐
  göl, 5 balık      (aynı vardiya,    dükkân,           göl,       │
  ılık ışık          mavi ışık)       4 müşteri         lamba ışığı│
                                                        2 balık    │
                                           gün özeti ◀─────────────┘
                                                │
                                                ▼
                                         ertesi sabah
```

| sabit | değer | nerede |
|---|---|---|
| `MORNING_FISH` | 5 | `game_state.gd` — sabah vardiyasında kaç balık oltaya gelir |
| `NIGHT_FISH` | 2 | gece kıyı atışı |
| `SERVICE_CUSTOMERS` | 4 | bir akşam servisinde kaç müşteri |
| `BAIT_PER_DAY` | 12 | her sabah yem yeniden dolar |

**Az balık, az müşteri.** Amaç çok iş çıkarmak değil; eline geçen üç dört
balığı hakkıyla pişirmek. Bu yüzden:

- **Her ısırma sayılı.** Balık kaçsa bile vardiyadan düşer — her dövüş ciddi.
- Saat artık **elle değişmiyor**. Vardiya ilerledikçe kayıyor; sabahın ilk
  üç balığı `MORNING`, kalanı `DAY` bandında. Gece bandı sadece gecede.
- Gece bandındaki iki balık (Eel, Moonlit Carp) **yalnız gece atışında**
  yakalanabilir. Gün yapısı bu yüzden üç parçalı, iki değil.
- Arka planın rengi saati söyler (`LIGHT` tablosu, `fishing_spot.gd`).
  En ucuz ve en güçlü anlatım bu; ayrı arka plan resmi gerekmiyor.
- Gece yakalanan balık **yarının servisine** kalır. Tedarik zinciri böyle
  kapanıyor.

**Çıkışlar tek yönlü, bilerek:** dükkânı açtın mı sabaha dönemezsin;
dükkândan tek çıkış "Call it a night" ve o da geceye götürür. Günün bir
şekli olması, geri alınabilir olmasından daha önemli.

---

## Tam döngü

```
       GÖL (sabah/gece)              MUTFAK (akşam)
  ┌──────────────┐             ┌──────────────────┐
  │ basılı tut   │             │ siparişi oku     │
  │ bırak → at   │             │ bıçakla ayır     │
  │ bekle        │  çanta      │ un → hamur → yağ │   para
  │ "!" → dokun  │ ─────────▶  │ cipsi iki kez kızart ──────▶ yükseltme
  │ makarayı çevir│            │ tabakla, baharat │
  └──────────────┘             └──────────────────┘
         │                              ▲
         └── defter (sadece oltayla) ───┘
```

**Tek parmak kuralı:** göldeki her etkileşim ekranın herhangi bir yerine
dokunmak ya da basılı tutmaktır. Dükkânda tek ek hareket, kesim çizgisi
boyunca **kaydırma** — bıçak çekmek gibi, tek başparmakla doğal.

### Göl

- **Atış gücü** uzağa atmayı ödüllendirir; bazı balıkların `min_cast_power`'ı var
- **Isırma** 0.8 saniyelik pencere; kaçırırsan yem gider
- **Makara** Stardew mantığı: basılı tut = yukarı, bırak = düşer
- **Boy ve yıldız** oynayış kalitesine bağlı → rekor avı anlamlı

### Dükkân

Balık burada **para değil malzeme**. Tek para musluğu dükkân.

Akşam dört müşteri gelir, hepsi kendi ağzıyla konuşur. Tam tarif ve
değerlendirme aşağıda "Mutfak" bölümünde.

---

## Ekonomi

| sabit | değer | nerede |
|---|---|---|
| `DISH_MULTIPLIER` | 3.2 | `kitchen.gd` — pişmiş yemek ham balığın kaç katı |
| `QUALITY_FLOOR` | 0.55 | `kitchen.gd` — en kötü servisin aldığı oran |
| titizlik primi | +%12 / istek | zor sipariş daha çok öder |
| bahşiş | taban × 0.35 × mutluluk | sadece müşterinin keyfinden gelir |

Yani pişirmek her zaman ham satmanın **1.76x – 3.2x** üstünde. Bu aralık
bilerek geniş: beceri ödüllendirilir ama kötü bir servis bile ham satıştan
iyidir, yani oyuncu asla cezalandırılmış hissetmez.

Kalite ağırlıkları: doğruluk %60, pişirme %40. **İki ve üzeri hata iade**:
balık gider, para gelmez.

Günlük hasıla sırayla: 4 tabak × ~150-300 g. Yükseltmeler 90-220 g, yani
iyi geçen bir gün bir yükseltme eder.

---

## Dosya düzeni

| yol | ne |
|---|---|
| `scripts/fish_data.gd` | Balık türü tanımı + hazırlık adımı yolları |
| `scripts/game_state.gd` | Para, yem, çanta, deck, **gün döngüsü**, kayıt. Autoload: `Game` |
| `scripts/palette.gd` | **Oyunun tek paleti.** Başka yerde hex yazılmaz |
| `scripts/fishing/reel_minigame.gd` | Makara mekaniği ve his ayarları |
| `scripts/fishing/fishing_spot.gd` | Göl durum makinesi |
| `scripts/shop/kitchen.gd` | Mutfağın tamamı: tut-taşı-bırak, fritöz, tabak, ödeme |
| `scripts/shop/order.gd` | Siparişi müşterinin ağzından kurar, tabağı değerlendirir |
| `scripts/ui/journal.gd` | Dedenin defteri (fishdeck) |
| `scripts/ui/day_panel.gd` | Vardiya ve gün sonu kartı |
| `data/fish/*.tres` | Balıklar — kod değiştirmeden eklenir |
| `scripts/audio.gd` | Ses ve titreşim merkezi. Autoload: `Audio` |
| `tools/gen_art.py` | **Geçici** pixel art üreteci |
| `tools/gen_audio.py` | **Geçici** ses üreteci |
| `tools/gen_fish.py` | `data/fish/*.tres` üreteci |
| `tools/balance_test.gd` | Denge testi |

---

## Dengeyi ayarlama

### Makara hissi

`scripts/fishing/reel_minigame.gd` başındaki sabitler. Başka yere dokunma.

| sabit | şu an | ne yapar |
|---|---|---|
| `MIN_FIGHT` | 5.5 | **en kısa dövüş.** Aşağıdaki kurala bak |
| `LIFT` | 3.6 | basılı tutarken yukarı ivme |
| `GRAVITY` | 2.10 | bırakınca düşüş |
| `MAX_SPEED` | 1.70 | çubuğun tavan hızı. **Balık hızından yüksek kalmalı** |
| `START_PROGRESS` | 0.20 | dövüş bu doluluktan başlar |
| `FILL_RATE` | 0.125 | çubuk balığın üstündeyken dolum |
| `FILL_MULT_MAX` | 1.16 | en küçük numunenin dolum çarpanı |
| `DRAIN_BASE` | 0.034 | dışındayken kayıp |
| `DRAIN_RAMP` | 0.030 | uzayan mücadelede gerilim, berabere kalmayı önler |
| `PERFECT_RATIO` | 0.92 | bu örtüşmenin üstü "kusursuz" sayılır, +1 yıldız |

**Minimum dövüş kuralı (oyuncu kararı).** Bir saniyede biten dövüş ödül
gibi hissettirmiyordu. Artık en kötü balığı **kusursuz** oynayan biri bile
5.5 saniye uğraşır. `FILL_RATE` bu süreden geri hesaplanır:

```
FILL_RATE = (1 - START_PROGRESS) / (MIN_FIGHT * FILL_MULT_MAX)
```

Sabitleri oynatırsan bu satırı yeniden hesapla. Ayrıca `_process` içinde
sert bir kilit var: `MIN_FIGHT` dolmadan ilerleme 1.0'a çıkamaz. Matematik
zaten sağlıyor, o satır gelecekteki ayarlar için sigorta.

**Dolum/boşalma oranı ~3:1 kalmalı.** Dolumu yavaşlatıp boşalmayı aynı
bırakırsan hiçbir balık tutulamaz hale gelir.

**Kusursuz artık "hiç kaçırmadın" değil.** Dövüş 6+ saniye sürdüğü için
çubuktan hiç çıkmamak ulaşılamaz bir şart oldu; ölçü örtüşme oranı.

### Kesme / soyma / doğrama hissi

`scripts/shop/kitchen.gd` → `CUT_LENGTH`, `PEEL_LENGTH`, `CHOP_LENGTH`:
her biri o işi bitirmek için parmağın kat etmesi gereken toplam piksel.
Üçü de **olay sayısına değil mesafeye** bağlı.

### Balıkları değiştirmek

`tools/gen_fish.py` içindeki tabloyu düzenle:

```powershell
python tools/gen_fish.py
```

**Önemli kural:** `difficulty` zorluğu belirler, `behaviour` sadece karakteri.
Bu ayrım bozulursa "kolay ama fırlayan" balık "zor ama dipçi"den zor olur.

### Dengeyi ölçmek

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --script res://tools/balance_test.gd
```

Her balığı 40 kez "ustalaşmış oyuncu" ile simüle eder.

**Mevcut referans (bunu bozmadan ayarla).** Autopilot "kusursuza yakın
oyuncu" demek; o yüzden tablo artık **başarı oranını değil süreyi**
okutuyor. Zorluk, kusursuz oyuncu için sürede görünür; insan oyuncu için
aynı sürede kaybetmeye dönüşür.

| balık | zorluk | küçük numune | orta | iri (rekor) |
|---|---|---|---|---|
| Rudd | 8 | 6.4s | 7.2s | 8.5s |
| Carp | 22 | 6.1s | 7.0s | 8.3s |
| Perch | 35 | 6.7s | 8.1s | 9.5s |
| Brown Trout | 48 | 8.4s | 10.2s | 13.5s |
| Eel | 58 | 6.9s | 8.4s | 10.2s |
| Catfish | 66 | 7.5s | 8.8s | 10.9s |
| Pike | 78 | 12.8s | 19.3s | 26.6s (%85) |
| Moonlit Carp | 95 | 15.5s | 26.6s (%83) | **%3** |

(başlangıç oltası, çubuk 0.30. Parantezdeki oran %100'ün altındaki
yakalama oranı.)

Gelişmiş oltada (0.38) aynı rekor Moonlit Carp %3'ten **%95**'e çıkıyor ve
süre 27s'den 22s'ye iniyor. Olta **sayı büyütmez, kapı açar** kuralının
ölçülmüş hali bu.

Hiçbir satırda 6.0 saniyenin altı yok — `MIN_FIGHT` tabanı tutuyor.

### Geliştirici kısayolları

```powershell
# TUM GUNU otomatik oynat: sabah 5 balik, aksam 4 musteri, gece 2 balik
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --fixed-fps 120 ++ --demo
```

```powershell
# ayni sey, ama kilit anlarin ekran goruntusunu de yazar (pencere gerekir)
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path . --fixed-fps 60 --resolution 540x960 ++ --demo --shots
```

Pilot oyuncunun parmağının yapacağı **aynı fonksiyonları** çağırır: atar,
bekler, ısırınca dokunur, makarayı sürer, kartı kapatır, sahneyi değiştirir.
Gerçek dokunuş yerine geçmez ama döngüyü ve süreleri ölçer.

`--shots` kareleri `%APPDATA%\Godot\app_userdata\Fish & Fish\shot_*.png`
altına yazar. `--headless` ile çalışmaz (çizen bir pencere gerekir);
`--write-movie` ise headless'ta çöküyor, kullanma.

Kaydı elle kurcalamak (belirli bir faza atlamak) için:
`%APPDATA%\Godot\app_userdata\Fish & Fish\fishandfish_save.json` —
`phase` 0=sabah 1=akşam 2=gece.

---

## Kapan kuralı (henüz yapılmadı, ama veri hazır)

`FishData` içinde `trappable` ve `trap_weight` var. Kapan geldiğinde
**bu kural bozulmayacak:**

> Kapan asla deftere yeni sayfa açmaz, asla rekor boy vermez, asla yıldız
> vermez. Kapan dükkânın hammaddesini sağlar, oltanın işini çalmaz.

Olta = keşif, rekor, nadir balık. Kapan = toplu, sıradan, bilinen.
Bu kural bozulursa oyuncu bir daha oltayı eline almaz.

---

## Sadece gerçek cihazda ortaya çıkan iki hata

Bu ikisi masaüstünde kusursuz çalışıyordu. Yeni bir özellik eklerken
aklında olsun:

**1. Export'ta dizin taraması çalışmaz.** `DirAccess.get_files()` paketlenmiş
oyunda `plop.wav` değil `plop.wav.import` döndürüyor — kaynak dosyalar pakete
hiç girmiyor. Telefonda hiç ses yüklenmedi, masaüstünde 17/17 yüklüyordu.
Çözüm: `audio.gd` içindeki `SOUNDS` sabit listesi. **Yeni ses eklersen o
listeye de ekle.** (`data/fish/*.tres` düz kaynak olduğu için etkilenmiyor,
o yüzden balıklar sorunsuz yüklenmişti.)

**2. Kök Control bütün dokunuşları yutar.** Godot'ta `Control`'ün varsayılan
`mouse_filter` değeri `STOP`. Sahnenin kök düğümü Control olduğu için her
dokunuşu kendisi yiyor ve `_unhandled_input` hiç çağrılmıyordu — oltayı
atmak bile mümkün değildi. Kök düğüme `mouse_filter = 2` (IGNORE) gerekiyor.
Aynı şey ekranın her yerine dokunarak kapatılması gereken yakalama kartı
için de geçerli.

**3. Dokunuş hem `InputEventScreenTouch` hem `InputEventMouseButton`
üretir** (`emulate_mouse_from_touch` varsayılan açık). İkisini birden
dinlersen her dokunuş iki kez işlenir; ısırma anında makara iki kez
başlatılıp ilerleme sıfırlanıyordu. Sadece fare olayını dinle, telefonda da
çalışır.

**4. Mutlak koordinatlar uzun ekranda kayar.** Tasarım 360x640 (9:16), test
telefonu 1080x2400 (9:20). `aspect=expand` olduğu için görüntü alanı
360x800'e çıkıyor ve `y=592`'ye koyduğun buton ekranın ortasında asılı
kalıyor. Çözüm: alt satır butonları `anchor_top/bottom = 1.0` ile alta
sabitlendi, gerisi her iki sahnedeki `_layout()` içinde ekran oranına göre
hesaplanıyor. **Yeni arayüz öğesi eklerken `_layout()` kullan**, `position`
yazıp geçme.

Bilinen küçük kusur: arka plan resimleri 360x640 oranında ve `COVERED` ile
geriliyor, yani uzun ekranda duvar/tezgâh sınırı arayüzle tam hizalanmıyor.
Gerçek sanat gelince arka planlar katmanlara bölünüp (gök üste, zemin alta)
ayrı ayrı sabitlenecek — paralaks için zaten gerekecek.

---

## Ses ve titreşim

`Audio` autoload her yerden erişilir:

```gdscript
Audio.play("plop")                     # tek sefer
Audio.play_varied("knife", -5.0, 0.14, 170)  # perde oynar + cooldown
Audio.ambience("amb_lake")             # çapraz geçişli ortam sesi
Audio.haptic(40)                       # telefonda titreşim
```

`cooldown` aynı sesin üst üste binmesini engeller — makara ve bıçak gibi
sık tetiklenen seslerde şart.

İki ses yolu var: **SFX** ve **Ambience** (-5 dB). İleride ayarlar menüsü
bu iki yola bağlanır.

### Titreşim nerede

| an | süre |
|---|---|
| balık ısırdı | 60 ms |
| balık düştü | 40 ms |
| deftere yeni sayfa | 90 ms |
| bıçak çekişi tamamlandı | 25 ms |
| patatesler hazır | 40 ms |
| servis / para | 50 ms |

Titreşim sadece gerçek telefonda çalışır, masaüstünde sessizce yok sayılır.

### Sesleri yeniden üretmek

```powershell
python tools/gen_audio.py
```

**Bütün sesler sentezlenmiş ve geçici.** Gerçek ses gelince
`tools/gen_audio.py` silinir, `assets/audio/` elle hazırlanmış dosyalarla
değişir. Dosya adları aynı kaldığı sürece kod tarafında hiçbir şey değişmez.

Tasarım kuralları (cosy için): sert dalga yok, her sesin başı sonu
yumuşatılır, sık duyulan sesler kısık, her şey alçak geçirgen süzgeçten
geçer.

### Bilinen zararsız uyarı

Çıkışta `2 ObjectDB instances were leaked` uyarısı görürsün. Döngülü
WAV akışlarının bilinen davranışı; oyun sırasında etkisi yok, sadece
hata ayıklama derlemesinde konsola yazar. Döngüyü koddan kaldırmak
ortam sesinde duyulur bir kesinti yaratacağı için bilerek böyle bırakıldı.

---

## Sanat

**Buradaki her görsel geçici ve kodla üretildi.** `python tools/gen_art.py`
yeniden üretir. Amacı mekaniği oynanabilir kılmak, güzel görünmek değil.

Gerçek sanat gelince `tools/gen_art.py` silinir, `assets/sprites/` elle
çizilmiş dosyalarla değişir. Kod tarafında hiçbir şey değişmez.

Palet `scripts/palette.gd` içinde tek yerde.

### Godot pixel art ayarları (yapıldı)

- Texture filter: **Nearest**
- Taban çözünürlük: **360x640** dikey
- Stretch: `canvas_items` / `expand`
- Import: lossless — VRAM compression küçük sprite'ları bozar

---

## Zorluk tasarımı (karar verildi, yarısı uygulandı)

Oyuncu kararı, not edilsin:

**Zorluğu belirleyen tek şey balığın Y eksenindeki hızı ve tahmin
edilemezliği olmalı.** Barın genişliği zorluğun parçası değil — o
**oltanın kalitesi**. Bölge mantığı da buradan geliyor:

```
düşük olta  → düşük zorluklu bölge   → balık tutmak yine de eğlenceli
olta yükselt → aynı bölge kolaylaşır  → bölge biter
yeni bölge   → balıklar sertleşir     → olta avantajı sıfırlanır,
                                        meydan okuma geri gelir
```

Yani olta **sayı büyütmez, kapı açar** kuralı korunuyor; bar genişliği de
o kapının anahtarı oluyor.

**Minimum dövüş süresi: YAPILDI.** `MIN_FIGHT = 5.5` — yukarıdaki
"Makara hissi" bölümüne bak. En kolay balık bile kusursuz oyunda 6 saniye
sürüyor, ölçüldü.

**Bar genişliğinin zorluktan ayrılması: henüz yapılmadı.** Şu an numune
(`prize`) hem dolum hızını hem balık hızını etkiliyor; karara göre dolum
çarpanı oltaya, hız numuneye bağlanmalı.

---

## Mutfak

Tasarım referansı: TapBlaze'in **Good Coffee, Great Coffee** mutfağı.
Oradan alınan dört kural:

1. **Tek ekran, menü yok.** Her şey aynı anda görünür.
2. **Nesneler iri ve doğrudan tutulabilir.** İkon değil, eşya.
3. **Boş yuvalar kesikli çerçeveyle** "buraya bir şey gelecek" der.
4. **Yapılmakta olan iş tezgâhta durur**, gizlenmez.

### Etkileşim

Dokun-seç yok. **Basılı tut → eşya parmağa yapışır → sürükle → bırak.**
Boş yere bırakırsan eşya yerine döner. Taşıdığın şeyin gidebileceği yerler
kesikli çerçeveyle parlar. Tutulan eşya parmağın **üstünde** çizilir ki
başparmak onu kapatmasın.

### Yerleşim (yukarıdan aşağı)

```
HUD          altın, müşterinin lafı, mutluluk çubuğu, gün
RAF          un · hamur · patates kabı · soyacak · bıçak · kevgir
FRİTÖZ       iki hazne: chips | fish   (önde ve büyük)
TAHTA        solda BALIK · sağda PATATES   (ikisi de baştan orada)
TABAK        iki kesikli yuva + tuz/sirke/sos şişeleri yanında
```

**Tahta neden ikiye bölündü.** Balık ve patates aynı anda bekliyor; hangisine
önce gireceğini oyuncu seçiyor. Cips 16 saniye kızarıyor, balık 11 — doğru
hamle önce patatese girmek ama bunu kimse söylemiyor. Zaman baskısı sayaçtan
değil, bu sıralama kararından geliyor.

### Tarif (gerçeğine uygun)

**Balık:** bıçağı tahtanın sol yarısına sürükle → iki fileto → un →
biralı hamur → yağ → tabak

**Cips:** kaptan bir patates al → tahtanın sağ yarısına koy →
**soyacakla** kabuğunu sıyır → **bıçakla** çubuklara ayır → kevgirle
tezgâhtan al → yağa (**birinci kızartma, yumuşasın**) → çıkar → yağa
(**ikinci kızartma, kıtırlasın**) → tabağa

**Son:** tuz/sirke/sos şişesini tabağın üstünde basılı tut, servis et

Üç el işi de parmağın **kat ettiği yola** bağlı, olay sayısına değil —
hızlı ya da yavaş çekmen fark etmez:

| sabit | değer | ne |
|---|---|---|
| `CUT_LENGTH` | 230 | balığı iki filetoya ayırmak |
| `PEEL_LENGTH` | 190 | patatesin kabuğu |
| `CHOP_LENGTH` | 150 | patatesi çubuklara ayırmak |

`honed_knife` yükseltmesi kesmeyi **ve doğramayı** yarıya indirir;
soymayı etkilemez (o bıçak işi değil).

**Patatesin üç hali tezgâhta görünür:** kabuklu, yarı soyulmuş (kabuk
soldan sağa sıyrılıyor, sıyrılan parçalar tezgâha düşüyor), soyulmuş
(üstünde kesim kılavuzu), doğranmış. Hiçbir aşama gizli değil — "parmağımı
kaydırıyorum ama bir şey olduğunu görmüyorum" sorunu bu yüzden yok.

### Dev pilotu

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/kitchen.tscn ++ --demo
```

Tüm tarifi kendi kendine oynar. Gerçek dokunuş testinin yerini tutmaz ama
mantığı ve her aşamanın görünüşünü doğrular.

### Referans oyunun oynanışı (araştırıldı)

Sadece ekran görüntüsüne bakmak yetmiyordu; oynanışı araştırdım.
Good Coffee, Great Coffee'nin gerçekte nasıl çalıştığı:

**Mutluluk ölçeri, sayaç değil.** Müşteri beklerken mutluluğu azalıyor.
Servis anındaki mutluluk bahşişi belirliyor. İlk büyük düşüş %50'de.
Büyük/karmaşık siparişler daha yavaş azalıyor. Oyunu duraklatmak
mutluluğu durdurmuyor.

**Sipariş müşterinin kendi ağzından, bazen bilmece gibi.** Pop kültür
göndermesi yapan da var, süt için sadece "MÖÖ" diyen de. Kafan karışırsa
**"Ne?" diye sorabiliyorsun** — küçük bir mutluluk bedeli var ama yanlış
yapmaktan iyi. Oyunun bütün karakteri buradan geliyor.

**Doğruluk hızdan önemli.** Yanlış içecek = iade = %100 kayıp. Düşük
bahşiş yanlış siparişten iyi.

**Oranlar önemli, sıra önemsiz.** Fazla süt/su koyarsan iade geliyor. Ama
espressoyu önce mi sonra mı koyduğun fark etmiyor.

**Yükseltmeler hassasiyeti kolaylaştırıyor, sayı büyütmüyor.** Çizgili
bardak alınca ölçmek kolaylaşıyor. Bizim "olta kapı açar" kuralımızla
birebir aynı felsefe.

**Ekipman bozuluyor.** Değirmen ve makine birkaç gün sonra arızalanıyor,
tamir gerekiyor; yükseltince tamir ucuzluyor. Paraya iş çıkarıyor.

**Latte art: sayacın DURDUĞU, cezasız, tamamen ifade amaçlı adım.**
İstersen tamamen atlıyorsun, müşteri hiç bahsetmiyor. İnsanlar sosyal
medyada kendi çizimlerini paylaşıyor. Senin "sosla tabağa bir şey yazmak"
fikrin tam olarak bu — ve kanıtlanmış bir tasarım.

**Tarif defteri serbestçe açılıyor**, sipariş almadan önce bakmak
mutluluğu düşürmüyor.

**Enerji sistemi var** (günde 10, azami 120) — ve oyunun en çok
eleştirilen yanı bu. Biz almayacağız, zaten istemiyorsun.

### Bizim mutfağa ne alındı (ekipman bozulması hariç hepsi yapıldı)

| alınacak | neden |
|---|---|
| Siparişi müşterinin ağzından vermek + "Ne?" butonu | Karakterin tamamı buradan geliyor, maliyeti sadece metin |
| Mutluluk ölçeri (sayaç değil) | Yumuşak baskı; bahşiş buna bağlansın |
| Yanlış tabak = iade | Doğruluğu hızdan önemli kılar |
| Tuz/sirke/sos oranları | Karar katmanı; sprite'lar hazır, bağlı değil |
| Dedenin tarif kartı, serbest açılır | Deftere zaten sahibiz, oraya bağlanır |
| **Tabaklama = sayacın durduğu ifade anı** | Latte art'ın karşılığı; oyunun imzası olabilir |
| Hassasiyeti kolaylaştıran yükseltmeler | "Kapı açar, sayı büyütmez" kuralına uyar |

**Alınmayacak:** enerji sistemi, reklam, elmas.

### Sipariş ve değerlendirme

Sipariş müşterinin ağzından gelir ve **söylenmeyen şey normaldir** —
yorumlama katmanı budur. Kafan karışırsa **"Ne?"** açık dökümü gösterir,
küçük bir keyif bedeliyle.

Dört değişken: **tuz · sirke · sos · cips kızarmışlığı.** Şişeyi tabağın
üstünde basılı tutarak dökersin; üç nokta ne kadar gittiğini gösterir.
Cipsi tek kızartmadan sonra alırsan yumuşak, ikinciden hemen sonra altın,
geç alırsan koyu olur.

**İki ve üzeri hata = iade**, balık gider, para yok. Bir hata sadece
ödemeyi düşürür. Doğruluk hızdan önemli.

**Bahşiş mutluluğa bağlı.** Mutluluk sayaç değil: müşteri beklerken azalır,
ama **tabaklama anında ve tarif kartı açıkken durur** ("no rush" yazar).
Sosla tabağa istediğini çizebilirsin — puana etkisi yok, tamamen senin.

Zor sipariş daha çok öder (`fussiness` başına +%12).

### Yükseltmeler

Kural oltayla aynı: **sayı büyütmez, işi kolaylaştırır.**

| yükseltme | fiyat | ne yapar |
|---|---|---|
| Honed knife | 90 g | Kesim yarı mesafede biter |
| Measured bottles | 150 g | Ne kadar döktüğünü yazıyla gösterir |
| Fryer timer | 220 g | Cipsin altın kaldığı pencereyi sayar |

### Henüz yapılmadı

- Ekipman aşınması/tamiri — bilerek alınmadı
- Servis içinde gün ilerlemesi (müşteri sırası görünmüyor, sadece sayaç)
- **Salon** — müşteriyi görmek. Bilerek en sona.

---

## Sırada ne var

1. **Gerçek telefonda his ayarı.** Dövüşler uzadı (6-27 sn); parmakla
   oynanınca uzun mu geliyor, ölçülmesi gereken ilk şey bu.
2. **Misina gerginliği** — basılı tutmanın bir maliyeti olsun; aynı parmağa
   ikinci karar ekler, mekaniğin ömrünü uzatır.
3. Bar genişliğini zorluktan ayırmak (karar verildi, yarısı yapıldı)
4. Pixel font + UI teması (butonlar şu an Godot varsayılanı)
5. Hava durumu — gün döngüsü var, hava yok
6. Kapanlar (kural yukarıda)
7. İkinci bölge: nehir kenarı, dedenin istekleriyle açılır
8. **Salon** — en sona
