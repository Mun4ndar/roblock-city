# Empat toko berdiri sendiri gaya Brookhaven (bukan ruko, bukan rumah): Swalayan, Pizza Pelangi, Bank Kota, Toko Elektronik.
# Satu lantai beratap pelana, interior bisa dimasuki. Depan = +Y. Asal Blender di tengah deretan, lantai z=0.
exec(compile(open(r"D:\ROBLOX STUDIO\.claude\worktrees\mystifying-khorana-31a9c8\tools\blender\kompleks_lib.py", encoding="utf8").read(), "kompleks_lib.py", "exec"))

reset("TokoKota")
BW, D, T, H = 22.0, 20.0, 0.8, 10.0
GAP = 6.0
HD = D / 2
fy, by = HD - T / 2, -HD + T / 2
CX = [-(1.5 * (BW + GAP)) + i * (BW + GAP) for i in range(4)]
NAMES = ["SWALAYAN ROBLOCK", "PIZZA PELANGI", "BANK KOTA", "TOKO ELEKTRONIK"]
ROOFS = ["TkRoof1", "TkRoof2", "TkRoof3", "TkRoof4"]


def gable(m, cx, w, d, z0, h, over=1.2):
    """atap pelana (prisma segitiga, punggung sepanjang X) menutupi w x d."""
    b = bm(m)
    hw, hd = w / 2 + over, d / 2 + over
    v = [b.verts.new((cx - hw, -hd, z0)), b.verts.new((cx + hw, -hd, z0)), b.verts.new((cx + hw, hd, z0)), b.verts.new((cx - hw, hd, z0)),
         b.verts.new((cx - hw, 0, z0 + h)), b.verts.new((cx + hw, 0, z0 + h))]
    b.faces.new([v[0], v[3], v[2], v[1]])
    b.faces.new([v[0], v[1], v[5], v[4]])
    b.faces.new([v[3], v[4], v[5], v[2]])
    b.faces.new([v[0], v[4], v[3]])
    b.faces.new([v[1], v[2], v[5]])


def counter(cx, y, w, mat="TkCounter"):
    sb(mat, cx, y, 0.3, w, 2.2, 3.4)
    box("TkTop", cx, y, 3.7, w + 0.5, 2.7, 0.25)


def shelf(cx, y, w, tiers=4):
    sb("TkWood", cx, y, 0.3, w, 1.6, 0.3)
    for t in range(tiers):
        z = 1.0 + t * 1.6
        box("TkWood", cx, y, z, w, 1.6, 0.2)
        for j in range(int(w / 1.2)):
            box("TkC%d" % ((j + t * 2 + int(cx)) % 6 + 1), cx - w / 2 + 0.7 + j * 1.2, y, z + 0.2, 0.9, 1.1, 0.9 + (j % 3) * 0.2)
    kol(cx - w / 2, cx + w / 2, y - 0.8, y + 0.8, 0.3, 7.0)


def pot(x, y):
    cyl("TkPot", x, y, 0.3, 0.8, 1.4, 12)
    ball("TkLeaf", x, y, 2.6, 1.2, 10)
    kol(x - 0.8, x + 0.8, y - 0.8, y + 0.8, 0.3, 1.9)


