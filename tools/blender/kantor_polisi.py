# Pos Polisi ROBLOCK (ramah anak): lobi + meja resepsionis, ruang kerja, sudut ramah anak, garasi mobil patroli.
# Tanpa senjata dan tanpa sel. Depan = +Y. Asal Blender di tengah bangunan, lantai z=0.
exec(compile(open(r"D:\ROBLOX STUDIO\.claude\worktrees\mystifying-khorana-31a9c8\tools\blender\kompleks_lib.py", encoding="utf8").read(), "kompleks_lib.py", "exec"))

reset("KantorPolisi")
W, D, H, T = 60.0, 36.0, 14.0, 0.8
HW, HD = W / 2, D / 2
fy, by = HD - T / 2, -HD + T / 2
PX = 6.0  # dinding pemisah lobi | garasi

# ---- dasar, lantai, atap
box("KpStone", 0, 0, -0.6, W + 2.4, D + 2.4, 0.6)
kol(-HW, HW, -HD, HD, -0.6, 0.3)
box("KpFloor", -12, 0, 0, 36 - T, D - T, 0.3)
box("KpConcrete", 18, 0, 0, 24 - T, D - T, 0.3)
box("KpRoof", 0, 0, H, W + 0.8, D + 0.8, 0.8)
kol(-HW, HW, -HD, HD, H, H + 0.8)
for s in (-1, 1):
    box("KpWhite", 0, s * (HD + 0.2), H + 0.8, W + 0.8, 0.6, 1.4)
    box("KpWhite", s * (HW + 0.2), 0, H + 0.8, 0.6, D + 0.8, 1.4)
box("KpNavy", 0, HD + 0.3, H - 2.4, W + 1.0, 0.7, 2.0)       # pita biru muka depan
box("KpNavy", 0, -HD - 0.3, H - 2.4, W + 1.0, 0.7, 2.0)
for s in (-1, 1):
    box("KpNavy", s * (HW + 0.3), 0, H - 2.4, 0.7, D + 1.0, 2.0)
box("KpWhite", 0, HD + 0.3, 0.3, W + 1.0, 0.7, 1.0)

# ---- dinding luar
wall("KpWall", "x", fy, -HW, HW, T, 0.3, H - 2.4,
     [(-15, -9, 0.3, 9.2, "o"), (-28.5, -17, 2.0, 9.2, "g"), (-7, 4.5, 2.0, 9.2, "g"), (8.5, 27.5, 0.3, 10.2, "o")],
     "KpFrame", "KpGlass")
wall("KpWall", "x", fy, -HW, HW, T, H - 2.4, H, [])
wall("KpWall", "x", by, -HW, HW, T, 0.3, H, [(-27, -19, 4, 10, "g"), (-14, -6, 4, 10, "g"), (12, 24, 4, 10, "g")], "KpFrame", "KpGlass")
for s in (-1, 1):
    wall("KpWall", "y", s * (HW - T / 2), -HD, HD, T, 0.3, H, [(-12, -4, 4, 10, "g"), (4, 12, 4, 10, "g")], "KpFrame", "KpGlass")
# dinding pemisah lobi | garasi dengan pintu (untuk berjalan)
wall("KpWall", "y", PX, -HD, HD, T, 0.3, H, [(-3, 3, 0.3, 8.6, "o")], "KpFrame", "KpGlass")
# pintu garasi digulung terbuka
box("KpShutter", 18, HD + 0.2, 10.4, 20, 0.5, 1.6)
for x in (8.2, 27.8):
    box("KpNavy", x, HD + 0.3, 0.3, 0.8, 0.9, 10.2)
box("KpNavy", 18, HD + 0.3, 10.2, 20.0, 0.9, 0.4)
# pintu depan lobi: kaca ganda, kanopi
box("KpFrame", -14.2, HD - 1.0, 0.3, 0.2, 2.6, 8.8)
box("KpFrame", -9.8, HD - 1.0, 0.3, 0.2, 2.6, 8.8)
box("KpNavy", -12, HD + 2.0, 9.6, 10.0, 4.6, 0.4)
for x in (-16.6, -7.4):
    cyl("KpWhite", x, HD + 3.8, 0.3, 0.3, 9.3, 12)
