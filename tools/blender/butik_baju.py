# Butik Baju ROBLOCK: toko baju berongga (rak gantung, rak lipat, ruang ganti, cermin, kasir, 12 panggung manekin).
# Depan = +Y. Asal Blender di tengah bangunan, lantai z=0. Jalankan lewat Blender MCP (exec file ini).
exec(compile(open(r"D:\ROBLOX STUDIO\.claude\worktrees\mystifying-khorana-31a9c8\tools\blender\kompleks_lib.py", encoding="utf8").read(), "kompleks_lib.py", "exec"))

reset("ButikBaju")
W, D, H, T = 48.0, 32.0, 14.0, 0.8
HW, HD = W / 2, D / 2

# ---- lantai, atap
box("BtStone", 0, 0, -0.6, W + 2.4, D + 2.4, 0.6)             # pondasi
box("BtFloor", 0, 0, 0, W, D, 0.3)
kol(-HW, HW, -HD, HD, -0.6, 0.3)
box("BtCarpet", 0, 0, 0.3, 10, D - 3, 0.12)                    # karpet panjang tengah
box("BtRoof", 0, 0, H, W + 0.6, D + 0.6, 0.8)
kol(-HW, HW, -HD, HD, H, H + 0.8)
for s in (-1, 1):                                               # pagar atap
    box("BtWall", 0, s * (HD + 0.1), H + 0.8, W + 0.6, 0.6, 1.4)
    box("BtWall", s * (HW + 0.1), 0, H + 0.8, 0.6, D + 0.6, 1.4)
box("BtWhite", 0, 0, H - 0.6, W + 1.6, D + 1.6, 0.6)           # kornis
box("BtWhite", 0, 0, 0.3, W + 1.2, D + 1.2, 0.9)               # list bawah dinding (tidak ber-tabrakan)

# ---- dinding
fy = HD - T / 2
bx = HW - T / 2
wall("BtWall", "x", fy, -HW, HW, T, 0.3, H,
     [(-4, 4, 0.3, 9.5, "o"), (-4, 4, 9.5, 11.2, "g"),
      (-21.5, -7, 1.8, 10.5, "g"), (7, 21.5, 1.8, 10.5, "g")], "BtFrame", "BtGlass")
wall("BtWall", "x", -fy, -HW, HW, T, 0.3, H,
     [(-20, -8, 5, 10.5, "g"), (8, 20, 5, 10.5, "g")], "BtFrame", "BtGlass")
for s in (-1, 1):
    wall("BtWall", "y", s * bx, -HD, HD, T, 0.3, H,
         [(-11, -3, 3, 10, "g"), (3, 11, 3, 10, "g")], "BtFrame", "BtGlass")
# pilaster antar jendela depan
for x in (-22.8, -14.25, 0, 14.25, 22.8):
    box("BtWhite", x, HD + 0.3, 0.3, 1.0, 0.7, H - 0.3, ) if abs(x) > 5 else None
for x in (-4.6, 4.6):
    box("BtWhite", x, HD + 0.3, 0.3, 1.0, 0.7, 11.2)
# pintu kaca ganda terbuka (daun pintu menyamping)
box("BtFrame", -3.6, HD - 1.0, 0.3, 0.2, 2.6, 8.8)
box("BtFrame", 3.6, HD - 1.0, 0.3, 0.2, 2.6, 8.8)
# papan nama + kanopi bergaris
box("BtSignBoard", 0, HD + 0.6, 11.4, 30, 0.5, 2.4)
sign("BUTIK BAJU ROBLOCK", 0, HD + 0.88, 12.6, 29, 2.2, "f", (255, 255, 255))
for i in range(12):
    box("BtAwnA" if i % 2 == 0 else "BtAwnB", -21.6 + i * 3.6 + 1.8 - 1.8 + 1.8, HD + 2.4, 10.6, 3.6, 4.6, 0.3)
for i in range(12):
    box("BtAwnA" if i % 2 == 0 else "BtAwnB", -21.6 + i * 3.6 + 1.8, HD + 4.6, 9.6, 3.6, 0.3, 1.2)
