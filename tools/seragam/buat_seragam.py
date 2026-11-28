"""Membuat tekstur Classic Shirt + Pants (585x559) untuk seragam pekerjaan ROBLOCK CITY.

Dijalankan oleh Blender (memakai numpy bawaan Blender, tanpa add-on):

    blender -b -P tools/seragam/buat_seragam.py -- <folder_keluar>

Keluaran per pekerjaan: <id>_shirt.png, <id>_pants.png, dan <id>_gabungan.png (hanya untuk pratinjau).
Tata letak mengikuti templat resmi Roblox (create.roblox.com/docs/avatar/classic-clothing): setiap sisi
tubuh punya kotaknya sendiri, jadi tiap sisi digambar terpisah dan kain dibuat menyambung antar sisi.
"""

import os
import sys

import numpy as np

W, H = 585, 559
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."

# ---------------------------------------------------------------- tata letak templat (x, y, lebar, tinggi)
REG = {
    "t_up": (231, 8, 128, 64),
    "t_right": (165, 74, 64, 128),
    "t_front": (231, 74, 128, 128),
    "t_left": (361, 74, 64, 128),
    "t_back": (427, 74, 128, 128),
    "t_down": (231, 204, 128, 64),
}
for prefix, top, sides in (("ra", 217, (19, 85, 151, 217)), ("la", 308, (308, 374, 440, 506))):
    REG[prefix + "_up"] = (top, 289, 64, 64)
    REG[prefix + "_down"] = (top, 485, 64, 64)
    for name, x in zip(("right", "front", "left", "back"), sides):
        REG[f"{prefix}_{name}"] = (x, 355, 64, 128)
TORSO_SIDES = ["t_right", "t_front", "t_left", "t_back"]
ARM_SIDES = [f"{p}_{s}" for p in ("ra", "la") for s in ("right", "front", "left", "back")]
ARM_ALL = ARM_SIDES + ["ra_up", "ra_down", "la_up", "la_down"]
ALL = list(REG)

FONT = {
    "A": "01110 10001 10001 11111 10001 10001 10001",
    "D": "11110 10001 10001 10001 10001 10001 11110",
    "E": "11111 10000 10000 11110 10000 10000 11111",
    "I": "11111 00100 00100 00100 00100 00100 11111",
    "K": "10001 10010 10100 11000 10100 10010 10001",
    "L": "10000 10000 10000 10000 10000 10000 11111",
    "M": "10001 11011 10101 10101 10001 10001 10001",
    "N": "10001 11001 10101 10011 10001 10001 10001",
    "O": "01110 10001 10001 10001 10001 10001 01110",
    "P": "11110 10001 10001 11110 10000 10000 10000",
    "R": "11110 10001 10001 11110 10100 10010 10001",
    "S": "01111 10000 10000 01110 00001 00001 11110",
    "T": "11111 00100 00100 00100 00100 00100 00100",
    "U": "10001 10001 10001 10001 10001 10001 01110",
}


def rgb(r, g, b):
    return np.array([r, g, b], dtype=np.float32) / 255.0


