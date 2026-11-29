# ROBLOCK: katalog perabot isi rumah (menata rumah). 1 unit = 1 stud.
# Jalankan:  blender -b -P tools/blender/perabot_dekor.py -- <keluaran.fbx> [<pratinjau.png>] [<data.json>]
# Konvensi tiap perabot: pusat alas (lantai) = titik asal bagian itu; lebar = X, kedalaman = Y,
# DEPAN = -Y Blender (jadi +Z di Roblox), punggung = +Y, atas = +Z. Tiap bahan = satu objek bernama
# "<id>__<Bahan>" (jadi satu MeshPart); "<id>__Ref" = pelat tipis seukuran jejak lantai untuk
# menentukan titik asal & arah saat dipasang ulang di Studio. Perabot dibuat setangkup kiri-kanan
# (Roblox memantulkan sumbu X saat impor FBX).
import bpy, bmesh, math, sys, json
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if len(argv) > 0 else "perabot_dekor.fbx"
PNG = argv[1] if len(argv) > 1 else None
DATA = argv[2] if len(argv) > 2 else None

# ---------------------------------------------------------------- alat bentuk

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
SC = bpy.context.scene
BM = {}
CUR = {"id": "", "ox": 0.0, "oy": 0.0}
ORDER = []


def bm(mat):
    key = CUR["id"] + "__" + mat
    if key not in BM:
        BM[key] = bmesh.new()
        BM[key].verts.layers.int.new("moved")  # penanda titik yang sudah dipindah (dibuat sebelum ada titik)
    return BM[key]


def _place(b, verts, cx, cy, z0, sx, sy, sz, rot=None):
    bmesh.ops.scale(b, vec=(sx, sy, sz), verts=verts)
    if rot is not None:
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=rot, verts=verts)
    bmesh.ops.translate(b, vec=(cx + CUR["ox"], cy + CUR["oy"], z0), verts=verts)


def box(mat, cx, cy, z0, sx, sy, sz, bev=0.07, rx=0.0, ry=0.0, rz=0.0):
    """kotak berpinggul kecil. (cx, cy) = tengah alas, z0 = tinggi alas."""
    b = bm(mat)
    res = bmesh.ops.create_cube(b, size=1.0)
    verts = res["verts"]
    bmesh.ops.scale(b, vec=(sx, sy, sz), verts=verts)
    edges = list({e for v in verts for e in v.link_edges})
    bv = min(bev, min(sx, sy, sz) / 2.6)
    if bv > 0.012:
        bmesh.ops.bevel(b, geom=edges, offset=bv, segments=1, affect="EDGES")
    return _finish_box(b, mat, cx, cy, z0, sz, rx, ry, rz)


def _finish_box(b, mat, cx, cy, z0, sz, rx, ry, rz):
    # kotak dibuat di sekitar asal; pindahkan semua titik yang masih "baru" (tanpa penanda)
    layer = b.verts.layers.int.get("moved")
    fresh = [v for v in b.verts if v[layer] == 0]
    rot = Matrix.Identity(3)
    if rx:
        rot = Matrix.Rotation(rx, 3, "X") @ rot
    if ry:
        rot = Matrix.Rotation(ry, 3, "Y") @ rot
    if rz:
        rot = Matrix.Rotation(rz, 3, "Z") @ rot
    if rx or ry or rz:
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=rot, verts=fresh)
    bmesh.ops.translate(b, vec=(cx + CUR["ox"], cy + CUR["oy"], z0 + sz / 2), verts=fresh)
    for v in fresh:
        v[layer] = 1


