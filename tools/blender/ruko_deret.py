# Deretan 5 ruko 3 lantai (lantai dasar bisa dimasuki): Warung Mini, Kedai Kopi, Toko Buku, Toko Mainan, Toko Bunga.
# Depan = +Y. Asal Blender di tengah deretan, lantai z=0.
exec(compile(open(r"D:\ROBLOX STUDIO\.claude\worktrees\mystifying-khorana-31a9c8\tools\blender\kompleks_lib.py", encoding="utf8").read(), "kompleks_lib.py", "exec"))

reset("RukoDeret")
N, UW, D, T = 5, 15.0, 22.0, 0.8
TW = N * UW
HD = D / 2
F1, F2, F3 = 11.0, 20.0, 29.0
NAMES = ["WARUNG MINI", "KEDAI KOPI", "TOKO BUKU", "TOKO MAINAN", "TOKO BUNGA"]
CX = [(-TW / 2 + UW / 2) + i * UW for i in range(N)]
fy = HD - T / 2
by = -HD + T / 2

# ---- alas, lantai dasar, atap
box("RkStone", 0, 0, -0.6, TW + 1.6, D + 1.6, 0.6)
kol(-TW / 2, TW / 2, -HD, HD, -0.6, 0.3)
for i, cx in enumerate(CX):
    box("RkFl%d" % (i + 1), cx, 0, 0, UW - T, D - T, 0.3)
box("RkRoof", 0, 0, F3, TW + 0.8, D + 0.8, 0.8)
kol(-TW / 2, TW / 2, -HD, HD, F3, F3 + 0.8)
for s in (-1, 1):
    box("RkTrim", 0, s * (HD + 0.2), F3 + 0.8, TW + 0.8, 0.6, 1.4)
    box("RkTrim", s * (TW / 2 + 0.2), 0, F3 + 0.8, 0.6, D + 0.8, 1.4)
for z in (F1, F2):
    box("RkSlab", 0, 0, z - 0.3, TW, D, 0.6)
    if z == F1:
        kol(-TW / 2, TW / 2, -HD, HD, z - 0.3, z + 0.3)
box("RkTrim", 0, HD + 0.25, F1 - 0.5, TW + 0.4, 0.7, 0.9)
box("RkTrim", 0, HD + 0.25, F2 - 0.5, TW + 0.4, 0.5, 0.7)
box("RkTrim", 0, HD + 0.25, F3 - 0.8, TW + 0.8, 0.9, 0.9)

# ---- dinding pemisah + belakang
bounds = [-TW / 2 + i * UW for i in range(N + 1)]
for bx in bounds:
    wall("RkWall", "y", bx, -HD, HD, T, 0.3, F3)
    box("RkTrim", bx, HD + 0.3, 0.3, 1.0, 0.7, F3 - 0.3)
for i, cx in enumerate(CX):
    wall("RkWall", "x", by, cx - UW / 2, cx + UW / 2, T, 0.3, F3,
         [(cx - 4, cx + 4, 4.5, 9.5, "g"), (cx - 3, cx + 3, 13, 18, "g"), (cx - 3, cx + 3, 22, 27, "g")], "RkFrame", "RkGlass")

# ---- fasad depan per unit
for i, cx in enumerate(CX):
    p = "RkP%d" % (i + 1)
    a = "RkAcc%d" % (i + 1)
    wall(p, "x", fy, cx - UW / 2, cx + UW / 2, T, 0.3, F1,
         [(cx - 6.6, cx - 1.6, 0.3, 9.2, "o"), (cx + 0.6, cx + 6.2, 1.8, 9.2, "g")], "RkFrame", "RkGlass")
    wall(p, "x", fy, cx - UW / 2, cx + UW / 2, T, F1, F2,
         [(cx - 5.6, cx - 1.6, 13.2, 18.2, "g"), (cx + 1.6, cx + 5.6, 13.2, 18.2, "g")], "RkFrame", "RkGlass")
    wall(p, "x", fy, cx - UW / 2, cx + UW / 2, T, F2, F3,
         [(cx - 5.6, cx - 1.6, 22.2, 27.2, "g"), (cx + 1.6, cx + 5.6, 22.2, 27.2, "g")], "RkFrame", "RkGlass")
    box("RkSign%d" % (i + 1), cx, HD + 0.55, 9.3, 12.6, 0.5, 1.6)
    sign(NAMES[i], cx, HD + 0.82, 10.1, 12.2, 1.4, "f", (255, 255, 255))
    for k in range(5):
        box(a if k % 2 == 0 else "RkTrim", cx + 1.2 + (k - 2) * 1.2, HD + 1.8, 8.6, 1.2, 3.2, 0.3)
    box(a, cx + 3.4, HD + 3.3, 7.9, 5.6, 0.3, 0.9)
    box("RkTrim", cx, HD + 1.4, F1 - 0.15, UW - 1.0, 2.8, 0.4)
    for k in range(6):
        box("RkBalc", cx - 6 + k * 2.4, HD + 2.6, F1 + 0.2, 0.2, 0.2, 1.6)
    box("RkBalc", cx, HD + 2.6, F1 + 1.8, UW - 1.4, 0.25, 0.25)
    for sx in (-3.6, 3.6):
        box("RkPot", cx + sx, HD + 2.3, F1 + 0.2, 2.2, 0.9, 0.8)
        ball("RkLeaf", cx + sx, HD + 2.3, F1 + 1.2, 0.9, 8)
    box(a, cx, HD + 0.4, F3 - 2.8, UW - 1.2, 0.3, 1.8)
    cyl("RkPot", cx - 0.4, HD + 2.0, 0.3, 0.7, 1.4, 12)
    ball("RkLeaf", cx - 0.4, HD + 2.0, 2.4, 0.9, 8)


