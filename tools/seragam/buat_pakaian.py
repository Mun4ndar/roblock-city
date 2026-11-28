"""Tekstur Classic Shirt + Pants untuk pakaian Toko Baju yang dibeli dengan uang game
(batik, kebaya, seragam sekolah, koko, dan pakaian santai).

Memakai kerangka gambar dari buat_seragam.py (kanvas, kain, templat 585x559):

    blender -b -P tools/seragam/buat_pakaian.py -- <folder_keluar> [id ...]

Keluaran: <id>_shirt.png dan <id>_pants.png. Id-nya sama dengan id setelan di FashionConfig.
"""

import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "buat_seragam.py"), encoding="utf-8").read()
_src = _src[: _src.rindex("\nmain()")]  # pakai kerangkanya saja, jangan membuat ulang seragam kerja
K = {"__name__": "buat_seragam", "__file__": os.path.join(HERE, "buat_seragam.py")}
exec(compile(_src, "buat_seragam.py", "exec"), K)

Canvas, REG, rgb = K["Canvas"], K["REG"], K["rgb"]
TORSO_SIDES, ARM_SIDES = K["TORSO_SIDES"], K["ARM_SIDES"]
shirt_base, pants_base, plain_shoes = K["shirt_base"], K["pants_base"], K["plain_shoes"]
collar_tie, pockets, save_png = K["collar_tie"], K["pockets"], K["save_png"]
BLACK, GOLD = K["BLACK"], K["GOLD"]
OUT = K["OUT"]
LEGS = [f"{p}_{s}" for p in ("ra", "la") for s in ("right", "front", "left", "back")]
WHITE = rgb(244, 245, 247)


# ---------------------------------------------------------------- motif
def motif(cv, names, mask_fn, color, alpha=1.0, y0=0, y1=None):
    """Lukis motif: mask_fn(xx, yy) -> 0..1 dalam koordinat kanvas penuh, jadi motif menyambung antar sisi."""
    col = np.asarray(color, np.float32)
    for n in names:
        rx, ry, rw, rh = REG[n]
        a, b = y0, rh if y1 is None else min(rh, y1)
        yy, xx = np.mgrid[ry + a : ry + b, rx : rx + rw].astype(np.float32)
        m = np.clip(mask_fn(xx, yy), 0, 1)[..., None] * alpha
        sl = (slice(ry + a, ry + b), slice(rx, rx + rw))
        cv.rgb[sl] = cv.rgb[sl] * (1 - m) + col * m


def kawung(xx, yy, cell=22.0):
    """Empat lonjong penuh yang bertemu di tengah (kawung), diputar 45 derajat, + titik di sela."""
    a, b = (xx + yy) * 0.7071, (xx - yy) * 0.7071
    u, v = (a % cell) - cell / 2, (b % cell) - cell / 2
    r = cell * 0.25
    petals = np.zeros(u.shape, bool)
    for cx, cy in ((-r, 0), (r, 0), (0, -r), (0, r)):
        ex, ey = (0.5, 0.95) if cx == 0 else (0.95, 0.5)
        d = ((u - cx) / (r * ex)) ** 2 + ((v - cy) / (r * ey)) ** 2
        petals = petals | (d < 1.0)
    us, vs = np.abs(u) - cell / 2, np.abs(v) - cell / 2
    dot = (us * us + vs * vs) < 3.0
    return (petals | dot).astype(np.float32)


def parang(xx, yy, period=18.0):
    """Pita miring bergelombang (parang)."""
    t = (xx + yy) / period
    wave = np.sin((xx - yy) * (2 * np.pi / 14.0)) * 0.12
    f = (t + wave) % 1.0
    return ((f < 0.30) | ((f > 0.48) & (f < 0.54))).astype(np.float32)


def mega(xx, yy, cell=30.0):
    """Lengkung awan berlapis (mega mendung)."""
    row = np.floor(yy / (cell * 0.6))
    u = ((xx + (row % 2) * cell / 2) % cell) - cell / 2
    v = (yy % (cell * 0.6)) - cell * 0.42
    d = np.sqrt(u * u + (v * 1.5) ** 2)
    rings = (np.sin(d * (2 * np.pi / 5.2)) > 0.25) & (d < cell * 0.5) & (v < 3)
    return rings.astype(np.float32)


