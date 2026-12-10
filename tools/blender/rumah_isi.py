# Perabot bawaan ROBLOCK CITY (Blender 3.6, lewat Blender MCP): satu FBX per tipe rumah (rumah_i..o).
#   exec(helpers.py); exec(rumah_kit.py); exec(rumah_isi.py); bangun_isi("k", OUT_DIR)  /  bangun_isi_semua(OUT_DIR)
#
# Ruang dalam 26 x 22 stud (x -13..13, z -11..11 di ruang Roblox, pintu keluar di dinding selatan z=+11).
# Tata letak SAMA di semua tipe (kamar tidur barat laut, ruang tamu barat, dapur+makan timur, kamar mandi timur laut);
# yang berbeda = GAYA perabot, warna (atribut templat di Studio) dan satu perabot khas tipe di tengah dinding utara.
# Angka tata letak harus sama dengan src/shared/HouseFurnish.luau (tabrakan dan blokir Tata Rumah).
# Koordinat fungsi memakai ruang Roblox (xr, zr); `face` = arah depan perabot: N (-z) S (+z) E (+x) W (-x).
# Satu objek per bahan: IsiWood IsiDark IsiFabric IsiAccent IsiWhite IsiMetal IsiGlass IsiScreen IsiLeaf IsiWarm + IsiRef.
import math

WD, DK, FB, AC, WH, MT, GL, SCR, LF, WM = (
    "IsiWood", "IsiDark", "IsiFabric", "IsiAccent", "IsiWhite", "IsiMetal", "IsiGlass", "IsiScreen", "IsiLeaf", "IsiWarm",
)

STY = {
    "i": dict(bed="rustic", sofa="rustic", kit="rustic", chair="rustic", extra="bench"),
    "j": dict(bed="platform", sofa="modern", kit="modern", chair="modern", extra="bar"),
    "k": dict(bed="classic", sofa="classic", kit="bakery", chair="bistro", extra="bakery"),
    "l": dict(bed="bunk", sofa="kids", kit="kids", chair="kids", extra="toys"),
    "m": dict(bed="classic", sofa="leather", kit="modern", chair="modern", extra="desk"),
    "n": dict(bed="log", sofa="log", kit="rustic", chair="log", extra="stumps"),
    "o": dict(bed="classic", sofa="classic", kit="classic", chair="classic", extra="reading"),
}

_FACE = {"N": 0.0, "S": math.pi, "E": -math.pi / 2, "W": math.pi / 2}


def mark():
    """Catat simpul yang sudah ada (himpunan, bukan jumlah: urutan iterasi bmesh tidak menjamin simpul baru di akhir)."""
    return {k: set(b.verts) for k, b in BM.items()}


def fresh(m0):
    out = []
    for name, b in BM.items():
        before = m0.get(name)
        for v in b.verts:
            if before is None or v not in before:
                out.append(v)
    return out


def put(m0, xr, zr, face):
    """Pindahkan semua simpul baru sejak mark ke (xr, zr) Roblox, depan menghadap `face`."""
    a = _FACE[face]
    c, s = math.cos(a), math.sin(a)
    for v in fresh(m0):
        x, y = v.co.x, v.co.y
        v.co.x = x * c - y * s + xr
        v.co.y = x * s + y * c - zr


def item(fn, xr, zr, face, *args):
    m0 = mark()
    fn(*args)
    put(m0, xr, zr, face)


def tall_chair_back(w, y0, h0, h1):
    bx(WD, 0, y0, h0, w, 0.25, h1 - h0)


# ----------------------------------------------------------------- kamar tidur


