"""Suku cadang bengkel modifikasi ROBLOCK CITY (Blender 3.6 lewat execute_blender_code):
    exec(open(r'D:\ROBLOX STUDIO\tools\blender\mobil_balap.py').read())
    exec(open(r'D:\ROBLOX STUDIO\tools\blender\mod_parts.py').read())
    build_mod_parts(); export_mod_parts()
Hasil: assets/blender/mod_parts.fbx berisi (satu objek per model, semuanya bertumpuk di titik asal):
  Rim_<id>     velg satuan (lebar 1, jari-jari 1; pemasang menyetel Size = ukuran velg bawaan mobil)
  Spoiler_<id> sayap untuk lebar bodi 6 stud, titik asal = tengah bawah pondasi di permukaan bagasi
  RefOrigin    kubus kecil di titik asal (acuan posisi relatif setelah impor)
Nama merek asli TIDAK dipakai.
"""
import bpy, bmesh, math

RIM_STYLES = {
    # id: (jumlah jari, gaya, dalam, pasangan)
    "turbo5": (5, "star", 0.0, 0.0),
    "mesh10": (10, "mesh", 0.0, 0.0),
    "dish6": (6, "mesh", 0.12, 0.0),
    "yspoke": (5, "star", 0.0, 0.2),
    "star8": (8, "star", 0.04, 0.0),
    "disc": (4, "disc", 0.0, 0.0),
    "twin": (5, "mesh", 0.06, 0.13),
    "classic": (6, "disc", 0.02, 0.0),
}


def _join(objs, name, mat_key=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def _spoiler(kind):
    parts = []
    if kind == "lip":
        w = box("w", (0, 0.0, 0.12), (5.2, 0.9, 0.16), 0.05)
        w.rotation_euler = (math.radians(-10), 0, 0)
        parts.append(w)
        for sx in (-1, 1):
            parts.append(box("c", (sx * 2.3, 0.1, 0.05), (0.5, 0.7, 0.2), 0.04))
    elif kind == "duck":
        parts.append(box("d", (0, 0.0, 0.18), (5.5, 1.1, 0.3), 0.1))
        w = box("d2", (0, 0.25, 0.4), (5.5, 0.5, 0.12), 0.04)
        w.rotation_euler = (math.radians(-18), 0, 0)
        parts.append(w)
    elif kind == "gt":
        for sx in (-1, 1):
            parts.append(box("u", (sx * 1.9, 0.0, 0.5), (0.18, 0.8, 1.0), 0.04))
            parts.append(box("e", (sx * 2.85, 0.0, 1.1), (0.08, 1.2, 0.6), 0.02))
        w = box("w", (0, 0.0, 1.15), (5.7, 1.1, 0.12), 0.04)
        w.rotation_euler = (math.radians(-8), 0, 0)
        parts.append(w)
    elif kind == "drag":
        for sx in (-1, 1):
            parts.append(box("u", (sx * 2.0, 0.0, 0.9), (0.2, 0.9, 1.8), 0.04))
            parts.append(box("e", (sx * 3.0, 0.1, 1.75), (0.1, 1.7, 1.0), 0.03))
        w = box("w", (0, 0.1, 1.85), (5.9, 1.5, 0.14), 0.05)
        w.rotation_euler = (math.radians(-6), 0, 0)
        parts.append(w)
    elif kind == "swan":
        for sx in (-1, 1):
            parts.append(rod("n1", (sx * 1.6, 0.0, 0.0), (sx * 1.6, 0.3, 0.9), 0.1))
            parts.append(rod("n2", (sx * 1.6, 0.3, 0.9), (sx * 1.6, 0.7, 1.45), 0.1))
            parts.append(box("e", (sx * 2.85, 0.6, 1.35), (0.08, 1.2, 0.5), 0.02))
        w = box("w", (0, 0.55, 1.45), (5.7, 1.3, 0.1), 0.04)
        w.rotation_euler = (math.radians(-7), 0, 0)
        parts.append(w)
    elif kind == "twin":
        for sx in (-1, 1):
            parts.append(box("u", (sx * 1.9, 0.0, 0.7), (0.18, 0.8, 1.4), 0.04))
            parts.append(box("e", (sx * 2.9, 0.1, 1.2), (0.08, 1.7, 1.1), 0.02))
        for z, y in ((1.25, 0.0), (0.85, 0.35)):
            w = box("w", (0, y, z), (5.8, 1.1, 0.1), 0.03)
            w.rotation_euler = (math.radians(-10), 0, 0)
            parts.append(w)
    return _join(parts, "Spoiler_" + kind)


def build_mod_parts():
    for o in list(bpy.data.objects):
        if o.name.startswith(("Rim_", "Spoiler_", "RefOrigin")):
            bpy.data.objects.remove(o, do_unlink=True)
    made = []
    x = 0.0
    ref = box("RefOrigin", (0, 0, 0), (0.2, 0.2, 0.2), 0.02)
    made.append(ref)
    for i, (rid, (spk, style, deep, pair)) in enumerate(RIM_STYLES.items()):
        ob = rim_obj("Rim_" + rid, 1.0, 1.0, spk, style=style, deep=deep, pair=pair)
        ob.location = (0, 0, 0)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        # satu bahan perak
        ob.data.materials.clear()
        ob.data.materials.append(mat("M_Velg", (0.8, 0.82, 0.86, 1), 0.3, 0.9))
        made.append(ob)
    for kind in ("lip", "duck", "gt", "drag", "swan", "twin"):
        sp = _spoiler(kind)
        sp.data.materials.clear()
        sp.data.materials.append(mat("M_Spoiler", (0.04, 0.04, 0.045, 1), 0.4, 0.0))
        made.append(sp)
    # semua objek di titik asal: posisi pusat kotak pembatas relatif ke RefOrigin = geser pondasi
    for o in made:
        o["modpart"] = 1
    return made


def export_mod_parts():
    bpy.ops.object.select_all(action="DESELECT")
    n = 0
    for o in bpy.data.objects:
        if o.get("modpart"):
            o.select_set(True)
            n += 1
    bpy.context.view_layer.objects.active = [o for o in bpy.data.objects if o.get("modpart")][0]
    # terapkan lokasi ke geometri? tidak: lokasi dipakai pemasang lewat posisi relatif ke RefOrigin
    path = OUT + "\mod_parts.fbx"
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, axis_forward="-Z", axis_up="Y", global_scale=1.0,
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="OFF",
                             path_mode="COPY", embed_textures=False)
    return path, n