# papan nama + lampu blinker biru di atap
box("KpSignBoard", -12, HD + 0.9, 11.2, 22, 0.5, 2.2)
sign("POS POLISI ROBLOCK", -12, HD + 1.17, 12.3, 21, 2.0, "f", (255, 255, 255))
sign("GARASI PATROLI", 18, HD + 1.0, 10.9, 14, 1.2, "f", (255, 255, 255))
box("KpBeaconBase", -12, 0, H + 0.8, 6, 2, 0.6)
box("KpBlue", -14.2, 0, H + 1.4, 1.8, 1.8, 1.4)
box("KpBlue", -9.8, 0, H + 1.4, 1.8, 1.8, 1.4)
cyl("KpWhite", 26, -12, H + 0.8, 0.2, 10, 8)                   # tiang bendera
box("KpFlagR", 27.6, -12, H + 9.0, 3.0, 0.1, 1.0)
box("KpFlagW", 27.6, -12, H + 8.0, 3.0, 0.1, 1.0)
# tanaman pot + bangku di depan
for x in (-19.5, -4.5):
    cyl("KpPot", x, HD + 2.0, 0.3, 1.0, 1.6, 12)
    ball("KpLeaf", x, HD + 2.0, 2.9, 1.4, 10)
    kol(x - 1, x + 1, HD + 1.0, HD + 3.0, 0.3, 2.0)

# ---- LOBI (x -30..6)
# meja resepsionis berbentuk L
sb("KpDesk", -12, 4.0, 0.3, 14.0, 2.4, 3.6)
box("KpDeskTop", -12, 4.0, 3.9, 14.6, 3.0, 0.3)
sb("KpDesk", -18.8, 1.0, 0.3, 2.4, 6.0, 3.6)
box("KpDeskTop", -18.8, 1.0, 3.9, 3.0, 6.6, 0.3)
box("KpDark", -14, 4.0, 4.2, 1.8, 1.4, 1.0)                    # komputer
box("KpScreen", -14, 3.7, 5.0, 1.6, 0.1, 0.9)
box("KpBlue", -9, 4.0, 4.2, 1.2, 1.0, 0.6)                     # bel layanan
sign("PELAYANAN", -12, 5.3, 6.3, 8.0, 1.2, "f", (255, 255, 255)) if False else None
box("KpNavy", -12, 5.55, 5.6, 9.0, 0.3, 1.5)
sign("PELAYANAN WARGA", -12, 5.38, 6.35, 8.6, 1.2, "b", (255, 255, 255))
# bangku tunggu + meja majalah
for k in range(2):
    sb("KpBench", -26 + k * 0, -7.0 + 0, 0.3, 1.0, 1.0, 0.1) if False else None
for x in (-27.5, -20.0):
    sb("KpSeat", x, 11.5, 0.3, 5.6, 1.8, 1.4)
    box("KpSeat", x, 12.3, 0.3, 5.6, 0.4, 3.2)
    box("KpNavy", x, 11.5, 1.7, 5.8, 1.9, 0.2)
sb("KpBench", -2.0, 10.0, 0.3, 2.4, 6.0, 1.4)
box("KpNavy", -2.0, 10.0, 1.7, 2.6, 6.2, 0.2)
# papan pengumuman dan poster
box("KpBoard", -29.2, 0, 2.5, 0.4, 14, 6.0)
for k in range(5):
    box("KpPoster%d" % (k % 3 + 1), -29.0, -5.5 + k * 2.8, 3.6 + (k % 2) * 1.0, 0.15, 2.0, 2.4)
sign("INFO WARGA", -29.1, 0, 8.9, 10.0, 1.2, "r", (255, 255, 255))
# lemari berkas / dispenser / tanaman
sb("KpDark", 4.0, 14.0, 0.3, 1.6, 2.0, 4.6)
sb("KpPot", 4.0, 8.0, 0.3, 1.4, 1.4, 1.4)
ball("KpLeaf", 4.0, 8.0, 3.0, 1.3, 8)

# sekat lobi | ruang kerja di y=-5 dengan bukaan
wall("KpWall", "x", -5.0, -HW + T, PX - T / 2, T, 0.3, H, [(-14, -8, 0.3, 8.6, "o"), (-28, -18, 3.5, 9, "g"), (-4, 4.5, 3.5, 9, "g")], "KpFrame", "KpGlass")
# ---- RUANG KERJA (y -17..-5)
for k, x in enumerate((-8.0, 0.0)):
    for yy in (-8.5, -14.5):
        sb("KpDesk", x, yy, 0.3, 5.0, 2.4, 2.6)
        box("KpDeskTop", x, yy, 2.9, 5.4, 2.8, 0.25)
        box("KpDark", x - 1.0, yy, 3.15, 1.6, 1.2, 0.9)
        box("KpScreen", x - 1.0, yy + (0.5 if yy < -10 else -0.5), 3.9, 1.5, 0.1, 0.8)
        cyl("KpChair", x, yy + (-2.2 if yy > -12 else 2.2), 0.3, 0.8, 1.6, 10)