# ---- perabot bersama
def counter(cx, y, w, depth=2.2, h=3.4):
    sb("RkCounter", cx, y, 0.3, w, depth, h)
    box("RkTop", cx, y, 0.3 + h, w + 0.5, depth + 0.5, 0.25)


def shelf(cx, y, w, tiers=4, depth=1.6):
    sb("RkWood", cx, y, 0.3, w, depth, 0.3)
    sb("RkWood", cx, y, 6.8, w, depth, 0.3)
    for t in range(tiers):
        z = 1.0 + t * 1.7
        box("RkWood", cx, y, z, w, depth, 0.2)
        n = int(w / 1.3)
        for j in range(n):
            px = cx - w / 2 + 0.8 + j * 1.3
            mat = "RkC%d" % ((j + t * 2 + int(cx)) % 6 + 1)
            box(mat, px, y, z + 0.2, 0.9, depth - 0.4, 0.9 + (j % 3) * 0.25)
    kol(cx - w / 2, cx + w / 2, y - depth / 2, y + depth / 2, 0.3, 7.1)


def tableset(cx, y, n=2):
    cyl("RkWood", cx, y, 0.3, 0.2, 2.2, 8)
    cyl("RkTop", cx, y, 2.5, 1.5, 0.25, 18)
    kol(cx - 1.5, cx + 1.5, y - 1.5, y + 1.5, 0.3, 2.75)
    for k in range(n):
        a = math.pi * (0.5 + k * 2.0 / n) + 0.6
        sx_, sy_ = cx + math.cos(a) * 2.5, y + math.sin(a) * 2.5
        cyl("RkWood", sx_, sy_, 0.3, 0.2, 1.4, 6)
        cyl("RkAcc%d" % (i_unit + 1), sx_, sy_, 1.7, 0.7, 0.3, 12)


# ---- 1. Warung Mini: rak gondola + lemari es kaca + kasir
i_unit = 0
c = CX[0]
shelf(c - 3.0, 2.0, 7.0)
shelf(c + 3.2, -1.5, 7.0)
for k in range(3):
    sb("RkChrome", c - 4.2 + k * 3.6, by + 1.4, 0.3, 3.2, 1.6, 7.2)
    box("RkIce", c - 4.2 + k * 3.6, by + 2.25, 0.8, 2.8, 0.1, 6.0)
counter(c + 3.8, 7.2, 5.0)
box("RkDark", c + 3.8, 7.2, 3.95, 1.6, 1.2, 0.9)
npc(c + 3.8, 5.0, "Bu~Wati", "Kasir", "kaos_garis")
# ---- 2. Kedai Kopi
i_unit = 1
c = CX[1]
sb("RkCounter", c, -4.0, 0.3, 11.0, 2.4, 3.6)
box("RkTop", c, -4.0, 3.9, 11.6, 2.9, 0.25)
box("RkChrome", c - 3.0, -4.0, 4.15, 2.0, 1.2, 1.6)
box("RkDark", c - 3.0, -3.4, 5.0, 1.0, 0.3, 0.5)
box("RkGlass", c + 2.6, -4.0, 4.15, 4.2, 1.8, 1.7)
for k in range(3):
    ball("RkC%d" % (k + 3), c + 1.5 + k * 1.3, -4.0, 4.75, 0.5, 8)
sb("RkWood", c, by + 1.0, 0.3, 11.0, 1.4, 5.5)
for k in range(6):
    cyl("RkC%d" % (k + 1), c - 4.5 + k * 1.8, by + 1.0, 5.8, 0.4, 0.7, 10)
