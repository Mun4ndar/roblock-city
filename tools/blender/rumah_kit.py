# Kit rumah modular ROBLOCK CITY (Blender 3.6, lewat Blender MCP):
#   exec(open(r"<repo>/tools/blender/helpers.py").read()); exec(open(r"<repo>/tools/blender/rumah_kit.py").read())
#   lalu  bangun_semua(OUT_DIR)   atau   bangun("m", OUT_DIR)
#
# Konvensi (sama dengan rumah_c..h di ServerStorage.AsetRumah):
#   1 unit = 1 stud; tengah rumah di (0,0), tanah z=0, DEPAN = +Y (jadi -Z di Roblox), tengah-pintu x = DX.
#   Kisi kit 7,5 stud: lebar rumah 3 modul (22,5), kedalaman 2 modul (15), tinggi lantai 9 stud.
#   Tiap bahan = satu objek (satu MeshPart): ShellWall (dicat pemain), ShellRoof (dicat), ShellDoor (dicat),
#   ShellTrim, ShellGlass, ShellStone, ShellWood, ShellAccent, ShellBrick, ShellLeaf, + ShellRef (titik acuan).
#   Koordinat dirancang di ruang rancangan (pintu di x=-3, depan +Y); sebelum ekspor X dan Y dibalik
#   (putar 180 derajat sekitar Z) karena hasil impor Roblox: x -> -x, y -> +z (MIRROR = True).
#   Terukur: pintu hasil insert ada di x=-3, z=-8 relatif ShellRef, sama seperti rumah_c..h.
import math

MIRROR = True
W, D = 22.5, 15.0
HX, HY = W / 2, D / 2
F = 0.8  # tinggi alas
DX = -3.0  # tengah pintu
S1 = 9.0  # tinggi dinding rumah satu lantai (dari atas alas)
S2 = 17.0  # dua lantai
# Varian "Lantai Dua" (upgrade rumah tingkat 4) untuk tipe satu lantai i, j, k, l: dinding dan atap naik L2 stud,
# bagian lantai dasar (serambi, kanopi, papan nama) tetap di tempatnya, jendela lantai atas + lis antar lantai ditambah.
# Diatur oleh bangun(key + "2"); jangan ubah langsung.
L2 = 0.0
LIFT = 8.0


def bx(m, cx, cy, z0, sx, sy, sz):
    box(m, cx, cy, z0, sx, sy, sz)