for i, cx in enumerate(CX):
    p = "TkP%d" % (i + 1)
    a = "TkAcc%d" % (i + 1)
    hw = BW / 2
    box("TkStone", cx, 0, -0.6, BW + 1.6, D + 1.6, 0.6)
    box("TkFl%d" % (i + 1), cx, 0, 0, BW - T, D - T, 0.3)
    kol(cx - hw, cx + hw, -HD, HD, -0.6, 0.3)
    box("TkCeil", cx, 0, H, BW, D, 0.5)
    kol(cx - hw, cx + hw, -HD, HD, H, H + 0.5)
    gable(ROOFS[i], cx, BW, D, H + 0.5, 5.0)
    box(a, cx, HD + 0.3, H - 1.8, BW + 0.8, 0.7, 1.8)
    wall(p, "x", fy, cx - hw, cx + hw, T, 0.3, H + 0.5,
         [(cx - 8.5, cx - 2.5, 0.3, 8.8, "o"), (cx + 0.5, cx + 9.0, 1.8, 7.8, "g")], "TkFrame", "TkGlass")
    wall(p, "x", by, cx - hw, cx + hw, T, 0.3, H + 0.5, [(cx - 5, cx + 5, 4, 8, "g")], "TkFrame", "TkGlass")
    for s in (-1, 1):
        wall(p, "y", cx + s * (hw - T / 2), -HD, HD, T, 0.3, H + 0.5, [(-5, 5, 3.5, 7.8, "g")], "TkFrame", "TkGlass")
    # segitiga depan-belakang (tutup atap) diisi dinding
    for s in (-1, 1):
        box(p, cx, s * (HD - 0.2), H + 0.5, BW - 1.0, 0.4, 0.3)
    box("TkSignB%d" % (i + 1), cx, HD + 0.9, H + 0.3, 16.0, 0.6, 2.4)
    sign(NAMES[i], cx, HD + 1.22, H + 1.5, 15.0, 2.0, "f", (255, 255, 255))
    box(a, cx - 5.5, HD + 1.8, 9.2, 9.0, 3.2, 0.3)                      # kanopi pintu
    box("TkTrim", cx - 5.5, HD + 3.5, 8.8, 9.0, 0.3, 0.9)
    for sx in (-9.6, -1.6):
        cyl("TkTrim", cx + sx, HD + 3.2, 0.3, 0.25, 8.9, 10)
    pot(cx + 10.0, HD + 2.2)
    for k in range(3):
        box("TkLamp", cx - 5 + k * 5, 0, H - 0.15, 3.0, 1.0, 0.15)
        lamp(cx - 5 + k * 5, 0, H - 1.0, 0.3, 14)

# ---- 1. SWALAYAN
c = CX[0]
for k, yy in enumerate((1.0, -3.5)):
    shelf(c - 3.0, yy, 7.0)
    shelf(c + 5.0, yy, 6.0)
for k in range(4):
    sb("TkChrome", c - 7.2 + k * 3.4, by + 1.2, 0.3, 3.0, 1.5, 7.0)
    box("TkIce", c - 7.2 + k * 3.4, by + 1.95, 0.8, 2.6, 0.1, 5.8)
for k in range(2):
    counter(c + 5.5 - k * 0.0, 6.5 - k * 0.0, 5.0) if k == 0 else None
box("TkDark", c + 5.5, 6.5, 4.0, 1.6, 1.2, 0.9)
sb("TkCart", c - 7.5, 6.0, 0.3, 2.4, 3.2, 3.0)
box("TkCart", c - 7.5, 6.0, 3.3, 2.6, 3.4, 0.2)
npc(c + 5.5, 4.4, "Kak~Dewi", "Kasir", "kaos~garis")
# ---- 2. PIZZA
c = CX[1]
sb("TkCounter", c + 1.0, -5.0, 0.3, 14.0, 2.4, 3.6)
box("TkTop", c + 1.0, -5.0, 3.9, 14.6, 2.9, 0.25)
for k in range(4):
    cyl("TkC%d" % (k + 1), c - 2.0 + k * 2.4, -5.0, 4.15, 1.0, 0.2, 14)
