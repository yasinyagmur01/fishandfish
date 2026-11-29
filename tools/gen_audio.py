"""Gecici ses ureteci — sentezlenmis SFX ve ortam dongulerI.

Gorsellerde oldugu gibi: amaci oyunu sessizlikten kurtarmak, muhtesem
olmak degil. Gercek ses gelince bu dosya silinir, assets/audio/ elle
hazirlanmis dosyalarla degisir. Kod tarafinda hicbir sey degismez.

Tasarim kurallari (cosy icin onemli):
  - sert dalga yok; sinus ve ucgen
  - her sesin basi ve sonu yumusatilir, tik sesi olmaz
  - sik duyulan sesler kisik
  - her sey alcak gecirgen suzgecten gecer — parlak degil, sicak

Calistir:  python tools/gen_audio.py
"""
import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
os.makedirs(OUT, exist_ok=True)

rng = np.random.default_rng(4242)


# ------------------------------------------------------------- yardimcilar

def n_of(seconds):
    return int(SR * seconds)


def t_of(seconds):
    return np.arange(n_of(seconds)) / SR


def tone(freq, seconds, kind="sine"):
    """freq sabit sayi ya da ornek basina dizi olabilir (kayan perde)."""
    n = n_of(seconds)
    if np.isscalar(freq):
        freq = np.full(n, float(freq))
    else:
        freq = np.resize(np.asarray(freq, dtype=float), n)
    phase = np.cumsum(2.0 * np.pi * freq / SR)
    if kind == "sine":
        return np.sin(phase)
    if kind == "tri":
        return 2.0 / np.pi * np.arcsin(np.sin(phase))
    if kind == "saw":
        return 2.0 * ((phase / (2 * np.pi)) % 1.0) - 1.0
    raise ValueError(kind)


def noise(seconds):
    return rng.uniform(-1.0, 1.0, n_of(seconds))


def glide(a, b, seconds, curve=1.0):
    x = np.linspace(0.0, 1.0, n_of(seconds))
    return a + (b - a) * (x ** curve)


def lowpass(x, cutoff):
    """Tek kutuplu alcak gecirgen. cutoff sayi ya da dizi olabilir."""
    if np.isscalar(cutoff):
        cutoff = np.full(len(x), float(cutoff))
    alpha = 1.0 - np.exp(-2.0 * np.pi * np.asarray(cutoff) / SR)
    out = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha[i] * (x[i] - acc)
        out[i] = acc
    return out


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def env(seconds, attack, decay, curve=2.0):
    """Basit vur-son zarfi. attack ve decay saniye."""
    n = n_of(seconds)
    a = max(1, n_of(attack))
    d = max(1, n - a)
    rise = np.linspace(0.0, 1.0, a)
    fall = np.linspace(1.0, 0.0, d) ** curve
    e = np.concatenate([rise, fall])
    return np.resize(e, n)


