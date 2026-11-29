# Fish & Fish

Mobil, dikey, pixel art, cosy balık tutma oyunu. Godot 4.7.

Dedenden kalan defteri doldurmaya çalışıyorsun. İleride tuttuğun balıklar
dedenin İngiltere'deki fish & chips dükkânına gidecek.

**Şu anki durum:** birinci mekanik (balık tutma) oynanabilir. Dükkân, bölgeler
ve gerçek sanat henüz yok.

---

## Çalıştırma

Godot 4.7.2 `C:\Users\yasin\Godot\Godot_v4.7.2-stable_win64.exe` içinde.
Projeyi aç, F5. Ya da komut satırından:

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path .
```

Masaüstünde fare ve boşluk tuşu dokunma yerine geçer.

---

## Oyun döngüsü

```
IDLE -> (basılı tut) CHARGING -> (bırak) FLYING -> WAITING
     -> BITE -> (dokun) REELING -> RESULT -> IDLE
```

Tek parmak kuralı: her etkileşim ekranın **herhangi bir yerine** dokunmak ya da
basılı tutmaktır. Hiçbir şey sürüklenmez, hiçbir şey ekranın üst köşesinde değil.

- **Atış gücü** uzağa atmayı ödüllendirir; bazı balıkların `min_cast_power`'ı var.
- **Isırma** 0.8 saniyelik bir pencere. Kaçırırsan yem gider.
- **Makara** Stardew mantığı: basılı tut = çubuk yukarı, bırak = düşer.
- **Boy ve yıldız** ne kadar iyi oynadığına bağlı — aynı balığı tekrar tutmak
  rekor avı demek, boşa gitmez.

---

## Dosya düzeni

| yol | ne |
|---|---|
| `scripts/fish_data.gd` | Bir balık türünün tanımı (Resource) |
| `scripts/game_state.gd` | Para, yem, çanta, deck, kayıt. Autoload: `Game` |
| `scripts/palette.gd` | **Oyunun tek paleti.** Başka hiçbir yerde hex yazılmaz |
| `scripts/fishing/reel_minigame.gd` | Makara mekaniği ve his ayarları |
| `scripts/fishing/fishing_spot.gd` | Durum makinesi, HUD, girdi |
| `scripts/ui/journal.gd` | Dedenin defteri (fishdeck) |
| `scripts/ui/catch_card.gd` | Yakalama kartı |
| `data/fish/*.tres` | Balıklar — kod değiştirmeden eklenir |
| `tools/gen_art.py` | **Geçici** pixel art üreteci |
| `tools/gen_fish.py` | `data/fish/*.tres` üreteci |
| `tools/balance_test.gd` | Denge testi |

---

## Dengeyi ayarlama

### Hissi değiştirmek

`scripts/fishing/reel_minigame.gd` başındaki sabitler. Başka yere dokunma.

| sabit | şu an | ne yapar |
|---|---|---|
| `LIFT` | 3.6 | basılı tutarken yukarı ivme — büyüt = daha tepkili |
| `GRAVITY` | 2.10 | bırakınca düşüş |
| `MAX_SPEED` | 1.70 | çubuğun tavan hızı. **Balık hızından yüksek kalmalı**, yoksa mükemmel oyuncu bile tutamaz |
| `FILL_RATE` | 0.36 | çubuk balığın üstündeyken saniyede dolum |
| `DRAIN_BASE` | 0.15 | dışındayken kayıp |
| `DRAIN_RAMP` | 0.06 | uzayan mücadelede gerilim — berabere kalmayı önler |

### Balıkları değiştirmek

`tools/gen_fish.py` içindeki tabloyu düzenle, çalıştır:

```powershell
python tools/gen_fish.py
```

Ya da Godot editöründe `.tres` dosyalarını tek tek düzenle — ama o zaman script
üzerine yazar, biri ya da diğeri.

**Önemli kural:** `difficulty` zorluğu belirler, `behaviour` sadece karakteri.
Bu ayrım bozulursa "kolay ama fırlayan" bir balık "zor ama dipçi"den zor olur.

### Dengeyi ölçmek

Elle oynayarak denge ölçülmez, varyans yanıltır. Bu tablo gerçeği gösterir:

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --script res://tools/balance_test.gd
```

Her balığı 40 kez "ustalaşmış oyuncu" ile simüle eder. Beklenen: zorluk arttıkça
yakalama oranı düzgün düşsün. Bir balık komşusundan ters duruyorsa davranış
zorluğu eziyordur.

**Mevcut referans (bunu bozmadan ayarla):**

| balık | zorluk | başlangıç oltası | gelişmiş olta |
|---|---|---|---|
| Kızılkanat | 8 | 100% | 100% |
| Sazan | 22 | 100% | 100% |
| Tatlısu Levreği | 35 | 100% | 100% |
| Alabalık | 48 | 83% | 100% |
| Yılan Balığı | 58 | 100% | 100% |
| Yayın | 66 | 93% | 100% |
| Turna | 78 | 23% | 83% |
| Ay Işığı Sazanı | 95 | 8% | 35% |

Ortalama mücadele süresi 2-6 saniye. Mobil için doğru aralık.

Turna'nın başlangıç oltasında %23 olması kasıtlı: olta yükseltmesini anlamlı
kılıyor. Olta sayı büyütmez, **kapı açar**.

### Geliştirici kısayolu

Doğrudan makara ekranına girip his ayarı yapmak için:

```powershell
& "$HOME\Godot\Godot_v4.7.2-stable_win64.exe" --path . ++ --demo --fish=turna
```

`ReelMinigame.autopilot = true` çubuğu otomatik sürer — "mükemmel oyuncu" referansı.

---

## Sanat

**Buradaki her görsel geçici ve kodla üretildi.** `python tools/gen_art.py`
yeniden üretir. Amacı mekaniği oynanabilir kılmak, güzel görünmek değil.

Gerçek sanat gelince: `tools/gen_art.py` ve ürettiği PNG'ler silinir,
`assets/sprites/` elle çizilmiş dosyalarla değişir. Kod tarafında hiçbir şey
değişmez — sprite'lar `.tres` üzerinden bağlı.

Palet `scripts/palette.gd` içinde tek yerde. Paleti değiştirmek tüm oyunun ruh
halini değiştirir.

### Godot pixel art ayarları (zaten yapıldı)

- Texture filter: **Nearest**
- Taban çözünürlük: **360x640** dikey
- Stretch: `canvas_items` / `expand`
- Import: lossless — VRAM compression küçük sprite'ları bozar

---

## Sırada ne var

1. **His ayarı** — gerçek telefonda oynayıp `reel_minigame.gd` sabitlerini
   ayarlamak. Bundan önce başka hiçbir şey yapılmamalı.
2. Titreşim ve ses (ısırma anı şu an sessiz, en büyük eksik)
3. Pixel font + UI teması (butonlar şu an Godot varsayılanı)
4. Saat/hava döngüsü (şu an alttaki butonla elle değişiyor)
5. Dükkân mekaniği — balık para vermesin, **malzeme** versin; tek para musluğu
   dükkân olsun. Menüde olmayan balık yan taraftaki balıkçıya ham satılır,
   pişmiş değerin ~%20'si.
6. İkinci bölge (nehir kenarı), dedenin istekleriyle açılır
