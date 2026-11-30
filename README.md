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

## Tam döngü

```
       GÖL                           DÜKKÂN
  ┌──────────────┐             ┌──────────────────┐
  │ basılı tut   │             │ balığı seç       │
  │ bırak → at   │             │ patatesleri at   │
  │ bekle        │  çanta      │ temizle (kaydır) │   para
  │ "!" → dokun  │ ─────────▶  │ balığı kızart    │ ───────▶ olta/dükkân
  │ makarayı çevir│            │ servis et        │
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

1. Çantadan balık seç
2. **Patatesleri at** — 22 saniye. Ne zaman atacağın sana kalmış, asıl beceri bu
3. **Temizle** — tür başına farklı: pullu balık kazınır, derili balık yüzülür
4. **Balığı kızart** — 9 saniye
5. **Servis et**

Patatesler hazır olunca uyarı gelir ama **hiçbir ceza yok**. Erken servis
edebilirsin, sadece kalite düşer. Zaman baskısı sayaçtan değil, kızarmış
patatesi bekletmek istememenden gelir.

Menüye girmeyen balık **"Sell raw"** ile yan taraftaki balıkçıya gider —
pişmişin çok altında.

---

## Ekonomi

| sabit | değer | nerede |
|---|---|---|
| `DISH_MULTIPLIER` | 3.2 | `shop.gd` — pişmiş yemek ham balığın kaç katı |
| `QUALITY_FLOOR` | 0.55 | `shop.gd` — en kötü servisin aldığı oran |

Yani pişirmek her zaman ham satmanın **1.76x – 3.2x** üstünde. Bu aralık
bilerek geniş: beceri ödüllendirilir ama kötü bir servis bile ham satıştan
iyidir, yani oyuncu asla cezalandırılmış hissetmez.

Kalite ağırlıkları: bıçak %35, patates %35, kızartma %30.

---

## Dosya düzeni

| yol | ne |
|---|---|
| `scripts/fish_data.gd` | Balık türü tanımı + hazırlık adımı yolları |
| `scripts/game_state.gd` | Para, yem, çanta, deck, kayıt. Autoload: `Game` |
| `scripts/palette.gd` | **Oyunun tek paleti.** Başka yerde hex yazılmaz |
| `scripts/fishing/reel_minigame.gd` | Makara mekaniği ve his ayarları |
| `scripts/fishing/fishing_spot.gd` | Göl durum makinesi |
| `scripts/shop/prep_minigame.gd` | Temizleme: çizgi takip etme |
| `scripts/shop/fryer.gd` | Fritöz ve yumuşak zaman baskısı |
| `scripts/shop/shop.gd` | Dükkân akışı ve ödeme hesabı |
| `scripts/ui/journal.gd` | Dedenin defteri (fishdeck) |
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
| `LIFT` | 3.6 | basılı tutarken yukarı ivme |
| `GRAVITY` | 2.10 | bırakınca düşüş |
| `MAX_SPEED` | 1.70 | çubuğun tavan hızı. **Balık hızından yüksek kalmalı** |
| `FILL_RATE` | 0.36 | çubuk balığın üstündeyken dolum |
| `DRAIN_BASE` | 0.15 | dışındayken kayıp |
| `DRAIN_RAMP` | 0.06 | uzayan mücadelede gerilim, berabere kalmayı önler |

### Temizleme hissi

`scripts/shop/prep_minigame.gd`: `MAX_DEV` (bu kadar sapma = sıfır puan),
`START_TOL` (çekişe başlama toleransı), `DONE_T`.

Kesim yolları `fish_data.gd` → `strokes_for()`. Balık dikdörtgeni içinde
0-1 normalize koordinat.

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

**Mevcut referans (bunu bozmadan ayarla):**

| balık | zorluk | başlangıç oltası | gelişmiş olta |
|---|---|---|---|
| Rudd | 8 | 100% | 100% |
| Carp | 22 | 100% | 100% |
| Perch | 35 | 100% | 100% |
| Brown Trout | 48 | 83% | 100% |
| Eel | 58 | 100% | 100% |
| Catfish | 66 | 93% | 100% |
| Pike | 78 | 23% | 83% |
| Moonlit Carp | 95 | 8% | 35% |

Pike'ın başlangıç oltasında %23 olması kasıtlı: olta yükseltmesini anlamlı
kılıyor. Olta sayı büyütmez, **kapı açar**.

### Geliştirici kısayolları

```powershell
# dogrudan makara ekrani, belirli balikla
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path . ++ --demo --fish=turna

# dukkan dongusunu bastan sona otomatik oynat
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/shop.tscn ++ --demo
```

`ReelMinigame.autopilot` ve `PrepMinigame.autopilot` "mükemmel oyuncu"
referansıdır.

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

## Zorluk tasarımı (karar verildi, cilalama aşamasında uygulanacak)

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

**Ayrıca:** hiçbir balık belirli bir sürenin altında tutulmamalı. Şu an
bazı kolay balıklar ~1 saniyede bitiyor, ekranın açılmasıyla kapanması bir
oluyor; bu ödül hissini yok ediyor. Minimum dövüş süresi (≈2.5 sn) gerekli
— `START_PROGRESS` düşürülerek ya da dolum hızına tavan koyarak.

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
HUD          altın, sipariş fişi
RAF          un tepsisi · hamur kâsesi · patates · bıçak · kevgir
FRİTÖZ       iki hazne: chips | fish   (önde ve büyük)
TAHTA        balık + kesim çizgisi
TABAK        iki kesikli yuva + sos şişesi yanında
```

### Tarif (gerçeğine uygun)

**Balık:** bıçağı tahtaya sürükle → iki fileto → un → biralı hamur → yağ
**Cips:** kevgiri patatese → yağa (**birinci kızartma, yumuşasın**) →
çıkar → yağa (**ikinci kızartma, kıtırlasın**) → tabağa
**Son:** sos şişesini tabağın üstünde basılı tut, servis et

Kesme parmağın **kat ettiği yola** bağlı (`CUT_LENGTH`), olay sayısına
değil — hızlı ya da yavaş çekmen fark etmez.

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

- Patatesi soyma ve doğrama (şu an kapta hazır duruyor)
- Ekipman aşınması/tamiri — bilerek alınmadı
- **Salon** — müşteriyi görmek. Bilerek en sona.

---

## Sırada ne var

1. **Gerçek telefonda his ayarı.** Makara ve temizleme sabitlerini parmakla
   oynayarak ayarlamak. Oyun artık telefonda çalışıyor; sıradaki iş bu.
2. **Misina gerginliği** — basılı tutmanın bir maliyeti olsun; aynı parmağa
   ikinci karar ekler, mekaniğin ömrünü uzatır.
4. Pixel font + UI teması (butonlar şu an Godot varsayılanı)
5. Saat/hava döngüsü (şu an elle değişiyor)
6. Kapanlar (kural yukarıda)
7. İkinci bölge: nehir kenarı, dedenin istekleriyle açılır