sb("TkBrick", c - 6.5, by + 1.6, 0.3, 4.0, 3.0, 4.5)                     # tungku pizza
dome("TkBrick", c - 6.5, by + 1.6, 4.8, 2.2, 1.6, 16)
box("TkDark", c - 6.5, by + 3.2, 1.2, 1.8, 0.3, 1.8)
for k, (x, y) in enumerate(((-6.0, 3.0), (-6.0, 7.5), (2.0, 3.0), (2.0, 7.5), (8.0, 3.0))):
    cyl("TkWood", c + x, y, 0.3, 0.2, 2.2, 8)
    cyl("TkTop", c + x, y, 2.5, 1.5, 0.25, 18)
    kol(c + x - 1.5, c + x + 1.5, y - 1.5, y + 1.5, 0.3, 2.75)
    for s in (-1, 1):
        cyl("TkWood", c + x + s * 2.4, y, 0.3, 0.2, 1.4, 6)
        cyl("TkAcc2", c + x + s * 2.4, y, 1.7, 0.7, 0.3, 12)
box("TkBoard", c + 6.0, by + 0.4, 5.0, 7.0, 0.2, 3.4)
npc(c + 1.0, -7.0, "Mas~Rio", "Koki~Pizza", "kaos~garis")
# ---- 3. BANK
c = CX[2]
for k in range(3):
    sb("TkCounter", c - 6.0 + k * 6.0, -2.0, 0.3, 4.4, 2.2, 3.4)
    box("TkTop", c - 6.0 + k * 6.0, -2.0, 3.7, 4.9, 2.7, 0.25)
    box("TkGlass", c - 6.0 + k * 6.0, -3.2, 3.95, 4.4, 0.15, 3.2)
    box("TkDark", c - 6.0 + k * 6.0, -1.2, 3.95, 1.4, 1.0, 0.8)
box("TkVault", c, by + 0.7, 0.3, 10.0, 0.4, 7.5)                          # pintu brankas hiasan
cyl("TkMetal", c, by + 1.1, 3.0, 2.4, 0.5, 20)
kol(c - 5, c + 5, by, by + 0.8, 0.3, 7.8)
for k in range(2):
    sb("TkSeat", c - 6.0 + k * 12.0, 5.5, 0.3, 4.4, 1.8, 1.4)
    box("TkSeat", c - 6.0 + k * 12.0, 4.7, 0.3, 4.4, 0.4, 3.0)
sb("TkMetal", c + 9.0, by + 1.2, 0.3, 1.6, 1.4, 5.8)                      # ATM
box("TkScreen", c + 9.0, by + 1.95, 3.8, 1.2, 0.1, 1.2)
for x in (-8.5, 8.5):
    pot(c + x, 8.0)
npc(c - 6.0, -4.0, "Bu~Maya", "Teller", "batik~mega")
# ---- 4. ELEKTRONIK
c = CX[3]
for k in range(3):
    box("TkWood", c, by + 1.0, 1.4 + k * 2.4, 14.0, 1.6, 0.2)
    for j in range(5):
        box("TkDark", c - 5.4 + j * 2.7, by + 1.0, 1.6 + k * 2.4, 2.2, 0.3, 1.6)
        box("TkScr%d" % ((j + k) % 3 + 1), c - 5.4 + j * 2.7, by + 1.17, 1.8 + k * 2.4, 2.0, 0.1, 1.3)
sb("TkWood", c, by + 0.5, 0.3, 14.0, 0.4, 7.0)
for k in range(2):
    sb("TkCounter", c - 4.0 + k * 8.0, 0.0, 0.3, 6.0, 2.4, 3.2)
    box("TkTop", c - 4.0 + k * 8.0, 0.0, 3.5, 6.5, 2.9, 0.25)
    for j in range(3):
        box("TkDark", c - 5.5 + k * 8.0 + j * 1.6, 0.0, 3.75, 1.1, 0.7, 0.2)
        box("TkScr%d" % (j + 1), c - 5.5 + k * 8.0 + j * 1.6, 0.0, 3.95, 0.9, 0.5, 0.05)
counter(c + 5.0, 6.5, 5.5)
npc(c + 5.0, 4.5, "Mas~Andi", "Penjaga~Toko", "kaos~garis")

print(finish("toko_kota", "toko_kota.fbx"))
