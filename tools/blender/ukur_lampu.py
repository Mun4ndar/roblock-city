"""Mengukur titik pasang Lampu Biled dari FBX mobil (assets/blender/unduh_<kunci>.fbx), tanpa membuka Blender:

    blender -b --python tools/blender/ukur_lampu.py -- jaz estilo ...

Keluaran per mobil (satuan stud, sumbu Studio: X kanan, Y tinggi dari tanah, Z depan negatif), relatif pusat ShellBody:
  head = pusat lampu depan sisi kanan (muka yang menghadap depan), miring = dz/dx permukaan lampu di titik itu.
"""
import sys

import bpy

keys = sys.argv[sys.argv.index("--") + 1:]
for key in keys:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=r"D:\ROBLOX STUDIO\assets\blender\unduh_%s.fbx" % key)
    head = body = None
    for o in bpy.data.objects:
        if o.name.startswith("Headlight"):
            head = o
        if o.name.startswith("ShellBody"):
            body = o
    if head is None or body is None:
        print("HASIL", key, "tanpa bagian", [o.name for o in bpy.data.objects])
        continue
    bv = [body.matrix_world @ v.co for v in body.data.vertices]
    bc = [(min(v[i] for v in bv) + max(v[i] for v in bv)) / 2 for i in range(3)]
    zmin = min(v[2] for v in bv)
    mw = head.matrix_world
    rot = mw.to_3x3()
    fr = []
    for p in head.data.polygons:
        c = mw @ p.center
        n = (rot @ p.normal).normalized()
        if c.x - bc[0] > 0.3 and abs(n.y) > 0.75:
            fr.append((c, p.area))
    if not fr:
        print("HASIL", key, "tanpa muka depan")
        continue

    def front_at(x, z, rx=0.22, rz=0.3):
        ys = [c.y for c, a in fr if abs(c.x - x) < rx and abs(c.z - z) < rz]
        return min(ys) if ys else None

    # hanya kulit terdepan: muka yang jaraknya <= 0.35 stud dari permukaan depan di sekitarnya
    skin = []
    for c, a in fr:
        f = front_at(c.x, c.z)
        if f is not None and c.y - f < 0.35:
            skin.append((c, a))
    # lampu utama = pita teratas (lampu kabut dan reflektor bawah diabaikan)
    top = max(c.z for c, a in skin)
    skin = [(c, a) for c, a in skin if c.z > top - 0.8]
    A = sum(a for c, a in skin)
    cx = sum(c.x * a for c, a in skin) / A
    cz = sum(c.z * a for c, a in skin) / A
    y0 = front_at(cx, cz)
    ya = front_at(cx - 0.4, cz)
    yb = front_at(cx + 0.4, cz)
    slope = None
    if ya is not None and yb is not None:
        slope = (yb - ya) / 0.8
    xs = [c.x - bc[0] for c, a in skin]
    zs = [c.z - zmin for c, a in skin]
    print("HASIL %s head=Vector3.new(%.2f, %.2f, %.2f) miring=%s xr=(%.2f..%.2f) tinggi=(%.2f..%.2f) n=%d" % (
        key, cx - bc[0], cz - zmin, (y0 if y0 is not None else 0) - bc[1],
        "nil" if slope is None else "%.2f" % slope, min(xs), max(xs), min(zs), max(zs), len(skin)))