def kotak(xx, yy, cell=14.0):
    """Kotak-kotak sarung."""
    a = (xx % cell) < cell * 0.45
    b = (yy % cell) < cell * 0.45
    return (a.astype(np.float32) + b.astype(np.float32)) * 0.5


def garis(xx, yy, period=10.0):
    return ((yy % period) < period * 0.4).astype(np.float32)


def bunga(xx, yy, cell=20.0):
    """Bunga kecil lima kelopak untuk bordir kebaya."""
    row = np.floor(yy / cell)
    u = ((xx + (row % 2) * cell / 2) % cell) - cell / 2
    v = (yy % cell) - cell / 2
    out = (u * u + v * v) < 2.6
    for k in range(5):
        cx, cy = 4.2 * np.cos(k * 2 * np.pi / 5), 4.2 * np.sin(k * 2 * np.pi / 5)
        out = out | (((u - cx) ** 2 + (v - cy) ** 2) < 3.4)
    return out.astype(np.float32)


# ---------------------------------------------------------------- potongan baju
def kemeja(cv, body, collar, seed, lengan_pendek=False, hem=None):
    """Kemeja berkancing. lengan_pendek: lengan bawah dibiarkan kulit."""
    shirt_base(cv, body, body, body, collar, hem if hem is not None else body, seed)
    if lengan_pendek:
        for n in ARM_SIDES:
            cv.clear(n, 0, 58, 64, 128)
            cv.rect(n, 0, 52, 64, 58, collar, 1.0, seed=seed + 7)


def kancing(cv, color, placket=None, y0=10, y1=116, step=17):
    if placket is not None:
        cv.rect("t_front", 59, 7, 69, 118, placket, 1.0, seed=3)
    cv.rect("t_front", 63, 7, 65, 118, rgb(0, 0, 0), 0.18, textured=False)
    for y in range(y0 + 8, y1, step):
        cv.disc("t_front", 64, y, 2.4, color)


def kerah(cv, color, seed=5):
    cv.rect("t_front", 36, 0, 62, 13, color, 1.0, seed=seed)
    cv.rect("t_front", 66, 0, 92, 13, color, 1.0, seed=seed)
    cv.rect("t_back", 30, 0, 98, 9, color, 1.0, seed=seed)


def celana(cv, body, waist, shoe, sole, seed, belt=None, pendek=False):
    legs = pants_base(cv, body, waist, shoe, shoe, seed, sole=sole)
    plain_shoes(cv, legs, shoe, sole)
    if pendek:  # celana pendek: betis terlihat, kaus kaki putih di atas sepatu
        for n in legs:
            cv.clear(n, 0, 46, 64, 96)
            cv.rect(n, 0, 96, 64, 108, WHITE, 1.0, seed=seed + 9, rib=True)
    if belt is not None:
        for n in TORSO_SIDES:
            cv.rect(n, 0, 95, REG[n][2], 103, belt, 1.0, seed=seed + 3)
        cv.rect("t_front", 57, 93, 71, 105, rgb(206, 208, 212), 1.0, seed=7, grain=0.02, weave=0.02)
        cv.rect("t_front", 61, 97, 67, 101, belt, 1.0, textured=False)
    return legs


def kain(cv, base, mask_fn, motif_color, seed, hem, sandal=rgb(92, 60, 36)):
    """Kain panjang / sarung: kedua tungkai tertutup motif sampai mata kaki, sandal di bawah."""
    legs = pants_base(cv, base, base, sandal, sandal, seed, sole=rgb(40, 28, 18))
    for n in legs:
        cv.rect(n, 0, 0, 64, 112, base, 1.0, seed=seed)
    motif(cv, legs, mask_fn, motif_color, 0.9, 0, 108)
    for n in TORSO_SIDES:
        cv.rect(n, 0, 92, REG[n][2], 128, base, 1.0, seed=seed)
    motif(cv, TORSO_SIDES, mask_fn, motif_color, 0.9, 100, 128)
    for n in TORSO_SIDES:
        cv.rect(n, 0, 92, REG[n][2], 100, hem, 1.0, seed=seed + 2)
    for n in legs:
        cv.rect(n, 0, 106, 64, 112, hem, 1.0, seed=seed + 2)
        cv.clear(n, 0, 112, 64, 120)  # mata kaki
        cv.rect(n, 0, 120, 64, 128, sandal, 1.0, seed=seed + 4)
    for n in ("ra_front", "la_front"):
        cv.rect(n, 26, 112, 38, 120, sandal, 1.0, seed=seed + 4)  # tali sandal
    return legs