def cyl(mat, cx, cy, z0, r, h, seg=14, r2=None, axis="Z"):
    b = bm(mat)
    res = bmesh.ops.create_cone(b, cap_ends=True, cap_tris=False, segments=seg, radius1=r,
                                radius2=(r if r2 is None else r2), depth=h)
    verts = res["verts"]
    if axis == "Y":
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"), verts=verts)
    elif axis == "X":
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"), verts=verts)
    layer = b.verts.layers.int.get("moved")
    fresh = [v for v in verts if v.is_valid]
    half = h / 2 if axis == "Z" else 0.0  # sumbu X/Y: z0 = tinggi PUSAT
    bmesh.ops.translate(b, vec=(cx + CUR["ox"], cy + CUR["oy"], z0 + half), verts=fresh)
    for v in fresh:
        v[layer] = 1


def blob(mat, cx, cy, cz, rx, ry, rz, rot=0.0, tilt=0.0, seg=8):
    """elips (daun/bantal) dengan pusat (cx, cy, cz)."""
    b = bm(mat)
    res = bmesh.ops.create_uvsphere(b, u_segments=seg, v_segments=max(4, seg // 2 + 1), radius=1.0)
    verts = res["verts"]
    bmesh.ops.scale(b, vec=(rx, ry, rz), verts=verts)
    if tilt:
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=Matrix.Rotation(tilt, 3, "X"), verts=verts)
    if rot:
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=Matrix.Rotation(rot, 3, "Z"), verts=verts)
    layer = b.verts.layers.int.get("moved")
    fresh = [v for v in verts if v.is_valid]
    bmesh.ops.translate(b, vec=(cx + CUR["ox"], cy + CUR["oy"], cz), verts=fresh)
    for v in fresh:
        v[layer] = 1


def legs(mat, w, d, r, h, inset=0.35, z0=0.0, seg=8):
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(mat, sx * (w / 2 - inset), sy * (d / 2 - inset), z0, r, h, seg=seg)


def sqlegs(mat, w, d, t, h, inset=0.2, z0=0.0):
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(mat, sx * (w / 2 - inset - t / 2), sy * (d / 2 - inset - t / 2), z0, t, t, h, bev=0.03)


ITEMS = []  # (id, w, d, h)


def start(item_id, w, d, h):
    col = len(ITEMS) % 6
    row = len(ITEMS) // 6
    CUR["id"] = item_id
    CUR["ox"] = col * 14.0
    CUR["oy"] = -row * 14.0
    ITEMS.append((item_id, w, d, h, CUR["ox"], CUR["oy"]))
    # pelat acuan (jejak lantai), titik asal bagian
    box("Ref", 0, 0, 0, w, d, 0.04, bev=0.0)


# ---------------------------------------------------------------- ruang tamu

def sofa(item_id, w, seats):
    d, h = 3.0, 2.9
    start(item_id, w, d, h)
    arm = 0.75
    sqlegs("Dark", w, d, 0.3, 0.4, inset=0.15)
    box("Fabric", 0, 0, 0.4, w, d, 0.95, bev=0.09)  # rangka tempat duduk
    inner = w - 2 * arm
    sw = inner / seats
    for i in range(seats):
        cx = -inner / 2 + sw * (i + 0.5)
        box("Cushion", cx, -0.25, 1.35, sw - 0.06, 2.2, 0.55, bev=0.14)  # dudukan
        box("Cushion", cx, d / 2 - 0.62, 1.9, sw - 0.1, 0.55, 0.85, bev=0.14, rx=-0.12)  # sandaran
    box("Fabric", 0, d / 2 - 0.22, 1.35, inner, 0.44, 1.5, bev=0.09)  # punggung
    for s in (-1, 1):
        box("Fabric", s * (w / 2 - arm / 2), 0, 1.35, arm, d, 1.0, bev=0.12)


def kursiSantai():
    start("kursiSantai", 3.2, 3.0, 3.0)
    sqlegs("Dark", 3.2, 3.0, 0.28, 0.45, inset=0.15)
    box("Fabric", 0, 0, 0.45, 3.2, 3.0, 0.9, bev=0.09)
    box("Cushion", 0, -0.3, 1.35, 2.0, 2.1, 0.5, bev=0.14)
    box("Fabric", 0, 1.3, 1.35, 3.2, 0.4, 1.65, bev=0.09)
    box("Cushion", 0, 0.95, 1.85, 2.1, 0.5, 0.95, bev=0.14, rx=-0.12)
    for s in (-1, 1):
        box("Fabric", s * 1.35, 0, 1.35, 0.5, 3.0, 0.9, bev=0.1)


