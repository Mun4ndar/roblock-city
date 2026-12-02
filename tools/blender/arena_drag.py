"""Properti Arena Drag Race ROBLOCK CITY (Blender 3.6, lewat execute_blender_code):
    exec(open(r'D:\\ROBLOX STUDIO\\tools\\blender\\helpers.py').read())
    exec(open(r'D:\\ROBLOX STUDIO\\tools\\blender\\arena_drag.py').read())
    print(build_arena_props())
Satu FBX (assets/blender/arena_drag.fbx). Tiap properti dibuat di sekitar titik asal dan terdiri dari beberapa
objek bernama <Prop>_<Bahan> (satu MeshPart per bahan); pemasang map/BuildArenaDrag.luau mengelompokkan menurut
awalan, lalu menyalin ke tiap posisi. Konvensi: depan = +Y (jadi -Z di Roblox), atas = +Z, 1 unit = 1 stud.
Properti: Tribun (modul 40 stud), Pohon (christmas tree lampu start), Menara (menara timer + papan skor),
Gerbang (gapura finis), Tenda (paddock klub 26x22), Warung (warung kopi/angkringan), Pagar (beton pembatas 12 stud).
"""
import bpy, bmesh, math

OUT_ARENA = r"D:\ROBLOX STUDIO\assets\blender\arena_drag.fbx"


def _tribun():
    # tangga duduk 6 tingkat, lebar 40, menghadap +Y; rangka baja + atap
    W = 40.0
    for i in range(6):
        box("Tribun_Beton", 0, -i * 2.6, 0, W, 2.6, 1.6 + i * 1.5)
        box("Tribun_Kursi", 0, -i * 2.6 + 0.2, 1.6 + i * 1.5, W - 1.0, 1.5, 0.35)
    box("Tribun_Beton", 0, -16.2, 0, W, 1.0, 12.5)  # dinding belakang
    for x in (-19.4, -6.5, 6.5, 19.4):
        box("Tribun_Baja", x, -15.4, 0, 0.6, 0.6, 16.5)
        box("Tribun_Baja", x, -6.5, 16.2, 0.5, 19.0, 0.5)
        box("Tribun_Baja", x, 1.6, 0, 0.3, 0.3, 2.8)
    box("Tribun_Atap", 0, -6.5, 16.6, W + 2, 20.0, 0.4)
    box("Tribun_Baja", 0, 1.6, 2.6, W, 0.2, 0.2)  # pegangan depan
    for sx in (-1, 1):  # tangga samping
        for i in range(6):
            box("Tribun_Baja", sx * (W / 2 + 1.4), -i * 2.6, 0, 2.6, 2.6, 0.8 + i * 1.5)
    for k in range(5):
        box("Tribun_Aksen", -16 + k * 8, -16.75, 6, 6.5, 0.15, 3.0)  # spanduk warna


def _pohon():
    # christmas tree: tiang + kepala lampu dua sisi (kiri/kanan = dua jalur)
    cyl("Pohon_Tiang", 0, 0, 0, 0.9, 0.5, 16)
    cyl("Pohon_Tiang", 0, 0, 0.5, 0.28, 9.0, 12)
    box("Pohon_Kotak", 0, 0, 3.6, 3.4, 0.9, 6.4)
    # lampu (dua sisi): pra-stage, stage, 3 kuning, hijau, merah; tiap lampu objek sendiri agar bisa dinyalakan
    rows = [("Pre", 9.2), ("Stage", 8.5), ("K1", 7.5), ("K2", 6.6), ("K3", 5.7), ("Hijau", 4.8), ("Merah", 3.95)]
    for side, sx in (("L", -1), ("R", 1)):
        for name, z in rows:
            for face in (1, -1):
                b = bm("Pohon_Lampu%s%s" % (name, side))
                res = bmesh.ops.create_cone(b, cap_ends=True, cap_tris=False, segments=14, radius1=0.36, radius2=0.36, depth=0.2)
                bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"), verts=res["verts"])
                bmesh.ops.translate(b, vec=(sx * 0.95, face * 0.5, z + 0.35), verts=res["verts"])


