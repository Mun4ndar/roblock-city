"""Memproses model mobil unduhan (Collada dari 3D Warehouse, assets/meshy/unduhan/<kunci>/model.dae) menjadi
mobil ringan untuk Roblox. Jalankan lewat execute_blender_code (Blender 3.6), satu langkah per panggilan karena
berkasnya besar:

    exec(open(r'...\\tools\\blender\\mobil_unduhan.py').read())
    info = impor('lanser')              # impor ke scene "unduh_lanser", gabung per bahan, laporkan ukuran
    ...lihat laporan, isi ATURAN[kunci] (arah depan, bahan -> bagian, logo yang dibuang)...
    proses('lanser')                    # putar, skala ke panjang stud, kelompokkan bagian, decimate, ekspor FBX

Bagian keluaran memakai nama baku pemasang: ShellBody (cat), ShellGlass, ShellTrim, ShellGrille, Headlight,
Taillight, Spoiler, WF_Tire/WF_Rim (roda depan kiri), WR_Tire/WR_Rim. Logo dan tulisan merek dibuang.
"""
import bpy, bmesh, math, os
from mathutils import Vector

SRC_DIR = r"D:\ROBLOX STUDIO\assets\meshy\unduhan"
OUT_DIR = r"D:\ROBLOX STUDIO\assets\blender"


def _scene(key):
    name = "unduh_" + key
    sc = bpy.data.scenes.get(name)
    if sc is None:
        sc = bpy.data.scenes.new(name)
    bpy.context.window.scene = sc
    return sc


def impor(key):
    sc = _scene(key)
    for o in list(sc.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.wm.collada_import(filepath=os.path.join(SRC_DIR, key, "model.dae"))
    meshes = [o for o in sc.objects if o.type == "MESH"]
    others = [o.type for o in sc.objects if o.type != "MESH"]
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for o in meshes:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, w))
            mx = Vector(map(max, mx, w))
    mats = {}
    for o in meshes:
        for slot in o.material_slots:
            if slot.material:
                mats[slot.material.name] = mats.get(slot.material.name, 0) + 1
    import collections
    return dict(objects=len(meshes), others=dict(collections.Counter(others)), tris=tris,
                size=tuple(round(v, 2) for v in (mx - mn)), min=tuple(round(v, 2) for v in mn),
                materials=len(mats))


def bahan(key, limit=80):
    """Daftar bahan: nama, warna dasar, jumlah segitiga, kotak pembatas gabungan (untuk memetakan bagian)."""
    sc = _scene(key)
    stat = {}
    for o in sc.objects:
        if o.type != "MESH":
            continue
        me = o.data
        mw = o.matrix_world
        for p in me.polygons:
            m = o.material_slots[p.material_index].material if o.material_slots else None
            nm = m.name if m else "(none)"
            s = stat.setdefault(nm, [0, Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9)), m])
            s[0] += len(p.vertices) - 2
            c = mw @ p.center
            s[1] = Vector(map(min, s[1], c))
            s[2] = Vector(map(max, s[2], c))
    rows = []
    for nm, (n, mn, mx, m) in sorted(stat.items(), key=lambda kv: -kv[1][0])[:limit]:
        col = None
        tex = None
        if m and m.use_nodes:
            for nd in m.node_tree.nodes:
                if nd.type == "BSDF_PRINCIPLED":
                    col = tuple(round(c, 2) for c in nd.inputs["Base Color"].default_value[:3])
                    alpha = round(nd.inputs["Alpha"].default_value, 2)
                    col = col + (alpha,)
                if nd.type == "TEX_IMAGE" and nd.image:
                    tex = nd.image.name
        elif m:
            col = tuple(round(c, 2) for c in m.diffuse_color)
        rows.append((nm, n, col, tex, tuple(round(v, 1) for v in mn), tuple(round(v, 1) for v in mx)))
    return rows