# ---------------------------------------------------------------- batik
def _batik(mask_fn, base, pattern, collar, seed):
    cv = Canvas()
    kemeja(cv, base, collar, seed)
    motif(cv, TORSO_SIDES, mask_fn, pattern, 0.92, 7, 118)
    motif(cv, ARM_SIDES, mask_fn, pattern, 0.92, 0, 104)
    kerah(cv, collar, seed + 1)
    kancing(cv, rgb(236, 226, 200), placket=base)
    cv.rect("t_front", 84, 42, 110, 64, base, 1.0, seed=seed + 2)  # saku dada
    cv.stitch("t_front", 42, 84, 110, pattern, 2)
    cv.shade()
    return cv


def shirt_batik_kawung():
    return _batik(kawung, rgb(92, 56, 30), rgb(232, 206, 150), rgb(64, 38, 20), 401)


def pants_gelap():
    cv = Canvas()
    celana(cv, rgb(34, 34, 40), rgb(26, 26, 30), rgb(22, 20, 20), rgb(8, 8, 8), 411, belt=rgb(70, 46, 28))
    cv.shade()
    return cv


def shirt_batik_parang():
    return _batik(parang, rgb(28, 44, 92), rgb(236, 224, 190), rgb(18, 28, 62), 421)


def pants_krem():
    cv = Canvas()
    celana(cv, rgb(206, 190, 156), rgb(186, 170, 138), rgb(96, 62, 36), rgb(40, 26, 14), 431, belt=rgb(96, 62, 36))
    cv.shade()
    return cv


def shirt_batik_mega():
    return _batik(mega, rgb(176, 36, 44), rgb(60, 110, 200), rgb(120, 22, 30), 441)


# ---------------------------------------------------------------- kebaya
def _kebaya(body, trim, seed):
    cv = Canvas()
    shirt_base(cv, body, body, trim, trim, trim, seed)
    motif(cv, TORSO_SIDES, bunga, trim, 0.55, 20, 112)
    motif(cv, ARM_SIDES, bunga, trim, 0.45, 8, 100)
    # leher V: kulit terlihat di segitiga atas, dibingkai bordir emas
    for i in range(30):
        half = 16 - i * 0.55
        if half <= 0:
            break
        cv.clear("t_front", int(64 - half), i, int(64 + half) + 1, i + 1)
        cv.rect("t_front", int(64 - half) - 3, i, int(64 - half), i + 1, GOLD, 1.0, textured=False)
        cv.rect("t_front", int(64 + half) + 1, i, int(64 + half) + 4, i + 1, GOLD, 1.0, textured=False)
    # bukaan depan berbordir + bros
    cv.rect("t_front", 61, 30, 67, 118, GOLD, 1.0, seed=seed + 3, grain=0.03)
    cv.rect("t_front", 63, 30, 65, 118, trim, 0.8, textured=False)
    for y in (40, 58, 76):
        cv.disc("t_front", 64, y, 3.2, GOLD)
        cv.disc("t_front", 64, y, 1.4, rgb(250, 244, 220))
    cv.band(TORSO_SIDES, 112, 118, GOLD, seed=seed + 3, grain=0.03)
    for n in ARM_SIDES:
        cv.rect(n, 0, 98, 64, 104, GOLD, 1.0, seed=seed + 3, grain=0.03)
    cv.shade()
    return cv


def shirt_kebaya_merah():
    return _kebaya(rgb(184, 30, 52), rgb(120, 14, 30), 451)


def pants_kain_cokelat():
    cv = Canvas()
    kain(cv, rgb(84, 50, 28), parang, rgb(226, 198, 140), 461, rgb(52, 30, 16))
    cv.shade()
    return cv