def mejaKopi():
    start("mejaKopi", 4.4, 2.4, 1.5)
    box("Wood", 0, 0, 1.2, 4.4, 2.4, 0.3, bev=0.06)
    box("Wood", 0, 0, 0.35, 3.8, 1.8, 0.14, bev=0.04)  # rak bawah
    sqlegs("WoodDark", 4.4, 2.4, 0.22, 1.2, inset=0.12)
    box("Paper", -0.9, 0.2, 1.5, 1.1, 0.8, 0.07, bev=0.02, rz=0.25)  # majalah
    cyl("Pot", 1.2, -0.2, 1.5, 0.36, 0.45, seg=12)  # vas kecil
    cyl("Leaf", 1.2, -0.2, 1.95, 0.05, 0.4, seg=6)
    blob("Leaf", 1.2, -0.2, 2.5, 0.25, 0.25, 0.3)


def rakTV():
    start("rakTV", 6.4, 1.8, 4.8)
    box("Wood", 0, 0, 0.3, 6.4, 1.8, 1.5, bev=0.07)
    sqlegs("Dark", 6.4, 1.8, 0.2, 0.3, inset=0.2)
    for s in (-1, 1):
        box("WoodDark", s * 1.6, -0.91, 0.5, 2.9, 0.04, 1.1, bev=0.0)  # pintu laci
        box("Metal", s * 0.4, -0.96, 1.0, 0.12, 0.05, 0.4, bev=0.02)
    box("Dark", 0, 0.1, 1.8, 1.4, 0.8, 0.12, bev=0.03)  # kaki televisi
    box("Dark", 0, 0.15, 1.9, 0.35, 0.3, 0.55, bev=0.03)
    box("Dark", 0, 0.1, 2.4, 5.0, 0.28, 2.7, bev=0.06)  # bingkai televisi
    box("Screen", 0, -0.05, 2.5, 4.7, 0.05, 2.5, bev=0.0)  # layar


def rakBuku():
    start("rakBuku", 4.6, 1.4, 6.6)
    box("WoodDark", 0, 0.62, 0.0, 4.6, 0.16, 6.6, bev=0.03)  # papan belakang
    for s in (-1, 1):
        box("Wood", s * 2.2, 0, 0.0, 0.2, 1.4, 6.6, bev=0.04)
    for i in range(5):
        box("Wood", 0, 0, 0.0 + i * 1.6, 4.2, 1.4, 0.2, bev=0.03)
    box("Wood", 0, 0, 6.4, 4.6, 1.4, 0.2, bev=0.04)
    cols = ["Red", "Blue", "Green", "Accent"]
    for shelf in range(4):
        x = -1.8
        k = 0
        while x < 1.7:
            bw = 0.22 + ((shelf * 7 + k * 3) % 4) * 0.06
            bh = 1.05 + ((shelf + k) % 3) * 0.12
            box(cols[(shelf + k) % 4], x + bw / 2, 0.1, 0.2 + shelf * 1.6, bw, 0.8, bh, bev=0.02)
            x += bw + 0.02
            k += 1
            if shelf == 2 and k == 7:
                x += 1.6  # ruang kosong dengan pajangan
    blob("Leaf", 0.2, 0.1, 0.2 + 2 * 1.6 + 0.55, 0.4, 0.35, 0.45)
    cyl("Pot", 0.2, 0.1, 0.2 + 2 * 1.6, 0.3, 0.3, seg=10)