def muat(key, lewati=()):
    """Muat <kunci>.npz (hasil tools/dae_ke_npz.py) ke scene unduh_<kunci>: satu objek per bahan, bernama U<i>."""
    import numpy as np
    sc = _scene(key)
    for o in list(sc.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    d = np.load(os.path.join(SRC_DIR, key + ".npz"), allow_pickle=False)
    names = [str(n) for n in d["names"]]
    out = []
    for i, nm in enumerate(names):
        if i in lewati:
            continue
        v, t = d["v%d" % i], d["t%d" % i]
        me = bpy.data.meshes.new("U%d" % i)
        me.from_pydata(v.tolist(), [], t.tolist())
        me.update()
        ob = bpy.data.objects.new("U%d" % i, me)
        ob["bahan"] = nm
        sc.collection.objects.link(ob)
        m = bpy.data.materials.new("UM_%s_%d" % (key, i))
        c = d["colors"][i]
        m.diffuse_color = (float(c[0]), float(c[1]), float(c[2]), 1.0)
        m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        p.inputs["Base Color"].default_value = (float(c[0]), float(c[1]), float(c[2]), 1.0)
        if c[3] < 0.9:
            p.inputs["Base Color"].default_value = (0.1, 0.25, 0.4, 1.0)
        ob.data.materials.append(m)
        out.append(ob)
    return [(o.name, o["bahan"], len(o.data.polygons)) for o in out]


def potret(key, nama, loc, target, lens=50, res=(900, 600), folder=None):
    """Render cepat scene unduh_<kunci> (lampu matahari + dunia terang) ke scratch."""
    sc = _scene(key)
    cam = sc.objects.get("CamU")
    if cam is None:
        cam = bpy.data.objects.new("CamU", bpy.data.cameras.new("CamU"))
        sc.collection.objects.link(cam)
        sun = bpy.data.objects.new("SunU", bpy.data.lights.new("SunU", "SUN"))
        sun.data.energy = 3.5
        sun.rotation_euler = (0.9, 0.2, 0.7)
        sc.collection.objects.link(sun)
        w = bpy.data.worlds.new("WU")
        w.use_nodes = True
        next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.6, 0.68, 0.8, 1)
        sc.world = w
    cam.data.lens = lens
    cam.data.clip_end = 5000
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 16
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    path = os.path.join(folder or r"C:\Users\RAHMAD~1\AppData\Local\Temp\claude\4c1194a596191aed\a1bbbdf0-aee1-42ac-8947-ba86a5ca568d\scratchpad", nama + ".png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True, scene=sc.name)
    return path


# ---------------------------------------------------------------- pengolahan
# ATURAN[kunci]: peran tiap bahan (indeks U<i>) dan angka sasaran.
#   peran: body, glass, trim, chrome, head, tail, rim, tire, drop; "trim+tire" = bahan gelap yang juga memuat ban
#   depan: sumbu arah moncong pada data mentah ("-y", "+y", "-x", "+x"); panjang: panjang sasaran (stud)
ATURAN = {
    "jaz": dict(depan="-y", panjang=14.8, warna=(0.95, 0.62, 0.02),
                peran={0: "body", 1: "trim+tire", 2: "rim", 3: "trim", 4: "chrome", 5: "glass", 6: "tail", 7: "head",
                       8: "head", 9: "tail"},
                anggaran=dict(body=11000, trim=5000, chrome=1500, glass=1500, head=700, tail=700, tire=700, rim=1600)),
    "lanser9": dict(depan="+x", panjang=16.6, warna=(0.8, 0.03, 0.03)),
    "pajera": dict(depan="-y", panjang=17.8, warna=(0.9, 0.9, 0.92),
                   koreksi={14: "body", 6: "body", 12: "drop", 4: "drop", 24: "chrome"}),
    # berkas Civic berisi tiga mobil; yang dipakai = hatchback di pojok (dipotong dengan tools/potong_npz.py)
    "estilo": dict(depan="-x", panjang=15.2, warna=(0.5, 0.52, 0.55), isi_gelap=True, koreksi={19: "body"}),
    "lanser": dict(depan="+x", panjang=16.6, warna=(0.03, 0.03, 0.035),
                   peran={2: "body", 4: "trim+tire", 3: "rim", 1: "rim", 6: "rim", 11: "rim", 5: "head", 12: "head",
                          7: "tail", 9: "trim", 10: "trim", 8: "trim", 13: "chrome", 14: "chrome"},
                   kaca_di_atas={4: 0.56},
                   anggaran=dict(body=6600, trim=3000, chrome=300, glass=1200, head=800, tail=780, tire=600, rim=1800)),
}

NAMA = dict(body="ShellBody", glass="ShellGlass", trim="ShellTrim", chrome="ShellGrille", head="Headlight",
            tail="Taillight")


def _join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    return ob


def _weld(ob, dist=0.0015):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=dist)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()