def bed(st):
    s = st["bed"]
    W_, L_ = 4.8, 6.4
    hy = -L_ / 2
    if s == "bunk":
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx(WD, sx * (W_ / 2 - 0.2), sy * (L_ / 2 - 0.2), 0, 0.4, 0.4, 5.8)
        for z0 in (0.9, 3.3):
            bx(WD, 0, 0, z0, W_ - 0.3, L_ - 0.3, 0.3)
            bx(FB, 0, 0, z0 + 0.3, W_ - 0.7, L_ - 0.7, 0.7)
            bx(WH, 0, hy + 1.1, z0 + 1.0, W_ - 1.6, 1.2, 0.3)
            bx(AC, 0, 1.0, z0 + 1.0, W_ - 0.8, L_ * 0.5, 0.2)
            bx(WD, -(W_ / 2 - 0.2), 0, z0 + 1.0, 0.12, L_ - 0.6, 0.8)
        bx(WD, W_ / 2 - 0.2, hy + 1.6, 3.3 + 1.0, 0.12, 3.2, 0.8)
        # tangga di sisi kaki
        for sx in (-0.6, 0.6):
            bx(WD, W_ / 2 + 0.05 + 0.0, L_ / 2 - 0.9 + sx, 0, 0.18, 0.18, 4.4)
        for k in range(5):
            bx(WD, W_ / 2 + 0.05, L_ / 2 - 0.9, 0.7 + k * 0.85, 0.15, 1.5, 0.15)
        return
    base = DK if s in ("platform", "classic") else WD
    if s == "platform":
        bx(base, 0, 0, 0.0, W_ + 0.4, L_ + 0.4, 0.9)
        bx(WD, 0, hy - 0.1, 0.9, W_ + 0.6, 0.35, 2.6)
    elif s == "log":
        for sx in (-1, 1):
            cyl(WD, sx * (W_ / 2 - 0.2), 0, 0.2, 0.28, L_, 8)
        bx(WD, 0, 0, 0.4, W_, L_, 0.5)
        for sx in (-1, 1):
            cyl(WD, sx * (W_ / 2 - 0.2), hy + 0.2, 0, 0.35, 3.8, 8)
        bx(WD, 0, hy + 0.2, 2.0, W_, 0.35, 1.3)
    else:
        bx(WD, 0, 0, 0.35, W_, L_, 0.6)
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx(WD, sx * (W_ / 2 - 0.15), sy * (L_ / 2 - 0.15), 0, 0.3, 0.3, 0.4)
        hh = 3.8 if s == "classic" else 3.2
        bx(WD, 0, hy + 0.15, 0.4, W_, 0.3, hh)
        if s == "classic":
            bx(DK, 0, hy + 0.35, 1.2, W_ - 0.8, 0.12, hh - 1.4)
            bx(WD, 0, L_ / 2 - 0.15, 0.4, W_, 0.3, 1.4)
        else:
            for k in range(6):
                bx(WD, -W_ / 2 + 0.5 + k * (W_ - 1.0) / 5, hy + 0.15, 0.4 + hh - 0.3, 0.3, 0.3, 0.6)
    bx(FB if s != "platform" else WH, 0, 0.15, 0.95 if s != "platform" else 0.9, W_ - 0.5, L_ - 0.8, 0.8)
    for sx in (-1, 1):
        bx(WH, sx * 1.15, hy + 1.0, 1.75, 1.9, 1.2, 0.5)
    bx(AC, 0, 0.9, 1.75, W_ - 0.4, L_ * 0.55, 0.22)
    bx(AC, 0, L_ / 2 - 1.6, 1.97, W_ - 0.4, 0.5, 0.2)


def nightstand(st):
    bx(WD, 0, 0, 0, 1.6, 1.6, 1.8)
    bx(DK, 0, 0.81, 1.0, 1.1, 0.04, 0.4)
    bx(DK, 0, 0.81, 0.35, 1.1, 0.04, 0.4)
    bx(MT, 0, 0.86, 1.15, 0.4, 0.08, 0.08)
    bx(MT, 0, 0.86, 0.5, 0.4, 0.08, 0.08)
    cyl(MT, 0, 0, 1.8, 0.2, 0.15, 10)
    cyl(MT, 0, 0, 1.95, 0.08, 0.5, 8)
    cyl(WM, 0, 0, 2.45, 0.5, 0.6, 12, r2=0.38)