# lemari arsip sepanjang dinding belakang
for k in range(5):
    sb("KpMetal", -9.0 + k * 2.6, by + 1.2, 0.3, 2.2, 1.8, 6.4)
sb("KpMetal", 3.6, by + 1.2, 0.3, 2.2, 1.8, 6.4)
# ---- sudut ramah anak (-30..-17, -17..-6)
box("KpRug", -23.5, -11.5, 0.3, 10.0, 8.5, 0.12)
box("KpRug2", -23.5, -11.5, 0.42, 6.0, 4.6, 0.06)
sb("KpToyShelf", -29.2, -11.5, 0.3, 1.4, 8.0, 3.6)
for k in range(6):
    box("KpToy%d" % (k % 4 + 1), -29.2, -14.6 + k * 1.3, 3.9, 1.0, 1.0, 1.0)
    ball("KpToy%d" % ((k + 1) % 4 + 1), -29.2, -14.6 + k * 1.3, 2.0, 0.5, 8)
for yy in (-9.0, -14.0):
    sb("KpToyTable", -23.5, yy, 0.3, 3.4, 2.4, 1.6)
    for sx in (-2.4, 2.4):
        cyl("KpToy%d" % ((int(yy) % 4) + 1), -23.5 + sx, yy, 0.3, 0.6, 1.0, 10)
ball("KpToy3", -26.5, -7.5, 1.5, 1.2, 10)
ball("KpToy3", -26.5, -7.5, 3.2, 0.8, 10)
sign("SUDUT ANAK", -29.1, -11.5, 8.0, 8.0, 1.1, "r", (255, 200, 60))
# kaca ruang rapat kecil di kanan
box("KpRug", 0.0, -11.5, 0.3, 11.0, 11.5, 0.05) if False else None

# ---- GARASI (x 6..30)
for i in range(2):                                              # marka bay kuning
    box("KpYellow", 12 + i * 12, 0, 0.3, 0.4, 24, 0.05)
box("KpYellow", 18, -10, 0.3, 14, 0.4, 0.05)
sb("KpMetal", 29.0, -4, 0.3, 1.6, 12, 7.0)                      # lemari perkakas
for k in range(5):
    box("KpNavy", 28.1, -8.4 + k * 2.4, 3.2, 0.2, 2.0, 0.3)
box("KpTire", 12, by + 1.3, 0.3, 2.4, 2.4, 0.8)
box("KpTire", 12, by + 1.3, 1.1, 2.4, 2.4, 0.8)
cyl("KpTire", 15, by + 1.5, 0.3, 1.3, 0.8, 14)
cyl("KpTire", 15, by + 1.5, 1.1, 1.3, 0.8, 14)
sb("KpMetal", 21, by + 1.2, 0.3, 8, 1.8, 3.2)
box("KpBoard", 18, by + 0.3, 5.0, 10, 0.2, 3.4)
sign("MOBIL PATROLI", 18, by + 0.45, 7.0, 9, 1.0, "f", (255, 255, 255))

# ---- lampu
for x in (-24, -12, 0):
    for y in (10, -2):
        box("KpLamp", x, y, H - 0.15, 4.0, 1.4, 0.15)
        lamp(x, y, H - 1.0, 0.3, 20)
for x in (-2, -14):
    lamp(x, -11, H - 1.0, 0.3, 18)
for x in (12, 24):
    box("KpLamp", x, 0, H - 0.15, 6.0, 1.4, 0.15)
    lamp(x, 0, H - 1.0, 0.3, 22)

# ---- prompt + NPC
prompt(-12, 6.8, 3.0, "polisi", "Mulai~bertugas~(Polisi)")
prompt(18, 10, 1.5, "mobil", "Ambil~mobil~patroli")
npc(-12, 1.5, "Pak~Budi", "Petugas~Piket", "polisi")
npc(-1.0, -11.5, "Bu~Sinta", "Staf~Administrasi", "kebaya~tosca")
npc(-26.5, -12.0, "Bu~Dewi", "Polwan~Pendamping~Anak", "polisi")
print(finish("kantor_polisi", "kantor_polisi.fbx"))
