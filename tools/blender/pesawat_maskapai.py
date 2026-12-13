# Pesawat penumpang "Bowing 7R7" maskapai AWAN AIR (nama plesetan, tanpa logo merek asli) untuk pekerjaan
# Pilot Maskapai di Bandara. Badan berongga: kabin bisa dimasuki (84 kursi 3-3), kokpit, dapur, toilet.
# Jalankan di Blender (MCP): exec(open(r"D:\ROBLOX STUDIO\tools\blender\pesawat_maskapai.py").read())
# Konvensi: 1 unit = 1 stud, hidung ke +Y, atas = +Z, tanah z = 0, tengah badan x = 0, pintu kiri = -X.
# Roblox (lokal model) = (x, z, -y). Satu objek per bahan (SM_Pm<Bahan>) -> satu MeshPart; warna di Studio.
# Keluaran: assets/blender/pesawat_maskapai.fbx + map/MaskapaiData.luau (kursi, pusat tiap MeshPart, ukuran).
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

ROOT = r"D:\ROBLOX STUDIO"
OUT_FBX = os.path.join(ROOT, "assets", "blender", "pesawat_maskapai.fbx")
WT = globals().get("WORKTREE", ROOT)
OUT_DATA = os.path.join(WT, "map", "MaskapaiData.luau")

# ------------------------------------------------------------------ ukuran utama
R = 8.6  # jari-jari luar badan
ZC = 12.4  # tinggi sumbu badan
WALL = 0.55
RI = R - WALL
FLOOR = 9.2  # lantai kabin
Y_NOSE0, Y_TIP = 34.0, 47.0  # mulai menyempit ke hidung / ujung hidung
Y_TAIL0, Y_END = -34.0, -61.0  # mulai menyempit ke ekor / ujung ekor
SEG = 40
ROWS, PITCH, ROW1 = 14, 3.4, 21.0
SEAT_X = (2.75, 4.6, 6.45)  # lorong lebar 3.7 stud (dulu 2.7) supaya pemain mudah lewat
WIN_Z = FLOOR + 4.6
DOOR_Y0, DOOR_Y1, DOOR_TOP = 26.6, 30.4, FLOOR + 7.4
Y_COCK = 31.2  # sekat kokpit (dulu 34: kokpit diperluas ke belakang, di depan pintu kiri)


def nose_k(y):
    t = (y - Y_NOSE0) / (Y_TIP - Y_NOSE0)
    return max(0.0, 1.0 - t ** 2.2) ** 0.5, -1.6 * t * t


def tail_k(y):
    t = (Y_TAIL0 - y) / (Y_TAIL0 - Y_END)
    return 1.0 - 0.86 * t ** 1.25, 5.0 * t ** 1.4


def profile(y):
    """(jari-jari, tinggi sumbu) badan pada posisi y."""
    if y > Y_NOSE0:
        k, dz = nose_k(min(y, Y_TIP))
        return R * k, ZC + dz
    if y < Y_TAIL0:
        k, dz = tail_k(max(y, Y_END))
        return R * k, ZC + dz
    return R, ZC


# ------------------------------------------------------------------ adegan
SCN = "PesawatMaskapai"
old = bpy.data.scenes.get(SCN)
if old:
    for o in list(old.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.scenes.remove(old)
WIN = bpy.context.window  # None saat dijalankan headless (blender --background --python)
if WIN:
    SC = bpy.data.scenes.new(SCN)
    PREV_SCENE = WIN.scene
    WIN.scene = SC  # depsgraph pengubah (solidify/boolean) harus dari adegan ini
else:
    SC = bpy.context.scene
    PREV_SCENE = SC
    for o in list(SC.objects):
        bpy.data.objects.remove(o, do_unlink=True)
for m in list(bpy.data.meshes):
    if m.users == 0:
        bpy.data.meshes.remove(m)

BM = {}


def bm(name):
    if name not in BM:
        BM[name] = bmesh.new()
    return BM[name]


def box(m, x0, x1, y0, y1, z0, z1):
    b = bm(m)
    r = bmesh.ops.create_cube(b, size=1.0)
    bmesh.ops.scale(b, vec=(x1 - x0, y1 - y0, z1 - z0), verts=r["verts"])
    bmesh.ops.translate(b, vec=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), verts=r["verts"])