def _split_faces(ob, pick, name):
    """Pindahkan muka yang memenuhi pick(pusat muka) ke objek baru."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    sel = [f for f in bm.faces if pick(f.calc_center_median())]
    if not sel:
        bm.free()
        return None
    bm2 = bmesh.new()
    vmap = {}
    for f in sel:
        vs = []
        for v in f.verts:
            if v.index not in vmap:
                vmap[v.index] = bm2.verts.new(v.co)
            vs.append(vmap[v.index])
        try:
            bm2.faces.new(vs)
        except ValueError:
            pass
    bmesh.ops.delete(bm, geom=sel, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    me = bpy.data.meshes.new(name)
    bm2.to_mesh(me)
    bm2.free()
    new = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(new)
    return new


def _drop_small_center(ob, half_w=0.6, max_size=1.4, y_front=None, y_rear=None, band=1.2, zmin=None):
    """Buang bagian lepas kecil di garis tengah dekat muka/buritan (lambang dan tulisan merek)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    seen = set()
    kill = []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, comp = [v], []
        seen.add(v.index)
        while stack:
            a = stack.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        xs = [c.co.x for c in comp]
        ys = [c.co.y for c in comp]
        zs = [c.co.z for c in comp]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        size = max(max(xs) - min(xs), max(zs) - min(zs))
        near_end = (y_front is not None and cy < y_front + band) or (y_rear is not None and cy > y_rear - band)
        if abs(cx) < half_w and size < max_size and near_end and (zmin is None or min(zs) > zmin):
            kill.extend(comp)
    n = len(kill)
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    return n


def _decimate(ob, tris):
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if n <= tris:
        return n
    md = ob.modifiers.new("d", "DECIMATE")
    md.ratio = tris / n
    md.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="d")
    left = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if left > tris * 1.3:
        # serpihan lepas tidak bisa diruntuhkan: buang muka terkecil sampai masuk anggaran
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        faces = sorted(bm.faces, key=lambda f: f.calc_area())
        bmesh.ops.delete(bm, geom=faces[:max(0, len(faces) - tris)], context="FACES")
        bm.to_mesh(ob.data)
        bm.free()
        left = len(ob.data.polygons)
    return left


