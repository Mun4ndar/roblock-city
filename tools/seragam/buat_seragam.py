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


JOBS = {
    "kurir": (shirt_kurir, pants_kurir),
    "mekanik": (shirt_mekanik, pants_mekanik),
    "polisi": (shirt_polisi, pants_polisi),
    "pemadam": (shirt_pemadam, pants_pemadam),
    "dokter": (shirt_dokter, pants_dokter),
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
    for job, (mk_shirt, mk_pants) in JOBS.items():
        s, p = mk_shirt(), mk_pants()
        save_png(os.path.join(OUT, f"{job}_shirt.png"), s.rgb, s.a)
        save_png(os.path.join(OUT, f"{job}_pants.png"), p.rgb, p.a)
        both_rgb, both_a = over(s, p)
        save_png(os.path.join(OUT, f"{job}_gabungan.png"), both_rgb, both_a)
        print("selesai", job)


main()