def wardrobe(st):
    s = st["bed"]
    W_, D_, H_ = 5.6, 2.2, 6.8
    bx(WD, 0, 0, 0, W_, D_, H_)
    bx(DK, 0, 0, H_, W_ + 0.2, D_ + 0.2, 0.3)
    fy = D_ / 2
    for sx in (-1, 1):
        bx(DK, sx * (W_ / 4), fy + 0.03, 0.4, W_ / 2 - 0.25, 0.1, H_ - 0.8)
        bx(WD, sx * (W_ / 4), fy + 0.1, 1.0, W_ / 2 - 1.0, 0.05, H_ - 2.0)
        bx(MT, sx * 0.35, fy + 0.15, 3.2, 0.12, 0.12, 0.8)
    if s == "bunk":
        bx(AC, 0, fy + 0.12, 0.4, W_ - 0.2, 0.05, 0.6)


# ----------------------------------------------------------------- ruang tamu


def tvunit(st):
    # lebar (x lokal) 6.0 sepanjang dinding, kedalaman 1.8
    W_, D_ = 6.0, 1.8
    bx(WD, 0, 0, 0.0, W_, D_, 1.6)
    for sx in (-1, 0, 1):
        bx(DK, sx * 2.0, D_ / 2 + 0.02, 0.2, 1.8, 0.06, 1.2)
        bx(MT, sx * 2.0, D_ / 2 + 0.08, 1.0, 0.5, 0.06, 0.08)
    bx(DK, 0, 0.1, 1.6, 0.9, 0.5, 0.2)
    bx(DK, 0, 0.1, 1.8, 4.8, 0.2, 2.8)
    bx(SCR, 0, 0.22, 1.95, 4.5, 0.05, 2.5)
    bx(WD, -2.5, 0.1, 1.6, 0.9, 0.7, 0.45)
    ball(WM, 2.4, 0.1, 2.05, 0.3, 6)


def sofa(st):
    s = st["sofa"]
    W_, D_ = 6.4, 2.9
    by = -D_ / 2
    seat = {"rustic": FB, "modern": FB, "kids": AC, "leather": DK, "log": FB, "classic": FB}[s]
    frame = WD if s in ("rustic", "log", "classic") else DK
    leg = 0.35 if s != "kids" else 0.15
    bx(frame, 0, 0, leg, W_, D_, 0.7)
    bx(frame, 0, by + 0.35, leg + 0.7, W_, 0.7, 1.9 if s != "modern" else 1.6)
    for sx in (-1, 1):
        bx(frame, sx * (W_ / 2 - 0.35), 0, leg + 0.7, 0.7, D_, 1.1)
    for k in range(3):
        x = -W_ / 3 + k * (W_ / 3) - 0.0
        bx(seat, (k - 1) * (W_ - 1.5) / 3, 0.35, leg + 0.7, (W_ - 1.5) / 3 - 0.06, D_ - 0.9, 0.55)
        bx(seat, (k - 1) * (W_ - 1.5) / 3, by + 1.1, leg + 1.2, (W_ - 1.5) / 3 - 0.06, 0.6, 1.4)
    if s == "kids":
        for k, c in enumerate((WM, WH, FB)):
            bx(c, (k - 1) * 1.6, 0.4, leg + 1.3, 0.9, 0.9, 0.5)
    elif s == "rustic":
        bx(AC, -W_ / 2 + 1.3, 0.4, leg + 1.3, 1.0, 0.9, 0.9)
        bx(AC, W_ / 2 - 1.3, 0.4, leg + 1.3, 1.0, 0.9, 0.9)
    else:
        bx(WH, -W_ / 2 + 1.3, 0.4, leg + 1.3, 1.0, 0.9, 0.9)
    if leg > 0.2:
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx(MT if s in ("modern", "leather") else WD, sx * (W_ / 2 - 0.3), sy * (D_ / 2 - 0.3), 0, 0.25, 0.25, leg)