def _menara():
    # menara timer 3 lantai + papan skor besar menghadap +Y
    box("Menara_Beton", 0, 0, 0, 14, 10, 9)
    box("Menara_Kaca", 0, 5.05, 9.6, 13, 0.2, 3.6)
    box("Menara_Beton", 0, 0, 9, 14.6, 10.6, 0.6)
    box("Menara_Beton", 0, -0.2, 9.6, 14, 9.6, 4.4)
    box("Menara_Atap", 0, 0, 14, 16, 12, 0.5)
    box("Menara_Aksen", 0, 5.1, 6.4, 14.1, 0.2, 1.4)
    for x in (-5.5, 5.5):
        box("Menara_Baja", x, 0, 14.5, 0.6, 0.6, 9.5)
    box("Menara_Papan", 0, 0.4, 16.5, 20, 0.8, 8.0)  # bingkai papan skor
    box("Menara_Layar", 0, 0.85, 17.0, 18.8, 0.1, 7.0)  # permukaan layar (SurfaceGui)
    box("Menara_Pintu", -4, 5.08, 0, 2.6, 0.15, 5.0)


def _gerbang():
    # gapura finis melintang 44 stud di atas dua jalur
    for sx in (-1, 1):
        box("Gerbang_Baja", sx * 21, 0, 0, 1.4, 1.4, 13)
        box("Gerbang_Beton", sx * 21, 0, 0, 2.6, 2.6, 1.2)
    box("Gerbang_Baja", 0, 0, 12, 43.4, 1.2, 1.2)
    box("Gerbang_Baja", 0, 0, 14.6, 43.4, 1.2, 0.5)
    box("Gerbang_Papan", 0, 0, 12.4, 30, 0.5, 2.6)
    box("Gerbang_Layar", 0, 0.3, 12.6, 29, 0.1, 2.2)
    for k in range(9):
        box("Gerbang_Baja", -20 + k * 5, 0, 13.2, 0.25, 0.9, 1.4)


def _tenda():
    # paddock klub: lantai 26x22, tenda atap pelana, dinding belakang + papan nama di depan atas
    W, D = 26.0, 22.0
    box("Tenda_Lantai", 0, 0, 0, W, D, 0.25)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl("Tenda_Tiang", sx * (W / 2 - 0.8), sy * (D / 2 - 0.8), 0.25, 0.3, 8.0, 10)
    # atap pelana (punggung sepanjang X)
    b = bm("Tenda_Atap")
    hw, hd, z0, z1 = W / 2 + 0.8, D / 2 + 0.8, 8.2, 11.6
    v = [b.verts.new(p) for p in ((-hw, -hd, z0), (hw, -hd, z0), (hw, hd, z0), (-hw, hd, z0), (-hw, 0, z1), (hw, 0, z1))]
    b.faces.new([v[0], v[1], v[5], v[4]])
    b.faces.new([v[2], v[3], v[4], v[5]])
    b.faces.new([v[0], v[4], v[3]])
    b.faces.new([v[1], v[2], v[5]])
    b.faces.new([v[3], v[2], v[1], v[0]])
    box("Tenda_Dinding", 0, -D / 2 + 0.4, 0.25, W - 1.6, 0.3, 7.8)
    box("Tenda_Papan", 0, D / 2 + 0.5, 8.3, 18, 0.5, 2.6)  # bingkai papan nama klub
    box("Tenda_Layar", 0, D / 2 + 0.8, 8.5, 17.2, 0.1, 2.2)
    # isi: rak ban, kotak perkakas, dongkrak
    box("Tenda_Perkakas", -W / 2 + 3, -D / 2 + 2.2, 0.25, 4.0, 2.0, 3.2)
    box("Tenda_Aksen", -W / 2 + 3, -D / 2 + 2.2, 3.45, 4.2, 2.2, 0.25)
    for k in range(3):
        b = bm("Tenda_Ban")
        res = bmesh.ops.create_cone(b, cap_ends=True, cap_tris=False, segments=16, radius1=1.2, radius2=1.2, depth=0.9)
        bmesh.ops.translate(b, vec=(W / 2 - 2.6, -D / 2 + 2.4, 0.7 + k * 0.92), verts=res["verts"])
    box("Tenda_Aksen", 0, -D / 2 + 0.62, 4.6, W - 3, 0.1, 1.6)  # strip warna klub di dinding belakang