def karpet(item_id, w, d):
    start(item_id, w, d, 0.1)
    box("Rug", 0, 0, 0.0, w, d, 0.1, bev=0.03)
    box("RugEdge", 0, 0, 0.1, w - 0.7, d - 0.7, 0.03, bev=0.0)
    box("Rug", 0, 0, 0.13, w - 1.4, d - 1.4, 0.03, bev=0.0)


# ---------------------------------------------------------------- kamar tidur

def bed(item_id, w, d, pillows):
    h = 3.3
    start(item_id, w, d, h)
    back = d / 2
    sqlegs("Dark", w, d, 0.3, 0.45, inset=0.05)
    box("Wood", 0, 0, 0.45, w, d, 0.55, bev=0.06)  # rangka
    box("Wood", 0, back - 0.17, 0.45, w, 0.34, h - 0.45, bev=0.08)  # kepala tempat tidur
    box("WoodDark", 0, back - 0.37, 1.9, w - 0.6, 0.06, 1.0, bev=0.0)
    box("White", 0, -0.2, 1.0, w - 0.3, d - 0.9, 0.7, bev=0.15)  # kasur
    pw = (w - 0.9) / pillows
    for i in range(pillows):
        cx = -(w - 0.9) / 2 + pw * (i + 0.5)
        box("Cushion", cx, back - 1.1, 1.7, pw - 0.15, 1.2, 0.35, bev=0.14)
    box("Fabric", 0, -d * 0.14, 1.7, w - 0.25, d * 0.56, 0.18, bev=0.07)  # selimut
    box("Fabric", 0, -d * 0.14 - d * 0.28 - 0.05, 1.05, w - 0.25, 0.14, 0.75, bev=0.05)  # lipatan jatuh


def nakas():
    start("nakas", 2.0, 1.8, 3.4)
    box("Wood", 0, 0, 0.35, 2.0, 1.8, 1.55, bev=0.06)
    sqlegs("Dark", 2.0, 1.8, 0.18, 0.35, inset=0.08)
    box("WoodDark", 0, -0.91, 0.55, 1.7, 0.04, 0.5, bev=0.0)
    box("WoodDark", 0, -0.91, 1.15, 1.7, 0.04, 0.5, bev=0.0)
    box("Metal", 0, -0.96, 0.75, 0.5, 0.05, 0.08, bev=0.02)
    box("Metal", 0, -0.96, 1.35, 0.5, 0.05, 0.08, bev=0.02)
    cyl("Metal", 0, 0.1, 1.9, 0.36, 0.1, seg=12)
    cyl("Metal", 0, 0.1, 2.0, 0.05, 0.9, seg=6)
    cyl("Lamp", 0, 0.1, 2.5, 0.55, 0.85, seg=12, r2=0.32)


def lemari():
    start("lemari", 5.0, 2.0, 7.0)
    box("Wood", 0, 0, 0.0, 5.0, 2.0, 7.0, bev=0.08)
    box("WoodDark", 0, -1.0, 0.25, 0.06, 0.05, 6.5, bev=0.0)
    for s in (-1, 1):
        box("WoodDark", s * 1.25, -1.01, 0.4, 2.3, 0.03, 6.2, bev=0.0)
        box("Metal", s * 0.3, -1.06, 3.0, 0.1, 0.1, 1.0, bev=0.02)
    box("Dark", 0, 0, 0.0, 5.1, 2.1, 0.3, bev=0.0)  # tapak