def shirt_kebaya_tosca():
    return _kebaya(rgb(34, 150, 146), rgb(18, 98, 100), 471)


def pants_kain_biru():
    cv = Canvas()
    kain(cv, rgb(30, 40, 84), kawung, rgb(228, 214, 176), 481, rgb(18, 24, 54))
    cv.shade()
    return cv


# ---------------------------------------------------------------- seragam sekolah
def _seragam(tie, badge, seed, tie_len=54):
    cv = Canvas()
    kemeja(cv, WHITE, rgb(232, 234, 238), seed, lengan_pendek=True)
    kerah(cv, rgb(236, 238, 242), seed + 1)
    kancing(cv, rgb(214, 216, 220), placket=rgb(238, 240, 243))
    collar_tie(cv, rgb(236, 238, 242), tie, tie_len)
    cv.rect("t_front", 84, 40, 110, 62, rgb(238, 240, 243), 1.0, seed=seed + 2)  # saku + lencana sekolah
    cv.stitch("t_front", 40, 84, 110, rgb(170, 172, 178), 2)
    cv.disc("t_front", 97, 51, 6, badge)
    cv.disc("t_front", 97, 51, 3, rgb(246, 222, 110))
    for n in ("la_left", "ra_right"):  # badge lokasi di lengan
        cv.rect(n, 20, 14, 44, 30, badge, 1.0, seed=seed + 4)
    cv.shade()
    return cv


def shirt_seragam_sd():
    return _seragam(rgb(196, 30, 40), rgb(196, 30, 40), 501)


def pants_seragam_sd():
    cv = Canvas()
    celana(cv, rgb(190, 32, 42), rgb(160, 24, 34), rgb(18, 18, 20), rgb(6, 6, 6), 511, belt=rgb(20, 20, 22), pendek=True)
    cv.shade()
    return cv


def shirt_seragam_smp():
    return _seragam(rgb(26, 44, 104), rgb(26, 44, 104), 521)


def pants_seragam_smp():
    cv = Canvas()
    celana(cv, rgb(28, 46, 106), rgb(20, 34, 82), rgb(18, 18, 20), rgb(6, 6, 6), 531, belt=rgb(20, 20, 22))
    cv.shade()
    return cv


def shirt_pramuka():
    cv = Canvas()
    tan, dk = rgb(196, 160, 104), rgb(110, 76, 44)
    kemeja(cv, tan, rgb(180, 144, 90), 541, lengan_pendek=True)
    kerah(cv, rgb(180, 144, 90), 542)
    kancing(cv, rgb(96, 66, 38), placket=rgb(188, 152, 98))
    pockets(cv, rgb(186, 150, 96), 40, 22, dk)
    for x in (14, 82):
        cv.rect("t_front", x, 40, x + 32, 47, rgb(172, 136, 84), 1.0, seed=543)
        cv.disc("t_front", x + 16, 47, 2, dk)
    # setangan leher merah putih
    for i in range(26):
        half = max(0, 22 - i * 0.85)
        cv.rect("t_front", int(64 - half), 8 + i, 64, 9 + i, rgb(206, 36, 44), 1.0, textured=False)
        cv.rect("t_front", 64, 8 + i, int(64 + half) + 1, 9 + i, rgb(246, 246, 248), 1.0, textured=False)
    cv.disc("t_front", 64, 12, 3.4, rgb(120, 82, 46))
    for i in range(24):
        half = max(0, 30 - i * 1.25)
        cv.rect("t_back", int(64 - half), 4 + i, 64, 5 + i, rgb(206, 36, 44), 1.0, textured=False)
        cv.rect("t_back", 64, 4 + i, int(64 + half) + 1, 5 + i, rgb(246, 246, 248), 1.0, textured=False)
    for n in ARM_SIDES:
        cv.rect(n, 0, 0, 64, 10, dk, 1.0, seed=544)
    cv.shade()
    return cv


def pants_pramuka():
    cv = Canvas()
    celana(cv, rgb(98, 66, 38), rgb(78, 52, 30), rgb(18, 18, 20), rgb(6, 6, 6), 551, belt=rgb(40, 28, 18))
    cv.shade()
    return cv