def coffee_table(st):
    s = st["sofa"]
    W_, D_ = 4.6, 3.0  # x lokal = sepanjang dinding (sumbu z ruang) setelah diputar menghadap barat
    top = GL if s == "modern" else WD
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx(MT if s in ("modern", "leather") else WD, sx * (W_ / 2 - 0.2), sy * (D_ / 2 - 0.2), 0, 0.25, 0.25, 1.1)
    bx(top, 0, 0, 1.1, W_, D_, 0.2)
    bx(DK, 0, 0, 0.45, W_ - 0.5, D_ - 0.6, 0.15)
    # hiasan di atas meja
    bx(AC, 0.9, 0.2, 1.3, 1.3, 1.0, 0.1)
    cyl(WH, -0.8, -0.4, 1.3, 0.35, 0.5, 10)
    ball(LF, -0.8, -0.4, 2.0, 0.4, 6)


# ----------------------------------------------------------------- dapur dan ruang makan


def fridge(st):
    W_, D_, H_ = 2.4, 2.2, 6.8
    c = WH
    bx(c, 0, 0, 0.1, W_, D_, H_)
    bx(DK, 0, D_ / 2 + 0.02, 4.2, W_ - 0.1, 0.05, 0.1)
    bx(MT, W_ / 2 - 0.4, D_ / 2 + 0.1, 4.6, 0.12, 0.12, 1.4)
    bx(MT, W_ / 2 - 0.4, D_ / 2 + 0.1, 1.4, 0.12, 0.12, 1.8)
    bx(DK, 0, 0, 0, W_ - 0.2, D_ - 0.2, 0.1)
    if st["kit"] in ("rustic", "kids", "bakery"):
        bx(AC, 0, D_ / 2 + 0.03, 4.4, W_ - 0.2, 0.04, 2.3)


def kitchen_base(st, kind):
    """kind: prep / stove / sink. Lebar 2.2-2.4 (x lokal), kedalaman 2.0, tinggi 3.1."""
    W_ = 2.4 if kind == "sink" else 2.2
    D_ = 2.0
    s = st["kit"]
    body = {"rustic": WD, "modern": WH, "kids": AC, "bakery": WH, "classic": WD}[s]
    topc = {"rustic": WD, "modern": DK, "kids": WH, "bakery": DK, "classic": DK}[s]
    bx(body, 0, 0, 0.0, W_, D_, 2.9)
    bx(DK, 0, D_ / 2 + 0.02, 0.2, W_ - 0.2, 0.05, 0.3)
    bx(topc, 0, 0.05, 2.9, W_ + 0.1, D_ + 0.1, 0.25)
    fy = D_ / 2
    if kind == "stove":
        bx(DK, 0, fy + 0.03, 0.4, W_ - 0.3, 0.06, 1.9)
        bx(GL, 0, fy + 0.07, 0.7, W_ - 0.8, 0.04, 1.2)
        bx(MT, 0, fy + 0.15, 2.3, W_ - 0.6, 0.1, 0.1)
        for sx in (-0.5, 0.5):
            for sy in (-0.4, 0.4):
                cyl(DK, sx, sy, 3.15, 0.38, 0.05, 12)
                cyl(MT, sx, sy, 3.2, 0.2, 0.04, 10)
    else:
        for sx in (-1, 1) if kind == "sink" else (0,):
            bx(DK, sx * (W_ / 4) if kind == "sink" else 0, fy + 0.03, 0.4, (W_ / 2 - 0.2) if kind == "sink" else W_ - 0.3, 0.06, 2.2)
            bx(MT, (sx * (W_ / 4)) if kind == "sink" else 0.4, fy + 0.1, 2.0, 0.5, 0.08, 0.08)
    if kind == "sink":
        bx(MT, 0, 0.1, 3.15, W_ - 0.7, D_ - 0.7, 0.04)
        bx(DK, 0, 0.1, 3.18, W_ - 1.0, D_ - 1.0, 0.04)
        cyl(MT, 0, -D_ / 2 + 0.3, 3.15, 0.1, 0.9, 8)
        bx(MT, 0, -D_ / 2 + 0.6, 4.0, 0.1, 0.65, 0.1)
    if kind == "prep":
        if s == "bakery":
            bx(WM, -0.3, 0.2, 3.15, 1.3, 0.9, 0.5)  # nampan roti
            ball(WM, 0.5, -0.2, 3.35, 0.4, 6)
        else:
            cyl(WH, 0.3, 0.1, 3.15, 0.5, 0.2, 10)
            ball(WM, 0.3, 0.1, 3.4, 0.28, 6)