def mejaBelajar():
    start("mejaBelajar", 4.8, 2.4, 3.6)
    box("Wood", 0, 0, 2.3, 4.8, 2.4, 0.22, bev=0.05)
    for s in (-1, 1):
        box("Wood", s * 2.3, 0, 0.0, 0.2, 2.2, 2.3, bev=0.04)
    box("Wood", 1.3, 0.1, 0.0, 1.8, 2.0, 2.3, bev=0.04)  # laci
    for i in range(3):
        box("WoodDark", 1.3, -0.92, 0.2 + i * 0.7, 1.5, 0.04, 0.55, bev=0.0)
        box("Metal", 1.3, -0.97, 0.38 + i * 0.7, 0.4, 0.05, 0.07, bev=0.02)
    box("WoodDark", 0, 0.9, 0.0, 4.4, 0.06, 2.3, bev=0.0)  # penutup belakang
    # laptop
    box("Dark", -0.7, -0.1, 2.52, 1.7, 1.15, 0.09, bev=0.02)
    box("Dark", -0.7, 0.55, 2.55, 1.7, 0.08, 1.15, bev=0.02, rx=-0.22)
    box("Screen", -0.7, 0.5, 2.62, 1.55, 0.03, 0.98, bev=0.0, rx=-0.22)
    # lampu belajar
    cyl("Metal", 1.9, 0.7, 2.52, 0.3, 0.08, seg=10)
    cyl("Metal", 1.9, 0.7, 2.6, 0.04, 1.0, seg=6)
    cyl("Lamp", 1.85, 0.5, 3.45, 0.35, 0.3, seg=10, r2=0.18)
    # buku
    box("Blue", -1.8, -0.4, 2.52, 0.9, 0.7, 0.14, bev=0.02, rz=0.2)
    box("Red", -1.8, -0.4, 2.66, 0.85, 0.65, 0.12, bev=0.02, rz=-0.1)


def kursiMakan(item_id="kursiMakan"):
    start(item_id, 1.8, 1.8, 3.6)
    box("Wood", 0, -0.05, 1.5, 1.7, 1.6, 0.18, bev=0.05)
    box("Cushion", 0, -0.05, 1.68, 1.5, 1.4, 0.16, bev=0.06)
    for s in (-1, 1):
        for t in (-1, 1):
            box("Wood", s * 0.75, t * 0.7 - 0.05, 0.0, 0.16, 0.16, 1.5, bev=0.03)
    for s in (-1, 1):
        box("Wood", s * 0.75, 0.75, 1.5, 0.14, 0.14, 2.1, bev=0.03)
    box("Wood", 0, 0.75, 3.1, 1.6, 0.14, 0.4, bev=0.04)
    box("Wood", 0, 0.75, 2.3, 1.6, 0.12, 0.35, bev=0.04)


# ---------------------------------------------------------------- dapur & makan

def mejaMakan():
    start("mejaMakan", 5.0, 3.4, 2.7)
    box("Wood", 0, 0, 2.35, 5.0, 3.4, 0.28, bev=0.06)
    box("WoodDark", 0, 0, 2.1, 4.4, 2.8, 0.25, bev=0.03)
    sqlegs("Wood", 5.0, 3.4, 0.32, 2.1, inset=0.2)
    cyl("White", 0, 0, 2.63, 0.5, 0.07, seg=14)  # taplak/alas buah
    blob("Red", -0.15, 0.1, 2.9, 0.18, 0.18, 0.18)
    blob("Accent", 0.15, -0.05, 2.9, 0.18, 0.18, 0.18)
    blob("Green", 0.0, 0.15, 2.95, 0.18, 0.18, 0.18)


def kulkas():
    start("kulkas", 2.6, 2.6, 6.6)
    box("White", 0, 0, 0.0, 2.6, 2.6, 6.6, bev=0.1)
    box("Metal", 0, -1.31, 0.3, 2.4, 0.04, 3.1, bev=0.0)
    box("Metal", 0, -1.31, 3.8, 2.4, 0.04, 2.6, bev=0.0)
    box("Dark", 0, -1.3, 3.5, 2.5, 0.05, 0.12, bev=0.0)
    box("Dark", 1.0, -1.42, 4.3, 0.12, 0.14, 1.4, bev=0.03)
    box("Dark", 1.0, -1.42, 2.0, 0.12, 0.14, 1.4, bev=0.03)