# ---------------------------------------------------------------- lainnya
def shirt_koko():
    cv = Canvas()
    white, grey, green = rgb(246, 246, 242), rgb(214, 214, 208), rgb(40, 124, 96)
    kemeja(cv, white, grey, 561)
    cv.rect("t_front", 44, 0, 84, 9, grey, 1.0, seed=562)  # kerah shanghai
    cv.rect("t_back", 0, 0, 128, 9, grey, 1.0, seed=562)
    cv.rect("t_front", 54, 9, 74, 84, rgb(236, 238, 232), 1.0, seed=563)
    for x in (54, 72):
        cv.rect("t_front", x, 9, x + 2, 84, green, 1.0, textured=False)
    cv.rect("t_front", 54, 82, 74, 85, green, 1.0, textured=False)
    for y in range(16, 80, 12):
        for i in range(4):
            cv.rect("t_front", 64 - i, y + i, 64 + i + 1, y + i + 1, GOLD, 1.0, textured=False)
            cv.rect("t_front", 64 - (3 - i), y + 4 + i, 64 + (3 - i) + 1, y + 5 + i, GOLD, 1.0, textured=False)
    for n in ARM_SIDES:
        cv.rect(n, 0, 96, 64, 99, green, 1.0, textured=False)
    cv.band(TORSO_SIDES, 113, 116, green, seed=564)
    cv.shade()
    return cv


def pants_sarung():
    cv = Canvas()
    kain(cv, rgb(34, 104, 84), kotak, rgb(226, 214, 150), 571, rgb(22, 70, 58))
    cv.shade()
    return cv


def shirt_jersey():
    cv = Canvas()
    red, white = rgb(206, 30, 40), rgb(246, 246, 248)
    kemeja(cv, red, white, 581, lengan_pendek=True, hem=white)
    cv.rect("t_front", 0, 0, 128, 7, white, 1.0, seed=582, rib=True)
    cv.rect("t_back", 0, 0, 128, 7, white, 1.0, seed=582, rib=True)
    for n in ("t_right", "t_left"):
        cv.rect(n, 24, 7, 40, 118, white, 1.0, seed=582)
    cv.rect("t_front", 0, 52, 128, 60, white, 1.0, seed=582)
    cv.rect("t_front", 0, 62, 128, 64, GOLD, 1.0, textured=False)
    # lambang perisai emas di dada
    cv.rect("t_front", 86, 22, 106, 40, GOLD, 1.0, seed=583, grain=0.03)
    cv.rect("t_front", 90, 26, 102, 32, red, 1.0, textured=False)
    cv.rect("t_front", 90, 32, 102, 37, white, 1.0, textured=False)
    cv.text("t_back", 14, 22, 3, "GARUDA", white)
    cv.text("t_back", 30, 56, 6, "IO", white)
    cv.shade()
    return cv


def pants_jersey():
    cv = Canvas()
    red = rgb(206, 30, 40)
    legs = celana(cv, rgb(244, 244, 246), red, red, rgb(246, 246, 248), 591, pendek=True)
    for n in ("ra_right", "la_left"):
        cv.rect(n, 26, 0, 38, 46, red, 1.0, seed=592)
    for n in legs:  # kaus kaki merah panjang
        cv.rect(n, 0, 70, 64, 108, red, 1.0, seed=593, rib=True)
        cv.rect(n, 0, 70, 64, 76, rgb(246, 246, 248), 1.0, seed=594, rib=True)
    cv.shade()
    return cv


def shirt_kaos():
    cv = Canvas()
    navy, cream = rgb(36, 60, 110), rgb(240, 232, 210)
    kemeja(cv, cream, navy, 601, lengan_pendek=True, hem=cream)
    motif(cv, TORSO_SIDES, garis, navy, 0.95, 14, 118)
    motif(cv, ARM_SIDES, garis, navy, 0.95, 0, 52)
    cv.rect("t_front", 0, 0, 128, 7, navy, 1.0, seed=602, rib=True)
    cv.rect("t_back", 0, 0, 128, 7, navy, 1.0, seed=602, rib=True)
    cv.rect("t_front", 84, 36, 106, 56, rgb(232, 96, 60), 1.0, seed=603)
    cv.shade()
    return cv