for x in (-23.5, 23.5):                                         # tiang kanopi
    cyl("BtChrome", x, HD + 4.4, 0.3, 0.22, 10.3, 10)
# tanaman pot di depan
for x in (-6.5, 6.5):
    cyl("BtPot", x, HD + 2.2, 0.3, 1.1, 1.8, 14)
    ball("BtLeaf", x, HD + 2.2, 3.1, 1.5, 10)
    kol(x - 1.1, x + 1.1, HD + 1.1, HD + 3.3, 0.3, 2.1)

# ---- rak gantung (rak pakaian)
CLOTH = ["BtC1", "BtC2", "BtC3", "BtC4", "BtC5", "BtC6"]


def rack(cx, cy, length=8.0):
    cyl("BtChrome", cx - length / 2, cy, 0.3, 0.17, 6.2, 8)
    cyl("BtChrome", cx + length / 2, cy, 0.3, 0.17, 6.2, 8)
    box("BtChrome", cx, cy, 6.0, length + 0.4, 0.2, 0.2)
    box("BtChrome", cx, cy, 0.3, length + 0.4, 1.3, 0.12)       # kaki alas
    n = int(length / 1.1)
    for i in range(n):
        gx = cx - length / 2 + 0.7 + i * (length - 1.4) / max(1, n - 1)
        mat = CLOTH[(i + int(cx * 3 + cy)) % len(CLOTH)]
        box(mat, gx, cy, 2.2, 1.0, 0.45, 3.6)
        box(mat, gx - 0.65, cy, 3.9, 0.45, 0.4, 1.7)
        box(mat, gx + 0.65, cy, 3.9, 0.45, 0.4, 1.7)
        box("BtChrome", gx, cy, 5.8, 0.06, 0.06, 0.4)
    kol(cx - length / 2 - 0.3, cx + length / 2 + 0.3, cy - 0.8, cy + 0.8, 0.3, 6.2)


for y in (9.5, 3.5, -2.5):
    rack(-15, y, 8.0)
    rack(15, y, 8.0)

# ---- rak dinding berlipat (sisi barat) + rak aksesori (sisi timur belakang)
for tier in range(4):
    z = 1.2 + tier * 2.6
    sb("BtWood", -HW + T + 0.9, 0, z, 1.8, 24, 0.3)
    for j in range(10):
        y = -10.8 + j * 2.4
        mat = CLOTH[(j + tier) % len(CLOTH)]
        box(mat, -HW + T + 0.9, y, z + 0.3, 1.5, 1.7, 0.5 + (j % 3) * 0.15)
        box(mat, -HW + T + 0.9, y, z + 0.8, 1.3, 1.5, 0.45)
box("BtWood", -HW + T + 0.3, 0, 0.3, 0.5, 24, 10.6)             # papan belakang rak
kol(-HW + T, -HW + T + 1.9, -12, 12, 0.3, 10.8)

# ---- cermin tinggi di dinding timur
for y in (8.0, 2.0, -4.0):
    box("BtGold", HW - T - 0.2, y, 0.8, 0.35, 4.6, 8.4)
    box("BtMirror", HW - T - 0.45, y, 1.2, 0.14, 3.8, 7.6)
    prompt(HW - T - 3.0, y, 3.0, "cermin", "Berkaca")
sign("CERMIN", HW - T - 0.5, 14.0, 9.9, 3.6, 0.7, "l", (60, 60, 70))

