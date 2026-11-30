"""Gecici (placeholder) pixel art ureteci.

Gercek sanat gelince bu dosya ve urettigi PNG'ler silinir.
Amaci mekanigi oynanabilir hale getirmek, guzel gorunmek degil.
Calistir:  python tools/gen_art.py
"""
from PIL import Image
import math
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR_DIR = os.path.join(ROOT, "assets", "sprites")
FISH_DIR = os.path.join(SPR_DIR, "fish")
UI_DIR = os.path.join(SPR_DIR, "ui")
for d in (FISH_DIR, UI_DIR):
    os.makedirs(d, exist_ok=True)


def hx(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


P = {
    "night0": hx("2b2238"), "night1": hx("3d3152"), "plum": hx("5b4a73"),
    "mauve": hx("8a6a8c"), "rose": hx("c08497"), "peach": hx("e8a87c"),
    "gold": hx("f5c97a"), "cream": hx("f2e2c4"), "white": hx("fdf6e3"),
    "deep": hx("1f3540"), "teal0": hx("2e4f5c"), "teal1": hx("44758a"),
    "aqua": hx("7ab0b5"), "moss0": hx("2f4733"), "moss1": hx("466b45"),
    "moss2": hx("6d9a5f"), "wood0": hx("4a3328"), "wood1": hx("7a5236"),
    "wood2": hx("a9733f"),
}

# --------------------------------------------------------------- baliklar
FW, FH = 32, 20
BODY_X0, BODY_X1 = 2, 22  # dahil

TEMPLATES = {
    # akici govdeli: alabalik, turna, levrek
    "sleek": {
        "top": [8, 7, 6, 6, 5, 5, 4, 4, 4, 4, 4, 4, 5, 5, 5, 6, 6, 7, 7, 8, 8],
        "bot": [10, 11, 12, 13, 13, 14, 14, 14, 14, 14, 14, 14, 14, 13, 13, 13, 12, 12, 11, 11, 10],
        "peduncle": (8, 12), "tail_x": 24, "tail_spread": 6,
        "dorsal": (10, 17, 3), "anal": (13, 18, 2),
    },
    # yuksek govdeli: sazan, kizilkanat
    "deep": {
        "top": [9, 7, 6, 5, 4, 3, 3, 2, 2, 2, 3, 3, 4, 4, 5, 6, 6, 7, 8, 9, 9],
        "bot": [11, 12, 14, 15, 16, 16, 17, 17, 17, 17, 17, 16, 16, 15, 15, 14, 13, 12, 11, 11, 11],
        "peduncle": (8, 12), "tail_x": 24, "tail_spread": 7,
        "dorsal": (8, 16, 2), "anal": (13, 18, 2),
    },
    # uzun govdeli: yilan baligi, yayin
    "long": {
        "top": [9, 8, 7, 7, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9],
        "bot": [11, 12, 12, 12, 13, 13, 13, 13, 13, 12, 12, 12, 12, 12, 12, 12, 11, 11, 11, 11, 11],
        "peduncle": (8, 12), "tail_x": 24, "tail_spread": 5,
        "dorsal": (6, 20, 2), "anal": (10, 18, 1),
    },
}


def _edge_at(tpl, x, which):
    i = x - BODY_X0
    if i < 0 or i >= len(tpl[which]):
        return None
    return tpl[which][i]


def build_fish(tpl_name, cols, spots=0, seed=0):
    tpl = TEMPLATES[tpl_name]
    rnd = random.Random(seed)
    body = {}

    def put(x, y, kind):
        if 0 <= x < FW and 0 <= y < FH:
            body.setdefault((x, y), kind)

    # govde
    for x in range(BODY_X0, BODY_X1 + 1):
        for y in range(_edge_at(tpl, x, "top"), _edge_at(tpl, x, "bot") + 1):
            put(x, y, "body")

    # kuyruk sapi
    for x in range(BODY_X1 + 1, tpl["tail_x"]):
        for y in range(tpl["peduncle"][0], tpl["peduncle"][1] + 1):
            put(x, y, "body")

    # kuyruk yelpazesi
    for i in range(tpl["tail_spread"]):
        x = tpl["tail_x"] + i
        half = 1 + int(i * 1.3)
        for y in range(10 - half, 11 + half):
            put(x, y, "fin")

    # sirt yuzgeci
    d0, d1, dh = tpl["dorsal"]
    for x in range(d0, d1):
        top = _edge_at(tpl, x, "top")
        if top is None:
            continue
        f = math.sin(math.pi * (x - d0) / max(1, d1 - d0 - 1))
        for y in range(top - int(dh * f), top):
            put(x, y, "fin")

    # karin yuzgeci
    a0, a1, ah = tpl["anal"]
    for x in range(a0, a1):
        bot = _edge_at(tpl, x, "bot")
        if bot is None:
            continue
        f = math.sin(math.pi * (x - a0) / max(1, a1 - a0 - 1))
        for y in range(bot + 1, bot + 1 + int(ah * f)):
            put(x, y, "fin")

    img = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    px = img.load()

    cols_by_x = {}
    for (x, y) in body:
        cols_by_x.setdefault(x, []).append(y)

    for (x, y), kind in body.items():
        edge = any((x + dx, y + dy) not in body
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if edge:
            px[x, y] = cols["outline"]
        elif kind == "fin":
            px[x, y] = cols["fin"]
        else:
            ys = cols_by_x[x]
            lo, hi = min(ys), max(ys)
            f = (y - lo) / max(1, hi - lo)
            if f < 0.34:
                px[x, y] = cols["back"]
            elif f < 0.68:
                px[x, y] = cols["mid"]
            else:
                px[x, y] = cols["belly"]

    # benekler
    placed, tries = 0, 0
    while placed < spots and tries < 400:
        tries += 1
        x = rnd.randint(6, 20)
        y = rnd.randint(3, FH - 4)
        if (x, y) in body and px[x, y] not in (cols["outline"], cols["fin"]):
            px[x, y] = cols["spot"]
            placed += 1

    # goz
    ey = (_edge_at(tpl, 4, "top") + _edge_at(tpl, 4, "bot")) // 2
    px[4, ey] = P["white"]
    px[5, ey] = cols["outline"]
    return img


def shades(back, mid, belly, fin, spot, outline="2b2238"):
    return {"back": hx(back), "mid": hx(mid), "belly": hx(belly),
            "fin": hx(fin), "spot": hx(spot), "outline": hx(outline)}


FISH = [
    ("kizilkanat",  "deep",  shades("6d9a5f", "9ec47a", "f2e2c4", "c86a5a", "e8a87c"), 0),
    ("sazan",       "deep",  shades("8c6a2d", "c9984a", "efd7a0", "a9733f", "7a5236"), 3),
    ("levrek",      "sleek", shades("4a6b45", "7d9a5f", "e8dcb8", "c86a5a", "2f4733"), 5),
    ("alabalik",    "sleek", shades("4a616e", "84a0a0", "e2d6bb", "c08497", "d68064"), 7),
    ("yayin",       "long",  shades("3b3a33", "6b6454", "cfc3a0", "4a3328", "2b2238"), 2),
    ("turna",       "sleek", shades("3f5a3a", "6d8a4f", "ddd3a4", "466b45", "f5c97a"), 6),
    ("yilanbaligi", "long",  shades("2f3b42", "4f6671", "b9b79a", "1f3540", "2e4f5c"), 0),
    ("ayisigi",     "deep",  shades("5b4a73", "8a6a8c", "f2e2c4", "c08497", "f5c97a"), 8),
]

for i, (name, tpl, cols, spots) in enumerate(FISH):
    build_fish(tpl, cols, spots, seed=i * 17 + 3).save(
        os.path.join(FISH_DIR, name + ".png"))

# -------------------------------------------------------------- samandira
bob = Image.new("RGBA", (8, 10), (0, 0, 0, 0))
b = bob.load()
for y in range(10):
    for x in range(8):
        if ((x - 3.5) / 3.2) ** 2 + ((y - 5.0) / 4.2) ** 2 <= 1.0:
            b[x, y] = P["white"] if y >= 5 else hx("c8524a")
solid = [(x, y) for y in range(10) for x in range(8) if b[x, y][3] != 0]
for (x, y) in solid:
    if any(not (0 <= x + dx < 8 and 0 <= y + dy < 10) or (x + dx, y + dy) not in solid
           for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
        b[x, y] = P["night0"]
bob.save(os.path.join(UI_DIR, "bobber.png"))

# ----------------------------------------------------------- altin sikke
coin = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
c = coin.load()
GOLD_D = blend_hex = hx("a9733f")
for y in range(9):
    for x in range(9):
        d = ((x - 4) / 4.2) ** 2 + ((y - 4) / 4.2) ** 2
        if d <= 1.0:
            c[x, y] = P["gold"] if d < 0.45 else hx("d9a44e")
for y in range(9):
    for x in range(9):
        if c[x, y][3] == 0:
            continue
        if any(not (0 <= x + dx < 9 and 0 <= y + dy < 9) or coin.getpixel((x + dx, y + dy))[3] == 0
               for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            c[x, y] = GOLD_D
c[3, 2] = P["cream"]
c[3, 3] = P["cream"]
coin.save(os.path.join(UI_DIR, "coin.png"))

# ------------------------------------------------------------- arka plan
BW, BH = 360, 640
HORIZON = 300
bg = Image.new("RGBA", (BW, BH), P["night1"])
g = bg.load()
rnd = random.Random(7)

SKY = [(0, P["night1"]), (60, P["plum"]), (130, P["mauve"]),
       (200, P["rose"]), (250, P["peach"]), (HORIZON, P["gold"])]
WATER = [(HORIZON, P["teal1"]), (360, P["teal0"]), (480, P["deep"]), (BH, P["night0"])]


def grad(y, stops):
    for i in range(len(stops) - 1):
        y0, c0 = stops[i]
        y1, c1 = stops[i + 1]
        if y0 <= y <= y1:
            f = (y - y0) / max(1, y1 - y0)
            f = round(f * 5) / 5.0  # banding -> retro his
            return tuple(int(c0[k] + (c1[k] - c0[k]) * f) for k in range(4))
    return stops[-1][1]


for y in range(HORIZON):
    c = grad(y, SKY)
    for x in range(BW):
        g[x, y] = c

for _ in range(60):
    x, y = rnd.randint(0, BW - 1), rnd.randint(0, 160)
    if rnd.random() < 0.75 - y / 230.0:
        g[x, y] = P["cream"]

MX, MY, MR = 268, 66, 17
for y in range(MY - MR, MY + MR + 1):
    for x in range(MX - MR, MX + MR + 1):
        d = (x - MX) ** 2 + (y - MY) ** 2
        if d <= MR * MR:
            g[x, y] = P["cream"] if d <= (MR - 2) ** 2 else P["white"]


def hills(base, amp, freq, color, phase):
    for x in range(BW):
        h = base - int(amp * (0.6 * math.sin(x * freq + phase)
                              + 0.4 * math.sin(x * freq * 2.3 + phase * 1.7)))
        for y in range(h, HORIZON):
            g[x, y] = color


hills(HORIZON - 26, 14, 0.013, P["plum"], 0.0)
hills(HORIZON - 12, 9, 0.021, P["night1"], 2.1)

for x in range(BW):
    h = HORIZON - 6 - int(5 * abs(math.sin(x * 0.07)) + 3 * abs(math.sin(x * 0.19)))
    for y in range(h, HORIZON):
        g[x, y] = P["moss0"]

for y in range(HORIZON, BH):
    c = grad(y, WATER)
    for x in range(BW):
        g[x, y] = c

def mix(a, b, f):
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(4))


# ay yansimasi: dar, dikey, kirik bir sutun
for y in range(HORIZON, BH):
    t = (y - HORIZON) / float(BH - HORIZON)
    if rnd.random() < 0.40 - t * 0.22:
        w = int(6 + 34 * t)
        cx = MX + int(math.sin(y * 0.19) * (3 + 10 * t))
        for x in range(max(0, cx - w // 2), min(BW, cx + w // 2)):
            if rnd.random() < 0.45:
                g[x, y] = P["gold"] if t < 0.30 else mix(P["peach"], P["teal0"], t)

# sakin dalga cizgileri — seyrek ve sonuk
for y in range(HORIZON, BH):
    t = (y - HORIZON) / float(BH - HORIZON)
    if rnd.random() < 0.16:
        w = rnd.randint(10, 40)
        x0 = rnd.randint(0, BW - w)
        col = mix(P["aqua"], P["teal0"], 0.35 + 0.5 * t)
        for x in range(x0, x0 + w):
            if g[x, y][:3] != P["gold"][:3]:
                g[x, y] = col

# ---- iskele: alcak, koyu, yatay tahtali
DOCK_TOP = 536
DOCK_X0 = 132
WOOD_A = mix(P["wood0"], P["night0"], 0.25)
WOOD_B = mix(P["wood1"], P["night0"], 0.40)

for y in range(DOCK_TOP, BH):
    row = y - DOCK_TOP
    base = WOOD_A if (row // 11) % 2 == 0 else WOOD_B
    for x in range(DOCK_X0, BW):
        g[x, y] = base
    if row % 11 == 10:
        for x in range(DOCK_X0, BW):
            g[x, y] = P["night0"]

# on kenar: ay isigi vuruyor
for x in range(DOCK_X0, BW):
    g[x, DOCK_TOP] = mix(P["wood2"], P["peach"], 0.35)
    g[x, DOCK_TOP + 1] = P["wood0"]
    g[x, DOCK_TOP + 2] = P["night0"]

# sol kenar ve suya inen direk
for y in range(DOCK_TOP, BH):
    for x in range(DOCK_X0 - 3, DOCK_X0 + 1):
        g[x, y] = P["night0"]
for y in range(DOCK_TOP - 1, BH):
    for x in range(DOCK_X0 + 10, DOCK_X0 + 15):
        g[x, y] = mix(P["wood0"], P["night0"], 0.45)

# tahta damari
for _ in range(90):
    x = rnd.randint(DOCK_X0 + 2, BW - 2)
    y = rnd.randint(DOCK_TOP + 2, BH - 2)
    if (y - DOCK_TOP) % 11 not in (0, 10):
        g[x, y] = mix(g[x, y], P["night0"], 0.35)

# kiyi otlari — sol kenar
for x in range(0, 52):
    h = int(7 * abs(math.sin(x * 0.55)) + 4 * abs(math.sin(x * 1.3)))
    for y in range(BH - 1, BH - 1 - h - 30, -1):
        if y < HORIZON:
            break
        if 0 <= y < BH and x < 40 - h:
            g[x, y] = P["moss0"]

bg.save(os.path.join(SPR_DIR, "lake_bg.png"))

# ----------------------------------------------------------- dukkan ici
# Duzen notu: fritozler y56-124, hazirlik tezgahi y146-430,
# canta paneli y496-560. Duvar susu bunlarin arasindaki bosluga girmeli.
shop = Image.new("RGBA", (BW, BH), P["night1"])
sg = shop.load()
srnd = random.Random(21)


def blend(a, b, f):
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(4))


WALL_BOT = 150
COUNTER_BOT = 470

TILE_A = blend(P["cream"], P["teal0"], 0.34)
TILE_B = blend(P["cream"], P["teal0"], 0.42)
GROUT = blend(P["teal0"], P["night0"], 0.40)

for y in range(WALL_BOT):
    for x in range(BW):
        base = TILE_A if ((x // 15) + (y // 13)) % 2 == 0 else TILE_B
        if x % 15 == 0 or y % 13 == 0:
            base = GROUT
        sg[x, y] = base

# yagmurlu kucuk pencere — iki fritozun arasindaki bosluga
WX0, WY0, WX1, WY1 = 142, 46, 218, 120
for y in range(WY0, WY1):
    for x in range(WX0, WX1):
        f = (y - WY0) / float(WY1 - WY0)
        sg[x, y] = blend(P["night0"], P["plum"], 0.22 + 0.34 * f)
for _ in range(44):
    x = srnd.randint(WX0 + 2, WX1 - 3)
    y = srnd.randint(WY0 + 2, WY1 - 9)
    for k in range(srnd.randint(3, 7)):
        if y + k < WY1 - 1:
            sg[x, y + k] = blend(P["teal1"], P["night0"], 0.35)
for _ in range(10):
    sg[srnd.randint(WX0 + 3, WX1 - 4), srnd.randint(WY0 + 3, WY1 - 4)] = P["aqua"]
for x in range(WX0 - 3, WX1 + 3):
    for y in (WY0 - 3, WY0 - 2, WY0 - 1, WY1, WY1 + 1, WY1 + 2):
        sg[x, y] = P["wood0"]
for y in range(WY0 - 3, WY1 + 3):
    for x in (WX0 - 3, WX0 - 2, WX0 - 1, WX1, WX1 + 1, WX1 + 2):
        sg[x, y] = P["wood0"]
for y in range(WY0, WY1):
    sg[(WX0 + WX1) // 2, y] = P["wood0"]

# tezgah kenari
for y in range(WALL_BOT, WALL_BOT + 4):
    for x in range(BW):
        sg[x, y] = P["wood0"]
for x in range(BW):
    sg[x, WALL_BOT + 4] = P["wood2"]

# tezgah yuzeyi
for y in range(WALL_BOT + 5, COUNTER_BOT):
    row = y - WALL_BOT - 5
    f = 0.18 if (row // 19) % 2 == 0 else 0.26
    base = blend(P["wood1"], P["night0"], f)
    for x in range(BW):
        sg[x, y] = base
    if row % 19 == 18:
        for x in range(BW):
            sg[x, y] = blend(P["wood0"], P["night0"], 0.32)
for _ in range(240):
    x = srnd.randint(0, BW - 1)
    y = srnd.randint(WALL_BOT + 7, COUNTER_BOT - 2)
    sg[x, y] = blend(shop.getpixel((x, y)), P["night0"], 0.28)

# alt dolaplar — canta panelinin arkasinda sade kalsin
for y in range(COUNTER_BOT, BH):
    for x in range(BW):
        sg[x, y] = blend(P["wood0"], P["night0"], 0.52)
for x in range(BW):
    sg[x, COUNTER_BOT] = P["wood2"]
    sg[x, COUNTER_BOT + 1] = P["wood0"]

# sicak lamba isigi
for y in range(COUNTER_BOT):
    for x in range(BW):
        d = ((x - 180) / 240.0) ** 2 + ((y - 30) / 430.0) ** 2
        warm = max(0.0, 0.32 * (1.0 - d))
        if warm > 0.01:
            sg[x, y] = blend(shop.getpixel((x, y)), P["gold"], warm)

shop.save(os.path.join(SPR_DIR, "shop_bg.png"))

print("art ok -> %d balik + arka plan + samandira" % len(FISH))