def cyl_axis(m, p0, p1, r, seg=16, r1=None):
    """silinder dari p0 ke p1 (jari-jari r, ujung r1)."""
    b = bm(m)
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    res = bmesh.ops.create_cone(b, cap_ends=True, cap_tris=False, segments=seg, radius1=r,
                                radius2=(r if r1 is None else r1), depth=d.length)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(b, matrix=Matrix.Translation((p0 + p1) / 2) @ rot, verts=res["verts"])


def loft(m, rings, cap0=True, cap1=True):
    b = bm(m)
    vs = [[b.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    for a, c in zip(vs[:-1], vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            b.faces.new([a[i], a[j], c[j], c[i]])
    if cap0:
        b.faces.new(list(reversed(vs[0])))
    if cap1:
        b.faces.new(vs[-1])


def prism_y(m, pts, y0, y1):
    """poligon XZ (cembung) diekstrusi sepanjang Y."""
    b = bm(m)
    a = [b.verts.new((x, y0, z)) for (x, z) in pts]
    c = [b.verts.new((x, y1, z)) for (x, z) in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new([a[i], a[j], c[j], c[i]])
    b.faces.new(list(reversed(a)))
    b.faces.new(c)


def to_object(name, b):
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
    me = bpy.data.meshes.new(name)
    b.to_mesh(me)
    b.free()
    ob = bpy.data.objects.new(name, me)
    SC.collection.objects.link(ob)
    return ob


def apply_mods(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(old)


def boolean(ob, cutter, op):
    md = ob.modifiers.new("b", "BOOLEAN")
    md.operation = op
    md.solver = "EXACT"
    md.object = cutter
    apply_mods(ob)


# ------------------------------------------------------------------ cangkang badan
stations = []
for i in range(11):
    stations.append(Y_END + (Y_TAIL0 - Y_END) * (i / 10) ** 0.8)
stations += [0.0]
for i in range(13):
    stations.append(Y_NOSE0 + (Y_TIP - 0.04 - Y_NOSE0) * (i / 12) ** 0.55)
stations = sorted(set(round(s, 3) for s in stations))


def ring(y, scale=1.0):
    r, zc = profile(y)
    r *= scale
    return [(r * math.sin(2 * math.pi * k / SEG), y, zc + r * math.cos(2 * math.pi * k / SEG)) for k in range(SEG)]


b = bm("Shell")
rings = [ring(y) for y in stations]
vs = [[b.verts.new(p) for p in rg] for rg in rings]
for a, c in zip(vs[:-1], vs[1:]):
    for i in range(SEG):
        j = (i + 1) % SEG
        b.faces.new([a[i], a[j], c[j], c[i]])
tail_v = b.verts.new((0, Y_END - 0.4, profile(Y_END)[1]))
for i in range(SEG):
    b.faces.new([vs[0][(i + 1) % SEG], vs[0][i], tail_v])
tip = b.verts.new((0, Y_TIP, profile(Y_TIP)[1]))
for i in range(SEG):
    b.faces.new([vs[-1][i], vs[-1][(i + 1) % SEG], tip])
outer_copy = b.copy()
shell = to_object("Shell", b)
sol = shell.modifiers.new("s", "SOLIDIFY")
sol.thickness = WALL
sol.offset = -1.0
sol.use_even_offset = True
apply_mods(shell)
skin = to_object("Skin", outer_copy)

# ------------------------------------------------------------------ pemotong jendela, pintu, kaca depan
def rrect_x(m, x0, x1, cy, cz, w, h, r):
    pts = []
    for (ox, oz, a0) in [(w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)]:
        for i in range(5):
            a = math.radians(a0 + 90 * i / 4)
            pts.append((cy + ox + math.cos(a) * r, cz + oz + math.sin(a) * r))
    b = bm(m)
    a = [b.verts.new((x0, y, z)) for (y, z) in pts]
    c = [b.verts.new((x1, y, z)) for (y, z) in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new([a[i], a[j], c[j], c[i]])
    b.faces.new(list(reversed(a)))
    b.faces.new(c)


rows_y = [ROW1 - i * PITCH for i in range(ROWS)]
win_y = [y + 0.3 for y in rows_y] + [ROW1 + PITCH + 0.3]
for side in (-1, 1):
    for y in win_y:
        rrect_x("CutWin", side * 6.2, side * 10.5, y, WIN_Z, 1.25, 1.9, 0.55)
    if side == 1:
        rrect_x("CutWin", 6.2, 10.5, 28.5, WIN_Z, 1.25, 1.9, 0.55)  # jendela kecil di sisi kanan depan
# kaca depan kokpit: 4 panel
for (xa, xb) in [(-6.6, -3.1), (-2.9, -0.15), (0.15, 2.9), (3.1, 6.6)]:
    box("CutWin", xa, xb, 41.6, 46.0, 14.0, 16.3)
# jendela samping kokpit: 2 panel bersudut per sisi, setinggi & segaris kaca depan (menyambung, bukan jendela bulat)
SIDE_PANES = [(39.25, 41.45), (36.9, 39.05)]
for side in (-1, 1):
    for (ya, yb) in SIDE_PANES:
        xa, xb = sorted((side * 5.0, side * 10.5))
        box("CutWin", xa, xb, ya, yb, 14.0, 16.3)
# pintu kiri depan
rrect_x("CutDoor", -10.5, -6.0, (DOOR_Y0 + DOOR_Y1) / 2, (FLOOR + DOOR_TOP) / 2, DOOR_Y1 - DOOR_Y0, DOOR_TOP - FLOOR, 0.9)
cut_win = to_object("CutWin", BM.pop("CutWin"))
cut_door = to_object("CutDoor", BM.pop("CutDoor"))

door_leaf = shell.copy()
door_leaf.data = shell.data.copy()
SC.collection.objects.link(door_leaf)
boolean(door_leaf, cut_door, "INTERSECT")
door_leaf.name = "Door"
boolean(shell, cut_win, "DIFFERENCE")
boolean(shell, cut_door, "DIFFERENCE")
boolean(skin, cut_win, "INTERSECT")
skin.name = "Glass"
# buang tutup dalam + dinding terowongan pemotong jendela samping kokpit: kalau tidak, tampak seperti kaca hantu dari kokpit
_b = bmesh.new()
_b.from_mesh(skin.data)
_kill = []
_planes = {0: {5.0}, 1: {y for pane in SIDE_PANES for y in pane}, 2: {14.0, 16.3}}
for f in _b.faces:
    c = f.calc_center_median()
    if not (36.0 < c.y < 41.6 and abs(c.x) > 3.0):
        continue
    for ax, vals in _planes.items():
        co = [abs(v.co[ax]) if ax == 0 else v.co[ax] for v in f.verts]
        if max(co) - min(co) < 1e-3 and any(abs(co[0] - val) < 1e-3 for val in vals):
            _kill.append(f)  # tutup/dinding terowongan pemotong di dalam badan
            break
bmesh.ops.delete(_b, geom=_kill, context="FACES")
_b.to_mesh(skin.data)
_b.free()
bpy.data.objects.remove(cut_win, do_unlink=True)
bpy.data.objects.remove(cut_door, do_unlink=True)

# ------------------------------------------------------------------ cat badan: putih atas, perut abu, garis biru
def classify_shell(ob):
    me = ob.data
    names = ["Badan", "Dinding", "Perut", "Garis", "Livery"]
    for nm in names:
        mat = bpy.data.materials.get("PM_" + nm) or bpy.data.materials.new("PM_" + nm)
        if mat.name not in [m.name for m in me.materials]:
            me.materials.append(mat)
    idx = {m.name[3:]: i for i, m in enumerate(me.materials)}
    for p in me.polygons:
        c = p.center
        r, zc = profile(c.y)
        d = Vector((c.x, 0, c.z - zc))
        dist = d.length
        outward = d.normalized().dot(p.normal) if dist > 1e-4 else 0
        if dist < r - 0.28 or outward < 0.2:
            p.material_index = idx["Dinding"]
            continue
        rel = (c.z - zc) / max(r, 0.5)
        if c.y < Y_TAIL0 - 6 and rel > -0.2:
            p.material_index = idx["Livery"]
        elif rel < -0.55:
            p.material_index = idx["Perut"]
        elif -0.33 < rel < -0.18 and c.y < 40:
            p.material_index = idx["Garis"]
        else:
            p.material_index = idx["Badan"]


classify_shell(shell)

# ------------------------------------------------------------------ sayap, ekor, mesin, roda
def airfoil(cx, ly, chord, z, th, n=8):
    """penampang sayap (x tetap), tepi depan di ly, mengarah ke -Y."""
    pts = []
    for i in range(n + 1):
        t = i / n
        yy = ly - chord * t
        half = th * 0.5 * (math.sin(math.pi * min(1.0, t * 1.15)) ** 0.6) if t < 0.99 else 0.02
        pts.append((cx, yy, z + half))
    for i in range(n - 1, 0, -1):
        t = i / n
        yy = ly - chord * t
        half = th * 0.5 * (math.sin(math.pi * min(1.0, t * 1.15)) ** 0.6)
        pts.append((cx, yy, z - half * 0.55))
    return pts


def vfoil(cy_le, chord, x0, z, th, n=8):
    """penampang sirip tegak pada tinggi z."""
    pts = []
    for i in range(n + 1):
        t = i / n
        half = th * 0.5 * (math.sin(math.pi * min(1.0, t * 1.15)) ** 0.6) if t < 0.99 else 0.02
        pts.append((x0 + half, cy_le - chord * t, z))
    for i in range(n - 1, 0, -1):
        t = i / n
        half = th * 0.5 * (math.sin(math.pi * min(1.0, t * 1.15)) ** 0.6)
        pts.append((x0 - half, cy_le - chord * t, z))
    return pts


WING_Z = ZC - 5.4
for side in (-1, 1):
    secs = []
    for (s, ly, chord, dz, th) in [(0.0, 9.0, 22.0, 0.0, 1.8), (7.5, 8.2, 19.5, 0.3, 1.6), (16.0, 3.5, 12.0, 1.2, 1.1),
                                   (41.0, -8.5, 5.0, 3.4, 0.5)]:
        secs.append(airfoil(side * s, ly, chord, WING_Z + dz, th))
    if side < 0:
        secs = [list(reversed(p)) for p in secs]
    loft("Sayap", secs)
    # winglet
    wl = []
    for (h, ly, chord, th) in [(0.0, -8.5, 5.0, 0.5), (5.2, -11.8, 2.6, 0.3)]:
        pts = vfoil(ly, chord, side * (41.0 + h * 0.18), WING_Z + 3.4 + h, th)
        wl.append(pts if side > 0 else list(reversed(pts)))
    loft("Livery", wl)
    # stabilizer datar
    st = []
    for (s, ly, chord, th) in [(0.0, -49.0, 10.0, 0.8), (15.5, -57.5, 3.6, 0.35)]:
        st.append(airfoil(side * s, ly, chord, ZC + 3.4, th))
    if side < 0:
        st = [list(reversed(p)) for p in st]
    loft("Sayap", st)

# sirip tegak
fin = []
for (h, ly, chord, th) in [(0.0, -38.0, 17.0, 1.1), (6.0, -45.0, 12.0, 0.9), (18.0, -56.0, 6.0, 0.5)]:
    fin.append(vfoil(ly, chord, 0.0, ZC + 6.5 + h, th))
loft("Livery", fin)

# mesin di bawah sayap
for side in (-1, 1):
    ex, ez = side * 14.0, WING_Z - 3.6
    nac = []
    for (y, r) in [(13.6, 2.85), (13.9, 3.15), (12.6, 3.35), (8.0, 3.3), (4.5, 3.0), (2.6, 2.3), (1.6, 1.6)]:
        nac.append([(ex + r * math.sin(2 * math.pi * k / 24), y, ez + r * math.cos(2 * math.pi * k / 24)) for k in range(24)])
    nac = list(reversed(nac))
    loft("Mesin", nac, cap0=True, cap1=False)
    cyl_axis("Hitam", (ex, 13.3, ez), (ex, 13.8, ez), 2.75, 24)  # lubang masuk gelap
    cyl_axis("Logam", (ex, 13.85, ez), (ex, 15.1, ez), 0.9, 16, r1=0.05)  # spinner
    cyl_axis("Hitam", (ex, 1.0, ez), (ex, 1.7, ez), 1.45, 16)  # knalpot
    box("Sayap", ex - 0.35, ex + 0.35, 1.5, 9.0, ez + 2.9, WING_Z + 0.2)  # pylon
    # pita warna mesin
    ring_pts = []
    for (y, r) in [(11.0, 3.4), (9.4, 3.38)]:
        ring_pts.append([(ex + r * math.sin(2 * math.pi * k / 24), y, ez + r * math.cos(2 * math.pi * k / 24)) for k in range(24)])
    loft("Livery", ring_pts)

# roda pendarat
def wheel(cx, cy, r=1.9, w=1.2):
    cyl_axis("Hitam", (cx - w / 2, cy, r), (cx + w / 2, cy, r), r, 20)
    cyl_axis("Logam", (cx - w / 2 - 0.05, cy, r), (cx + w / 2 + 0.05, cy, r), r * 0.5, 12)


for side in (-1, 1):
    for dx in (4.4, 6.6):
        wheel(side * dx, -6.0)
    cyl_axis("Logam", (side * 5.5, -6.0, 1.9), (side * 5.5, -5.0, WING_Z), 0.45, 10)
    box("Logam", side * 4.4 - 0.2, side * 6.6 + 0.2, -6.4, -5.6, 1.7, 2.1)
for dx in (-0.8, 0.8):
    wheel(dx, 39.0, 1.3, 0.8)
cyl_axis("Logam", (0, 39.0, 1.3), (0, 38.5, ZC - 6.8), 0.35, 10)

# lampu navigasi (merah kiri, hijau kanan) dan lampu kedip
box("LampuMerah", -41.5, -40.9, -8.4, -7.8, WING_Z + 3.3, WING_Z + 3.9)
box("LampuHijau", 40.9, 41.5, -8.4, -7.8, WING_Z + 3.3, WING_Z + 3.9)

# ------------------------------------------------------------------ interior kabin
Y_CAB0 = -30.5
box("Karpet", -7.25, 7.25, Y_CAB0, 34.2, FLOOR - 0.25, FLOOR)
box("Karpet", -6.2, 6.2, 34.2, 41.0, FLOOR - 0.25, FLOOR)
# lorong bergaris lampu
box("Lampu", -0.08, 0.08, Y_CAB0 + 4, 23.0, FLOOR, FLOOR + 0.03)

seats = []
for ry in rows_y:
    for side in (-1, 1):
        for sx in SEAT_X:
            x = side * sx
            box("Jok", x - 0.88, x + 0.88, ry - 0.9, ry + 0.95, FLOOR + 1.35, FLOOR + 1.9)  # dudukan
            box("Jok", x - 0.88, x + 0.88, ry - 1.4, ry - 0.9, FLOOR + 1.6, FLOOR + 5.0)  # sandaran
            box("Kepala", x - 0.65, x + 0.65, ry - 1.47, ry - 1.38, FLOOR + 4.1, FLOOR + 4.9)  # kain sandaran kepala
            seats.append((x, ry, FLOOR + 1.9))
        for k, ax in enumerate((1.8, 3.675, 5.525, 7.35)):
            x = side * ax
            if k == 3:
                x = side * 7.3
            box("Rangka", x - 0.12, x + 0.12, ry - 1.2, ry + 0.8, FLOOR + 1.9, FLOOR + 2.55)
        box("Rangka", side * 1.9, side * 7.25, ry - 0.4, ry + 0.3, FLOOR, FLOOR + 1.35) if side > 0 else box(
            "Rangka", -7.25, -1.9, ry - 0.4, ry + 0.3, FLOOR, FLOOR + 1.35)

# bagasi atas + plafon + lampu plafon
for side in (-1, 1):
    pts = [(3.3, 16.3), (7.0, 16.3), (5.35, 18.45), (3.3, 18.6)]
    if side < 0:
        pts = [(-x, z) for (x, z) in reversed(pts)]
    prism_y("Bagasi", pts, -24.8, 22.8)
    box("Lampu", side * 3.25 - 0.06, side * 3.25 + 0.06, -24.8, 22.8, 16.3, 16.36)
box("Plafon", -3.35, 3.35, -24.8, 23.5, 18.6, 18.8)
for i in range(9):
    y = -22 + i * 5.4
    box("Lampu", -1.0, 1.0, y - 0.6, y + 0.6, 18.55, 18.6)

# sekat: kokpit (Y_COCK), belakang (y -30.5), pembatas depan kabin (y 23.6)
def bulkhead(m, y, th, door_w=None, door_top=None):
    r, zc = profile(y)
    ri = r - WALL - 0.05
    a0 = math.acos(max(-1.0, min(1.0, (FLOOR - zc) / ri)))
    pts = []
    n = 28
    for i in range(n + 1):
        a = -a0 + 2 * a0 * i / n  # dari kiri bawah, lewat atas, ke kanan bawah
        pts.append((ri * math.sin(a), zc + ri * math.cos(a)))
    pts = list(reversed(pts))  # mulai kanan bawah... balik agar urutan kanan->kiri lewat atas
    if door_w:
        pts += [(-door_w / 2, FLOOR), (-door_w / 2, door_top), (door_w / 2, door_top), (door_w / 2, FLOOR)]
    b = bm(m)
    f = [b.verts.new((x, y + th / 2, z)) for (x, z) in pts]
    k = [b.verts.new((x, y - th / 2, z)) for (x, z) in pts]
    nn = len(pts)
    for i in range(nn):
        j = (i + 1) % nn
        b.faces.new([f[i], f[j], k[j], k[i]])
    ff = b.faces.new(f)
    fk = b.faces.new(list(reversed(k)))
    bmesh.ops.triangulate(b, faces=[ff, fk])


bulkhead("Sekat", Y_COCK, 0.4, 2.8, FLOOR + 7.0)
bulkhead("Sekat", Y_CAB0, 0.4)
for side in (-1, 1):
    x0, x1 = sorted((side * 1.9, side * 7.0))
    box("Sekat", x0, x1, 23.4, 23.8, FLOOR, FLOOR + 6.8)

# dapur depan (kanan), kursi pramugari, toilet + dapur belakang
box("Galley", 3.4, 7.0, 24.6, 30.8, FLOOR, FLOOR + 3.4)
box("Galley", 3.9, 6.8, 24.6, 30.8, FLOOR + 5.4, FLOOR + 7.2)
box("GalleyGelap", 3.39, 3.42, 25.0, 30.4, FLOOR + 3.5, FLOOR + 5.3)
box("Rangka", -6.8, -5.6, 24.1, 26.3, FLOOR, FLOOR + 1.8)  # kursi lipat pramugari
for side in (-1, 1):
    x0, x1 = sorted((side * 1.9, side * 6.9))
    box("Toilet", x0, x1, -29.9, -25.6, FLOOR, FLOOR + 7.6)
box("Galley", -1.8, 1.8, -30.2, -28.8, FLOOR, FLOOR + 3.4)
box("Galley", -1.8, 1.8, -30.2, -29.4, FLOOR + 5.2, FLOOR + 7.0)

# ------------------------------------------------------------------ kokpit
box("Kokpit", -5.6, 5.6, 40.6, 41.9, FLOOR, FLOOR + 3.9)  # panel instrumen
box("Kokpit", -5.8, 5.8, 40.1, 42.3, FLOOR + 3.9, FLOOR + 4.45)  # pelindung silau
box("Kokpit", -0.85, 0.85, 37.0, 40.6, FLOOR, FLOOR + 2.4)  # pedestal tengah
box("Kokpit", -2.2, 2.2, 36.4, 40.0, 17.6, 18.3)  # panel atas
for dx in (-0.45, -0.15, 0.15, 0.45):
    box("Logam", dx - 0.08, dx + 0.08, 38.6, 38.9, FLOOR + 2.4, FLOOR + 3.3)  # tuas gas
for side in (-1, 1):
    x = side * 2.5
    box("KursiPilot", x - 1.0, x + 1.0, 36.3, 38.2, FLOOR + 1.2, FLOOR + 1.8)
    box("KursiPilot", x - 1.0, x + 1.0, 35.7, 36.3, FLOOR + 1.5, FLOOR + 5.2)
    box("Rangka", x - 0.3, x + 0.3, 36.8, 37.6, FLOOR, FLOOR + 1.2)
    box("Kokpit", x - 0.15, x + 0.15, 39.6, 40.6, FLOOR + 2.2, FLOOR + 2.6)  # tiang kemudi
    box("Kokpit", x - 0.8, x + 0.8, 39.5, 39.7, FLOOR + 2.4, FLOOR + 3.0)  # kemudi
    box("Kokpit", side * 4.6 - 0.7, side * 4.6 + 0.7, 36.0, 40.5, FLOOR, FLOOR + 2.6)  # konsol samping
pilot_seats = [(-2.5, 37.25, FLOOR + 1.8), (2.5, 37.25, FLOOR + 1.8)]

# ------------------------------------------------------------------ ubah ke objek per bahan
objs = {}
for name in list(BM.keys()):
    if name in ("Shell",):
        continue
    objs[name] = to_object("SM_Pm" + name, BM.pop(name))

# cangkang dipisah per bahan
me = shell.data
for mi, mat in enumerate(me.materials):
    nm = mat.name[3:]
    b = bmesh.new()
    b.from_mesh(me)
    kill = [f for f in b.faces if f.material_index != mi]
    bmesh.ops.delete(b, geom=kill, context="FACES")
    loose = [v for v in b.verts if not v.link_faces]
    bmesh.ops.delete(b, geom=loose, context="VERTS")
    if len(b.faces) == 0:
        b.free()
        continue
    key = "Shell" + nm
    ob = to_object("SM_Pm" + key, b)
    objs[key] = ob
bpy.data.objects.remove(shell, do_unlink=True)
door_leaf.name = "SM_PmPintu"
door_leaf.data.materials.clear()
objs["Pintu"] = door_leaf
skin.name = "SM_PmKaca"
skin.data.materials.clear()
objs["Kaca"] = skin

# ------------------------------------------------------------------ data + ekspor
def bbox(ob):
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for v in ob.data.vertices:
        mn = Vector(map(min, mn, v.co))
        mx = Vector(map(max, mx, v.co))
    return mn, mx


info = {}
tris = 0
lines = ["--!strict", "-- MaskapaiData: dibuat otomatis oleh tools/blender/pesawat_maskapai.py (jangan diedit tangan).",
         "-- Koordinat LOKAL model Roblox (x, z_blender, -y_blender); asal = tanah di bawah sumbu badan, hidung ke -Z.",
         "local D = {}", "", "D.PARTS = {"]
for key in sorted(objs):
    ob = objs[key]
    mn, mx = bbox(ob)
    c = (mn + mx) / 2
    s = mx - mn
    t = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    tris += t
    info[key] = t
    lines.append(f'\t{key} = {{ center = Vector3.new({c.x:.3f}, {c.z:.3f}, {-c.y:.3f}), size = Vector3.new({s.x:.3f}, {s.z:.3f}, {s.y:.3f}) }},')
lines.append("}")
lines.append("")
lines.append("-- titik duduk (atas jok) kursi penumpang, baris 1 = depan; urutan: baris, lalu kiri (x-) ke kanan (x+)")
lines.append("D.SEATS = {")
for (x, y, z) in seats:
    lines.append(f"\tVector3.new({x:.2f}, {z:.2f}, {-y:.2f}),")
lines.append("}")
lines.append("D.PILOT_SEATS = {")
for (x, y, z) in pilot_seats:
    lines.append(f"\tVector3.new({x:.2f}, {z:.2f}, {-y:.2f}),")
lines.append("}")
lines.append(f"D.FLOOR = {FLOOR}")
lines.append(f"D.ZC = {ZC}")
lines.append(f"D.RADIUS = {R}")
lines.append(f"D.ROWS = {ROWS}")
lines.append(f"D.ROW1_Z = {-ROW1}")
lines.append(f"D.PITCH = {PITCH}")
lines.append(f"D.DOOR = {{ zFront = {-DOOR_Y1}, zBack = {-DOOR_Y0}, top = {DOOR_TOP}, x = {-R} }}")
lines.append(f"D.CABIN_Z = {{ {-Y_COCK}, {-Y_CAB0} }} -- sekat kokpit .. sekat belakang")
lines.append(f"D.COCKPIT_Z = {{ {-41.9}, {-Y_COCK} }}")
lines.append(f"D.WIN_Y = {WIN_Z}")
lines.append(f"D.NOSE_Z = {-Y_TIP}")
lines.append(f"D.TAIL_Z = {-Y_END}")
lines.append("")
lines.append("return D")
with open(OUT_DATA, "w", newline="\n") as fh:
    fh.write("\n".join(lines) + "\n")

# Bagian dalam kabin dibuat dua sisi (salinan wajah terbalik): MeshPart Roblox hanya menggambar sisi depan,
# dan arah normal dinding hasil solidify/prisma tidak seragam, sehingga dari dalam kabin dinding tampak bolong.
import bmesh
for key in ("ShellDinding", "Bagasi", "Plafon", "Sekat", "Galley", "GalleyGelap", "Toilet", "Kokpit"):
    ob = SC.objects.get("SM_Pm" + key)
    if ob is None or ob.get("dua_sisi"):
        continue
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    dup = bmesh.ops.duplicate(bm, geom=list(bm.faces))
    new_faces = [g for g in dup["geom"] if isinstance(g, bmesh.types.BMFace)]
    bmesh.ops.reverse_faces(bm, faces=new_faces)
    bm.to_mesh(ob.data)
    bm.free()
    ob["dua_sisi"] = True

try:
    bpy.ops.export_scene.fbx(filepath=OUT_FBX, use_selection=False, object_types={"MESH"},
                             axis_forward="-Z", axis_up="Y", apply_scale_options="FBX_SCALE_ALL",
                             global_scale=1.0, bake_space_transform=False, add_leaf_bones=False)
finally:
    if WIN:
        WIN.scene = PREV_SCENE
print("tris", tris, info)