def pants_jeans():
    cv = Canvas()
    jeans = rgb(60, 92, 150)
    celana(cv, jeans, rgb(48, 76, 128), rgb(240, 242, 244), rgb(200, 204, 210), 611)
    for n in ("ra_right", "la_left", "ra_left", "la_right"):
        cv.rect(n, 30, 0, 32, 108, rgb(214, 170, 90), 0.8, textured=False)  # jahitan samping
    for n in ("ra_front", "la_front"):
        cv.rect(n, 16, 52, 48, 70, rgb(96, 126, 178), 0.55, seed=612)  # lutut pudar
    cv.shade()
    return cv


def shirt_jas():
    cv = Canvas()
    black, white, lapel = rgb(26, 26, 30), rgb(246, 246, 248), rgb(44, 44, 52)
    shirt_base(cv, black, black, black, black, black, 621)
    # kemeja putih terlihat di antara kelepak
    for i in range(70):
        half = max(0, 18 - i * 0.26)
        cv.rect("t_front", int(64 - half), i, int(64 + half) + 1, i + 1, white, 1.0, textured=False)
        cv.rect("t_front", int(64 - half) - 9, i, int(64 - half), i + 1, lapel, 1.0, textured=False)
        cv.rect("t_front", int(64 + half) + 1, i, int(64 + half) + 10, i + 1, lapel, 1.0, textured=False)
    # dasi kupu-kupu merah
    for i in range(7):
        cv.rect("t_front", 52, 6 + i, 58 + i // 2, 7 + i, rgb(190, 30, 44), 1.0, textured=False)
        cv.rect("t_front", 70 - i // 2, 6 + i, 76, 7 + i, rgb(190, 30, 44), 1.0, textured=False)
    cv.rect("t_front", 61, 7, 67, 13, rgb(150, 20, 32), 1.0, textured=False)
    for y in (24, 38, 52):
        cv.disc("t_front", 64, y, 1.8, rgb(200, 202, 206))
    for y in (82, 98):
        cv.disc("t_front", 58, y, 2.6, rgb(70, 70, 78))
    cv.rect("t_front", 84, 40, 108, 43, white, 1.0, textured=False)  # sapu tangan saku
    for n in ARM_SIDES:
        cv.rect(n, 0, 100, 64, 104, white, 1.0, textured=False)  # manset kemeja
    cv.shade()
    return cv


def pants_jas():
    cv = Canvas()
    celana(cv, rgb(26, 26, 30), rgb(20, 20, 24), rgb(12, 12, 14), rgb(2, 2, 2), 631, belt=rgb(12, 12, 14))
    for n in ("ra_front", "la_front"):
        cv.rect(n, 31, 0, 33, 108, rgb(60, 60, 68), 0.7, textured=False)  # lipatan setrika
        cv.rect(n, 20, 110, 44, 113, rgb(96, 96, 106), 0.8, textured=False)
    cv.shade()
    return cv


PAKAIAN = {
    "batik_kawung": (shirt_batik_kawung, pants_gelap),
    "batik_parang": (shirt_batik_parang, pants_krem),
    "batik_mega": (shirt_batik_mega, pants_gelap),
    "kebaya_merah": (shirt_kebaya_merah, pants_kain_cokelat),
    "kebaya_tosca": (shirt_kebaya_tosca, pants_kain_biru),
    "seragam_sd": (shirt_seragam_sd, pants_seragam_sd),
    "seragam_smp": (shirt_seragam_smp, pants_seragam_smp),
    "seragam_pramuka": (shirt_pramuka, pants_pramuka),
    "baju_koko": (shirt_koko, pants_sarung),
    "jersey_garuda": (shirt_jersey, pants_jersey),
    "kaos_garis": (shirt_kaos, pants_jeans),
    "jas_pesta": (shirt_jas, pants_jas),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[sys.argv.index("--") + 2 :] if "--" in sys.argv else []
    for key, (mk_shirt, mk_pants) in PAKAIAN.items():
        if only and key not in only:
            continue
        s, p = mk_shirt(), mk_pants()
        save_png(os.path.join(OUT, f"{key}_shirt.png"), s.rgb, s.a)
        save_png(os.path.join(OUT, f"{key}_pants.png"), p.rgb, p.a)
        print("selesai", key)


main()