def kabinetDapur():
    start("kabinetDapur", 4.4, 2.2, 3.4)
    box("Wood", 0, 0, 0.25, 4.4, 2.2, 2.75, bev=0.06)
    box("Dark", 0, 0, 0.0, 4.2, 2.0, 0.25, bev=0.0)
    box("Dark", 0, -0.02, 3.0, 4.5, 2.3, 0.22, bev=0.04)  # meja dapur
    box("WoodDark", -1.05, -1.11, 0.45, 1.9, 0.03, 2.3, bev=0.0)
    box("WoodDark", 1.05, -1.11, 0.45, 1.9, 0.03, 2.3, bev=0.0)
    box("Metal", -0.2, -1.16, 2.2, 0.08, 0.06, 0.5, bev=0.02)
    box("Metal", 0.2, -1.16, 2.2, 0.08, 0.06, 0.5, bev=0.02)
    # kompor: 4 tungku di sisi kanan
    for px in (0.75, 1.55):
        for py in (-0.45, 0.45):
            cyl("Dark2", px, py, 3.22, 0.3, 0.06, seg=12)
    box("Metal", -1.3, 0.55, 3.22, 0.3, 0.2, 0.9, bev=0.02)  # keran
    box("Metal", -1.3, 0.4, 4.0, 0.12, 0.7, 0.12, bev=0.02)


# ---------------------------------------------------------------- hiasan

def tanaman():
    start("tanaman", 2.2, 2.2, 5.2)
    cyl("Pot", 0, 0, 0.0, 0.8, 1.5, seg=12, r2=0.98)
    cyl("Soil", 0, 0, 1.45, 0.88, 0.1, seg=12)
    for i, (dx, dy, hz, rr) in enumerate([(0, 0, 3.8, 0.9), (0.45, 0.3, 3.1, 0.7), (-0.5, -0.25, 3.0, 0.7),
                                           (0.1, -0.5, 4.2, 0.6), (-0.3, 0.45, 4.3, 0.6), (0.55, -0.3, 4.5, 0.5),
                                           (-0.55, 0.1, 3.6, 0.65), (0.2, 0.55, 3.5, 0.6)]):
        cyl("Stem", dx * 0.5, dy * 0.5, 1.5, 0.045, hz - 1.5, seg=5)
        blob("Leaf", dx, dy, hz, rr * 0.95, rr * 0.8, rr * 0.55, rot=i * 0.8, seg=8)


def lampuLantai():
    start("lampuLantai", 1.4, 1.4, 5.6)
    cyl("Metal", 0, 0, 0.0, 0.6, 0.12, seg=14)
    cyl("Metal", 0, 0, 0.1, 0.07, 4.6, seg=8)
    cyl("Lamp", 0, 0, 4.4, 0.68, 1.15, seg=14, r2=0.5)


def lukisan():
    start("lukisan", 4.0, 0.3, 3.0)
    box("Wood", 0, 0, 0.0, 4.0, 0.28, 3.0, bev=0.05)
    box("White", 0, -0.02, 0.2, 3.6, 0.28, 2.6, bev=0.0)
    box("ArtSky", 0, -0.14, 1.5, 3.4, 0.05, 1.2, bev=0.0)
    box("ArtHill", 0, -0.14, 0.3, 3.4, 0.05, 1.2, bev=0.0)
    box("ArtHill2", 0.7, -0.15, 0.7, 2.0, 0.05, 0.9, bev=0.0)
    box("ArtSun", -0.9, -0.15, 1.75, 0.55, 0.05, 0.55, bev=0.0)
    blob("ArtSun", -0.9, -0.17, 2.02, 0.28, 0.02, 0.28, seg=10)