def uppers(st):
    """Kabinet gantung (7 lebar, kedalaman 1.6) dan cerobong asap di atas kompor."""
    s = st["kit"]
    W_, D_ = 6.8, 1.6
    body = {"rustic": WD, "modern": WH, "kids": AC, "bakery": WH, "classic": WD}[s]
    for k in range(3):
        x0 = -W_ / 2 + k * (W_ / 3)
        w = W_ / 3
        if k == 1:
            # cerobong di atas kompor
            frustum(MT, x0 + w / 2, 0, 0.0, w - 0.1, D_, w - 0.9, 0.9, 2.6)
            continue
        bx(body, x0 + w / 2, 0, 0.0, w - 0.06, D_, 2.6)
        bx(DK, x0 + w / 2, D_ / 2 + 0.02, 0.2, w - 0.4, 0.05, 2.2)
        bx(MT, x0 + w / 2, D_ / 2 + 0.08, 0.35, 0.5, 0.06, 0.07)


def dining_table(st):
    s = st["chair"]
    W_, D_ = 5.6, 3.4
    top = WD
    if s == "bistro":
        top = WH
    for sx in (-1, 1):
        for sy in (-1, 1):
            if s == "kids":
                bx(AC, sx * (W_ / 2 - 0.35), sy * (D_ / 2 - 0.35), 0, 0.4, 0.4, 2.2)
            else:
                bx(MT if s in ("modern", "bistro") else WD, sx * (W_ / 2 - 0.35), sy * (D_ / 2 - 0.35), 0, 0.35, 0.35, 2.2)
    bx(top if s != "kids" else WH, 0, 0, 2.2, W_, D_, 0.25)
    if s in ("rustic", "log", "classic"):
        bx(WD, 0, 0, 1.6, W_ - 0.8, 0.25, 0.5)
    # hiasan: vas bunga + piring
    cyl(WH, 0, 0, 2.45, 0.28, 0.6, 8)
    ball(LF, 0, 0, 3.2, 0.5, 6)
    for sx in (-1.8, 1.8):
        for sy in (-0.9, 0.9):
            cyl(WH, sx, sy, 2.45, 0.38, 0.06, 10)


def chair(st):
    s = st["chair"]
    seat = {"rustic": WD, "modern": DK, "bistro": MT, "kids": AC, "log": WD, "classic": WD}[s]
    bx(seat, 0, 0, 1.45, 1.5, 1.5, 0.22)
    if s in ("modern", "classic"):
        bx(FB, 0, 0, 1.67, 1.3, 1.3, 0.18)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx(MT if s in ("modern", "bistro") else WD, sx * 0.6, sy * 0.6, 0, 0.18, 0.18, 1.45)
    # sandaran di sisi belakang (-y lokal)
    bx(seat, 0, -0.65, 1.67, 1.5, 0.2, 1.7)
    if s == "kids":
        bx(WH, 0, -0.65, 2.7, 0.8, 0.22, 0.5)


# ----------------------------------------------------------------- kamar mandi


