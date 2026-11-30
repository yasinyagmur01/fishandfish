"""Mutfak esyalari — gecici pixel art.

Tasarim notu (Good Coffee Great Coffee'den alinan ders):
  - her nesne IRI ve okunakli bir siluet olsun, kucuk ikon degil
  - her nesnenin kendine ait rengi olsun, tanimak icin okumaya gerek kalmasin
  - koyu kontur + ic golge: tutulabilir hissettirir

Calistir:  python tools/gen_kitchen_art.py
"""
import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites", "kitchen")
os.makedirs(OUT, exist_ok=True)


def hx(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


P = {
    "ink": hx("2b2238"), "night1": hx("3d3152"), "plum": hx("5b4a73"),
    "mauve": hx("8a6a8c"), "rose": hx("c08497"), "peach": hx("e8a87c"),
    "gold": hx("f5c97a"), "cream": hx("f2e2c4"), "white": hx("fdf6e3"),
    "deep": hx("1f3540"), "teal0": hx("2e4f5c"), "teal1": hx("44758a"),
    "aqua": hx("7ab0b5"), "moss0": hx("2f4733"), "moss1": hx("466b45"),
    "moss2": hx("6d9a5f"), "wood0": hx("4a3328"), "wood1": hx("7a5236"),
    "wood2": hx("a9733f"), "steel0": hx("5a6472"), "steel1": hx("8a94a3"),
    "steel2": hx("c3cbd6"), "oil": hx("8a6a2d"), "oil2": hx("c9984a"),
    "bad": hx("c86a5a"),
}


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.img.load()

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[int(x), int(y)] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.set(x, y, c)

    def disc(self, cx, cy, r, c):
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    self.set(x, y, c)

    def line(self, x0, y0, x1, y1, c, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            for dy in range(-(w // 2), w - w // 2):
                for dx in range(-(w // 2), w - w // 2):
                    self.set(x + dx, y + dy, c)

    def outline(self, c=None):
        c = c or P["ink"]
        solid = {(x, y) for y in range(self.h) for x in range(self.w)
                 if self.px[x, y][3] != 0}
        edge = []
        for (x, y) in solid:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in solid:
                    edge.append((x, y))
                    break
        for (x, y) in edge:
            self.px[x, y] = c

    def save(self, name):
        self.img.save(os.path.join(OUT, name + ".png"))
        print("  ", name, "%dx%d" % (self.w, self.h))


print("mutfak esyalari uretiliyor...")

# ------------------------------------------------------------------ bicak
c = Canvas(40, 14)
c.rect(4, 5, 24, 9, P["steel2"])          # agiz
c.rect(4, 5, 24, 6, P["white"])           # parlama
c.rect(24, 4, 27, 10, P["steel1"])        # sap gecisi
c.rect(27, 3, 37, 11, P["wood1"])         # sap
c.rect(29, 5, 35, 6, P["wood2"])
c.outline()
c.save("knife")

# ------------------------------------------------------------------ kevgir
c = Canvas(44, 22)
c.disc(14, 11, 11, P["steel1"])
c.disc(14, 11, 8, P["steel0"])
for yy in range(5, 18, 3):                # delikler
    for xx in range(8, 21, 3):
        if (xx - 14) ** 2 + (yy - 11) ** 2 <= 60:
            c.set(xx, yy, P["ink"])
c.rect(24, 9, 42, 12, P["wood1"])         # sap
c.rect(24, 9, 42, 10, P["wood2"])
c.outline()
c.save("skimmer")

# ------------------------------------------------------- un tepsisi / hamur
c = Canvas(40, 26)
c.rect(2, 8, 37, 23, P["steel1"])
c.rect(4, 10, 35, 21, P["cream"])
for i in range(26):                        # un dokusu
    c.set(6 + (i * 7) % 28, 12 + (i * 5) % 8, P["white"])
c.outline()
c.save("flour_tray")

c = Canvas(40, 28)
c.rect(3, 9, 36, 25, P["steel1"])
c.rect(5, 11, 34, 23, P["gold"])
c.rect(5, 11, 34, 13, P["cream"])
for i in range(10):                        # kabarciklar
    c.set(9 + i * 3, 15 + (i % 3), P["white"])
c.outline()
c.save("batter_bowl")

# ------------------------------------------------------------------- tabak
c = Canvas(76, 30)
def ellipse(cv, cx, cy, rx, ry, col):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                cv.set(x, y, col)
ellipse(c, 38, 15, 36, 13, P["white"])     # kenar
ellipse(c, 38, 15, 29, 9, P["cream"])      # cukur
ellipse(c, 38, 14, 27, 7, P["white"])      # ic parlama
c.outline()
c.save("plate")

# --------------------------------------------------------------- sos sisesi
c = Canvas(20, 40)
c.rect(6, 2, 13, 7, P["bad"])              # uc
c.rect(4, 7, 15, 36, P["bad"])
c.rect(6, 12, 8, 30, P["rose"])            # parlama
c.rect(4, 20, 15, 26, P["cream"])          # etiket
c.outline()
c.save("sauce")

# ------------------------------------------------------------ tuz ve sirke
c = Canvas(16, 26)
c.rect(3, 4, 12, 23, P["white"])
c.rect(4, 1, 11, 4, P["steel1"])
for xx in (6, 8, 10):
    c.set(xx, 2, P["ink"])
c.outline()
c.save("salt")

c = Canvas(18, 34)
c.rect(7, 1, 10, 7, P["moss0"])
c.rect(3, 7, 14, 31, P["moss1"])
c.rect(5, 14, 7, 26, P["moss2"])
c.outline()
c.save("vinegar")

# ----------------------------------------------------------------- patates
c = Canvas(26, 20)
c.disc(13, 10, 9, P["wood2"])
c.disc(10, 8, 6, P["peach"])
for (sx, sy) in ((8, 7), (15, 12), (11, 14)):
    c.set(sx, sy, P["wood0"])
c.outline()
c.save("potato")

# cips yigini — duzgun bir obek, dagilmis cubuk degil
c = Canvas(36, 24)
STICKS = [
    (3, 14, 16, 4, 0), (6, 10, 15, 4, 0), (14, 16, 14, 4, 0),
    (10, 6, 13, 4, 0), (18, 11, 14, 4, 0), (2, 18, 12, 4, 0),
    (20, 6, 4, 13, 1), (26, 10, 4, 11, 1),
]
for (x, y, w, h, vert) in STICKS:
    if vert:
        c.rect(x, y, x + w - 1, y + h - 1, P["cream"])
    else:
        c.rect(x, y, x + w - 1, y + h - 1, P["cream"])
    # her cubugun kendi koyu alt kenari: yigin okunsun
    c.line(x, y + h - 1, x + w - 1, y + h - 1, P["wood2"])
c.outline()
c.save("chips")

# ------------------------------------------------------------------ fileto
# Tek sekil; una bulanmis / hamurlu / kizarmis hali kodda renk ile verilir.
c = Canvas(30, 14)
for x in range(2, 28):
    t = (x - 2) / 25.0
    half = 5.5 * math.sin(math.pi * (0.15 + 0.85 * t)) + 1.0
    for y in range(int(7 - half), int(7 + half) + 1):
        c.set(x, y, P["white"])
for x in range(5, 25, 4):                 # kas cizgileri
    c.line(x, 4, x + 1, 10, P["cream"])
c.outline()
c.save("fillet")

# ------------------------------------------------------------------ soyacak
# Duz soyacak: saptan farkli olsun diye basi genis ve yarikli.
c = Canvas(38, 16)
c.rect(2, 4, 16, 11, P["steel1"])         # bas
c.rect(4, 6, 14, 9, P["ink"])             # yarik
c.rect(4, 6, 14, 6, P["steel2"])          # agiz parlamasi
c.rect(16, 6, 20, 9, P["steel0"])         # boyun
c.rect(20, 5, 35, 10, P["moss1"])         # sap — bicaktan RENKCE ayrilsin
c.rect(22, 6, 33, 7, P["moss2"])
c.outline()
c.save("peeler")

# --------------------------------------------------- soyulmus patates
c = Canvas(26, 20)
c.disc(13, 10, 9, P["cream"])
c.disc(11, 8, 6, P["white"])
c.outline()
c.save("potato_peeled")

print("bitti ->", OUT)