tableset(c - 4.2, 3.5)
tableset(c + 4.2, 3.5)
tableset(c, 7.2, 3)
npc(c, -6.2, "Kak~Dani", "Barista", "kaos_garis")
# ---- 3. Toko Buku
i_unit = 2
c = CX[2]
for side in (-1, 1):
    for t in range(4):
        z = 1.2 + t * 2.0
        box("RkWood", c + side * 6.6, -1.0, z, 1.4, 17.0, 0.2)
        for j in range(12):
            box("RkC%d" % ((j + t) % 6 + 1), c + side * 6.6, -8.8 + j * 1.4, z + 0.2, 1.0, 1.0, 1.4 + (j % 3) * 0.2)
    box("RkWood", c + side * 7.2, -1.0, 0.3, 0.3, 17.0, 8.2)
    kol(min(c + side * 5.9, c + side * 7.5), max(c + side * 5.9, c + side * 7.5), -9.5, 7.5, 0.3, 9.0)
sb("RkWood", c, -1.0, 0.3, 4.4, 3.0, 2.4)
box("RkC2", c - 1.0, -1.0, 2.7, 1.4, 1.0, 0.3)
box("RkC4", c + 0.8, -0.6, 2.7, 1.3, 0.9, 0.2)
for sy in (-3.4, 1.4):
    cyl("RkAcc3", c, sy, 0.3, 0.8, 1.5, 12)
counter(c + 2.5, 7.5, 5.0)
npc(c + 2.5, 5.4, "Pak~Hadi", "Penjaga~Buku", "batik_kawung")
# ---- 4. Toko Mainan
i_unit = 3
c = CX[3]
for t in range(3):
    z = 1.2 + t * 2.4
    box("RkWood", c, by + 1.0, z, 12.0, 1.6, 0.2)
    for j in range(7):
        mat = "RkC%d" % ((j + t) % 6 + 1)
        if j % 3 == 0:
            ball(mat, c - 5.0 + j * 1.6, by + 1.0, z + 0.9, 0.7, 8)
        else:
            box(mat, c - 5.0 + j * 1.6, by + 1.0, z + 0.2, 1.1, 1.1, 1.1)
box("RkWood", c, by + 0.5, 0.3, 12.0, 0.4, 8.0)
kol(c - 6.0, c + 6.0, by - 0.4, by + 1.8, 0.3, 8.0)
for sx in (-1, 1):
    shelf(c + sx * 4.2, 1.5, 4.6, 3)
ball("RkC1", c, -2.0, 2.0, 1.6, 10)
ball("RkC1", c, -2.0, 4.2, 1.1, 10)
ball("RkC1", c - 0.7, -2.0, 5.1, 0.45, 8)
ball("RkC1", c + 0.7, -2.0, 5.1, 0.45, 8)
kol(c - 1.6, c + 1.6, -3.6, -0.4, 0.3, 5.4)
box("RkC2", c - 3.0, -6.5, 0.5, 3.2, 1.6, 0.9)
box("RkC5", c - 3.2, -6.5, 1.4, 1.6, 1.4, 0.8)
cyl("RkDark", c - 4.0, -7.3, 0.5, 0.45, 0.3, 10)
cyl("RkDark", c - 2.0, -7.3, 0.5, 0.45, 0.3, 10)
counter(c + 3.8, 7.3, 5.0)
npc(c + 3.8, 5.2, "Kak~Rina", "Penjaga~Mainan", "seragam_smp")
# ---- 5. Toko Bunga
i_unit = 4
c = CX[4]
for row, yy in enumerate((2.0, -3.0, -7.0)):
    for k in range(4):
        x = c - 5.4 + k * 3.6
        cyl("RkBucket", x, yy, 0.3, 0.9, 1.5, 12)
        for j in range(5):
            ball("RkC%d" % ((j + k + row) % 6 + 1), x - 0.6 + j * 0.3, yy + ((j % 2) - 0.5) * 0.4, 2.1 + (j % 3) * 0.3, 0.45, 6)
        kol(x - 0.9, x + 0.9, yy - 0.9, yy + 0.9, 0.3, 2.6)
counter(c + 3.8, 7.3, 5.0)
npc(c + 3.8, 5.2, "Bu~Melati", "Penjual~Bunga", "kebaya_tosca")
for k in range(3):
    box("RkChrome", c - 4 + k * 4, 2.0, 9.6, 0.1, 0.1, 1.2)
    cyl("RkPot", c - 4 + k * 4, 2.0, 8.4, 0.6, 0.8, 10)
    ball("RkLeaf", c - 4 + k * 4, 2.0, 9.2, 0.8, 8)

# ---- lampu
for cx in CX:
    for yy in (-4.0, 3.0):
        box("RkLamp", cx, yy, F1 - 0.55, 3.0, 1.0, 0.15)
        lamp(cx, yy, F1 - 1.5, 0.3, 18)
print(finish("ruko_deret", "ruko_deret.fbx"))