def tub(st):
    W_, D_, H_ = 4.8, 2.6, 1.9
    bx(WH, 0, -D_ / 2 + 0.25, 0, W_, 0.5, H_)
    bx(WH, 0, D_ / 2 - 0.25, 0, W_, 0.5, H_)
    for sx in (-1, 1):
        bx(WH, sx * (W_ / 2 - 0.25), 0, 0, 0.5, D_, H_)
    bx(WH, 0, 0, 0, W_ - 0.8, D_ - 0.8, 0.5)
    bx(GL, 0, 0, 0.5, W_ - 0.8, D_ - 0.8, 0.05)
    cyl(MT, -W_ / 2 + 0.7, -D_ / 2 + 0.1, H_, 0.1, 0.9, 8)
    bx(MT, -W_ / 2 + 0.7, -D_ / 2 + 0.45, H_ + 0.8, 0.1, 0.7, 0.1)
    # gagang pancuran dan tirai
    bx(MT, -W_ / 2 + 0.7, -D_ / 2 + 0.1, 4.4, 0.1, 0.1, 3.0)
    bx(MT, -W_ / 2 + 0.7, -D_ / 2 + 0.7, 7.3, 0.1, 1.2, 0.1)
    cyl(MT, -W_ / 2 + 0.7, -D_ / 2 + 1.3, 7.1, 0.38, 0.12, 10)


def toilet(st):
    # lebar (x lokal) 1.5, kedalaman 2.4; tangki di belakang (-y)
    bx(WH, 0, -0.9, 0, 1.4, 0.5, 2.9)
    cyl(WH, 0, 0.1, 0.0, 0.62, 1.7, 12, r2=0.72)
    bx(WH, 0, 0.1, 1.6, 1.3, 1.5, 0.15)
    bx(WH, 0, -0.65, 2.9, 1.5, 0.7, 0.12)
    bx(MT, 0, -0.9, 3.0, 0.3, 0.2, 0.08)


def vanity(st):
    W_, D_ = 2.0, 1.8
    bx(WD, 0, 0, 0, W_, D_, 2.8)
    bx(DK, 0, D_ / 2 + 0.02, 0.3, W_ - 0.3, 0.05, 2.2)
    bx(WH, 0, 0, 2.8, W_ + 0.1, D_ + 0.1, 0.25)
    bx(WH, 0, 0.1, 3.0, 1.3, 1.0, 0.18)
    cyl(MT, 0, -D_ / 2 + 0.25, 3.05, 0.08, 0.7, 8)
    bx(MT, 0, -D_ / 2 + 0.55, 3.6, 0.08, 0.6, 0.08)
    # handuk
    bx(AC, -W_ / 2 + 0.4, -0.4, 3.05, 0.7, 0.6, 0.2)


def mirror(st):
    bx(DK, 0, 0, 0, 1.8, 0.14, 2.6)
    bx(GL, 0, 0.08, 0.15, 1.5, 0.05, 2.3)


def plant():
    cyl(AC, 0, 0, 0, 0.5, 0.8, 8, r2=0.4)
    for a in range(5):
        ball(LF, math.cos(a * 1.3) * 0.4, math.sin(a * 1.3) * 0.4, 1.4 + (a % 3) * 0.3, 0.45, 6)


# ----------------------------------------------------------------- perabot khas tipe (tengah dinding utara)


