"""Tata ulang perabot Rumah Sakit dari assets/blender/interior_rs.fbx (mesh gabungan per bahan RsInt<Bahan>).

Hasil: assets/blender/interior_rs_tata_ulang.fbx (9 objek, satu per bahan) berisi ruang tunggu lama tanpa
ranjang/Meja Dokter/troli, ditambah sayap Ruang Dokter (3 ranjang bertirai, Meja Dokter, troli, 3 tanaman).
Koordinat ditulis dalam koordinat dunia Roblox lalu dipetakan: X = 40 + xb, Y = 2000 + zb, Z = 176 - yb.
Kotak potong/salin sama dengan map/TataUlangRumahSakit.luau.

Jalankan: blender -b -P tools/blender/rs_tata_ulang.py
"""
import bpy
import bmesh
from mathutils import Vector

SRC = r"D:\ROBLOX STUDIO\assets\blender\interior_rs.fbx"
OUT = r"D:\ROBLOX STUDIO\assets\blender\interior_rs_tata_ulang.fbx"


def to_blender(x, y, z):
    return Vector((x - 40, 176 - z, y - 2000))


def offset_blender(dx, dy, dz):
    return Vector((dx, -dz, dy))


CUTS = [((49.6, 1999, 154), (68.4, 2016, 172.6)), ((49.6, 1999, 172.6), (61.2, 2016, 177.2))]
PIECES = []
for x in (80, 92, 104):
    off = (x - 63, 0, -4)
    PIECES.append(((59.4, 1999, 158.9), (68.2, 2016, 171.3), off))  # tirai + ranjang + infus
    PIECES.append(((66.2, 1999, 157.4), (68.2, 2016, 158.9), off))  # monitor dinding
PIECES.append(((55.5, 1999, 171.4), (61.2, 2016, 177.2), (34, 0, 6)))  # Meja Dokter
PIECES.append(((49.6, 1999, 172.6), (55.5, 2016, 177.2), (31, 0, 7)))  # troli obat
for ax, az in ((77, 195), (107, 195), (52.5, 156.6)):
    PIECES.append(((61.2, 1999, 154.3), (66.2, 2009, 158.85), (ax - 63.7, 0, az - 156.6)))  # tanaman


def make_box(mn, mx):
    a = to_blender(*mn)
    b = to_blender(*mx)
    lo = Vector((min(a.x, b.x), min(a.y, b.y), min(a.z, b.z)))
    hi = Vector((max(a.x, b.x), max(a.y, b.y), max(a.z, b.z)))
    bpy.ops.mesh.primitive_cube_add(location=(lo + hi) / 2)
    cube = bpy.context.active_object
    cube.scale = (hi - lo) / 2
    bpy.ops.object.transform_apply(scale=True)
    return cube


def boolean(obj, cutter, op):
    mod = obj.modifiers.new("b", "BOOLEAN")
    mod.operation = op
    mod.object = cutter
    mod.solver = "EXACT"
    mod.use_hole_tolerant = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SRC)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
originals = {}
for o in meshes:
    c = o.copy()
    c.data = o.data.copy()
    c.name = o.name + "_asli"
    bpy.context.collection.objects.link(c)
    originals[o.name] = c

cutters = [make_box(mn, mx) for mn, mx in CUTS]
piece_boxes = [(make_box(mn, mx), off) for mn, mx, off in PIECES]

for o in meshes:
    for cut in cutters:
        boolean(o, cut, "DIFFERENCE")
    parts = []
    for box, off in piece_boxes:
        p = originals[o.name].copy()
        p.data = originals[o.name].data.copy()
        bpy.context.collection.objects.link(p)
        boolean(p, box, "INTERSECT")
        if len(p.data.polygons) == 0:
            bpy.data.objects.remove(p)
            continue
        p.data.transform(__import__("mathutils").Matrix.Translation(offset_blender(*off)))
        parts.append(p)
    if parts:
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.join()
    ws = [o.matrix_world @ v.co for v in o.data.vertices]
    mn = Vector((min(p.x for p in ws), min(p.y for p in ws), min(p.z for p in ws)))
    mx = Vector((max(p.x for p in ws), max(p.y for p in ws), max(p.z for p in ws)))
    c = (mn + mx) / 2
    print("PUSAT", o.name, round(c.x, 4), round(c.y, 4), round(c.z, 4), "UKURAN", round(mx.x - mn.x, 4), round(mx.z - mn.z, 4), round(mx.y - mn.y, 4), "SISI", len(o.data.polygons))

for o in list(bpy.data.objects):
    if o not in meshes:
        bpy.data.objects.remove(o)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.fbx(
    filepath=OUT,
    use_selection=True,
    axis_forward="-Z",
    axis_up="Y",
    apply_scale_options="FBX_SCALE_ALL",
    mesh_smooth_type="FACE",
)
print("SELESAI", OUT)