# ---------------------------------------------------------------- kain
def smooth_noise(rng, cell):
    gh, gw = H // cell + 3, W // cell + 3
    g = rng.random((gh, gw)).astype(np.float32)
    xs = np.arange(W) / cell
    ys = np.arange(H) / cell
    x0, y0 = xs.astype(int), ys.astype(int)
    fx, fy = (xs - x0)[None, :], (ys - y0)[:, None]
    a, b = g[y0][:, x0], g[y0][:, x0 + 1]
    c, d = g[y0 + 1][:, x0], g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fabric(base, seed, weave=0.075, grain=0.05, fold=0.12, rib=False):
    """Kain bertekstur: anyaman twill, serat acak, lipatan halus. Satu kanvas penuh."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    twill = np.sin((xx + yy) * (2 * np.pi / 4.0)) * 0.5 + np.sin((xx - yy * 0.5) * (2 * np.pi / 7.0)) * 0.25
    fibre = (rng.random((H, W)).astype(np.float32) - 0.5) * 2 * grain
    folds = (smooth_noise(rng, 38) - 0.5) * 0.9 + (smooth_noise(rng, 14) - 0.5) * 0.5
    streak = (smooth_noise(rng, 6)[::1] - 0.5) * 0.25
    lum = 1.0 + weave * twill + fibre + fold * folds + 0.03 * streak
    if rib:
        lum = lum + 0.07 * np.sin(xx * (2 * np.pi / 3.0))
    return np.clip(np.asarray(base, dtype=np.float32)[None, None, :] * lum[..., None], 0, 1)


class Canvas:
    def __init__(self):
        self.rgb = np.zeros((H, W, 3), np.float32)
        self.a = np.zeros((H, W), np.float32)
        self.fab = {}

    def fab_for(self, color, seed=1, **kw):
        key = (tuple(np.round(color, 3)), seed, tuple(sorted(kw.items())))
        if key not in self.fab:
            self.fab[key] = fabric(color, seed, **kw)
        return self.fab[key]

    def paint(self, names, color, seed=1, **kw):
        tex = self.fab_for(color, seed, **kw)
        for n in names if isinstance(names, list) else [names]:
            x, y, w, h = REG[n]
            self.rgb[y : y + h, x : x + w] = tex[y : y + h, x : x + w]
            self.a[y : y + h, x : x + w] = 1.0

    # ---- gambar dalam koordinat lokal sisi (x0, y0 kiri-atas; x1, y1 kanan-bawah, eksklusif)
    def rect(self, name, x0, y0, x1, y1, color, alpha=1.0, seed=2, textured=True, **kw):
        rx, ry, rw, rh = REG[name]
        x0, x1 = max(0, x0), min(rw, x1)
        y0, y1 = max(0, y0), min(rh, y1)
        if x1 <= x0 or y1 <= y0:
            return
        sl = (slice(ry + y0, ry + y1), slice(rx + x0, rx + x1))
        src = self.fab_for(color, seed, **kw)[sl] if textured else np.asarray(color, np.float32)[None, None, :]
        self.rgb[sl] = self.rgb[sl] * (1 - alpha) + src * alpha
        if alpha >= 0.999:
            self.a[sl] = 1.0

    def clear(self, name, x0, y0, x1, y1):
        rx, ry, rw, rh = REG[name]
        self.a[ry + max(0, y0) : ry + min(rh, y1), rx + max(0, x0) : rx + min(rw, x1)] = 0.0

    def band(self, names, y0, y1, color, alpha=1.0, **kw):
        for n in names:
            self.rect(n, 0, y0, REG[n][2], y1, color, alpha, **kw)

    def disc(self, name, cx, cy, r, color, alpha=1.0):
        rx, ry, rw, rh = REG[name]
        yy, xx = np.mgrid[0:rh, 0:rw]
        m = ((xx - cx) ** 2 + (yy - cy) ** 2) <= r * r
        sl = (slice(ry, ry + rh), slice(rx, rx + rw))
        col = np.asarray(color, np.float32)
        self.rgb[sl][m] = self.rgb[sl][m] * (1 - alpha) + col * alpha

    def text(self, name, x, y, s, word, color):
        for i, ch in enumerate(word):
            rows = FONT[ch].split()
            for ry_, row in enumerate(rows):
                for rx_, bit in enumerate(row):
                    if bit == "1":
                        self.rect(name, x + (i * 6 + rx_) * s, y + ry_ * s, x + (i * 6 + rx_ + 1) * s, y + (ry_ + 1) * s, color, 1.0, textured=False)

    def stitch(self, name, y, x0, x1, color, dash=3):
        for x in range(x0, x1, dash * 2):
            self.rect(name, x, y, x + dash, y + 1, color, 0.55, textured=False)

    def shade(self):
        """Bayangan sambungan di tepi tiap sisi + gradasi vertikal lembut (kedalaman kain)."""
        for n, (rx, ry, rw, rh) in REG.items():
            yy, xx = np.mgrid[0:rh, 0:rw].astype(np.float32)
            d = np.minimum.reduce([xx, rw - 1 - xx, yy, rh - 1 - yy])
            ao = 1.0 - 0.17 * np.exp(-d / 2.2)
            grad = 1.0 - 0.07 * (yy / rh)
            sl = (slice(ry, ry + rh), slice(rx, rx + rw))
            self.rgb[sl] = np.clip(self.rgb[sl] * (ao * grad)[..., None], 0, 1)


def over(top, bottom):
    """Gabung dua kanvas (top di atas bottom) untuk pratinjau."""
    a = top.a[..., None]
    rgb_out = top.rgb * a + bottom.rgb * bottom.a[..., None] * (1 - a)
    alpha = np.clip(top.a + bottom.a * (1 - top.a), 0, 1)
    return rgb_out / np.maximum(alpha[..., None], 1e-4), alpha


def smudge(cv, names, color, count, seed, alpha=0.3, size=(8, 22)):
    rng = np.random.default_rng(seed)
    for _ in range(count):
        n = names[int(rng.integers(0, len(names)))]
        rx, ry, rw, rh = REG[n]
        cx, cy = int(rng.integers(0, rw)), int(rng.integers(0, rh))
        r = int(rng.integers(size[0] // 2, size[1] // 2))
        yy, xx = np.mgrid[0:rh, 0:rw]
        m = np.exp(-(((xx - cx) ** 2 + (yy - cy) ** 2) / (2.0 * (r / 1.7) ** 2))) * alpha
        sl = (slice(ry, ry + rh), slice(rx, rx + rw))
        cv.rgb[sl] = cv.rgb[sl] * (1 - m[..., None]) + np.asarray(color, np.float32) * m[..., None]


# ---------------------------------------------------------------- kemeja / jaket
def shirt_base(cv, body, sleeve, cuff, collar, hem, seed):
    cv.paint(TORSO_SIDES + ["t_down"], body, seed)
    cv.paint("t_up", collar, seed + 1, rib=True)
    cv.paint(ARM_SIDES + ["ra_up", "la_up"], sleeve, seed)
    cv.paint(["ra_down", "la_down"], cuff, seed + 2, rib=True)
    # lengan: manset di bawah, bagian telapak (paling bawah) dibiarkan transparan agar kulit/tangan avatar terlihat
    for n in ARM_SIDES:
        cv.rect(n, 0, 104, 64, 118, cuff, 1.0, seed=seed + 2, rib=True)
        cv.stitch(n, 103, 0, 64, rgb(20, 20, 20))
        cv.clear(n, 0, 118, 64, 128)
    cv.clear("ra_down", 0, 0, 64, 64)
    cv.clear("la_down", 0, 0, 64, 64)
    # kerah dan ban pinggang
    for n in ("t_front", "t_back"):
        cv.rect(n, 0, 0, 128, 7, collar, 1.0, seed=seed + 1, rib=True)
    cv.band(TORSO_SIDES, 118, 128, hem, 1.0, seed=seed + 3, rib=True)
    cv.stitch("t_front", 117, 0, 128, rgb(15, 15, 15))
    cv.stitch("t_back", 117, 0, 128, rgb(15, 15, 15))


def center_zip(cv, color, y0=7, y1=118, teeth=rgb(190, 195, 200)):
    cv.rect("t_front", 62, y0, 66, y1, color, 1.0, textured=False)
    for y in range(y0, y1, 3):
        cv.rect("t_front", 63, y, 65, y + 1, teeth, 0.9, textured=False)


def shirt_kurir():
    cv = Canvas()
    orange, dark, silver = rgb(232, 118, 28), rgb(44, 48, 55), rgb(205, 209, 214)
    shirt_base(cv, orange, orange, dark, dark, dark, 11)
    # bahu gelap + lengan atas
    cv.band(TORSO_SIDES, 0, 26, dark)
    for n in ARM_SIDES:
        cv.rect(n, 0, 0, 64, 16, dark)
    center_zip(cv, rgb(30, 32, 36))
    # pita pantul
    cv.band(TORSO_SIDES, 84, 92, silver, seed=7, grain=0.02, weave=0.02)
    cv.band(TORSO_SIDES, 94, 96, silver, 0.65, seed=7, grain=0.02, weave=0.02)
    cv.band(ARM_SIDES, 66, 72, silver, seed=7, grain=0.02, weave=0.02)
    # logo kardus di dada kiri
    cv.rect("t_front", 84, 30, 112, 52, rgb(250, 244, 234), 1.0, textured=False)
    cv.rect("t_front", 88, 36, 108, 48, rgb(176, 124, 70), 1.0, seed=5)
    cv.rect("t_front", 96, 36, 100, 48, rgb(222, 196, 150), 1.0, textured=False)
    cv.rect("t_front", 88, 41, 108, 43, rgb(120, 82, 46), 0.7, textured=False)
    # kantong dada dengan tutup
    cv.rect("t_front", 16, 40, 48, 64, rgb(214, 105, 22), 1.0, seed=9)
    cv.rect("t_front", 16, 40, 48, 47, dark, 0.9, textured=False)
    cv.stitch("t_front", 63, 16, 48, rgb(20, 20, 20), 2)
    # punggung: tulisan + ikon
    cv.text("t_back", 12, 34, 3, "KURIR", rgb(250, 246, 238))
    cv.rect("t_back", 44, 62, 84, 78, rgb(176, 124, 70), 1.0, seed=5)
    cv.rect("t_back", 61, 62, 67, 78, rgb(222, 196, 150), 1.0, textured=False)
    smudge(cv, TORSO_SIDES + ARM_SIDES, rgb(60, 36, 14), 22, 3, 0.18)
    cv.shade()
    return cv


def pants_base(cv, body, waist, boot, boot_top, seed, sole=rgb(28, 24, 22)):
    legs = [f"{p}_{s}" for p in ("ra", "la") for s in ("right", "front", "left", "back")]
    cv.paint(legs + ["ra_up", "la_up"], body, seed)
    cv.paint(["ra_down", "la_down"], sole, seed + 4)
    # pinggang (bagian bawah kotak badan) + selangkangan
    for n in TORSO_SIDES:
        cv.rect(n, 0, 92, REG[n][2], 128, body, 1.0, seed=seed)
        cv.rect(n, 0, 92, REG[n][2], 108, waist, 1.0, seed=seed + 1)
    cv.paint("t_down", body, seed)
    # sepatu bot di bagian bawah tungkai
    for n in legs:
        cv.rect(n, 0, 102, 64, 128, boot, 1.0, seed=seed + 5, weave=0.03, grain=0.04)
        cv.rect(n, 0, 102, 64, 108, boot_top, 1.0, seed=seed + 6)
        cv.rect(n, 0, 122, 64, 128, sole, 1.0, textured=False)
        cv.stitch(n, 101, 0, 64, rgb(15, 15, 15))
    # tali sepatu dan kap ujung di muka sepatu
    for n in ("ra_front", "la_front"):
        cv.rect(n, 18, 108, 46, 122, boot_top, 0.55, textured=False)
        for i in range(5):
            cv.rect(n, 22, 109 + i * 3, 42, 110 + i * 3, rgb(235, 225, 205), 0.95, textured=False)
        cv.rect(n, 31, 108, 33, 121, rgb(30, 28, 26), 0.8, textured=False)
    return legs


def pants_kurir():
    cv = Canvas()
    body, waist = rgb(60, 64, 72), rgb(40, 43, 50)
    legs = pants_base(cv, body, waist, rgb(58, 40, 28), rgb(80, 58, 40), 21)
    silver = rgb(205, 209, 214)
    for n in legs:
        cv.rect(n, 0, 88, 64, 94, silver, 1.0, seed=7, grain=0.02, weave=0.02)
    for n in ("ra_right", "la_left"):  # kantong kargo sisi luar
        cv.rect(n, 10, 34, 54, 70, rgb(52, 56, 63), 1.0, seed=25)
        cv.rect(n, 10, 34, 54, 42, rgb(46, 49, 56), 1.0, seed=26)
        cv.stitch(n, 70, 10, 54, rgb(22, 22, 22), 2)
    for n in TORSO_SIDES:  # gesper
        cv.rect(n, 0, 96, REG[n][2], 102, rgb(28, 28, 30), 1.0, seed=23)
    cv.rect("t_front", 58, 94, 70, 104, rgb(200, 195, 180), 1.0, seed=7)
    cv.rect("t_front", 61, 97, 67, 101, rgb(40, 40, 40), 1.0, textured=False)
    cv.shade()
    return cv


def shirt_mekanik():
    cv = Canvas()
    navy, dark = rgb(34, 58, 108), rgb(26, 44, 84)
    yellow, silver = rgb(238, 196, 40), rgb(190, 195, 200)
    shirt_base(cv, navy, navy, dark, dark, dark, 31)
    center_zip(cv, rgb(22, 30, 56), 7, 118, silver)
    # kerah lebar
    cv.rect("t_front", 38, 0, 62, 20, dark, 1.0, seed=33)
    cv.rect("t_front", 66, 0, 90, 20, dark, 1.0, seed=33)
    # dua kantong dada bertutup + tempelan nama
    for x in (14, 82):
        cv.rect("t_front", x, 34, x + 32, 60, rgb(30, 52, 98), 1.0, seed=35)
        cv.rect("t_front", x, 34, x + 32, 42, dark, 1.0, seed=36)
        cv.stitch("t_front", 60, x, x + 32, rgb(10, 14, 30), 2)
    cv.rect("t_front", 84, 20, 120, 30, rgb(232, 230, 222), 1.0, seed=37)
    cv.rect("t_front", 90, 23, 116, 25, rgb(30, 40, 70), 0.85, textured=False)
    cv.rect("t_front", 90, 26, 108, 28, rgb(30, 40, 70), 0.6, textured=False)
    # strip kuning di lengan + dada + pinggang
    cv.band(ARM_SIDES, 70, 76, yellow, seed=38)
    cv.band(ARM_SIDES, 77, 79, silver, 0.8, seed=39, grain=0.02, weave=0.02)
    cv.band(TORSO_SIDES, 100, 106, yellow, seed=38)
    # punggung
    cv.text("t_back", 12, 34, 3, "MONTIR", yellow)
    cv.rect("t_back", 24, 74, 104, 78, silver, 0.8, seed=39, grain=0.02, weave=0.02)
    smudge(cv, TORSO_SIDES + ARM_SIDES, rgb(10, 8, 6), 58, 8, 0.32, (10, 30))
    smudge(cv, TORSO_SIDES + ARM_SIDES, rgb(70, 50, 20), 18, 9, 0.2, (10, 26))
    cv.shade()
    return cv


def pants_mekanik():
    cv = Canvas()
    body, waist = rgb(32, 54, 100), rgb(24, 40, 78)
    legs = pants_base(cv, body, waist, rgb(34, 30, 28), rgb(46, 40, 36), 41)
    patch = rgb(24, 40, 78)
    for n in ("ra_front", "la_front"):  # tambalan lutut
        cv.rect(n, 10, 52, 54, 84, patch, 1.0, seed=43)
        cv.stitch(n, 52, 10, 54, rgb(10, 14, 30), 2)
        cv.stitch(n, 83, 10, 54, rgb(10, 14, 30), 2)
    for n in legs:
        cv.band([n], 90, 96, rgb(238, 196, 40), seed=44)
    for n in TORSO_SIDES:  # sabuk kulit + gesper perak
        cv.rect(n, 0, 94, REG[n][2], 104, rgb(88, 58, 34), 1.0, seed=45)
    cv.rect("t_front", 56, 92, 72, 106, rgb(200, 205, 210), 1.0, seed=46, grain=0.02, weave=0.02)
    cv.rect("t_front", 60, 96, 68, 102, rgb(88, 58, 34), 1.0, textured=False)
    smudge(cv, legs, rgb(10, 8, 6), 40, 12, 0.32, (10, 28))
    cv.shade()
    return cv


def shirt_polisi():
    cv = Canvas()
    navy, light, gold = rgb(28, 42, 92), rgb(40, 58, 118), rgb(226, 182, 58)
    dark = rgb(14, 20, 44)
    shirt_base(cv, navy, navy, dark, rgb(20, 30, 66), dark, 51)
    # lipatan lengan + pundak
    for n in ARM_SIDES:
        cv.rect(n, 0, 0, 64, 12, light, 1.0, seed=52)
    for n in ("ra_front", "ra_back", "la_front", "la_back", "ra_right", "ra_left", "la_right", "la_left"):
        cv.disc(n, 32, 28, 11, gold, 1.0)
        cv.disc(n, 32, 28, 8, rgb(24, 36, 84), 1.0)
        cv.disc(n, 32, 28, 4, gold, 1.0)
    cv.band(TORSO_SIDES, 0, 18, light, seed=53)
    # kerah putih + dasi hitam
    cv.rect("t_front", 40, 0, 88, 14, rgb(238, 240, 244), 1.0, seed=54)
    cv.rect("t_front", 58, 0, 70, 62, rgb(12, 14, 22), 1.0, seed=55)
    cv.rect("t_front", 56, 0, 72, 7, rgb(12, 14, 22), 1.0, seed=55)
    # lencana emas (perisai) dada kiri + pelat nama
    cv.rect("t_front", 84, 32, 106, 48, gold, 1.0, seed=56, grain=0.03)
    cv.rect("t_front", 88, 36, 102, 46, rgb(190, 40, 40), 0.85, textured=False)
    cv.rect("t_front", 92, 38, 98, 44, gold, 1.0, textured=False)
    cv.rect("t_front", 22, 34, 54, 42, rgb(232, 232, 236), 1.0, seed=57)
    cv.rect("t_front", 26, 36, 50, 38, rgb(18, 24, 50), 0.85, textured=False)
    cv.rect("t_front", 26, 39, 42, 41, rgb(18, 24, 50), 0.6, textured=False)
    # kantong tutup
    for x in (14, 82):
        cv.rect("t_front", x, 60, x + 32, 76, light, 1.0, seed=58)
        cv.stitch("t_front", 75, x, x + 32, rgb(8, 12, 28), 2)
    # ikat pinggang tugas
    cv.band(TORSO_SIDES, 100, 110, rgb(16, 16, 18), seed=59, grain=0.03, weave=0.02)
    cv.rect("t_front", 54, 98, 74, 112, rgb(210, 214, 218), 1.0, seed=60, grain=0.02, weave=0.02)
    cv.rect("t_front", 60, 102, 68, 108, rgb(16, 16, 18), 1.0, textured=False)
    # punggung
    cv.text("t_back", 12, 28, 3, "POLISI", rgb(244, 226, 150))
    cv.rect("t_back", 28, 56, 100, 59, gold, 0.9, seed=61)
    cv.shade()
    return cv


def pants_polisi():
    cv = Canvas()
    body, waist = rgb(24, 33, 72), rgb(16, 22, 50)
    legs = pants_base(cv, body, waist, rgb(18, 16, 16), rgb(28, 26, 26), 61)
    for n in ("ra_right", "la_left", "ra_left", "la_right"):  # lampas samping
        cv.rect(n, 26, 0, 38, 100, rgb(92, 138, 214), 1.0, seed=64)
    for n in TORSO_SIDES:
        cv.rect(n, 0, 96, REG[n][2], 106, rgb(16, 16, 18), 1.0, seed=65, grain=0.03, weave=0.02)
    cv.rect("t_front", 54, 94, 74, 108, rgb(210, 214, 218), 1.0, seed=66, grain=0.02, weave=0.02)
    cv.rect("t_front", 60, 98, 68, 104, rgb(16, 16, 18), 1.0, textured=False)
    cv.shade()
    return cv


def shirt_pemadam():
    cv = Canvas()
    tan, black, silver, lime = rgb(196, 148, 46), rgb(24, 24, 26), rgb(206, 210, 214), rgb(214, 232, 60)
    shirt_base(cv, tan, tan, black, black, black, 71)
    # kerah hitam tinggi
    cv.rect("t_front", 34, 0, 94, 16, black, 1.0, seed=72)
    # penutup depan dengan pengait perak
    cv.rect("t_front", 52, 10, 76, 118, rgb(168, 124, 36), 1.0, seed=73)
    for y in (24, 46, 68, 90):
        cv.rect("t_front", 50, y, 78, y + 7, rgb(26, 26, 28), 1.0, seed=74)
        cv.rect("t_front", 60, y + 1, 68, y + 6, silver, 1.0, seed=75, grain=0.02, weave=0.02)
    # pita pantul perak + hijau limau di dada, lengan, pinggang
    for y in (74, 112):
        cv.band(TORSO_SIDES, y - 3, y + 7, lime, seed=76, grain=0.02, weave=0.02)
        cv.band(TORSO_SIDES, y, y + 4, silver, seed=77, grain=0.02, weave=0.02)
    cv.band(ARM_SIDES, 64, 72, lime, seed=76, grain=0.02, weave=0.02)
    cv.band(ARM_SIDES, 66, 70, silver, seed=77, grain=0.02, weave=0.02)
    # kantong dada + radio
    cv.rect("t_front", 12, 30, 44, 56, rgb(178, 132, 38), 1.0, seed=78)
    cv.stitch("t_front", 56, 12, 44, rgb(40, 26, 6), 2)
    cv.rect("t_front", 86, 30, 116, 62, black, 1.0, seed=79)
    cv.rect("t_front", 92, 36, 110, 44, rgb(60, 62, 66), 1.0, textured=False)
    # punggung
    cv.text("t_back", 12, 28, 3, "DAMKAR", black)
    cv.rect("t_back", 0, 70, 128, 78, black, 0.0)  # jaga urutan
    smudge(cv, TORSO_SIDES + ARM_SIDES, rgb(30, 24, 12), 46, 13, 0.28, (8, 26))
    cv.shade()
    return cv


def pants_pemadam():
    cv = Canvas()
    body, waist = rgb(120, 92, 38), rgb(40, 34, 28)
    legs = pants_base(cv, body, waist, rgb(20, 20, 22), rgb(46, 46, 50), 81, sole=rgb(150, 112, 30))
    silver, lime = rgb(206, 210, 214), rgb(214, 232, 60)
    for n in legs:
        cv.band([n], 60, 68, lime, seed=82, grain=0.02, weave=0.02)
        cv.band([n], 62, 66, silver, seed=83, grain=0.02, weave=0.02)
        cv.band([n], 88, 96, lime, seed=82, grain=0.02, weave=0.02)
        cv.band([n], 90, 94, silver, seed=83, grain=0.02, weave=0.02)
    for n in ("ra_right", "la_left"):
        cv.rect(n, 10, 18, 54, 50, rgb(108, 82, 32), 1.0, seed=84)
        cv.stitch(n, 50, 10, 54, rgb(40, 26, 6), 2)
    for n in TORSO_SIDES:
        cv.rect(n, 0, 96, REG[n][2], 104, rgb(28, 26, 24), 1.0, seed=85)
    cv.rect("t_front", 56, 94, 72, 106, rgb(200, 205, 210), 1.0, seed=86, grain=0.02, weave=0.02)
    smudge(cv, legs, rgb(30, 24, 12), 36, 14, 0.28, (8, 26))
    cv.shade()
    return cv


def shirt_dokter():
    cv = Canvas()
    white, teal, lite = rgb(238, 241, 244), rgb(36, 156, 148), rgb(214, 220, 226)
    shirt_base(cv, white, white, rgb(226, 232, 236), teal, white, 91)
    # V scrub di balik jas
    for y in range(0, 52):
        half = 22 - y * 0.42
        if half > 1:
            cv.rect("t_front", int(64 - half), y, int(64 + half), y + 1, teal, 1.0, seed=92, rib=False)
    cv.rect("t_front", 0, 0, 128, 7, white, 0.0)
    # kerah jas (lapel)
    for y in range(0, 56):
        w = 26 - y * 0.45
        if w > 1:
            cv.rect("t_front", int(64 - 22 - w * 0.5), y, int(64 - 20 + 2 - w * 0.0), y + 1, lite, 0.65, textured=False)
    for y in range(0, 56):
        w = 26 - y * 0.45
        if w > 1:
            cv.rect("t_front", int(64 + 20 - 2), y, int(64 + 22 + w * 0.5), y + 1, lite, 0.65, textured=False)
    cv.stitch("t_front", 56, 40, 88, rgb(150, 156, 162), 2)
    # kancing
    for y in (70, 88, 106):
        cv.disc("t_front", 64, y, 3, rgb(180, 186, 192))
        cv.disc("t_front", 64, y, 1, rgb(110, 116, 122))
    # kantong dada + pena + lencana nama
    cv.rect("t_front", 86, 40, 114, 62, lite, 1.0, seed=93)
    cv.stitch("t_front", 40, 86, 114, rgb(140, 146, 152), 2)
    cv.rect("t_front", 92, 32, 95, 46, rgb(40, 90, 200), 1.0, textured=False)
    cv.rect("t_front", 98, 34, 101, 46, rgb(20, 20, 24), 1.0, textured=False)
    cv.rect("t_front", 14, 44, 44, 56, teal, 1.0, seed=94)
    cv.rect("t_front", 18, 47, 36, 49, rgb(236, 244, 244), 0.85, textured=False)
    cv.rect("t_front", 18, 51, 30, 53, rgb(236, 244, 244), 0.7, textured=False)
    # kantong bawah
    for x in (10, 82):
        cv.rect("t_front", x, 82, x + 36, 112, lite, 1.0, seed=95)
        cv.stitch("t_front", 82, x, x + 36, rgb(140, 146, 152), 2)
    # punggung: lipatan tengah dan tab
    cv.rect("t_back", 63, 8, 65, 118, rgb(196, 202, 208), 0.9, textured=False)
    cv.rect("t_back", 24, 84, 104, 90, lite, 1.0, seed=96)
    cv.text("t_back", 30, 30, 2, "DOKTER", teal)
    # manset teal
    for n in ARM_SIDES:
        cv.rect(n, 0, 94, 64, 104, teal, 1.0, seed=97, rib=True)
    smudge(cv, TORSO_SIDES + ARM_SIDES, rgb(150, 156, 162), 12, 15, 0.16, (10, 24))
    cv.shade()
    return cv


def pants_dokter():
    cv = Canvas()
    body, waist = rgb(32, 148, 142), rgb(26, 124, 118)
    legs = pants_base(cv, body, waist, rgb(244, 246, 248), rgb(226, 230, 234), 101, sole=rgb(176, 182, 188))
    for n in TORSO_SIDES:
        cv.rect(n, 0, 92, REG[n][2], 100, waist, 1.0, seed=102)
    cv.rect("t_front", 60, 92, 68, 124, rgb(236, 242, 242), 0.9, seed=103)  # tali serut
    cv.rect("t_front", 54, 100, 60, 112, rgb(236, 242, 242), 0.9, seed=103)
    for n in ("ra_right", "la_left"):
        cv.rect(n, 12, 20, 52, 46, rgb(26, 124, 118), 1.0, seed=104)
        cv.stitch(n, 20, 12, 52, rgb(10, 60, 58), 2)
    # sneaker putih: lengkapi tali dan jahitan
    cv.shade()
    return cv


FONT.update({
    "J": "00111 00010 00010 00010 00010 10010 01100",
    "G": "01110 10001 10000 10111 10001 10001 01110",
    "B": "11110 10001 10001 11110 10001 10001 11110",
    "C": "01110 10001 10000 10000 10000 10001 01110",
})
BLACK, WHITE_C, GOLD = rgb(16, 16, 18), rgb(240, 242, 246), rgb(232, 190, 70)


def collar_tie(cv, collar, tie, length=58):
    cv.rect("t_front", 40, 0, 88, 14, collar, 1.0, seed=201)
    cv.rect("t_front", 58, 0, 70, length, tie, 1.0, seed=202)
    cv.rect("t_front", 56, 0, 72, 7, tie, 1.0, seed=202)


def epaulettes(cv, base, stripe, bars=3):
    for n in ARM_SIDES:
        cv.rect(n, 0, 0, 64, 16, base, 1.0, seed=203)
        for i in range(bars):
            cv.rect(n, 0, 3 + i * 4, 64, 5 + i * 4, stripe, 1.0, textured=False)
    for n in ("ra_up", "la_up"):
        cv.rect(n, 0, 0, 64, 64, base, 1.0, seed=203)
        for i in range(bars):
            cv.rect(n, 14 + i * 14, 0, 20 + i * 14, 64, stripe, 1.0, textured=False)


def pockets(cv, color, y=58, h=18, stitch=BLACK):
    for x in (14, 82):
        cv.rect("t_front", x, y, x + 32, y + h, color, 1.0, seed=204)
        cv.stitch("t_front", y + h - 1, x, x + 32, stitch, 2)


def plain_shoes(cv, legs, color, sole):
    """Timpa bot bawaan dengan sepatu polos (pantofel / sneaker / sandal)."""
    for n in legs:
        cv.rect(n, 0, 108, 64, 128, color, 1.0, seed=205, weave=0.02, grain=0.03)
        cv.rect(n, 0, 123, 64, 128, sole, 1.0, textured=False)


def shirt_sopir():
    cv = Canvas()
    blue, dark = rgb(92, 132, 196), rgb(28, 38, 72)
    shirt_base(cv, blue, blue, rgb(78, 114, 176), rgb(78, 114, 176), blue, 111)
    collar_tie(cv, WHITE_C, dark)
    epaulettes(cv, dark, GOLD, 2)
    pockets(cv, rgb(84, 122, 186), 56, 20, rgb(30, 44, 80))
    cv.rect("t_front", 86, 34, 112, 44, GOLD, 1.0, seed=112, grain=0.03)
    cv.rect("t_front", 90, 37, 108, 39, dark, 0.8, textured=False)
    cv.disc("t_front", 30, 38, 7, GOLD)
    cv.disc("t_front", 30, 38, 4, dark)
    cv.band(TORSO_SIDES, 108, 118, dark, seed=113)
    cv.rect("t_front", 56, 106, 72, 120, rgb(206, 210, 214), 1.0, seed=114, grain=0.02, weave=0.02)
    cv.text("t_back", 20, 30, 3, "SOPIR", dark)
    cv.rect("t_back", 0, 20, 128, 22, rgb(70, 104, 164), 0.9, textured=False)
    cv.shade()
    return cv


def pants_sopir():
    cv = Canvas()
    body = rgb(28, 36, 66)
    legs = pants_base(cv, body, rgb(20, 26, 48), BLACK, rgb(30, 30, 32), 121)
    plain_shoes(cv, legs, rgb(20, 20, 22), rgb(8, 8, 8))
    for n in ("ra_front", "la_front"):
        cv.rect(n, 31, 0, 33, 106, rgb(44, 54, 92), 0.9, textured=False)  # lipatan setrika
    cv.shade()
    return cv


def shirt_pilot():
    cv = Canvas()
    navy = rgb(22, 32, 68)
    shirt_base(cv, WHITE_C, WHITE_C, rgb(226, 230, 236), rgb(226, 230, 236), WHITE_C, 131)
    collar_tie(cv, rgb(250, 250, 252), BLACK, 70)
    epaulettes(cv, navy, GOLD, 3)
    pockets(cv, rgb(228, 232, 238), 54, 22, rgb(150, 156, 164))
    # lencana sayap emas
    cv.rect("t_front", 80, 36, 118, 40, GOLD, 1.0, seed=132, grain=0.03)
    cv.rect("t_front", 86, 40, 112, 43, GOLD, 0.9, textured=False)
    cv.disc("t_front", 99, 39, 6, GOLD)
    cv.disc("t_front", 99, 39, 3, navy)
    cv.rect("t_front", 18, 36, 46, 44, navy, 1.0, seed=133)
    cv.rect("t_front", 22, 39, 42, 41, GOLD, 0.9, textured=False)
    cv.rect("t_back", 0, 22, 128, 24, rgb(200, 206, 214), 0.9, textured=False)
    cv.rect("t_back", 63, 24, 65, 118, rgb(206, 212, 220), 0.8, textured=False)
    cv.shade()
    return cv


def pants_pilot():
    cv = Canvas()
    body = rgb(22, 32, 68)
    legs = pants_base(cv, body, rgb(14, 20, 44), BLACK, rgb(30, 30, 32), 141)
    plain_shoes(cv, legs, rgb(18, 18, 20), rgb(6, 6, 6))
    for n in TORSO_SIDES:
        cv.rect(n, 0, 96, REG[n][2], 104, BLACK, 1.0, seed=142, grain=0.03, weave=0.02)
    cv.rect("t_front", 56, 94, 72, 106, GOLD, 1.0, seed=143, grain=0.03)
    for n in ("ra_front", "la_front"):
        cv.rect(n, 31, 0, 33, 106, rgb(38, 50, 96), 0.9, textured=False)
    cv.shade()
    return cv


def shirt_petani():
    cv = Canvas()
    cream, denim, dk = rgb(226, 212, 180), rgb(62, 104, 168), rgb(44, 78, 132)
    shirt_base(cv, cream, cream, rgb(206, 192, 160), rgb(206, 192, 160), denim, 151)
    # kotak-kotak flanel
    for n in TORSO_SIDES + ARM_SIDES:
        w = REG[n][2]
        for x in range(4, w, 16):
            cv.rect(n, x, 0, x + 5, 118, rgb(176, 72, 52), 0.42, textured=False)
        for y in range(6, 118, 16):
            cv.rect(n, 0, y, w, y + 5, rgb(176, 72, 52), 0.42, textured=False)
    for n in ARM_SIDES:  # lengan digulung
        cv.clear(n, 0, 78, 64, 128)
        cv.rect(n, 0, 68, 64, 78, rgb(206, 192, 160), 1.0, seed=152)
    # bib overall denim + tali bahu
    cv.rect("t_front", 28, 40, 100, 128, denim, 1.0, seed=153, weave=0.11)
    cv.rect("t_front", 28, 0, 42, 44, denim, 1.0, seed=153, weave=0.11)
    cv.rect("t_front", 86, 0, 100, 44, denim, 1.0, seed=153, weave=0.11)
    cv.rect("t_front", 46, 54, 82, 78, dk, 1.0, seed=154, weave=0.11)
    cv.stitch("t_front", 54, 46, 82, rgb(230, 190, 90), 2)
    for x in (33, 91):
        cv.disc("t_front", x + 2, 42, 4, rgb(214, 180, 90))
    cv.rect("t_back", 28, 0, 42, 70, denim, 1.0, seed=153, weave=0.11)
    cv.rect("t_back", 86, 0, 100, 70, denim, 1.0, seed=153, weave=0.11)
    cv.rect("t_back", 28, 60, 100, 128, denim, 1.0, seed=153, weave=0.11)
    cv.band(["t_right", "t_left"], 84, 128, denim, seed=153, weave=0.11)
    cv.band(TORSO_SIDES, 118, 128, denim, seed=153, weave=0.11)
    cv.paint("t_down", denim, 153, weave=0.11)
    smudge(cv, TORSO_SIDES, rgb(96, 66, 30), 26, 16, 0.22, (8, 22))
    cv.shade()
    return cv


def pants_petani():
    cv = Canvas()
    denim = rgb(62, 104, 168)
    legs = pants_base(cv, denim, rgb(50, 88, 146), rgb(92, 60, 34), rgb(120, 82, 46), 161)
    for n in ("ra_front", "la_front"):
        cv.rect(n, 12, 54, 52, 84, rgb(50, 88, 146), 1.0, seed=162)
        cv.stitch(n, 54, 12, 52, rgb(230, 190, 90), 2)
        cv.stitch(n, 83, 12, 52, rgb(230, 190, 90), 2)
    for n in legs:
        cv.rect(n, 0, 94, 64, 102, rgb(84, 128, 190), 1.0, seed=163)  # gulungan
    smudge(cv, legs, rgb(96, 66, 30), 44, 17, 0.3, (8, 24))
    cv.shade()
    return cv


def shirt_ojol():
    cv = Canvas()
    orange, navy, white = rgb(246, 140, 30), rgb(36, 46, 68), rgb(244, 246, 248)
    shirt_base(cv, orange, navy, rgb(24, 30, 46), navy, navy, 171)
    cv.band(TORSO_SIDES, 0, 30, navy)
    center_zip(cv, rgb(20, 24, 36))
    cv.band(TORSO_SIDES, 30, 34, white, seed=172, grain=0.02, weave=0.02)
    for n in ARM_SIDES:
        cv.rect(n, 26, 0, 38, 104, orange, 1.0, seed=171)
        cv.rect(n, 0, 60, 64, 64, white, 1.0, seed=172, grain=0.02, weave=0.02)
    # logo helm bulat di dada
    cv.disc("t_front", 98, 52, 11, white)
    cv.disc("t_front", 98, 52, 8, navy)
    cv.rect("t_front", 91, 52, 105, 56, white, 1.0, textured=False)
    cv.rect("t_front", 16, 44, 46, 54, white, 1.0, seed=173)
    cv.rect("t_front", 20, 47, 42, 49, navy, 0.85, textured=False)
    cv.text("t_back", 16, 44, 4, "OJOL", white)
    cv.rect("t_back", 16, 80, 110, 84, white, 0.9, seed=172, grain=0.02, weave=0.02)
    smudge(cv, TORSO_SIDES + ARM_SIDES, rgb(70, 40, 14), 16, 18, 0.16)
    cv.shade()
    return cv


def pants_ojol():
    cv = Canvas()
    jeans = rgb(44, 54, 80)
    legs = pants_base(cv, jeans, rgb(32, 40, 62), rgb(40, 40, 44), rgb(58, 58, 64), 181, sole=rgb(232, 232, 232))
    for n in ("ra_front", "la_front"):
        cv.rect(n, 10, 50, 54, 80, rgb(28, 30, 36), 1.0, seed=182)  # pelindung lutut
        cv.rect(n, 10, 62, 54, 66, rgb(70, 72, 80), 1.0, textured=False)
    cv.shade()
    return cv


def shirt_angkot():
    cv = Canvas()
    green, yellow, dk = rgb(64, 162, 112), rgb(246, 214, 84), rgb(40, 116, 78)
    shirt_base(cv, green, green, yellow, yellow, green, 191)
    for n in ARM_SIDES:  # polo lengan pendek
        cv.clear(n, 0, 60, 64, 128)
        cv.rect(n, 0, 50, 64, 60, yellow, 1.0, seed=192, rib=True)
    cv.rect("t_front", 40, 0, 88, 16, yellow, 1.0, seed=192, rib=True)
    cv.rect("t_front", 58, 7, 70, 46, dk, 1.0, seed=193)
    for y in (16, 28, 40):
        cv.disc("t_front", 64, y, 2, rgb(250, 250, 244))
    cv.band(TORSO_SIDES, 66, 74, yellow, seed=192)
    cv.band(TORSO_SIDES, 76, 79, rgb(250, 250, 244), seed=194)
    cv.rect("t_front", 84, 30, 114, 54, dk, 1.0, seed=195)
    cv.rect("t_front", 88, 38, 110, 46, yellow, 1.0, textured=False)
    cv.rect("t_front", 91, 34, 107, 39, rgb(190, 230, 250), 1.0, textured=False)
    cv.disc("t_front", 93, 47, 3, BLACK)
    cv.disc("t_front", 105, 47, 3, BLACK)
    cv.text("t_back", 12, 30, 3, "ANGKOT", yellow)
    cv.shade()
    return cv


def pants_angkot():
    cv = Canvas()
    khaki = rgb(156, 134, 96)
    legs = pants_base(cv, khaki, rgb(132, 112, 78), rgb(92, 60, 34), rgb(112, 76, 44), 196)
    plain_shoes(cv, legs, rgb(96, 64, 38), rgb(40, 28, 18))
    for n in ("ra_right", "la_left"):
        cv.rect(n, 12, 20, 52, 48, rgb(142, 122, 86), 1.0, seed=197)
        cv.stitch(n, 48, 12, 52, rgb(70, 56, 34), 2)
    for n in TORSO_SIDES:
        cv.rect(n, 0, 96, REG[n][2], 104, rgb(70, 46, 26), 1.0, seed=198)
    cv.rect("t_front", 57, 94, 71, 106, GOLD, 1.0, seed=199, grain=0.03)
    cv.shade()
    return cv


def shirt_warga():
    cv = Canvas()
    teal, white, dk = rgb(38, 166, 156), rgb(244, 246, 248), rgb(24, 112, 106)
    shirt_base(cv, teal, teal, dk, dk, dk, 211)
    center_zip(cv, rgb(18, 80, 76))
    for n in ARM_SIDES:
        cv.rect(n, 24, 0, 30, 104, white, 1.0, seed=212)
        cv.rect(n, 34, 0, 40, 104, white, 1.0, seed=212)
    cv.band(TORSO_SIDES, 26, 30, white, seed=212)
    cv.band(TORSO_SIDES, 0, 26, dk, seed=213)
    cv.rect("t_front", 0, 0, 128, 7, dk, 1.0, seed=213, rib=True)
    # bintang emas (belah ketupat + palang)
    for i in range(9):
        cv.rect("t_front", 96 - (8 - i), 40 + i, 96 + (8 - i) + 1, 41 + i, GOLD, 1.0, textured=False)
        cv.rect("t_front", 96 - (8 - i), 40 - i, 96 + (8 - i) + 1, 41 - i, GOLD, 1.0, textured=False)
    for x in (14, 82):
        cv.rect("t_front", x, 84, x + 32, 86, rgb(18, 80, 76), 0.9, textured=False)
    cv.text("t_back", 22, 38, 2, "ROBLOCK", white)
    cv.rect("t_back", 22, 58, 106, 61, GOLD, 1.0, seed=214)
    cv.shade()
    return cv


def pants_warga():
    cv = Canvas()
    jeans = rgb(52, 60, 78)
    legs = pants_base(cv, jeans, rgb(40, 46, 62), rgb(240, 242, 244), rgb(222, 226, 230), 221, sole=rgb(38, 166, 156))
    for n in ("ra_right", "la_left"):
        cv.rect(n, 28, 0, 36, 102, rgb(38, 166, 156), 1.0, seed=222)
    cv.shade()
    return cv


def shirt_merdeka():
    cv = Canvas()
    red, white = rgb(214, 40, 44), rgb(246, 246, 248)
    shirt_base(cv, white, red, white, red, white, 231)
    cv.band(TORSO_SIDES, 0, 62, red, seed=232)
    cv.rect("t_front", 0, 0, 128, 7, rgb(170, 28, 32), 1.0, seed=232, rib=True)
    cv.rect("t_back", 0, 0, 128, 7, rgb(170, 28, 32), 1.0, seed=232, rib=True)
    cv.band(TORSO_SIDES, 60, 63, GOLD, seed=233)
    for y in (18, 34, 50, 76, 92, 108):
        cv.disc("t_front", 64, y, 3, GOLD)
    cv.rect("t_front", 63, 7, 65, 118, rgb(200, 200, 204), 0.7, textured=False)
    # bendera kecil di dada
    cv.rect("t_front", 86, 28, 112, 37, red, 1.0, textured=False)
    cv.rect("t_front", 86, 37, 112, 46, white, 1.0, textured=False)
    cv.rect("t_front", 84, 26, 86, 54, GOLD, 1.0, textured=False)
    for n in ARM_SIDES:
        cv.rect(n, 0, 98, 64, 101, GOLD, 1.0, seed=233)
    cv.shade()
    return cv


def pants_merdeka():
    cv = Canvas()
    white, red = rgb(240, 240, 244), rgb(214, 40, 44)
    legs = pants_base(cv, white, rgb(214, 40, 44), red, rgb(180, 30, 34), 241, sole=rgb(246, 246, 248))
    for n in ("ra_right", "la_left"):
        cv.rect(n, 27, 0, 37, 102, red, 1.0, seed=242)
    cv.rect("t_front", 57, 94, 71, 106, GOLD, 1.0, seed=243, grain=0.03)
    cv.shade()
    return cv


def shirt_lebaran():
    cv = Canvas()
    green, gold, dk = rgb(52, 140, 112), rgb(236, 200, 96), rgb(36, 104, 82)
    shirt_base(cv, green, green, gold, gold, green, 251)
    cv.rect("t_front", 0, 0, 128, 9, gold, 1.0, seed=252)
    cv.rect("t_back", 0, 0, 128, 9, gold, 1.0, seed=252)
    # plaket bordir emas di tengah
    cv.rect("t_front", 54, 9, 74, 92, dk, 1.0, seed=253)
    cv.rect("t_front", 54, 9, 56, 92, gold, 1.0, textured=False)
    cv.rect("t_front", 72, 9, 74, 92, gold, 1.0, textured=False)
    for y in range(14, 90, 10):
        for i in range(4):
            cv.rect("t_front", 64 - i, y + i, 64 + i + 1, y + i + 1, gold, 1.0, textured=False)
            cv.rect("t_front", 64 - (3 - i), y + 4 + i, 64 + (3 - i) + 1, y + 5 + i, gold, 1.0, textured=False)
    cv.rect("t_front", 54, 90, 74, 93, gold, 1.0, textured=False)
    cv.rect("t_front", 84, 44, 112, 66, rgb(46, 126, 100), 1.0, seed=254)
    cv.rect("t_front", 84, 44, 112, 47, gold, 1.0, textured=False)
    cv.band(TORSO_SIDES, 112, 116, gold, seed=252)
    for n in ARM_SIDES:
        cv.rect(n, 0, 96, 64, 99, dk, 1.0, textured=False)
    for y in range(20, 110, 14):
        cv.rect("t_back", 62, y, 66, y + 4, rgb(46, 126, 100), 0.9, textured=False)
    cv.shade()
    return cv


def pants_lebaran():
    cv = Canvas()
    cream = rgb(232, 222, 196)
    legs = pants_base(cv, cream, rgb(214, 204, 176), rgb(110, 74, 44), rgb(140, 98, 60), 261, sole=rgb(60, 40, 24))
    plain_shoes(cv, legs, rgb(124, 84, 50), rgb(60, 40, 24))
    for n in legs:
        cv.rect(n, 0, 100, 64, 104, rgb(236, 200, 96), 1.0, seed=262)
    cv.shade()
    return cv


def shirt_natal():
    cv = Canvas()
    red, fur, green = rgb(206, 36, 42), rgb(248, 248, 250), rgb(52, 160, 86)
    shirt_base(cv, red, red, fur, fur, fur, 271)
    for n in ARM_SIDES:
        cv.rect(n, 0, 98, 64, 118, fur, 1.0, seed=272, grain=0.09, weave=0.0, fold=0.2)
    cv.band(TORSO_SIDES, 112, 128, fur, seed=272, grain=0.09, weave=0.0, fold=0.2)
    cv.rect("t_front", 56, 0, 72, 128, fur, 1.0, seed=272, grain=0.09, weave=0.0, fold=0.2)
    cv.rect("t_front", 0, 0, 128, 10, fur, 1.0, seed=272, grain=0.09, weave=0.0, fold=0.2)
    cv.rect("t_back", 0, 0, 128, 10, fur, 1.0, seed=272, grain=0.09, weave=0.0, fold=0.2)
    cv.band(TORSO_SIDES, 84, 98, BLACK, seed=273, grain=0.03, weave=0.02)
    cv.rect("t_front", 52, 80, 76, 102, GOLD, 1.0, seed=274, grain=0.03)
    cv.rect("t_front", 57, 85, 71, 97, BLACK, 1.0, textured=False)
    for y in (26, 46, 66):
        cv.disc("t_front", 64, y, 4, BLACK)
    # daun holly di dada
    cv.disc("t_front", 96, 36, 6, green)
    cv.disc("t_front", 106, 40, 6, green)
    cv.disc("t_front", 101, 44, 3, rgb(240, 60, 60))
    cv.shade()
    return cv


def pants_natal():
    cv = Canvas()
    red, fur = rgb(206, 36, 42), rgb(248, 248, 250)
    legs = pants_base(cv, red, rgb(170, 28, 34), BLACK, fur, 281)
    for n in legs:
        cv.rect(n, 0, 94, 64, 108, fur, 1.0, seed=282, grain=0.09, weave=0.0, fold=0.2)
        cv.rect(n, 0, 108, 64, 122, rgb(18, 18, 20), 1.0, seed=283, weave=0.02, grain=0.03)
    cv.shade()
    return cv


def shirt_pesta():
    cv = Canvas()
    navy, gold, cyan = rgb(36, 36, 66), rgb(250, 204, 70), rgb(120, 220, 255)
    shirt_base(cv, navy, navy, gold, rgb(26, 26, 48), navy, 291)
    # kemeja putih V + dasi kupu-kupu emas
    for y in range(0, 70):
        half = 24 - y * 0.34
        if half > 1:
            cv.rect("t_front", int(64 - half), y, int(64 + half), y + 1, rgb(246, 246, 250), 1.0, seed=292)
            cv.rect("t_front", int(64 - half) - 4, y, int(64 - half), y + 1, gold, 1.0, textured=False)
            cv.rect("t_front", int(64 + half), y, int(64 + half) + 4, y + 1, gold, 1.0, textured=False)
    for i in range(8):
        cv.rect("t_front", 50 + i, 6 + i // 2, 51 + i, 20 - i // 2, gold, 1.0, textured=False)
        cv.rect("t_front", 77 - i, 6 + i // 2, 78 - i, 20 - i // 2, gold, 1.0, textured=False)
    cv.rect("t_front", 60, 9, 68, 17, rgb(210, 160, 40), 1.0, textured=False)
    for y in (30, 44, 58):
        cv.disc("t_front", 64, y, 2, rgb(40, 40, 60))
    for y in (82, 100):
        cv.disc("t_front", 64, y, 3, gold)
    cv.rect("t_front", 84, 46, 110, 49, gold, 1.0, textured=False)
    cv.rect("t_front", 88, 40, 96, 47, cyan, 1.0, textured=False)
    # kerlip konfeti
    rng = np.random.default_rng(77)
    for _ in range(170):
        n = (TORSO_SIDES + ARM_SIDES)[int(rng.integers(0, 12))]
        x, y = int(rng.integers(0, REG[n][2] - 2)), int(rng.integers(10, 100))
        if n == "t_front" and 36 < x < 92 and y < 72:
            continue
        cv.rect(n, x, y, x + 2, y + 2, gold if rng.random() < 0.6 else cyan, 0.95, textured=False)
    cv.shade()
    return cv


def pants_pesta():
    cv = Canvas()
    navy = rgb(36, 36, 66)
    legs = pants_base(cv, navy, rgb(26, 26, 48), BLACK, rgb(30, 30, 34), 301)
    plain_shoes(cv, legs, rgb(14, 14, 16), rgb(4, 4, 4))
    for n in ("ra_right", "la_left"):
        cv.rect(n, 28, 0, 36, 108, rgb(250, 204, 70), 1.0, seed=302)
    for n in ("ra_front", "la_front"):
        cv.rect(n, 20, 110, 44, 113, rgb(90, 90, 100), 0.8, textured=False)  # kilap sepatu
    cv.shade()
    return cv


JOBS = {
    "kurir": (shirt_kurir, pants_kurir),
    "mekanik": (shirt_mekanik, pants_mekanik),
    "polisi": (shirt_polisi, pants_polisi),
    "pemadam": (shirt_pemadam, pants_pemadam),
    "dokter": (shirt_dokter, pants_dokter),
    "sopir": (shirt_sopir, pants_sopir),
    "pilot": (shirt_pilot, pants_pilot),
    "petani": (shirt_petani, pants_petani),
    "ojol": (shirt_ojol, pants_ojol),
    "angkot": (shirt_angkot, pants_angkot),
    "jaket_warga_baru": (shirt_warga, pants_warga),
    "baju_merdeka": (shirt_merdeka, pants_merdeka),
    "baju_lebaran": (shirt_lebaran, pants_lebaran),
    "baju_natal": (shirt_natal, pants_natal),
    "baju_pesta": (shirt_pesta, pants_pesta),
}


def save_png(path, rgb_arr, alpha):
    import bpy

    px = np.zeros((H, W, 4), np.float32)
    px[..., :3] = np.clip(rgb_arr, 0, 1) ** (1.0)  # PNG disimpan apa adanya (sRGB)
    px[..., 3] = alpha
    img = bpy.data.images.new(os.path.basename(path), W, H, alpha=True, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"  # jangan konversi warna saat menyimpan
    img.pixels = np.flipud(px).ravel().tolist()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def main():
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[sys.argv.index("--") + 2 :] if "--" in sys.argv else []
    for job, (mk_shirt, mk_pants) in JOBS.items():
        if only and job not in only:
            continue
        s, p = mk_shirt(), mk_pants()
        save_png(os.path.join(OUT, f"{job}_shirt.png"), s.rgb, s.a)
        save_png(os.path.join(OUT, f"{job}_pants.png"), p.rgb, p.a)
        print("selesai", job)


main()