def extra(st):
    e = st["extra"]
    if e == "bench":
        bx(WD, 0, 0, 2.5, 6.4, 2.6, 0.3)
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx(WD, sx * 2.9, sy * 1.1, 0, 0.4, 0.4, 2.5)
        bx(WD, 0, 0, 1.0, 5.6, 2.0, 0.2)
        for k in range(5):
            cyl(GL, -2.4 + k * 1.2, 0.4, 2.8, 0.3, 0.9, 8)
            cyl(WM, -2.4 + k * 1.2, 0.4, 3.7, 0.3, 0.12, 8)
        bx(WM, 1.5, -0.4, 1.2, 1.4, 1.0, 0.7)
        ball(LF, -2.6, -0.3, 3.4, 0.55, 6)
    elif e == "bar":
        bx(WD, 0, -0.6, 0, 6.4, 1.6, 3.4)
        bx(WD, 0, -0.5, 3.4, 6.8, 2.0, 0.25)
        bx(DK, 0, 0.3, 0.3, 5.8, 0.06, 2.6)
        for k in (-1, 0, 1):
            cyl(WM, k * 2.0, 1.4, 0, 0.1, 2.2, 8)
            cyl(WD, k * 2.0, 1.4, 2.2, 0.55, 0.25, 12)
            cyl(MT, k * 2.0, 1.4, 0.0, 0.4, 0.08, 10)
        for k in range(3):
            cyl(GL, -2.4 + k * 0.7, -0.6, 3.65, 0.22, 0.8, 8)
        ball(LF, 2.4, -0.6, 4.0, 0.5, 6)
    elif e == "bakery":
        bx(WH, 0, 0, 0, 6.6, 2.6, 2.4)
        bx(DK, 0, 1.31, 0.2, 6.0, 0.05, 1.9)
        bx(GL, 0, 0.0, 2.4, 6.4, 2.3, 2.1)
        for z0 in (2.9, 3.6, 4.3):
            bx(WH, 0, 0, z0 - 0.05, 6.2, 2.1, 0.06)
        for k in range(7):
            ball(WM, -2.8 + k * 0.95, 0.2, 3.1, 0.5, 6)
            ball(WM, -2.6 + k * 0.95, -0.3, 3.8, 0.4, 6)
        bx(DK, 0, 0, 4.5, 6.6, 2.6, 0.18)
        bx(DK, 2.4, -0.5, 4.7, 1.0, 0.8, 0.6)
        bx(SCR, 2.4, -0.1, 4.95, 0.7, 0.05, 0.4)
    elif e == "toys":
        bx(AC, -1.8, 0, 0, 2.8, 1.6, 1.6)
        bx(WH, -1.8, 0, 1.6, 3.0, 1.8, 0.2)
        # meja main + dua bangku
        cyl(WD, 1.6, 0, 0, 0.12, 1.5, 8)
        bx(WM, 1.6, 0, 1.5, 2.6, 2.0, 0.2)
        for sx in (-1, 1):
            cyl(AC, 1.6 + sx * 1.6, 0.2, 0, 0.45, 1.0, 10)
        for k, c in enumerate((AC, FB, WM, LF)):
            bx(c, 1.0 + k * 0.5, 0, 1.7, 0.45, 0.45, 0.45)
        ball(AC, -1.8, 0.5, 2.2, 0.5, 6)
        ball(WM, -1.0, -0.4, 2.0, 0.35, 6)
    elif e == "desk":
        bx(WD, 0, 0, 2.4, 5.4, 2.2, 0.25)
        bx(DK, -2.4, 0, 0, 0.5, 2.0, 2.4)
        bx(DK, 2.0, 0, 0, 1.2, 2.0, 2.4)
        for k in range(3):
            bx(MT, 2.0, 1.05, 0.5 + k * 0.7, 0.5, 0.06, 0.08)
        bx(DK, 0, -0.5, 2.65, 1.8, 0.9, 0.06)
        bx(DK, 0, -0.7, 2.7, 0.2, 0.2, 0.6)
        bx(DK, 0, -0.75, 3.2, 2.6, 0.12, 1.5)
        bx(SCR, 0, -0.67, 3.3, 2.4, 0.04, 1.3)
        bx(DK, 0, 0.3, 2.65, 1.8, 0.6, 0.06)
        bx(AC, -1.8, 0.4, 2.65, 0.7, 0.9, 0.12)
        # kursi kantor
        cyl(MT, 0, 2.0, 0, 0.1, 1.2, 8)
        bx(DK, 0, 2.0, 1.2, 1.6, 1.6, 0.3)
        bx(DK, 0, 2.7, 1.5, 1.5, 0.3, 1.8)
        for k in range(5):
            bx(MT, math.cos(k * 1.26) * 0.6, 2.0 + math.sin(k * 1.26) * 0.6, 0.05, 0.4, 0.15, 0.1)
    elif e == "stumps":
        cyl(WD, 0, 0, 0, 1.7, 2.5, 12)
        cyl(WD, 0, 0, 2.5, 2.0, 0.3, 12)
        cyl(AC, 0, 0, 2.8, 0.4, 0.5, 8)
        ball(LF, 0, 0, 3.6, 0.55, 6)
        for k in range(3):
            a = 2.3 + k * 1.6
            cyl(WD, math.cos(a) * 2.9, math.sin(a) * 1.4, 0, 0.55, 1.5, 8)
    elif e == "reading":
        bx(WD, 0, 0.2, 2.5, 5.0, 2.4, 0.25)
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx(WD, sx * 2.3, 0.2 + sy * 1.0, 0, 0.35, 0.35, 2.5)
        for k, c in enumerate((AC, WH, WM, DK)):
            bx(c, -1.6 + k * 0.5, 0.2, 2.75, 1.4 - k * 0.2, 1.0, 0.18 + 0.05 * k)
        cyl(MT, 1.6, -0.4, 2.75, 0.3, 0.1, 8)
        cyl(MT, 1.6, -0.4, 2.85, 0.07, 1.4, 6)
        cyl(WM, 1.6, -0.4, 4.0, 0.55, 0.7, 10, r2=0.35)
        for sx in (-1, 1):
            bx(AC, sx * 2.3, 2.2, 0.35, 1.8, 1.8, 0.7)
            bx(AC, sx * 2.3, 2.9, 0.9, 1.8, 0.6, 1.9)
            for sy in (-1, 1):
                for sz in (-1, 1):
                    bx(WD, sx * 2.3 + sz * 0.7, 2.2 + sy * 0.7, 0, 0.18, 0.18, 0.35)


