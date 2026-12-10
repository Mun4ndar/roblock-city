"""Varian "Lantai Dua" untuk rumah lama tipe c, d, e (dibuat dari FBX lama, tidak ada generatornya).

Cara pakai: jalankan di Blender (execute_blender_code), hasil assets/blender/rumah_{c,d,e}2.fbx.
- Dinding utama ditarik naik LIFT stud di atas CUT; atap, pucuk, cerobong, lis atap ikut naik.
- Jendela lantai dasar (kaca + bingkai di bidang dinding, bukan pintu) disalin ke lantai atas.
- Sayap depan tipe d (bay ber-atap pelana) tetap satu lantai.
- Lis antar lantai ShellTrim keliling dinding; tipe c dapat jendela atas tambahan di atas serambi.
- Normal dibalik per pulau bila volume bertanda negatif. Di Roblox varian tetap DoubleSided (HouseService.applyStory).
"""

import bpy
import bmesh

SRC = "D:/ROBLOX STUDIO/assets/blender/"
CUT = 9.5
LIFT = 8.0


def islands(bm):
    seen = set()
    out = []
    for v in list(bm.verts):
        if v in seen:
            continue
        st = [v]
        isl = []
        seen.add(v)
        while st:
            a = st.pop()
            isl.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen:
                    seen.add(b)
                    st.append(b)
        out.append(isl)
    return out


def duplicate(bm, isl, dx=0.0, dz=0.0):
    faces = set(f for v in isl for f in v.link_faces)
    edges = set(e for v in isl for e in v.link_edges)
    r = bmesh.ops.duplicate(bm, geom=list(isl) + list(edges) + list(faces))
    for g in r["geom"]:
        if isinstance(g, bmesh.types.BMVert):
            g.co.x += dx
            g.co.z += dz


def box(bm, x0, x1, y0, y1, z0, z1):
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r["verts"]:
        v.co.x = x0 if v.co.x < 0 else x1
        v.co.y = y0 if v.co.y < 0 else y1
        v.co.z = z0 if v.co.z < 0 else z1


def is_wing(key, xs, ys):
    return key == "d" and max(xs) <= 0.01 and min(ys) < -10.0


def on_face(xs, ys):
    y0, y1 = min(ys), max(ys)
    x0, x1 = min(xs), max(xs)
    fy = (y1 - y0) < 0.6 and abs(y0) >= 7.85 and abs(y1) <= 8.45 and (y0 > 7.8 or y1 < -7.8)
    fx = (x1 - x0) < 0.6 and (x0 > 9.85 or x1 < -9.85)
    return fy or fx


def fix_normals(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for isl in islands(bm):
        faces = list(set(f for p in isl for f in p.link_faces))
        vol = 0.0
        for f in faces:
            vs = [lp.vert.co for lp in f.loops]
            for i in range(1, len(vs) - 1):
                vol += vs[0].dot(vs[i].cross(vs[i + 1]))
        if vol < 0:
            bmesh.ops.reverse_faces(bm, faces=faces)
    bm.to_mesh(o.data)
    bm.free()


def lift(key, o):
    base = o.name.split(".")[0]
    if base in ("ShellRef", "ShellDoor"):
        return
    bm = bmesh.new()
    bm.from_mesh(o.data)
    copies = []
    for isl in islands(bm):
        xs = [v.co.x for v in isl]
        ys = [v.co.y for v in isl]
        zs = [v.co.z for v in isl]
        if is_wing(key, xs, ys):
            continue
        if min(zs) >= CUT:
            for v in isl:
                v.co.z += LIFT
        elif max(zs) > CUT:
            for v in isl:
                if v.co.z > CUT:
                    v.co.z += LIFT
        elif base in ("ShellGlass", "ShellTrim") and min(zs) >= 1.8 and max(zs) <= 8.0 and on_face(xs, ys):
            front = max(ys) < -7.8
            if front and max(xs) > 0.6 and min(xs) < 5.4:
                continue  # pintu dan jendela pintu
            copies.append(isl)
    for isl in copies:
        duplicate(bm, isl, dz=LIFT)
    if base == "ShellTrim":
        o2, z0, z1 = 0.3, 10.45, 10.95
        box(bm, -10 - o2, 10 + o2, -8 - o2, -8, z0, z1)
        box(bm, -10 - o2, 10 + o2, 8, 8 + o2, z0, z1)
        box(bm, -10 - o2, -10, -8, 8, z0, z1)
        box(bm, 10, 10 + o2, -8, 8, z0, z1)
    if key == "c" and base in ("ShellGlass", "ShellTrim"):
        extra = []
        for isl in islands(bm):
            xs = [v.co.x for v in isl]
            ys = [v.co.y for v in isl]
            zs = [v.co.z for v in isl]
            if (
                max(ys) < -7.8
                and max(ys) - min(ys) < 0.6
                and min(xs) >= -8.5
                and max(xs) <= -1.4
                and min(zs) >= 10.9
                and max(zs) <= 16.0
            ):
                extra.append(isl)
        for isl in extra:
            duplicate(bm, isl, dx=9.6)
    bm.to_mesh(o.data)
    bm.free()


def bangun(key):
    sc = bpy.data.scenes.get("tipe_" + key) or bpy.data.scenes.new("tipe_" + key)
    bpy.context.window.scene = sc
    for o in list(sc.objects):
        bpy.data.objects.remove(o)
    bpy.ops.import_scene.fbx(filepath=SRC + f"rumah_{key}.fbx")
    for o in sc.objects:
        if o.type == "MESH":
            lift(key, o)
    for o in sc.objects:
        base = o.name.split(".")[0]
        other = bpy.data.objects.get(base)
        if other and other is not o:
            other.name = base + "_lain"
        o.name = base
        if o.type == "MESH":
            fix_normals(o)
    bpy.ops.export_scene.fbx(
        filepath=SRC + f"rumah_{key}2.fbx",
        use_selection=False,
        object_types={"MESH"},
        axis_forward="-Z",
        axis_up="Y",
        apply_scale_options="FBX_SCALE_ALL",
        global_scale=1.0,
        bake_space_transform=False,
        add_leaf_bones=False,
    )


if __name__ == "__main__":
    for k in "cde":
        bangun(k)