def prism(m, pts, a0, a1, axis):
    """Prisma dari poligon 2D (p, q) yang ditarik dari a0 ke a1 sepanjang `axis`.
    axis x: (p,q)=(y,z); axis y: (p,q)=(x,z); axis z: (p,q)=(x,y)."""
    b = bm(m)

    def v(p, q, a):
        if axis == "x":
            return b.verts.new((a, p, q))
        if axis == "y":
            return b.verts.new((p, a, q))
        return b.verts.new((p, q, a))

    lo = [v(p, q, a0) for p, q in pts]
    hi = [v(p, q, a1) for p, q in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new([lo[i], lo[j], hi[j], hi[i]])
    b.faces.new(list(reversed(lo)))
    b.faces.new(hi)


def frustum(m, cx, cy, z0, w, d, w2, d2, h):
    b = bm(m)
    lo = [b.verts.new((cx + sx * w / 2, cy + sy * d / 2, z0)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    hi = [b.verts.new((cx + sx * w2 / 2, cy + sy * d2 / 2, z0 + h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4
        b.faces.new([lo[i], lo[j], hi[j], hi[i]])
    b.faces.new(list(reversed(lo)))
    b.faces.new(hi)


def fbox(m, face, wp, u, z0, su, sz, n0, sn):
    """Kotak menempel di dinding: face f/b/r/l (depan +Y, belakang -Y, kanan +X, kiri -X); wp = jarak
    bidang dinding dari tengah; u = posisi sepanjang dinding (x untuk depan/belakang, y untuk sisi)."""
    nc = wp + n0 + sn / 2
    if face == "f":
        box(m, u, nc, z0, su, sn, sz)
    elif face == "b":
        box(m, u, -nc, z0, su, sn, sz)
    elif face == "r":
        box(m, nc, u, z0, sn, su, sz)
    else:
        box(m, -nc, u, z0, sn, su, sz)


def wp_of(face):
    return HY if face in ("f", "b") else HX


def win(face, u, z0, w, h, fr=0.42, sill=True, cross=True, trim="ShellTrim", wp=None):
    wp = wp_of(face) if wp is None else wp
    fbox("ShellGlass", face, wp, u, z0, w, h, 0.0, 0.18)
    fbox(trim, face, wp, u, z0 - fr, w + 2 * fr, fr, 0.0, 0.5)
    fbox(trim, face, wp, u, z0 + h, w + 2 * fr, fr, 0.0, 0.5)
    fbox(trim, face, wp, u - w / 2 - fr / 2, z0, fr, h, 0.0, 0.5)
    fbox(trim, face, wp, u + w / 2 + fr / 2, z0, fr, h, 0.0, 0.5)
    if cross:
        fbox(trim, face, wp, u, z0, 0.2, h, 0.0, 0.3)
        if h > 3.2:
            fbox(trim, face, wp, u, z0 + h / 2 - 0.1, w, 0.2, 0.0, 0.3)
    if sill:
        fbox(trim, face, wp, u, z0 - fr - 0.3, w + 2 * fr + 0.9, 0.3, 0.0, 0.95)


def shutters(face, u, z0, w, h, mat="ShellAccent", wp=None):
    wp = wp_of(face) if wp is None else wp
    sw = max(1.0, w / 2.4)
    for s in (-1, 1):
        fbox(mat, face, wp, u + s * (w / 2 + 0.42 + sw / 2 + 0.05), z0, sw, h, 0.0, 0.3)
        for k in range(1, 4):  # sirip daun jendela
            fbox(mat, face, wp, u + s * (w / 2 + 0.42 + sw / 2 + 0.05), z0 + h * k / 4, sw * 0.9, 0.12, 0.3, 0.25)


def door(u=DX, w=3.6, h=7.0, face="f", frame="ShellTrim", z0=F, wp=None):
    wp = wp_of(face) if wp is None else wp
    fbox("ShellDoor", face, wp, u, z0, w, h, 0.0, 0.42)
    fbox(frame, face, wp, u, z0 + h, w + 1.2, 0.6, 0.0, 0.7)
    fbox(frame, face, wp, u - w / 2 - 0.3, z0, 0.6, h, 0.0, 0.7)
    fbox(frame, face, wp, u + w / 2 + 0.3, z0, 0.6, h, 0.0, 0.7)
    # kaca kecil di daun pintu + gagang
    fbox("ShellGlass", face, wp, u, z0 + h * 0.58, w * 0.55, h * 0.28, 0.35, 0.12)
    fbox(frame, face, wp, u + w * 0.34, z0 + h * 0.42, 0.28, 0.28, 0.4, 0.3)


def gable(mroof, mfill, x0, x1, zwall, rise, hd, th, fx0=None, fx1=None, hyw=HY):
    """Atap pelana punggung sepanjang X: hd = setengah lebar atap termasuk teritis."""
    zb = zwall + th - rise * (1 - hyw / hd)
    pts = [(-hd, zb), (0, zb + rise), (hd, zb), (hd, zb - th), (0, zb + rise - th), (-hd, zb - th)]
    prism(mroof, pts, x0, x1, "x")
    fx0 = x0 + 1.2 if fx0 is None else fx0
    fx1 = x1 - 1.2 if fx1 is None else fx1
    prism(mfill, [(-hyw, zwall), (hyw, zwall), (0, zb + rise - th - 0.04)], fx0, fx1, "x")
    return zb


def shed(m, x0, x1, ylow, yhigh, zlow, zhigh, th):
    prism(m, [(ylow, zlow), (yhigh, zhigh), (yhigh, zhigh - th), (ylow, zlow - th)], x0, x1, "x")


def post(m, cx, cy, z0, h, s=0.7):
    bx(m, cx, cy, z0, s, s, h)


def steps(m, u, face_y, n=2, w=5.0, rise=0.4, run=1.0):
    for i in range(n):
        bx(m, u, face_y + run * (n - 1 - i) + run / 2, 0, w, run, rise * (i + 1) + 0.2)


def belt(z, th=0.5, out=0.4):
    """Lis antar lantai keliling rumah (hanya varian Lantai Dua)."""
    for face in ("f", "b"):
        fbox("ShellTrim", face, HY, 0, z, W + 2 * out, th, 0.0, out)
    for face in ("l", "r"):
        fbox("ShellTrim", face, HX, 0, z, D, th, 0.0, out)


def base_slab(extra=0.6):
    bx("ShellStone", 0, 0, 0, W + extra * 2, D + extra * 2, F)


def ref():
    bx("ShellRef", 0, 0, 0, 0.2, 0.2, 0.2)


# ----------------------------------------------------------------- tipe rumah


def rumah_i():
    """Rumah Desa: kayu, atap pelana, serambi bertiang, cerobong batu."""
    base_slab(0.6)
    bx("ShellWall", 0, 0, F, W, D, S1 + L2)
    top = F + S1 + L2
    gtop = F + S1
    gable("ShellRoof", "ShellWall", -HX - 1.5, HX + 1.5, top, 5.6, HY + 1.8, 0.7, -HX - 0.35, HX + 0.35)
    # cerobong
    bx("ShellStone", 7.6, -2.6, top - 2.5, 2.8, 2.8, 11.0)
    bx("ShellTrim", 7.6, -2.6, top + 8.3, 3.4, 3.4, 0.5)
    # serambi
    px0, px1, py = -10.4, 4.4, 4.2
    bx("ShellWood", (px0 + px1) / 2, HY + py / 2, F, px1 - px0, py, 0.4)
    for x in (-9.9, -6.6, 0.6, 3.9):
        post("ShellWood", x, HY + py - 0.5, F + 0.4, 7.3)
    bx("ShellWood", (px0 + px1) / 2, HY + py - 0.5, F + 7.6, px1 - px0, 0.9, 0.8)
    shed("ShellRoof", px0 - 0.4, px1 + 0.4, HY - 0.1, HY + py + 0.6, gtop - 0.9, F + 7.2, 0.55)
    for x0, x1 in ((-9.9, -6.6), (0.6, 3.9)):
        bx("ShellWood", (x0 + x1) / 2, HY + py - 0.5, F + 1.9, x1 - x0, 0.25, 0.25)
        bx("ShellWood", (x0 + x1) / 2, HY + py - 0.5, F + 3.4, x1 - x0, 0.25, 0.25)
    bx("ShellStone", DX, HY + py + 0.5, 0, 5.0, 1.0, 0.7)
    bx("ShellStone", DX, HY + py + 1.4, 0, 5.0, 0.9, 0.4)
    door()
    for u in (-8.2, 6.4):
        win("f", u, 3.7, 3.4 if u < 0 else 4.0, 4.2)
        shutters("f", u, 3.7, 3.4 if u < 0 else 4.0, 4.2)
    for u in (-5.0, 5.0):
        win("b", u, 3.7, 3.6, 4.2)
    for u in (-3.0, 3.0):
        win("r", u, 3.7, 3.2, 4.2)
        win("l", u, 3.7, 3.2, 4.2)
    if L2:
        belt(gtop - 0.2)
        for u in (-8.2, DX + 1.4, 6.4):
            win("f", u, 3.7 + L2, 3.4, 4.2)
            shutters("f", u, 3.7 + L2, 3.4, 4.2)
        for u in (-5.0, 5.0):
            win("b", u, 3.7 + L2, 3.6, 4.2)
        for u in (-3.0, 3.0):
            win("r", u, 3.7 + L2, 3.2, 4.2)
            win("l", u, 3.7 + L2, 3.2, 4.2)


def rumah_j():
    """Vila Pantai: modern, atap miring satu arah, kaca besar, dek kayu dan pergola."""
    base_slab(0.5)
    bx("ShellWall", 0, 0, F, W, D, S1 + 1.0 + L2)
    top = F + S1 + 1.0 + L2
    # atap miring satu arah, tinggi di depan
    shed("ShellRoof", -HX - 1.8, HX + 1.8, -HY - 1.6, HY + 3.0, top + 0.6, top + 4.2, 0.8)
    # dinding penutup miring di sisi
    prism("ShellWall", [(-HY, top), (HY, top), (HY, top + 3.35), (-HY, top + 0.9)], -HX - 0.3, HX + 0.3, "x")
    # kaca besar depan
    fbox("ShellGlass", "f", HY, 5.6, F + 0.6, 9.0, 7.4, 0.0, 0.18)
    for u in (1.1, 5.6, 10.1):
        fbox("ShellTrim", "f", HY, u, F + 0.4, 0.35, 7.8, 0.0, 0.5)
    fbox("ShellTrim", "f", HY, 5.6, F + 8.0, 9.9, 0.45, 0.0, 0.5)
    fbox("ShellTrim", "f", HY, 5.6, F + 4.2, 9.0, 0.22, 0.0, 0.35)
    door()
    win("f", -9.0, 4.3, 3.2, 4.0, cross=False)
    for u in (-4.5, 4.5):
        win("b", u, 4.2, 5.0, 4.2, cross=False)
    for u in (-3.0, 3.0):
        win("l", u, 4.2, 3.0, 4.2, cross=False)
        win("r", u, 4.2, 3.0, 4.2, cross=False)
    if L2:
        belt(F + S1 + 0.4)
        # lantai atas: jendela pita lebar di depan, kaca biasa di sisi lain
        fbox("ShellGlass", "f", HY, 1.5, F + S1 + 2.2, 15.0, 4.8, 0.0, 0.18)
        for u in (-6.0, -1.0, 4.0, 9.0):
            fbox("ShellTrim", "f", HY, u, F + S1 + 2.0, 0.35, 5.2, 0.0, 0.5)
        fbox("ShellTrim", "f", HY, 1.5, F + S1 + 7.0, 15.8, 0.45, 0.0, 0.5)
        fbox("ShellTrim", "f", HY, 1.5, F + S1 + 1.75, 15.8, 0.45, 0.0, 0.9)
        for u in (-4.5, 4.5):
            win("b", u, 4.2 + L2, 5.0, 4.2, cross=False)
        for u in (-3.0, 3.0):
            win("l", u, 4.2 + L2, 3.0, 4.2, cross=False)
            win("r", u, 4.2 + L2, 3.0, 4.2, cross=False)
    # dek kayu depan + tangga
    bx("ShellWood", 0, HY + 2.6, F, W + 4.0, 5.2, 0.35)
    for i in range(12):
        bx("ShellTrim", -HX - 1.7 + 1.1 + i * 2.0, HY + 2.6, F + 0.33, 0.06, 5.2, 0.05)
    steps("ShellWood", DX, HY + 5.2, n=2, w=5.0, rise=0.35)
    # pergola kayu di kanan
    for x in (3.6, 9.6):
        post("ShellWood", x, HY + 4.4, F + 0.35, 7.0, 0.6)
    for i in range(7):
        bx("ShellWood", 6.6, HY + 0.4 + i * 0.75, F + 7.35, 7.4, 0.28, 0.45)
    bx("ShellWood", 6.6, HY + 4.4, F + 6.75, 7.4, 0.5, 0.55)
    # pagar kaca pendek di tepi dek
    bx("ShellGlass", HX + 1.7, HY + 2.6, F + 0.35, 0.12, 5.2, 2.2)
    bx("ShellGlass", -HX - 1.7, HY + 2.6, F + 0.35, 0.12, 5.2, 2.2)


def rumah_k():
    """Toko Roti: ramah anak. Kanopi bergaris, jendela etalase, papan nama, roti di ambang jendela."""
    base_slab(0.5)
    bx("ShellWall", 0, 0, F, W, D, S1 + 1.0 + L2)
    top = F + S1 + 1.0 + L2
    gtop = F + S1 + 1.0
    # tepi atap datar (parapet) + atap pelana rendah di tengah
    for s in (-1, 1):
        bx("ShellTrim", 0, s * (HY + 0.25), top, W + 1.0, 0.5, 1.6)
    for s in (-1, 1):
        bx("ShellTrim", s * (HX + 0.25), 0, top, 0.5, D + 1.0, 1.6)
    bx("ShellRoof", 0, 0, top - 0.1, W - 0.4, D - 0.4, 0.4)
    # papan nama di atas kanopi
    bx("ShellWood", 0, HY + 0.3, gtop + 0.2, 13.0, 0.6, 3.6)
    bx("ShellAccent", 0, HY + 0.75, gtop + 0.45, 12.2, 0.3, 3.1)
    # tulisan ROTI sederhana dari balok krem di papan
    for i, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        bx("ShellTrim", x, HY + 1.05, gtop + 1.0, 1.9, 0.12, 2.0)
    # cerobong
    bx("ShellStone", 7.6, -3.0, top, 2.6, 2.6, 5.0)
    bx("ShellTrim", 7.6, -3.0, top + 5.0, 3.2, 3.2, 0.5)
    door(w=3.8, h=7.0)
    # etalase besar kiri-kanan pintu
    fbox("ShellGlass", "f", HY, -8.2, F + 2.6, 4.6, 4.4, 0.0, 0.18)
    fbox("ShellGlass", "f", HY, 5.2, F + 2.6, 8.4, 4.4, 0.0, 0.18)
    for x0, w in ((-8.2, 4.6), (5.2, 8.4)):
        fbox("ShellTrim", "f", HY, x0, F + 2.2, w + 0.9, 0.4, 0.0, 0.9)
        fbox("ShellTrim", "f", HY, x0, F + 7.0, w + 0.9, 0.4, 0.0, 0.6)
        fbox("ShellTrim", "f", HY, x0 - w / 2 - 0.2, F + 2.2, 0.4, 5.2, 0.0, 0.6)
        fbox("ShellTrim", "f", HY, x0 + w / 2 + 0.2, F + 2.2, 0.4, 5.2, 0.0, 0.6)
    fbox("ShellTrim", "f", HY, 5.2, F + 2.6, 0.25, 4.4, 0.0, 0.35)
    # roti di ambang etalase
    for x in (3.2, 5.2, 7.2):
        dome("ShellWood", x, HY + 0.5, F + 2.6 + 0.4, 0.8, 0.55, seg=10)
    dome("ShellWood", -8.2, HY + 0.5, F + 2.6 + 0.4, 0.9, 0.6, seg=10)
    # kanopi bergaris miring
    zl, zh = F + 7.6, F + 9.1
    stripe = 1.5
    n = int(W / stripe)
    for i in range(n):
        m = "ShellAccent" if i % 2 == 0 else "ShellTrim"
        x0 = -HX + i * stripe
        prism(m, [(HY + 0.1, zh), (HY + 4.0, zl), (HY + 4.0, zl - 0.35), (HY + 0.1, zh - 0.35)], x0, x0 + stripe, "x")
    bx("ShellAccent", 0, HY + 4.0, zl - 1.0, W, 0.2, 1.0)
    for i in range(n):
        if i % 2 == 0:
            bx("ShellTrim", -HX + i * stripe + stripe / 2, HY + 4.0, zl - 1.0, stripe, 0.22, 1.0)
    # tiang kanopi
    for x in (-HX + 0.4, HX - 0.4):
        post("ShellTrim", x, HY + 3.7, F, 6.6, 0.5)
    for u in (-5.0, 5.0):
        win("b", u, 4.2, 4.0, 4.0)
    for u in (-3.0, 3.0):
        win("r", u, 4.2, 3.0, 4.0)
        win("l", u, 4.2, 3.0, 4.0)
    if L2:
        belt(gtop - 0.3)
        # papan nama tetap di atas kanopi; jendela lantai atas di kiri-kanannya
        for u in (-9.0, 9.0):
            win("f", u, gtop + 1.6, 2.6, 4.2)
            shutters("f", u, gtop + 1.6, 2.6, 4.2)
        for u in (-5.0, 5.0):
            win("b", u, 4.2 + L2, 4.0, 4.0)
        for u in (-3.0, 3.0):
            win("r", u, 4.2 + L2, 3.0, 4.0)
            win("l", u, 4.2 + L2, 3.0, 4.0)
    # pot bunga
    for x in (-HX + 2.6, HX - 2.6):
        cyl("ShellAccent", x, HY + 2.2, F, 0.8, 1.3, seg=10)
        ball("ShellLeaf", x, HY + 2.2, F + 1.9, 0.9, seg=8)


def rumah_l():
    """Rumah Main: ramah anak. Menara pojok beratap kerucut, perosotan, jendela besar berwarna."""
    base_slab(0.6)
    bx("ShellWall", 0, 0, F, W, D, S1 + L2)
    top = F + S1 + L2
    gable("ShellRoof", "ShellWall", -HX - 1.4, HX + 1.4, top, 5.0, HY + 1.6, 0.7, -HX - 0.3, HX + 0.3)
    # menara pojok kiri depan
    tx, ty, tw = -HX + 1.0, HY - 0.2, 6.4
    bx("ShellAccent", tx, ty, F, tw, tw, S1 + 5.0 + L2)
    frustum("ShellRoof", tx, ty, F + S1 + 5.0 + L2, tw + 1.4, tw + 1.4, 0.3, 0.3, 5.6)
    bx("ShellTrim", tx, ty, F + S1 + 5.0 + L2 - 0.3, tw + 0.8, tw + 0.8, 0.4)
    win("f", tx, F + S1 + 0.8 + L2, 2.6, 3.2, wp=ty + tw / 2, trim="ShellTrim")
    win("l", ty, F + S1 + 0.8 + L2, 2.6, 3.2, wp=-tx + tw / 2 if False else abs(tx) + tw / 2)
    win("f", tx, 3.2, 2.6, 3.0, wp=ty + tw / 2)
    if L2:
        win("f", tx, 3.2 + L2, 2.6, 3.0, wp=ty + tw / 2)
    # bendera di puncak
    cyl("ShellTrim", tx, ty, F + S1 + 10.4 + L2, 0.12, 3.0, seg=8)
    bx("ShellAccent", tx + 0.9, ty, F + S1 + 12.2 + L2, 1.6, 0.1, 1.0)
    door()
    win("f", 4.0, 3.5, 3.0, 4.4, trim="ShellAccent")
    win("f", 9.0, 3.5, 3.0, 4.4, trim="ShellAccent")
    for u in (-5.0, 5.0):
        win("b", u, 3.6, 3.6, 4.2, trim="ShellAccent")
    win("r", 0.0, 3.6, 3.6, 4.2, trim="ShellAccent")
    win("l", -3.0, 3.6, 3.0, 4.2, trim="ShellAccent")
    if L2:
        belt(F + S1 - 0.2)
        for u in (-1.0, 4.0, 9.0):
            win("f", u, 3.5 + L2, 3.0, 4.0, trim="ShellAccent")
        for u in (-5.0, 5.0):
            win("b", u, 3.6 + L2, 3.6, 4.2, trim="ShellAccent")
        win("r", 0.0, 3.6 + L2, 3.6, 4.2, trim="ShellAccent")
        win("l", 0.0, 3.6 + L2, 3.0, 4.2, trim="ShellAccent")
    # lantai teras dan tangga pelangi kecil
    bx("ShellWood", DX + 3.2, HY + 1.6, F, 11.0, 3.2, 0.35)
    steps("ShellStone", DX, HY + 3.2, n=2, w=4.2)
    # perosotan di sisi kanan: panggung + papan miring
    bx("ShellWood", HX + 2.2, 0.0, F, 3.6, 4.6, 3.4)
    for sx in (-1.6, 1.6):
        post("ShellWood", HX + 2.2 + sx, -2.0, F + 3.4, 2.2, 0.35)
        post("ShellWood", HX + 2.2 + sx, 2.0, F + 3.4, 2.2, 0.35)
    bx("ShellAccent", HX + 2.2, 0, F + 5.4, 3.9, 4.9, 0.25)
    prism("ShellAccent", [(2.3, F + 3.6), (9.6, F + 0.4), (9.6, F + 0.05), (2.3, F + 3.25)], HX + 1.0, HX + 3.4, "x")
    prism("ShellTrim", [(2.3, F + 4.1), (9.6, F + 0.9), (9.6, F + 0.4), (2.3, F + 3.6)], HX + 0.9, HX + 1.15, "x")
    prism("ShellTrim", [(2.3, F + 4.1), (9.6, F + 0.9), (9.6, F + 0.4), (2.3, F + 3.6)], HX + 3.25, HX + 3.5, "x")
    for k in range(5):
        bx("ShellWood", HX + 0.4, -3.4 - k * 0.0, F + 0.6 + k * 0.7, 0.9, 0.35, 0.18)
    ball("ShellLeaf", -HX - 1.6, -3.0, F + 1.2, 1.4, seg=8)
    ball("ShellLeaf", -HX - 1.2, -5.4, F + 1.0, 1.1, seg=8)


def rumah_m():
    """Townhouse Bata: dua lantai, dinding bata, pucuk bertingkat, jendela tinggi, stoop dan pagar besi."""
    base_slab(0.5)
    bx("ShellBrick", 0, 0, F, W, D, S2)
    top = F + S2
    # lis lantai dasar & lantai dua
    for z in (F + 8.6,):
        for face in ("f", "b"):
            fbox("ShellStone", face, HY, 0, z, W + 0.8, 0.6, 0.0, 0.5)
    # pucuk bertingkat di muka depan
    steps_x = [(-HX, -5.6, 1.2), (-5.6, -2.4, 2.4), (-2.4, 2.4, 3.6), (2.4, 5.6, 2.4), (5.6, HX, 1.2)]
    for x0, x1, h in steps_x:
        bx("ShellBrick", (x0 + x1) / 2, HY - 0.5, top, x1 - x0, 1.0, h)
        bx("ShellStone", (x0 + x1) / 2, HY - 0.5, top + h, x1 - x0 + 0.2, 1.3, 0.35)
    bx("ShellStone", 0, HY - 0.5, top + 3.9, 1.4, 1.0, 0.3)
    bx("ShellRoof", 0, -0.3, top, W - 0.2, D - 1.2, 0.6)
    for s in (-1, 1):
        bx("ShellBrick", s * (HX - 0.3), 0, top, 0.6, D, 1.2)
    bx("ShellBrick", 0, -HY + 0.3, top, W, 0.6, 1.2)
    # stoop + pintu berbingkai batu
    bx("ShellStone", DX, HY + 1.6, 0, 6.2, 3.2, 0.9)
    steps("ShellStone", DX, HY + 3.2, n=3, w=4.2, rise=0.3)
    door(w=3.6, h=7.2, z0=F + 0.1, frame="ShellStone")
    fbox("ShellStone", "f", HY, DX, F + 7.9, 5.4, 0.9, 0.0, 0.9)
    # pagar besi di stoop
    for k in range(10):
        bx("ShellAccent", DX - 3.0 + k * 0.67, HY + 3.0, F + 0.1, 0.12, 0.12, 2.4)
    bx("ShellAccent", DX, HY + 3.0, F + 2.4, 6.2, 0.18, 0.18)
    # jendela tinggi
    for u in (-8.2, 3.6, 8.4):
        win("f", u, 3.4, 3.0, 5.0, trim="ShellStone")
    for u in (-8.0, -3.0, 3.0, 8.0):
        win("f", u, F + 11.0, 3.0, 5.0, trim="ShellStone")
    win("f", DX, F + 11.0, 3.0, 5.0, trim="ShellStone")
    # jendela teluk kecil di lantai dasar kiri? (bay) -> pot di bawah jendela
    for u in (-8.2, 8.4):
        bx("ShellStone", u, HY + 0.7, F + 1.0, 3.8, 1.2, 0.5)
        ball("ShellLeaf", u, HY + 0.7, F + 1.8, 0.7, seg=8)
    for u in (-5.0, 5.0):
        win("b", u, 3.4, 3.6, 4.6)
        win("b", u, F + 11.0, 3.6, 4.6)
    for u in (-3.0, 3.0):
        win("r", u, 3.4, 3.0, 4.6)
        win("l", u, 3.4, 3.0, 4.6)
        win("r", u, F + 11.0, 3.0, 4.6)
        win("l", u, F + 11.0, 3.0, 4.6)
    # lampu dinding
    for s in (-1, 1):
        fbox("ShellAccent", "f", HY, DX + s * 3.6, F + 6.2, 0.5, 0.8, 0.0, 0.5)


def rumah_n():
    """Rumah Pohon: kabin kayu dua tingkat di batang pohon besar, dek keliling, tangga, tajuk daun."""
    base_slab(0.5)
    bx("ShellWall", 0, 0, F, W - 1.0, D - 1.0, 8.4)
    top = F + 8.4
    gable("ShellRoof", "ShellWall", -HX - 0.6, HX + 0.6, top, 4.4, HY + 1.2, 0.6, -HX + 0.5, HX - 0.5, hyw=HY - 0.5)
    # kabin atas: lebih kecil, di atas atap datar bagian belakang
    bx("ShellWood", 0, -2.0, top + 3.6, W - 4.0, D - 6.0, 0.5)  # lantai dek atas
    bx("ShellWall", -1.0, -3.0, top + 4.1, 13.0, 8.0, 5.6)
    ztop = top + 4.1 + 5.6
    gable("ShellRoof", "ShellWall", -8.2, 6.2, ztop, 3.6, 5.8, 0.55, -7.7, 5.7, hyw=4.0) if False else None
    shed("ShellRoof", -8.6, 6.8, -8.2, 2.6, ztop + 0.5, ztop + 2.8, 0.6)
    # batang pohon besar di belakang kanan
    cyl("ShellWood", 7.0, -9.4, 0, 2.6, 24.0, seg=14, r2=2.1)
    cyl("ShellWood", 7.0, -9.4, 0, 3.6, 2.2, seg=14, r2=2.6)
    for (cx, cy, cz, r) in ((7.0, -9.4, 27.0, 7.4), (1.8, -8.0, 24.8, 5.4), (12.0, -6.5, 24.0, 5.2),
                            (4.0, -12.6, 22.5, 4.6), (9.6, -12.4, 25.2, 4.8), (7.4, -5.2, 27.4, 4.4)):
        ball("ShellLeaf", cx, cy, cz, r, seg=10)
    # dek keliling kabin atas + pagar
    bx("ShellWood", -1.0, 2.0, top + 3.6, 15.0, 4.0, 0.5)
    for x in (-8.3, 6.3):
        post("ShellWood", x, 3.8, top + 4.1, 2.2, 0.45)
    bx("ShellWood", -1.0, 3.9, top + 6.0, 14.6, 0.3, 0.3)
    bx("ShellWood", -1.0, 3.9, top + 4.9, 14.6, 0.25, 0.25)
    for k in range(9):
        post("ShellWood", -8.0 + k * 1.75, 3.9, top + 4.1, 1.9, 0.22)
    # tiang penopang dek atas
    for x in (-8.0, 6.0):
        post("ShellWood", x, 3.6, F, top - F + 3.6, 0.8)
    # tangga tali/kayu ke dek atas
    for k in range(10):
        bx("ShellWood", 9.4, HY - 0.6 + 0.0, F + 0.5 + k * 1.2, 2.6, 0.35, 0.28)
    for sx in (-1.4, 1.4):
        post("ShellWood", 9.4 + sx, HY - 0.6, F, 12.6, 0.3)
    bx("ShellWood", 9.4, HY - 0.6, F + 12.6, 3.2, 0.5, 0.4)
    # pintu bawah + jendela
    door(w=3.6, h=6.8)
    fbox("ShellWood", "f", HY, DX, F + 7.5, 5.0, 0.7, 0.0, 0.8)
    win("f", -8.4, 3.6, 3.2, 3.8, trim="ShellWood")
    shutters("f", -8.4, 3.6, 3.2, 3.8, mat="ShellWood")
    win("f", 4.6, 3.6, 3.2, 3.8, trim="ShellWood")
    for u in (-5.0, 5.0):
        win("b", u, 3.6, 3.4, 3.8, trim="ShellWood")
    for u in (-2.0, 3.0):
        win("l", u, 3.6, 3.0, 3.8, trim="ShellWood")
    # jendela kabin atas
    win("f", -3.0, top + 5.2, 3.2, 2.8, wp=1.0, trim="ShellWood")
    win("f", 2.6, top + 5.2, 2.8, 2.8, wp=1.0, trim="ShellWood")
    # pintu atas
    for x in (-HX + 1.0, HX - 1.0):
        post("ShellWood", x, HY - 1.2, F, 4.0, 0.5)
    bx("ShellWood", 0.0, HY - 0.6, F, W - 0.4, 0.4, 0.5)


def rumah_o():
    """Perpustakaan Mini: dua lantai bergaya klasik, serambi bertiang, segitiga fronton, menara jam."""
    base_slab(0.5)
    bx("ShellWall", 0, 0, F, W, D, S2)
    top = F + S2
    # atap hip landai + menara jam di tengah
    frustum("ShellRoof", 0, 0, top, W + 2.2, D + 2.2, 11.0, 3.0, 4.6)
    bx("ShellTrim", 0, 0, top - 0.5, W + 1.2, D + 1.2, 0.7)
    bx("ShellWall", 0, 0, top, 5.4, 5.4, 6.4)
    bx("ShellTrim", 0, 0, top + 6.4, 6.2, 6.2, 0.55)
    frustum("ShellRoof", 0, 0, top + 6.95, 6.6, 6.6, 0.3, 0.3, 5.0)
    cyl("ShellTrim", 0, 0, top + 11.95, 0.14, 2.2, seg=8)
    for face, _ in (("f", 0), ("b", 0)):
        fbox("ShellTrim", face, 2.7, 0, top + 1.5, 3.4, 3.4, 0.0, 0.3)
        fbox("ShellGlass", face, 2.7, 0, top + 1.8, 2.8, 2.8, 0.25, 0.08)
        fbox("ShellTrim", face, 2.7, 0, top + 3.1, 0.2, 1.2, 0.3, 0.1)
        fbox("ShellTrim", face, 2.7, 0.4, top + 3.0, 1.0, 0.2, 0.3, 0.1)
    for face in ("l", "r"):
        fbox("ShellTrim", face, 2.7, 0, top + 1.5, 3.4, 3.4, 0.0, 0.3)
        fbox("ShellGlass", face, 2.7, 0, top + 1.8, 2.8, 2.8, 0.25, 0.08)
    # lis antar lantai
    for face in ("f", "b"):
        fbox("ShellTrim", face, HY, 0, F + 8.6, W + 0.7, 0.55, 0.0, 0.5)
    # serambi + fronton + tiang
    py = 4.0
    bx("ShellStone", DX, HY + py / 2, 0, 12.6, py, 1.1)
    steps("ShellStone", DX, HY + py, n=3, w=7.5, rise=0.3)
    for x in (DX - 5.0, DX - 1.7 - 0.0, DX + 1.7, DX + 5.0):
        cyl("ShellTrim", x, HY + py - 0.9, 1.1, 0.55, 8.4, seg=14)
        cyl("ShellTrim", x, HY + py - 0.9, 1.1, 0.8, 0.5, seg=14)
        cyl("ShellTrim", x, HY + py - 0.9, F + 9.0, 0.8, 0.45, seg=14)
    bx("ShellTrim", DX, HY + py / 2 - 0.4, F + 9.4, 13.4, py + 0.4, 0.7)
    prism("ShellTrim", [(-6.8, 0.0), (6.8, 0.0), (0, 3.2)], HY - 0.6, HY + py - 0.2 + 0.0, "y") if False else None
    # fronton segitiga (sumbu y): poligon (x,z)
    prism("ShellTrim", [(DX - 6.9, F + 10.1), (DX + 6.9, F + 10.1), (DX, F + 13.4)], HY - 0.2, HY + py - 0.3, "y")
    prism("ShellWall", [(DX - 5.3, F + 10.3), (DX + 5.3, F + 10.3), (DX, F + 12.7)], HY + py - 0.35, HY + py - 0.2, "y")
    door(w=3.8, h=7.2, z0=F + 1.1, wp=HY, frame="ShellTrim")
    # jendela tinggi lantai dasar dan atas
    for u in (-8.6, 8.6):
        win("f", u, F + 2.2, 2.8, 5.0)
    for u in (-8.6, DX + 0.0, 8.6):
        win("f", u if u != DX else DX, F + 11.2, 2.8, 4.6)
    for u in (-4.0, 4.0):
        win("f", u + (0 if u < 0 else 0), F + 11.2, 2.8, 4.6)
    for u in (-5.0, 0.0, 5.0):
        win("b", u, F + 2.2, 3.0, 5.0)
        win("b", u, F + 11.2, 3.0, 4.6)
    for u in (-3.0, 3.0):
        win("l", u, F + 2.2, 3.0, 5.0)
        win("r", u, F + 2.2, 3.0, 5.0)
        win("l", u, F + 11.2, 3.0, 4.6)
        win("r", u, F + 11.2, 3.0, 4.6)
    # tumpukan buku sebagai hiasan di teras
    for i, (c, w) in enumerate((("ShellAccent", 1.6), ("ShellWood", 1.4), ("ShellAccent", 1.2))):
        bx(c, DX + 7.0, HY + 1.5, 1.1 + i * 0.4, w, 1.1, 0.4)
    fbox("ShellAccent", "f", HY, DX + 6.2, F + 4.0, 0.5, 1.0, 0.0, 0.3)


TYPES = {
    "i": rumah_i,
    "j": rumah_j,
    "k": rumah_k,
    "l": rumah_l,
    "m": rumah_m,
    "n": rumah_n,
    "o": rumah_o,
}


def bangun(key, out_dir=None):
    """key "i".."o", atau "i2".."l2" untuk varian Lantai Dua (nama FBX rumah_i2 dst)."""
    global L2
    L2 = LIFT if key.endswith("2") else 0.0
    # nama objek Blender global: buang sisa Shell* supaya nama bagian di FBX tidak berakhiran .001
    for o in list(bpy.data.objects):
        if o.name.startswith("Shell"):
            bpy.data.objects.remove(o, do_unlink=True)
    new_scene("rumah_" + key)
    TYPES[key[0]]()
    ref()
    if MIRROR:
        # Terukur: x Blender -> -x Roblox dan y Blender -> +z Roblox, jadi putar 180 derajat sekitar Z
        # (x dan y dibalik) supaya pintu jatuh di x=-3 dan depan rumah di -Z.
        for b in BM.values():
            for v in b.verts:
                v.co.x = -v.co.x
                v.co.y = -v.co.y
    if out_dir is None:
        return {}
    return export(out_dir.rstrip("/\\") + "/rumah_" + key + ".fbx", out_dir.rstrip("/\\") + "/rumah_" + key + ".blend")


def bangun_semua(out_dir):
    return {k: bangun(k, out_dir) for k in TYPES}