def jamDinding():
    start("jamDinding", 1.8, 0.3, 1.8)
    cyl("Wood", 0, 0.0, 0.9, 0.9, 0.28, seg=16, axis="Y")
    cyl("White", 0, -0.02, 0.9, 0.74, 0.28, seg=16, axis="Y")
    # jarum jam dan penanda
    box("Dark", 0, -0.17, 0.9, 0.07, 0.04, 0.5, bev=0.0)
    box("Dark", 0.18, -0.17, 0.9, 0.38, 0.04, 0.07, bev=0.0, ry=-0.0)
    for i in range(4):
        a = i * math.pi / 2
        box("Dark", math.sin(a) * 0.6, -0.17, 0.9 + math.cos(a) * 0.6 - 0.04, 0.08, 0.03, 0.08, bev=0.0)


def cermin():
    start("cermin", 2.4, 0.3, 4.4)
    box("Wood", 0, 0.0, 0.0, 2.4, 0.26, 4.4, bev=0.05)
    box("Mirror", 0, -0.12, 0.2, 2.0, 0.06, 4.0, bev=0.0)


def akuarium():
    start("akuarium", 4.4, 1.6, 3.4)
    box("Wood", 0, 0, 0.0, 4.4, 1.6, 1.6, bev=0.06)
    box("WoodDark", -1.05, -0.81, 0.15, 1.9, 0.03, 1.3, bev=0.0)
    box("WoodDark", 1.05, -0.81, 0.15, 1.9, 0.03, 1.3, bev=0.0)
    box("Dark", 0, 0, 1.6, 4.4, 1.6, 0.12, bev=0.02)
    box("Glass", 0, 0, 1.72, 4.2, 1.4, 1.5, bev=0.03)
    box("Dark", 0, 0, 3.22, 4.4, 1.6, 0.18, bev=0.03)
    box("Sand", 0, 0, 1.76, 4.0, 1.2, 0.18, bev=0.0)
    for px in (-1.4, 0.2, 1.5):
        cyl("Stem", px, 0.35, 1.9, 0.04, 0.9, seg=5)
        blob("Leaf", px, 0.35, 2.7, 0.2, 0.15, 0.5)
    blob("Accent", -0.4, -0.1, 2.5, 0.28, 0.1, 0.16)
    blob("Accent", 0.9, 0.0, 2.3, 0.24, 0.09, 0.14)
    blob("Blue", 0.2, -0.2, 2.8, 0.2, 0.08, 0.12)


def piano():
    start("piano", 5.2, 3.6, 4.6)
    box("Dark", 0, 0.8, 0.0, 5.2, 1.9, 4.6, bev=0.08)  # badan
    box("Dark", 0, -0.35, 2.4, 5.0, 0.6, 0.18, bev=0.03)  # papan tuts
    box("White", 0, -0.45, 2.55, 4.5, 0.8, 0.12, bev=0.0)  # tuts
    for i in range(21):
        if i % 7 in (2, 6):
            continue
        box("Black", -2.0 + i * 0.2, -0.62, 2.65, 0.1, 0.45, 0.08, bev=0.0)
    box("WoodDark", 0, 0.38, 3.2, 3.4, 0.05, 1.0, bev=0.0)  # tempat partitur
    # bangku
    box("Cushion", 0, -1.7, 1.45, 2.4, 1.2, 0.3, bev=0.08)
    sqlegs("Wood", 2.4, 1.2, 0.2, 1.45, inset=0.05)


# ---------------------------------------------------------------- bangun semua

sofa("sofa2", 6.2, 2)
sofa("sofa3", 8.4, 3)
kursiSantai()
mejaKopi()
rakTV()
rakBuku()
karpet("karpetBesar", 8.0, 6.0)
karpet("karpetKecil", 4.4, 3.0)
bed("kasurSingle", 4.0, 7.6, 1)
bed("kasurDouble", 6.0, 8.0, 2)
nakas()
lemari()
mejaBelajar()
kursiMakan("kursiMakan")
mejaMakan()
kulkas()
kabinetDapur()
tanaman()
lampuLantai()
lukisan()
jamDinding()
cermin()
akuarium()
piano()

