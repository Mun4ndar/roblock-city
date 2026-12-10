# Tiga kantor pekerjaan (bisa dimasuki): Kantor Kurir (ROBLOCK Express), Terminal Bus, Pangkalan Ojol & Angkot.
# Depan = +Y. Asal Blender di tengah deretan (x), lantai z=0. Kantor lain (RS, damkar, bengkel, bandara, pasar tani) sudah ada.
exec(compile(open(r"D:\ROBLOX STUDIO\.claude\worktrees\mystifying-khorana-31a9c8\tools\blender\kompleks_lib.py", encoding="utf8").read(), "kompleks_lib.py", "exec"))

reset("KantorKerja")
T = 0.8
D = 20.0
HD = D / 2
fy, by = HD - T / 2, -HD + T / 2


def shell(cx, W, H, mats, front_ops, name, sign_text, sign_w, signmat):
    """lantai + dinding + atap + papan nama. mats = (dinding, aksen)."""
    wm, am = mats
    hw = W / 2
    box("KjStone", cx, 0, -0.6, W + 2.0, D + 2.0, 0.6)
    box("KjFloor", cx, 0, 0, W - T, D - T, 0.3)
    kol(cx - hw, cx + hw, -HD, HD, -0.6, 0.3)
    box("KjRoof", cx, 0, H, W + 0.8, D + 0.8, 0.8)
    kol(cx - hw, cx + hw, -HD, HD, H, H + 0.8)
    for s in (-1, 1):
        box(am, cx, s * (HD + 0.2), H + 0.8, W + 0.8, 0.6, 1.2)
        box(am, cx + s * (hw + 0.2), 0, H + 0.8, 0.6, D + 0.8, 1.2)
    box(am, cx, HD + 0.3, H - 2.0, W + 1.0, 0.7, 2.0)
    wall(wm, "x", fy, cx - hw, cx + hw, T, 0.3, H, front_ops, "KjFrame", "KjGlass")
    wall(wm, "x", by, cx - hw, cx + hw, T, 0.3, H, [(cx - 8, cx - 2, 4, 8.5, "g"), (cx + 2, cx + 8, 4, 8.5, "g")], "KjFrame", "KjGlass")
    for s in (-1, 1):
        wall(wm, "y", cx + s * (hw - T / 2), -HD, HD, T, 0.3, H, [(-6, 6, 3.5, 8.5, "g")], "KjFrame", "KjGlass")
    box(signmat, cx, HD + 0.9, H - 2.6, sign_w, 0.5, 2.2)
    sign(sign_text, cx, HD + 1.17, H - 1.5, sign_w - 1.0, 1.9, "f", (255, 255, 255))
    for k in range(3):
        box("KjLamp", cx - 7 + k * 7, 0, H - 0.15, 3.6, 1.2, 0.15)
        lamp(cx - 7 + k * 7, 0, H - 1.0, 0.3, 18)


def counter(cx, y, w, depth=2.2, h=3.4, mat="KjCounter"):
    sb(mat, cx, y, 0.3, w, depth, h)
    box("KjTop", cx, y, 0.3 + h, w + 0.5, depth + 0.5, 0.25)


def pot(x, y):
    cyl("KjPot", x, y, 0.3, 0.9, 1.5, 12)
    ball("KjLeaf", x, y, 2.7, 1.3, 10)
    kol(x - 0.9, x + 0.9, y - 0.9, y + 0.9, 0.3, 2.0)


def parcel(x, y, z, s=1.2):
    box("KjBox", x, y, z, s, s, s * 0.8)
    box("KjTape", x, y, z + s * 0.8, s * 0.2, s + 0.02, 0.02) if False else None


# ================== A. KANTOR KURIR (cx -35, W 26) ==================
A = -35.0
WA = 26.0
shell(A, WA, 12.0, ("KjWallA", "KjOrange"),
      [(A - 9, A - 3.5, 0.3, 9.2, "o"), (A - 1.5, A + 11.5, 1.8, 8.6, "g")], "kurir", "ROBLOCK EXPRESS", 20, "KjSignA")