def _ban(name, r, w, cen, seg=32):
    """Ban bersih: profil diputar mengelilingi sumbu X (lebar w, jari-jari r), berpusat di cen."""
    prof = [(-0.34, 0.60), (-0.5, 0.64), (-0.5, 0.70), (-0.49, 0.86), (-0.42, 0.96), (-0.3, 1.0), (0.3, 1.0),
            (0.42, 0.96), (0.49, 0.86), (0.5, 0.70), (0.5, 0.64), (0.34, 0.60)]
    bm = bmesh.new()
    rings = []
    for (x, rr) in prof:
        rings.append([bm.verts.new((cen.x + x * w, cen.y + rr * r * math.cos(2 * math.pi * k / seg),
                                    cen.z + rr * r * math.sin(2 * math.pi * k / seg))) for k in range(seg)])
    for i in range(len(rings) - 1):
        for k in range(seg):
            bm.faces.new([rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]])
    for k in range(seg):  # tutup sisi dalam (di balik velg)
        bm.faces.new([rings[-1][k], rings[-1][(k + 1) % seg], rings[0][(k + 1) % seg], rings[0][k]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def proses(key):
    """Scene unduh_<kunci> (hasil muat) -> bagian baku berskala stud, depan -Y, tanah z=0. Mengembalikan angka."""
    import mathutils
    R = dict(ATURAN[key])
    if "peran" not in R:
        R["peran"] = tebak(key, R["depan"], cetak=False)
        R["peran"].update(R.get("koreksi", {}))
    R.setdefault("anggaran", dict(body=12000, trim=8000, chrome=2500, glass=1500, head=900, tail=900, tire=700, rim=2600))
    sc = _scene(key)
    objs = {int(o.name[1:]): o for o in sc.objects if o.type == "MESH" and o.name.startswith("U")}
    # 1) arah + skala + pusat
    rot = {"-y": 0, "+y": 180, "-x": 90, "+x": -90}[R["depan"]]
    M = mathutils.Matrix.Rotation(math.radians(rot), 4, "Z")
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for i, o in list(objs.items()):
        if R["peran"].get(i, "drop") == "drop":
            bpy.data.objects.remove(o, do_unlink=True)
            del objs[i]
            continue
        o.data.transform(M)
        for v in o.data.vertices:
            mn = Vector(map(min, mn, v.co))
            mx = Vector(map(max, mx, v.co))
    s = R["panjang"] / (mx.y - mn.y)
    T = mathutils.Matrix.Scale(s, 4) @ mathutils.Matrix.Translation((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))
    for o in objs.values():
        o.data.transform(T)
        o.data.update()
    L = R["panjang"]
    width = (mx.x - mn.x) * s
    height = (mx.z - mn.z) * s
    # 2) kelompokkan menurut peran
    groups = {}
    bpy.context.window.scene = sc
    for i, frac in R.get("kaca_di_atas", {}).items():
        # bahan gelap yang dipakai sekaligus untuk kaca: muka di atas garis jendela dijadikan kaca
        if i in objs:
            g = _split_faces(objs[i], lambda c, z=frac * height: c.z > z, "Ukaca%d" % i)
            if g is not None:
                groups.setdefault("glass", []).append(g)
    for i, o in objs.items():
        groups.setdefault(R["peran"][i], []).append(o)
    merged = {}
    for role, lst in groups.items():
        merged[role] = _join(lst, "G_" + role)
    # muka kembar (SketchUp mengekspor sisi depan dan belakang sebagai dua bahan): yang berperan lebih penting menang
    seen = set()
    removed_twin = 0
    for role in ("head", "tail", "body", "glass", "chrome", "rim", "trim", "trim+tire"):
        ob = merged.get(role)
        if ob is None:
            continue
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        kill = []
        mine = set()
        for f in bm.faces:
            c = f.calc_center_median()
            k = (round(c.x / 0.03), round(c.y / 0.03), round(c.z / 0.03))
            if k in seen:
                kill.append(f)  # kembaran dari peran yang lebih penting; kembaran di peran yang sama dibiarkan
            else:
                mine.add(k)
        if kill:
            removed_twin += len(kill)
            bmesh.ops.delete(bm, geom=kill, context="FACES")
            bm.to_mesh(ob.data)
        bm.free()
        seen |= mine
    del seen
    for ob in merged.values():
        _weld(ob, 0.004)
    # 3) roda: pusat dari titik sentuh tanah (ban), jari-jari dari puncak ban di atas titik itu
    rim = merged.pop("rim", None)
    pts = []
    for role in ("trim+tire", "rim", "trim"):
        ob = merged.get(role) if role != "rim" else rim
        if ob is not None:
            pts.extend(v.co.copy() for v in ob.data.vertices)
    centers = {}
    for left in (True, False):
        for front in (True, False):
            g = [p for p in pts if p.z < 0.035 * height and (p.x < 0) == left and (p.y < 0) == front and abs(p.x) > 0.25 * width]
            if not g:
                continue
            ys = sorted(p.y for p in g)
            xs = sorted(p.x for p in g)
            yc, xc = ys[len(ys) // 2], xs[len(xs) // 2]
            rz = []
            if rim is not None:
                rz = [v.co.z for v in rim.data.vertices if abs(v.co.y - yc) < 2.4 and abs(v.co.x - xc) < 1.2]
            if len(rz) > 20:
                zc = (min(rz) + max(rz)) / 2
            else:
                top = [p.z for p in pts if abs(p.y - yc) < 0.25 and abs(p.x - xc) < 0.7 and p.z < 0.6 * height]
                zc = max(top) / 2
            centers[(left, front)] = Vector((xc, yc, zc))
    cf, cr = centers[(True, True)], centers[(True, False)]  # sisi -x: depan (y<0) dan belakang
    radius = (cf.z + cr.z) / 2
    cf.z = cr.z = radius
    wheelbase = cr.y - cf.y
    track = (abs(cf.x) + abs(cr.x)) / 2
    out = {}

    def near(c, cen, rad, halfw):
        return abs(c.x - cen.x) < halfw and math.hypot(c.y - cen.y, c.z - cen.z) < rad

    halfw = R.get("lebar_roda", 0.95)
    # velg = semua muka bukan-bodi di dalam silinder roda (jari, tromol, cakram), dari bahan apa pun;
    # cincin luar (ban asli) dibuang dan diganti ban prosedural yang bersih
    tire_w = R.get("lebar_ban", 0.0)
    sources = [("rim", rim)] + [(r, merged[r]) for r in ("chrome", "trim", "trim+tire") if r in merged]
    for k, cen in centers.items():
        parts = []
        for role, ob in sources:
            if ob is None:
                continue
            inner = _split_faces(ob, lambda c, cen=cen: near(c, cen, radius * 0.8, halfw), "velg_tmp")
            if inner is not None:
                parts.append(inner)
            outer = _split_faces(ob, lambda c, cen=cen: near(c, cen, radius * 1.07, halfw), "ban_tmp")
            if outer is not None:
                if k == (True, True) and not tire_w and role in ("trim", "trim+tire"):
                    xs_ = [v.co.x for v in outer.data.vertices]
                    tire_w = max(xs_) - min(xs_)
                bpy.data.objects.remove(outer, do_unlink=True)
        if k[0] and parts:
            out[("WF" if k[1] else "WR") + "_Rim"] = _join(parts, ("WF" if k[1] else "WR") + "_Rim")
        else:
            for ob in parts:
                bpy.data.objects.remove(ob, do_unlink=True)
    if rim is not None:
        bpy.data.objects.remove(rim, do_unlink=True)
    tire_src = merged.pop("trim+tire", None)
    if tire_src is not None:
        merged["trim"] = _join([merged["trim"], tire_src], "G_trim") if "trim" in merged else tire_src
    tire_w = min(max(tire_w, 0.8), 1.5) if tire_w else 1.05
    for tag, cen in (("WF", cf), ("WR", cr)):
        out[tag + "_Tire"] = _ban(tag + "_Tire", radius, tire_w, cen)
    # kaca lampu yang memakai bahan kaca jendela: ujung depan/belakang dijadikan lampu
    if "glass" in merged:
        for role, pick in (("head", lambda c: c.y < -0.40 * L and c.z < 0.55 * height),
                           ("tail", lambda c: c.y > 0.42 * L and c.z < 0.6 * height)):
            if role in merged:
                continue
            part = _split_faces(merged["glass"], pick, "G_" + role + "2")
            if part is not None:
                merged[role] = _join([merged[role], part], "G_" + role) if role in merged else part
    # muka raksasa (sisa bidang bantu SketchUp) dibuang
    for role, ob in merged.items():
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        big = [f for f in bm.faces if max(e.calc_length() for e in f.edges) > 0.9 * L]
        if big:
            bmesh.ops.delete(bm, geom=big, context="FACES")
            bm.to_mesh(ob.data)
        bm.free()
    for role, keep_rear in (("tail", True), ("head", False)):
        if role in merged:
            junk = _split_faces(merged[role], lambda c, k=keep_rear: (c.y < 0) if k else (c.y > 0), "junk")
            if junk:
                bpy.data.objects.remove(junk, do_unlink=True)
    # 4) lambang dan tulisan merek
    dropped = {}
    for role in ("chrome", "trim", "body"):
        if role in merged:
            dropped[role] = _drop_small_center(merged[role], y_front=-L / 2, y_rear=L / 2)
    # lambang merek di tengah muka dan buritan: semua muka bukan-bodi di zona lambang dibuang;
    # lubang di gril depan ditutup pelat gelap polos
    hc = min(height, 0.37 * L)
    zona = 0
    front_box = None
    for role in ("chrome", "trim", "tail", "head", "glass"):
        ob = merged.get(role)
        if ob is None:
            continue
        for front in (True, False):
            if front:
                pick = lambda c: abs(c.x) < 0.7 and c.y < -L / 2 + 1.7 and 0.36 * hc < c.z < 0.64 * hc
            else:
                pick = lambda c: abs(c.x) < 0.7 and c.y > L / 2 - 1.4 and 0.5 * hc < c.z < 0.76 * hc
            junk = _split_faces(ob, pick, "junk")
            if junk is None:
                continue
            zona += len(junk.data.polygons)
            if front and len(junk.data.polygons) > 40:
                ys = [v.co.y for v in junk.data.vertices]
                zs = [v.co.z for v in junk.data.vertices]
                box = (min(ys), max(ys), min(zs), max(zs))
                front_box = box if front_box is None else (min(front_box[0], box[0]), max(front_box[1], box[1]),
                                                          min(front_box[2], box[2]), max(front_box[3], box[3]))
            bpy.data.objects.remove(junk, do_unlink=True)
    if front_box is not None and "trim" in merged:
        y0, y1, z0, z1 = front_box
        bm = bmesh.new()
        res_ = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(1.5, 0.12, max(0.3, z1 - z0)), verts=res_["verts"])
        bmesh.ops.translate(bm, vec=(0, (y0 + y1) / 2 + 0.1, (z0 + z1) / 2), verts=res_["verts"])
        me = bpy.data.meshes.new("pelat")
        bm.to_mesh(me)
        bm.free()
        pelat = bpy.data.objects.new("pelat", me)
        bpy.context.scene.collection.objects.link(pelat)
        merged["trim"] = _join([merged["trim"], pelat], "G_trim")
    dropped["zona"] = zona
    if "body" in merged:  # lambang sewarna bodi di tengah gril (bagian lepas kecil)
        dropped["lambang_bodi"] = _drop_small_center(merged["body"], half_w=0.9, max_size=2.2, y_front=-L / 2,
                                                     band=2.2, zmin=0.3 * hc)
    if "chrome" in merged:  # tulisan tipe di pintu belakang (bukan di tengah)
        dropped["badge"] = _drop_small_center(merged["chrome"], half_w=99, max_size=1.7, y_rear=L / 2, band=1.0, zmin=height * 0.3)
    if R.get("isi_gelap"):  # jendela terbuka pada model asli: balok gelap menutup pandangan ke dalam kabin
        bm = bmesh.new()
        res_ = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(width * 0.8, L * 0.44, hc * 0.4), verts=res_["verts"])
        bmesh.ops.translate(bm, vec=(0, L * 0.06, hc * 0.42), verts=res_["verts"])
        me = bpy.data.meshes.new("isi")
        bm.to_mesh(me)
        bm.free()
        isi = bpy.data.objects.new("isi", me)
        bpy.context.scene.collection.objects.link(isi)
        merged["trim"] = _join([merged["trim"], isi], "G_trim") if "trim" in merged else isi
    # 5) ringankan + nama baku
    tris = {}
    for role, ob in merged.items():
        tris[NAMA[role]] = _decimate(ob, R["anggaran"][role])
        out[NAMA[role]] = ob
    for nm in ("WF_Rim", "WR_Rim", "WF_Tire", "WR_Tire"):
        if out.get(nm) is not None:
            if nm.endswith("Rim"):
                _weld(out[nm], 0.004)
                tris[nm] = _decimate(out[nm], R["anggaran"]["rim"])
            else:
                tris[nm] = sum(len(p.vertices) - 2 for p in out[nm].data.polygons)
    for nm, ob in out.items():
        if ob is None:
            continue
        ob["car"] = key
        ob["part"] = nm
        _claim(nm, ob)
        for p in ob.data.polygons:
            p.use_smooth = True
        ob.data.use_auto_smooth = True
        ob.data.auto_smooth_angle = math.radians(40)
    return dict(L=round(L, 2), W=round(width, 2), H=round(height, 2), r=round(radius, 2), wb=round(wheelbase, 2),
                track=round(track, 2), kembar=removed_twin, wheel_y=(round(cf.y, 2), round(cr.y, 2)), tris=tris, logo=dropped,
                total=sum(tris.values()))


def _claim(name, owner):
    """Nama objek Blender itu global: pastikan `owner` yang memegang nama baku, objek lain diberi akhiran mobilnya."""
    other = bpy.data.objects.get(name)
    if other is not None and other != owner:
        other.name = name + "__" + str(other.get("car", "lain"))
    owner.name = name


def ekspor(key):
    sc = _scene(key)
    objs = [o for o in sc.objects if o.get("car") == key and o.get("part")]
    for o in objs:
        _claim(o["part"], o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(OUT_DIR, "unduh_%s.fbx" % key)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, axis_forward="-Z", axis_up="Y", global_scale=1.0,
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="OFF",
                             path_mode="COPY", embed_textures=False)
    return path, sorted(o.name for o in objs)


def warnai(key, body, rim=(0.9, 0.9, 0.9, 1)):
    """Bahan pratinjau untuk render pembanding + salinan roda sisi kanan (V_*, tidak ikut diekspor)."""
    sc = _scene(key)

    def pm(name, col, rough, metal):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        p.inputs["Base Color"].default_value = col
        p.inputs["Roughness"].default_value = rough
        p.inputs["Metallic"].default_value = metal
        return m

    look = {"ShellBody": (body, .25, .3), "ShellGlass": ((.03, .04, .06, 1), .08, 0), "ShellTrim": ((.02, .02, .025, 1), .6, 0),
            "ShellGrille": ((.7, .72, .75, 1), .25, .9), "Headlight": ((.85, .88, .9, 1), .1, .2),
            "Taillight": ((.6, .02, .02, 1), .2, 0), "WF_Tire": ((.02, .02, .025, 1), .9, 0),
            "WR_Tire": ((.02, .02, .025, 1), .9, 0), "WF_Rim": (rim, .35, .5), "WR_Rim": (rim, .35, .5)}
    for o in list(sc.objects):
        if o.name.startswith("V_"):
            bpy.data.objects.remove(o, do_unlink=True)
    for o in list(sc.objects):
        part = o.get("part")
        if part in look:
            c, r, mt = look[part]
            o.data.materials.clear()
            o.data.materials.append(pm("P_%s_%s" % (key, part), c, r, mt))
            if part.startswith("W"):
                c2 = o.copy()
                c2.data = o.data.copy()
                c2.name = "V_%s_%s" % (key, part)
                for k in ("car", "part"):
                    if k in c2:
                        del c2[k]
                c2.scale = (-1, 1, 1)
                sc.collection.objects.link(c2)


def tebak(key, depan, cetak=True):
    """Tebak peran tiap bahan dari warna, transparansi, dan letaknya (data mentah di <kunci>.npz).
    Mengembalikan {indeks: peran}; hasilnya dicetak supaya bisa dikoreksi tangan di ATURAN."""
    import numpy as np
    d = np.load(os.path.join(SRC_DIR, key + ".npz"), allow_pickle=False)
    names = [str(n) for n in d["names"]]
    ang = math.radians({"-y": 0, "+y": 180, "-x": 90, "+x": -90}[depan])
    c, s = math.cos(ang), math.sin(ang)
    V = []
    for i in range(len(names)):
        v = d["v%d" % i].astype(np.float64)
        V.append(np.stack([v[:, 0] * c - v[:, 1] * s, v[:, 0] * s + v[:, 1] * c, v[:, 2]], axis=1))
    allv = np.concatenate(V)
    mn, mx = allv.min(0), allv.max(0)
    L, W, H = mx[1] - mn[1], mx[0] - mn[0], mx[2] - mn[2]
    cx, cy = (mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2
    r_est = 0.08 * L
    roles = {}
    rows = []
    areas = []
    for i, v in enumerate(V):
        t = d["t%d" % i]
        a = v[t[:, 0]]
        b = v[t[:, 1]]
        cc = v[t[:, 2]]
        areas.append(float(np.linalg.norm(np.cross(b - a, cc - a), axis=1).sum() / 2))
    body_i = None
    best = 0
    for i, v in enumerate(V):
        col = d["colors"][i]
        lo, hi = v.min(0), v.max(0)
        spans = (hi[1] - lo[1]) > 0.8 * L and (hi[2] - lo[2]) > 0.5 * H
        lum = float(col[:3].mean())
        if spans and col[3] > 0.9 and lum > 0.3 and areas[i] > best:
            best, body_i = areas[i], i
    for i, v in enumerate(V):
        col = d["colors"][i]
        lo, hi = v.min(0), v.max(0)
        lum = float(col[:3].mean())
        sat = float(col[:3].max() - col[:3].min())
        nm = names[i].lower()
        yc = ((lo[1] + hi[1]) / 2 - cy) / L
        zlo, zhi = (lo[2] - mn[2]) / H, (hi[2] - mn[2]) / H
        xw = max(abs(lo[0] - cx), abs(hi[0] - cx)) / (W / 2)
        ylo, yhi = (lo[1] - cy) / L, (hi[1] - cy) / L
        role = None
        if i == body_i:
            role = "body"
        elif len(d["t%d" % i]) < 3 or (hi[0] - lo[0]) > 1.3 * W:
            role = "drop"
        elif xw < 0.8 and ylo > -0.34 and yhi < 0.36 and zlo > 0.1 and zhi < 0.82 and col[3] > 0.9:
            role = "drop"  # isi kabin (jok, dasbor, setir)
        elif hi[2] - mn[2] < 2.3 * r_est and xw > 0.7:
            role = "trim+tire" if lum < 0.3 else "rim"
        elif col[3] < 0.9 or "glass" in nm or "window" in nm or "kaca" in nm:
            role = "head" if yhi < -0.3 else ("tail" if ylo > 0.3 else "glass")
        elif sat > 0.5 and col[0] > 0.6 and col[1] < 0.35 and ylo > 0.25:
            role = "tail"
        elif sat > 0.4 and col[0] > 0.7 and col[1] > 0.3 and col[2] < 0.3 and (abs(yc) > 0.3):
            role = "head" if yc < 0 else "tail"  # sein jingga
        elif zlo > 0.42 and (hi[0] - lo[0]) > 0.55 * W and lum < 0.95 and (yhi - ylo) > 0.3 and sat < 0.2 and i != body_i:
            role = "glass"  # kaca buram: hanya ada di bagian atas mobil
        elif lum < 0.3:
            role = "trim+tire"
        elif body_i is not None and np.abs(col[:3] - d["colors"][body_i][:3]).max() < 0.08:
            role = "body"
        else:
            role = "chrome"
        roles[i] = role
        rows.append((i, names[i][:26], role, len(d["t%d" % i]), [round(float(x), 2) for x in col],
                     "y %.2f..%.2f z %.2f..%.2f xw %.2f" % (ylo, yhi, zlo, zhi, xw)))
    if cetak:
        for r in rows:
            print(r)
    return roles