# ----------------------------------------------------------------- penyusunan


def isi(key):
    st = STY[key]
    new_scene("isi_" + key)
    for o in list(bpy.data.objects):
        if o.name.startswith("Isi"):
            bpy.data.objects.remove(o, do_unlink=True)
    # kamar tidur
    item(bed, -9.8, -5.0, "E", st)
    item(nightstand, -12.0, -8.7, "E", st)
    item(nightstand, -12.0, -1.3, "E", st)
    item(wardrobe, -8.0, -9.9, "S", st)
    # ruang tamu
    item(tvunit, -12.1, 4.5, "E", st)
    item(sofa, -5.2, 4.6, "W", st)
    item(coffee_table, -8.9, 4.6, "W", st)
    # dapur
    item(fridge, 11.9, 1.6, "W", st)
    item(kitchen_base, 12.0, 3.9, "W", st, "prep")
    item(kitchen_base, 12.0, 6.1, "W", st, "stove")
    item(kitchen_base, 12.0, 8.4, "W", st, "sink")
    m0 = mark()
    uppers(st)
    for v in fresh(m0):
        v.co.z += 5.8
    put(m0, 12.2, 6.2, "W")
    # ruang makan
    item(dining_table, 6.0, 4.6, "N", st)
    for xr, zr, f in ((4.6, 2.0, "S"), (7.4, 2.0, "S"), (4.6, 7.2, "N"), (7.4, 7.2, "N")):
        item(chair, xr, zr, f, st)
    # kamar mandi
    item(tub, 10.6, -9.7, "S", st)
    item(toilet, 11.8, -6.0, "W", st)
    item(vanity, 12.0, -3.9, "W", st)
    m0 = mark()
    mirror(st)
    for v in fresh(m0):
        v.co.z += 4.5
    put(m0, 12.85, -3.9, "W")
    # khas tipe + tanaman
    item(extra, 0.0, -9.2, "S", st)
    for xr, zr in ((-12.0, 9.6), (-12.3, 0.6), (5.0, -3.0)):
        item(lambda: plant(), xr, zr, "N")
    bx("IsiRef", 0, 0, 0, 0.2, 0.2, 0.2)


def bangun_isi(key, out_dir=None):
    for o in list(bpy.data.objects):
        if o.name.startswith("Isi"):
            bpy.data.objects.remove(o, do_unlink=True)
    isi(key)
    for b in BM.values():
        for v in b.verts:
            v.co.x = -v.co.x
            v.co.y = -v.co.y
    if out_dir is None:
        return {}
    d = out_dir.rstrip("/\\")
    return export(d + "/isi_" + key + ".fbx", d + "/isi_" + key + ".blend")


def bangun_isi_semua(out_dir):
    return {k: bangun_isi(k, out_dir) for k in STY}