counter(A + 7.5, 4.5, 8.0)
box("KjDark", A + 7.0, 4.5, 3.95, 1.6, 1.2, 0.9)
box("KjScale", A + 10.0, 4.5, 3.95, 2.0, 1.6, 0.4)               # timbangan paket
for k in range(3):                                                 # rak paket belakang
    for t in range(3):
        box("KjWood", A - 6 + k * 6.0, by + 1.0, 1.2 + t * 2.4, 5.0, 1.6, 0.2)
        for j in range(3):
            parcel(A - 8 + k * 6.0 + j * 1.6, by + 1.0, 1.4 + t * 2.4, 1.2 + 0.2 * ((j + t) % 2))
    sb("KjWood", A - 6 + k * 6.0, by + 1.0, 0.3, 5.0, 1.6, 0.3)
    kol(A - 8.5 + k * 6.0, A - 3.5 + k * 6.0, by + 0.2, by + 1.8, 0.3, 8.0)
sb("KjTable", A - 5, -1.0, 0.3, 8.0, 3.0, 2.6)                    # meja sortir
for j in range(4):
    parcel(A - 8 + j * 1.8, -1.0, 2.9, 1.1)
for k in range(4):                                                 # tumpukan paket lantai
    parcel(A + 8 + (k % 2) * 1.5, -4 - (k // 2) * 1.5, 0.3, 1.5)
for k in range(2):
    parcel(A + 8.7, -4.0, 1.9 + k * 0.0, 1.3)
sb("KjCage", A + 10.5, -6.5, 0.3, 2.4, 3.0, 4.5)                   # troli surat
box("KjCage", A + 10.5, -6.5, 4.8, 2.6, 3.2, 0.2)
pot(A - 11.5, 7.0)
sign("PAKET & SURAT", A, by + 0.45, 9.4, 11, 1.2, "f", (255, 140, 40))
prompt(A + 7.5, 6.6, 2.0, "kurir", "Mulai~kerja~(Kurir)")
npc(A + 7.5, 2.4, "Mas~Jaka", "Petugas~Kurir", "kurir")

# ================== B. TERMINAL BUS (cx 0, W 30) ==================
B = 0.0
WB = 30.0
shell(B, WB, 13.0, ("KjWallB", "KjGreen"),
      [(B - 10, B - 2, 0.3, 9.5, "o"), (B + 2, B + 13.5, 1.8, 9.0, "g")], "bus", "TERMINAL BUS ROBLOCK", 24, "KjSignB")
# kanopi peron di depan
box("KjGreen", B, HD + 5.0, 9.8, WB + 4, 10.0, 0.5)
for x in (B - WB / 2 - 1.5, B + WB / 2 + 1.5):
    cyl("KjWhite", x, HD + 9.0, 0.3, 0.35, 9.5, 10)
    kol(x - 0.35, x + 0.35, HD + 8.65, HD + 9.35, 0.3, 9.8)
box("KjYellow", B, HD + 7.0, 0.3, WB + 2, 0.5, 0.06)             # garis peron kuning
box("KjYellow", B, HD + 3.0, 0.3, WB + 2, 0.5, 0.06)
counter(B - 8.0, 5.0, 9.0)
box("KjDark", B - 9.0, 5.0, 3.95, 1.6, 1.2, 0.9)
sb("KjBoard", B + 4.5, by + 0.8, 0.3, 14.0, 0.4, 7.5)             # papan rute besar
box("KjRoute", B + 4.5, by + 1.05, 3.0, 12.4, 0.1, 4.0)
box("KjYellow", B + 1.0, by + 1.15, 4.0, 6.0, 0.1, 0.4)
box("KjYellow", B + 7.0, by + 1.15, 6.0, 0.4, 0.1, 1.6)
sign("RUTE & JADWAL", B + 4.5, by + 1.25, 7.9, 10, 1.2, "f", (255, 255, 255))
for k in range(3):                                                 # bangku tunggu
    sb("KjSeat", B - 2.0 + k * 5.0, -1.0, 0.3, 4.2, 1.8, 1.4)
    box("KjSeat", B - 2.0 + k * 5.0, -1.8, 0.3, 4.2, 0.4, 3.0)
for x in (B - 12.5, B + 12.5):
    pot(x, -5.0)
box("KjGreen", B - 8.0, 3.8, 5.4, 8.0, 0.2, 1.8)
sign("TIKET", B - 8.0, 3.62, 6.3, 6.0, 1.2, "f", (255, 255, 255))
prompt(B - 8.0, 7.2, 2.0, "sopir", "Mulai~kerja~(Sopir~Bus)")
prompt(B + 5.0, HD + 5.0, 1.5, "busmobil", "Ambil~bus")
npc(B - 8.0, 2.8, "Pak~Anto", "Petugas~Loket", "sopir")

# ================== C. PANGKALAN OJOL & ANGKOT (cx 35, W 26) ==================
C = 35.0
WC = 26.0
shell(C, WC, 12.0, ("KjWallC", "KjTeal"),
      [(C - 12, C - 6.5, 0.3, 9.2, "o"), (C - 4.5, C + 11.5, 1.8, 8.6, "g")], "ojol", "PANGKALAN OJOL & ANGKOT", 22, "KjSignC")
counter(C - 5.0, 5.0, 6.5)
counter(C + 6.5, 5.0, 6.5)
sign("OJEK ONLINE", C - 5.0, 3.8, 6.2, 6.0, 1.0, "f", (255, 255, 255))
sign("ANGKOT", C + 6.5, 3.8, 6.2, 6.0, 1.0, "f", (255, 255, 255))
box("KjTeal", C - 5.0, 3.9, 5.2, 6.4, 0.2, 1.6)
box("KjOrange", C + 6.5, 3.9, 5.2, 6.4, 0.2, 1.6)
for k in range(5):                                                 # rak helm
    box("KjWood", C - 9 + k * 1.0, by + 0.8, 4.2, 0.1, 0.1, 0.1) if False else None
sb("KjWood", C - 5.0, by + 1.0, 0.3, 8.0, 1.6, 0.3)
box("KjWood", C - 5.0, by + 1.0, 4.0, 8.0, 1.6, 0.25)
box("KjWood", C - 5.0, by + 0.4, 0.3, 8.0, 0.3, 7.0)
for k in range(5):
    ball("KjHelmet" + str(k % 3 + 1), C - 8.2 + k * 1.6, by + 1.0, 4.9, 0.7, 10)
    ball("KjHelmet" + str((k + 1) % 3 + 1), C - 8.2 + k * 1.6, by + 1.0, 1.3, 0.7, 10)
kol(C - 9.0, C - 1.0, by + 0.1, by + 1.9, 0.3, 7.3)
sb("KjBoard", C + 8.0, by + 0.8, 0.3, 9.0, 0.4, 7.0)             # peta trayek angkot
box("KjRoute", C + 8.0, by + 1.05, 2.4, 7.6, 0.1, 4.0)
box("KjYellow", C + 5.5, by + 1.15, 4.0, 4.0, 0.1, 0.4)
box("KjYellow", C + 7.5, by + 1.15, 3.0, 0.4, 0.1, 2.4)
sign("TRAYEK ANGKOT", C + 8.0, by + 1.25, 7.0, 7.6, 1.0, "f", (255, 255, 255))
for k in range(2):
    sb("KjSeat", C - 1.0 + k * 0.0, -3.0 + k * -3.2, 0.3, 4.2, 1.8, 1.4)
    box("KjSeat", C - 1.0, -3.8 + k * -3.2, 0.3, 4.2, 0.4, 3.0)
pot(C + 11.5, -6.0)
pot(C - 11.5, -6.0)
prompt(C - 5.0, 7.2, 2.0, "ojol", "Mulai~kerja~(Ojek~Online)")
prompt(C + 6.5, 7.2, 2.0, "angkot", "Mulai~kerja~(Sopir~Angkot)")
prompt(C - 2.5, HD + 4.0, 1.5, "ojolmobil", "Ambil~motor~ojol")
prompt(C + 11.0, HD + 4.0, 1.5, "angkotmobil", "Ambil~angkot")
npc(C - 5.0, 2.8, "Bang~Rudi", "Petugas~Ojol", "ojol")
npc(C + 6.5, 2.8, "Pak~Ucok", "Petugas~Angkot", "angkot")

print(finish("kantor_kerja", "kantor_kerja.fbx"))