def _warung():
    # warung kopi/angkringan: gerobak + atap terpal + bangku panjang
    box("Warung_Kayu", 0, 0, 0.9, 9.0, 3.2, 2.2)
    box("Warung_Kayu", 0, 0, 3.1, 9.4, 3.6, 0.25)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("Warung_Kayu", sx * 4.3, sy * 1.4, 0, 0.3, 0.3, 7.2)
        cyl("Warung_Roda", sx * 3.4, -1.75, 0.0, 1.0, 0.35, 16)
    b = bm("Warung_Terpal")
    hw, hd, z0, z1 = 5.6, 3.6, 6.9, 8.3
    v = [b.verts.new(p) for p in ((-hw, -hd, z0), (hw, -hd, z0), (hw, hd, z0 - 0.9), (-hw, hd, z0 - 0.9), (-hw, -0.6, z1), (hw, -0.6, z1))]
    b.faces.new([v[0], v[1], v[5], v[4]])
    b.faces.new([v[2], v[3], v[4], v[5]])
    b.faces.new([v[0], v[4], v[3]])
    b.faces.new([v[1], v[2], v[5]])
    b.faces.new([v[3], v[2], v[1], v[0]])
    box("Warung_Papan", 0, 1.85, 5.2, 7.6, 0.2, 1.3)
    box("Warung_Layar", 0, 1.98, 5.3, 7.2, 0.06, 1.1)
    # ceret, gelas, toples
    for k in range(3):
        cyl("Warung_Logam", -3 + k * 1.1, 0.4, 3.35, 0.4, 0.9, 10)
    for k in range(4):
        cyl("Warung_Gelas", 0.6 + k * 0.8, 0.6, 3.35, 0.22, 0.6, 8)
    box("Warung_Bara", 3.4, -0.3, 3.35, 1.4, 1.2, 0.5)
    # bangku panjang di depan (+Y) dan sisi
    box("Warung_Kayu", 0, 4.2, 1.1, 8.0, 1.2, 0.25)
    for sx in (-1, 1):
        box("Warung_Kayu", sx * 3.5, 4.2, 0, 0.3, 1.0, 1.1)


def _pagar():
    # pembatas beton 12 stud dengan garis merah-putih
    b = bm("Pagar_Beton")
    prof = [(-0.9, 0), (0.9, 0), (0.9, 0.5), (0.35, 1.4), (0.35, 2.6), (-0.35, 2.6), (-0.35, 1.4), (-0.9, 0.5)]
    f = [b.verts.new((6, y, z)) for (y, z) in prof]
    k = [b.verts.new((-6, y, z)) for (y, z) in prof]
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new([k[i], k[j], f[j], f[i]])
    b.faces.new(f)
    b.faces.new(list(reversed(k)))
    for i in range(4):
        box("Pagar_Merah", -4.5 + i * 3, 0, 1.9, 1.5, 0.74, 0.6)


PROPS = [("Tribun", _tribun), ("Pohon", _pohon), ("Menara", _menara), ("Gerbang", _gerbang), ("Tenda", _tenda),
         ("Warung", _warung), ("Pagar", _pagar)]


def build_arena_props():
    new_scene("arena_drag")
    for name, fn in PROPS:
        fn()
        box(name + "_Ref", 0, 0, 0, 0.2, 0.2, 0.2)  # acuan titik asal properti
    return export(OUT_ARENA)