def soften(x, ms=6.0):
    """Bas ve sonu yumusat — tik sesini onler."""
    k = max(2, int(SR * ms / 1000.0))
    k = min(k, len(x) // 2)
    x = x.copy()
    x[:k] *= np.linspace(0.0, 1.0, k)
    x[-k:] *= np.linspace(1.0, 0.0, k)
    return x


def seamless(x, ms=400.0):
    """Donguyu dikissiz yap: sonu basina capraz gecir."""
    k = min(int(SR * ms / 1000.0), len(x) // 3)
    head = x[:k].copy()
    tail = x[-k:].copy()
    fade = np.linspace(0.0, 1.0, k)
    x = x[:-k].copy()
    x[:k] = tail * (1.0 - fade) + head * fade
    return x


def norm(x, peak):
    m = np.max(np.abs(x))
    if m < 1e-9:
        return x
    return x / m * peak


def save(name, x, loop=False):
    if loop:
        x = seamless(x)
    else:
        x = soften(x)
    x = np.clip(x, -1.0, 1.0)
    data = (x * 32767.0).astype("<i2")
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    rms = float(np.sqrt(np.mean(x.astype(float) ** 2)))
    print("  %-14s %5.2fs  peak %.2f  rms %.3f%s" % (
        name, len(x) / SR, float(np.max(np.abs(x))), rms, "  [loop]" if loop else ""))


# ------------------------------------------------------------------ sesler

print("ses uretiliyor...")

# arayuz dokunusu — cok kisik, yumusak
x = lowpass(noise(0.05), 2200) * env(0.05, 0.002, 0.048, 3.0)
save("ui_tap", norm(x, 0.22))

# olta savurma
sweep = lowpass(noise(0.34), glide(400, 2600, 0.34, 0.7))
save("cast_whoosh", norm(sweep * env(0.34, 0.06, 0.28, 1.6), 0.30))

# samandira suya dustu — klasik "plop": hizli dusen sinus + damla
body = tone(glide(900, 150, 0.16, 0.45), 0.16) * env(0.16, 0.004, 0.156, 2.4)
splash = lowpass(noise(0.22), 1500) * env(0.22, 0.002, 0.21, 3.5) * 0.5
x = np.zeros(n_of(0.30))
x[:len(body)] += body
x[:len(splash)] += splash
save("plop", norm(x, 0.42))

# isirdi! — iki notali yukselen cingirak + kucuk su sesi
c1 = tone(880, 0.13, "tri") * env(0.13, 0.004, 0.12, 2.0)
c2 = tone(1320, 0.22, "tri") * env(0.22, 0.004, 0.21, 2.0)
sp = lowpass(noise(0.18), 1800) * env(0.18, 0.002, 0.17, 3.0) * 0.45
x = np.zeros(n_of(0.42))
x[:len(sp)] += sp
x[n_of(0.02):n_of(0.02) + len(c1)] += c1 * 0.8
x[n_of(0.12):n_of(0.12) + len(c2)] += c2
save("bite", norm(x, 0.55))

# cubuk baligi yakaladi / kaybetti — cok kisa, cok kisik
x = tone(660, 0.07, "sine") * env(0.07, 0.003, 0.066, 2.0)
save("reel_in", norm(x, 0.20))
x = tone(330, 0.08, "sine") * env(0.08, 0.004, 0.075, 2.0)
save("reel_out", norm(x, 0.15))

# balik dustu — sicak arpej (C-E-G-C)
x = np.zeros(n_of(0.95))
for i, f in enumerate([523.25, 659.25, 783.99, 1046.50]):
    seg = tone(f, 0.45, "tri") * env(0.45, 0.008, 0.44, 2.2)
    seg += tone(f * 2, 0.45, "sine") * env(0.45, 0.008, 0.44, 3.0) * 0.25
    at = n_of(i * 0.085)
    x[at:at + len(seg)] += seg * (0.75 ** i + 0.35)
save("catch_success", norm(lowpass(x, 5200), 0.50))

# kacti — inen iki nota
x = np.zeros(n_of(0.5))
for i, f in enumerate([392.0, 293.66]):
    seg = tone(f, 0.3, "tri") * env(0.3, 0.01, 0.29, 2.0)
    at = n_of(i * 0.13)
    x[at:at + len(seg)] += seg
save("catch_fail", norm(lowpass(x, 3000), 0.33))

# deftere yeni sayfa — daha parlak, daha uzun
x = np.zeros(n_of(1.3))
for i, f in enumerate([523.25, 659.25, 783.99, 1046.50, 1318.51]):
    seg = tone(f, 0.6, "sine") * env(0.6, 0.006, 0.59, 2.6)
    seg += tone(f * 2.004, 0.6, "sine") * env(0.6, 0.006, 0.59, 3.4) * 0.3
    at = n_of(i * 0.1)
    x[at:at + len(seg)] += seg * (0.8 ** i + 0.4)
save("dex_new", norm(lowpass(x, 7000), 0.52))

# bicak cekisi — rezonansli kazima
base = noise(0.26)
scr = lowpass(base, glide(900, 3200, 0.26, 0.8)) - lowpass(base, 420)
save("knife", norm(scr * env(0.26, 0.02, 0.23, 1.4), 0.34))

# adim tamam — yumusak yukselen tik
x = np.zeros(n_of(0.2))
for i, f in enumerate([784.0, 1046.5]):
    seg = tone(f, 0.1, "sine") * env(0.1, 0.003, 0.096, 2.5)
    at = n_of(i * 0.055)
    x[at:at + len(seg)] += seg
save("knife_done", norm(x, 0.32))

# fritoze atma — cizirti patlamasi
hiss = highpass(noise(0.65), 700) * env(0.65, 0.01, 0.62, 1.1)
save("fry_drop", norm(hiss, 0.44))

# surekli cizirti dongusu
h = highpass(noise(3.4), 900)
wobble = 1.0 + 0.25 * np.sin(2 * np.pi * 0.7 * t_of(3.4))
wobble *= 1.0 + 0.15 * np.sin(2 * np.pi * 2.3 * t_of(3.4))
save("fry_loop", norm(h * wobble, 0.20), loop=True)

# patates hazir — kucuk zil
x = np.zeros(n_of(0.85))
for f, amp in ((1174.7, 1.0), (1567.98, 0.55), (2349.3, 0.22)):
    seg = tone(f, 0.8, "sine") * env(0.8, 0.003, 0.79, 3.2)
    x[:len(seg)] += seg * amp
save("ready_bell", norm(x, 0.42))

# para
x = np.zeros(n_of(0.42))
for i, f in enumerate([1318.5, 1760.0]):
    seg = tone(f, 0.26, "sine") * env(0.26, 0.002, 0.255, 3.0)
    seg += tone(f * 1.5, 0.26, "sine") * env(0.26, 0.002, 0.255, 4.0) * 0.3
    at = n_of(i * 0.06)
    x[at:at + len(seg)] += seg
save("coin", norm(x, 0.44))

# ------------------------------------------------------------ ortam sesleri

# gol: alcak su ugultusu + ara sira hafif parilti
sec = 9.0
brown = np.cumsum(rng.normal(0, 1, n_of(sec)))
brown -= lowpass(brown, 8)
water = lowpass(brown, 300)
water *= 1.0 + 0.35 * np.sin(2 * np.pi * 0.08 * t_of(sec))
water *= 1.0 + 0.20 * np.sin(2 * np.pi * 0.23 * t_of(sec) + 1.3)
lake = norm(water, 0.75)

# uzakta birkac su sicramasi
for at_s in (1.7, 4.3, 7.1):
    d = lowpass(noise(0.3), 900) * env(0.3, 0.004, 0.29, 3.0) * 0.18
    at = n_of(at_s)
    lake[at:at + len(d)] += d
save("amb_lake", norm(lake, 0.17), loop=True)

# dukkan: cama yagmur + alcak oda ugultusu
rain = highpass(noise(sec), 1200)
rain *= 1.0 + 0.18 * np.sin(2 * np.pi * 0.11 * t_of(sec))
rain = norm(rain, 0.55)
hum = tone(72.0, sec, "sine") * 0.25 + tone(108.0, sec, "sine") * 0.12
room = lowpass(norm(rain + hum, 0.8), 6000)
save("amb_shop", norm(room, 0.17), loop=True)

print("bitti ->", OUT)