# ---------------------------------------------------------------- bahan pratinjau
PREVIEW = {
    "Fabric": (0.30, 0.42, 0.55), "Cushion": (0.92, 0.84, 0.66), "Wood": (0.52, 0.34, 0.20),
    "WoodDark": (0.30, 0.19, 0.12), "Dark": (0.12, 0.12, 0.13), "Dark2": (0.08, 0.08, 0.08),
    "Metal": (0.75, 0.77, 0.80), "White": (0.93, 0.93, 0.91), "Glass": (0.6, 0.8, 0.9),
    "Screen": (0.03, 0.04, 0.06), "Lamp": (1.0, 0.85, 0.55), "Leaf": (0.2, 0.5, 0.2),
    "Stem": (0.18, 0.35, 0.14), "Soil": (0.2, 0.12, 0.08), "Pot": (0.72, 0.4, 0.25),
    "Rug": (0.62, 0.36, 0.30), "RugEdge": (0.85, 0.75, 0.55), "Red": (0.7, 0.18, 0.18),
    "Blue": (0.2, 0.35, 0.7), "Green": (0.25, 0.55, 0.28), "Accent": (0.95, 0.55, 0.2),
    "Paper": (0.9, 0.9, 0.85), "Black": (0.03, 0.03, 0.03), "ArtSky": (0.55, 0.78, 0.95),
    "ArtHill": (0.35, 0.6, 0.3), "ArtHill2": (0.25, 0.48, 0.25), "ArtSun": (1.0, 0.85, 0.3),
    "Mirror": (0.78, 0.86, 0.92), "Sand": (0.88, 0.8, 0.6), "Ref": (1, 0, 1),
}
mats = {}
for k, c in PREVIEW.items():
    m = bpy.data.materials.new("m_" + k)
    m.diffuse_color = (c[0], c[1], c[2], 1.0)
    mats[k] = m

objs = []
for key, b in BM.items():
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
    me = bpy.data.meshes.new(key)
    b.to_mesh(me)
    b.free()
    ob = bpy.data.objects.new(key, me)
    SC.collection.objects.link(ob)
    mat = key.split("__")[1]
    me.materials.append(mats.get(mat, mats["Wood"]))
    objs.append(ob)

# ---------------------------------------------------------------- data + ekspor
info = {"items": {}}
for (item_id, w, d, h, ox, oy) in ITEMS:
    info["items"][item_id] = {"w": w, "d": d, "h": h, "ox": ox, "oy": oy,
                              "mats": sorted(o.name.split("__")[1] for o in objs if o.name.startswith(item_id + "__")),
                              "tris": sum(len(o.data.polygons) for o in objs if o.name.startswith(item_id + "__"))}
if DATA:
    with open(DATA, "w", encoding="utf8") as fh:
        json.dump(info, fh, indent=1)

bpy.ops.export_scene.fbx(filepath=OUT, use_selection=False, object_types={"MESH"},
                         axis_forward="-Z", axis_up="Y", apply_scale_options="FBX_SCALE_ALL",
                         global_scale=1.0, bake_space_transform=False, add_leaf_bones=False)
print("FBX", OUT, "objek", len(objs))

if PNG:
    for o in objs:
        if o.name.endswith("__Ref"):
            o.hide_render = True
    SC.render.engine = "BLENDER_WORKBENCH"
    SC.display.shading.color_type = "MATERIAL"
    SC.display.shading.light = "STUDIO"
    SC.render.resolution_x = 1900
    SC.render.resolution_y = 1100
    SC.render.film_transparent = False
    SC.world = bpy.data.worlds.new("w")
    SC.world.color = (0.82, 0.86, 0.9)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    SC.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 92
    cam.location = (35, -150, 85)
    # mengarah ke tengah barisan
    target = Vector((35, -20, 4))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    SC.camera = cam
    SC.render.filepath = PNG
    bpy.ops.render.render(write_still=True)
    print("PNG", PNG)