# ---- ruang ganti (3 bilik) di pojok belakang barat
for i in range(3):
    x0 = -22.4 + i * 5.0
    box("BtBooth", x0 + 2.2, -HD + T + 0.15, 0.3, 4.6, 0.3, 8.6)  # sandaran belakang (menempel dinding)
    sb("BtBooth", x0 + 0.05, -HD + T + 2.4, 0.3, 0.3, 4.8, 8.6)   # sekat kiri
    if i == 2:
        sb("BtBooth", x0 + 4.45, -HD + T + 2.4, 0.3, 0.3, 4.8, 8.6)
    box("BtBench", x0 + 2.2, -HD + T + 1.2, 0.3, 3.2, 1.4, 1.5)
    box("BtCurtain" + str(i % 3 + 1), x0 + 1.0, -HD + T + 4.7, 1.0, 2.0, 0.25, 7.6)  # tirai separuh terbuka
    box("BtChrome", x0 + 2.2, -HD + T + 4.7, 8.7, 4.6, 0.12, 0.12)
    box("BtMirror", x0 + 2.2, -HD + T + 0.35, 2.5, 2.6, 0.1, 5.0)
    prompt(x0 + 2.2, -HD + T + 3.4, 3.0, "ganti", "Ruang ganti")
sb("BtBooth", -22.4 + 4.6, -HD + T + 2.4, 0.3, 0.3, 4.8, 8.6) if False else None
for i in range(3):
    sign("GANTI %d" % (i + 1), -20.2 + i * 5.0, -HD + T + 4.9, 9.2, 3.6, 0.7, "f", (255, 255, 255))

# ---- kasir (sisi timur belakang)
sb("BtCounter", 14, -9.2, 0.3, 12.0, 2.6, 3.6)
box("BtCounterTop", 14, -9.2, 3.9, 12.6, 3.0, 0.3)
box("BtDark", 10.5, -9.2, 4.2, 1.8, 1.4, 1.0)                   # mesin kasir
box("BtScreen", 10.5, -9.5, 5.0, 1.6, 0.1, 0.9)
box("BtBag", 17.5, -9.2, 4.2, 1.2, 0.7, 1.6)
box("BtBag2", 18.8, -9.2, 4.2, 1.2, 0.7, 1.3)
sb("BtWood", 14, -HD + T + 1.0, 0.3, 14.0, 1.8, 6.0)            # rak belakang kasir
for i in range(6):
    box(CLOTH[i], 8.6 + i * 2.0, -HD + T + 1.0, 6.3, 1.4, 1.5, 1.6)
box("BtSignBoard", 14, -HD + T + 0.3, 8.2, 12, 0.4, 2.4)
sign("KASIR", 14, -HD + T + 0.55, 8.2, 11, 2.0, "f", (255, 255, 255))
slot(14, -11.4, 0.3, "kasir")

# ---- panggung manekin: 12 titik
PL = [(-17.5, 12.2), (-11.5, 12.2), (11.5, 12.2), (17.5, 12.2),            # jendela depan
      (-6.0, 7.0), (-6.0, 1.0), (-6.0, -5.0), (6.0, 7.0), (6.0, 1.0), (6.0, -5.0),   # lorong tengah
      (-2.6, -11.8), (2.6, -11.8)]
for i, (x, y) in enumerate(PL):
    cyl("BtPlinth", x, y, 0.3, 2.3, 0.6, 20)
    cyl("BtGold", x, y, 0.9, 2.3, 0.12, 20)
    slot(x, y, 0.9, "manekin", n=i + 1)

# ---- lampu panel langit-langit
for x in (-15, 0, 15):
    for y in (9, 0, -9):
        box("BtLamp", x, y, H - 0.15, 5.0, 1.4, 0.15)
        lamp(x, y, H - 1.0, 0.3, 20)
for x in (-12, 12):                                              # lampu sorot jendela
    lamp(x, 12.5, 9.0, 0.35, 18)
for dx in (-1, 1):
    box("BtLamp", dx * 18, 15.2, H - 0.15, 10, 0.8, 0.15)

# ---- hiasan atap (pendingin udara)
box("BtMetal", -12, -3, H + 0.8, 5, 4, 2.2)
box("BtMetal", 10, 4, H + 0.8, 4, 4, 1.8)

# ---- poster dinding belakang
for i, mat in enumerate(("BtC2", "BtC4", "BtC5")):
    box("BtGold", -9.5 + i * 3.0, -HD + T + 0.1, 6.6, 2.3, 0.2, 3.4) if False else None

print(finish("butik_baju", "butik_baju.fbx"))
