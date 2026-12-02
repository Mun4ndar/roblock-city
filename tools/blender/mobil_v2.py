"""Generator mobil versi 2 (lebih mirip referensi) untuk ROBLOCK CITY, Blender 3.6 lewat execute_blender_code:

    exec(open(r'...\\tools\\blender\\mobil_balap.py').read())   # pembantu: box, rod, rim_obj, tire_obj, mat, export_car
    exec(open(r'...\\tools\\blender\\mobil_v2.py').read())
    build2('jaz'); export_car('jaz')

Bodi = satu permukaan loft (bukan kotak + kabin tempel): tiap stasiun punya penampang 10 titik (kolong, ambang,
bahu, garis jendela, kaca, tepi atap, atap). Garis samping (kap, kaca depan, atap, kaca belakang, bagasi) dan denah
lebar diisi per mobil dari foto referensi. Kaca, lampu depan, lampu belakang, dan gril adalah bagian dari permukaan
yang sama (dipisah menurut bahan), jadi bentuknya mengikuti bodi. Setelah itu Subdivision Surface, lubang roda,
bibir spatbor, dan detail khas (bumper, diffuser, sayap, ventilasi kap) per mobil.
Nama objek keluaran sama dengan versi 1 (ShellBody, ShellGlass, ShellTrim, ShellGrille, ShellAccent, Headlight,
Taillight, Spoiler, Extra, WF_/WR_ Tire/Rim). Tanpa logo atau tulisan merek.
"""
import bpy, bmesh, math

K = 10  # titik per setengah penampang


def li(keys, t):
    if t <= keys[0][0]:
        return keys[0][1]
    for i in range(len(keys) - 1):
        t0, v0 = keys[i]
        t1, v1 = keys[i + 1]
        if t <= t1:
            return v0 + (v1 - v0) * (t - t0) / max(1e-9, t1 - t0)
    return keys[-1][1]


V2 = {
    # Hatchback GK (ref: kuning, velg putih, ceper, diffuser)
    "jaz": dict(
        L=14.8, W=6.3, wb=9.36, r=1.15, track=2.55, wf=0.95, wr=1.05, color=(0.95, 0.62, 0.02, 1),
        plan=[(0, .80), (.05, .93), (.15, 1), (.88, 1), (.96, .95), (1, .86)],
        low=[(0, 1.15), (.08, .75), (.92, .75), (1, 1.2)],
        sh=[(0, 1.9), (.2, 2.3), (1, 2.55)],
        belt=[(0, 2.6), (.1, 3.05), (.22, 3.5), (.5, 3.75), (.9, 4.1), (1, 4.05)],
        top=[(0, 2.7), (.1, 3.2), (.22, 3.65), (.4, 5.4), (.55, 5.55), (.86, 5.35), (.93, 5.15), (1, 4.1)],
        ta=.22, tra=.40, trb=.93, tb=1.0, pillars=[.55, .80], side=(.29, .90), roofw=.76,
        head=(.11, (4,)), tail=(.95, (3, 4, 5)),
        rim=dict(spokes=10, style="star", lr=.74, color=(.92, .92, .92, 1)), slick=False),
    # Hatchback EK (ref: silver, velg hitam 6 jari, spoiler atap)
    "estilo": dict(
        L=15.5, W=6.3, wb=9.7, r=1.15, track=2.55, wf=1.0, wr=1.05, color=(.5, .52, .55, 1),
        plan=[(0, .80), (.05, .93), (.14, 1), (.88, 1), (.96, .95), (1, .86)],
        low=[(0, 1.05), (.08, .7), (.92, .7), (1, 1.15)],
        sh=[(0, 1.7), (.2, 2.0), (1, 2.3)],
        belt=[(0, 2.2), (.1, 2.55), (.33, 3.0), (.6, 3.2), (.95, 3.45), (1, 3.4)],
        top=[(0, 2.3), (.1, 2.68), (.33, 3.15), (.47, 4.7), (.6, 4.82), (.82, 4.68), (.97, 3.55), (1, 3.45)],
        ta=.33, tra=.47, trb=.82, tb=.97, pillars=[.62], side=(.39, .88), roofw=.74,
        head=(.07, (3, 4)), tail=(.955, (3, 4)),
        rim=dict(spokes=6, style="mesh", lr=.72, color=(.05, .05, .06, 1)), slick=False),
    # Sedan Evo X widebody (ref: hitam-kuning, sayap GT, bodykit)
    "lanser": dict(
        L=16.6, W=7.0, wb=9.8, r=1.25, track=2.9, wf=1.35, wr=1.5, color=(.03, .03, .035, 1),
        plan=[(0, .76), (.05, .9), (.14, 1), (.86, 1), (.95, .94), (1, .84)],
        low=[(0, .95), (.07, .65), (.93, .65), (1, 1.1)],
        sh=[(0, 1.8), (.2, 2.2), (1, 2.5)],
        belt=[(0, 2.4), (.1, 2.8), (.3, 3.3), (.6, 3.5), (.83, 3.75), (1, 3.7)],
        top=[(0, 2.5), (.1, 2.95), (.3, 3.45), (.46, 5.05), (.56, 5.15), (.68, 5.05), (.83, 3.9), (1, 3.8)],
        ta=.3, tra=.46, trb=.68, tb=.83, pillars=[.57], side=(.36, .76), roofw=.7,
        head=(.10, (4,)), tail=(.955, (3, 4)),
        rim=dict(spokes=18, style="star", lr=.76, color=(.04, .04, .05, 1)), slick=False),
    # Sedan Evo IX (ref: merah, sayap belakang, velg gelap 6 jari)
    "lanser9": dict(
        L=16.6, W=6.55, wb=9.7, r=1.22, track=2.7, wf=1.15, wr=1.15, color=(.8, .03, .03, 1),
        plan=[(0, .8), (.05, .93), (.14, 1), (.86, 1), (.95, .95), (1, .86)],
        low=[(0, 1.05), (.07, .75), (.93, .75), (1, 1.15)],
        sh=[(0, 1.85), (.2, 2.25), (1, 2.5)],
        belt=[(0, 2.45), (.1, 2.85), (.31, 3.35), (.6, 3.5), (.82, 3.8), (1, 3.75)],
        top=[(0, 2.55), (.1, 3.0), (.31, 3.5), (.45, 5.1), (.56, 5.2), (.67, 5.1), (.82, 3.95), (1, 3.85)],
        ta=.31, tra=.45, trb=.67, tb=.82, pillars=[.57], side=(.37, .75), roofw=.72,
        head=(.09, (4,)), tail=(.955, (3, 4)),
        rim=dict(spokes=6, style="mesh", lr=.7, color=(.12, .12, .13, 1)), slick=False),
    # SUV ladder frame 2021 (ref: Pajero Sport)
    "pajera": dict(
        L=17.8, W=6.7, wb=10.36, r=1.5, track=2.7, wf=1.2, wr=1.6, color=(.9, .9, .92, 1),
        plan=[(0, .86), (.04, .96), (.1, 1), (.9, 1), (.97, .96), (1, .9)],
        low=[(0, 2.0), (.06, 1.45), (.94, 1.45), (1, 2.0)],
        sh=[(0, 3.0), (1, 3.2)],
        belt=[(0, 3.75), (.08, 4.1), (.27, 4.35), (.6, 4.45), (.95, 4.75), (1, 4.7)],
        top=[(0, 3.85), (.08, 4.25), (.27, 4.5), (.4, 6.5), (.55, 6.65), (.9, 6.5), (.96, 6.25), (1, 4.75)],
        ta=.27, tra=.4, trb=.96, tb=1.0, pillars=[.53, .73], side=(.33, .93), roofw=.76,
        head=(.09, (4,)), tail=(.96, (3, 4, 5)),
        rim=dict(spokes=6, style="mesh", lr=.66, color=(.75, .77, .8, 1), pair=.14), slick=True),
    # MPV (riset sendiri: Innova Reborn)
    "innofa": dict(
        L=17.5, W=6.75, wb=10.1, r=1.35, track=2.7, wf=1.15, wr=1.15, color=(.55, .57, .6, 1),
        plan=[(0, .84), (.04, .95), (.1, 1), (.9, 1), (.97, .96), (1, .9)],
        low=[(0, 1.6), (.06, 1.1), (.94, 1.1), (1, 1.6)],
        sh=[(0, 2.6), (1, 2.8)],
        belt=[(0, 3.3), (.08, 3.7), (.25, 4.0), (.6, 4.1), (.95, 4.4), (1, 4.35)],
        top=[(0, 3.4), (.08, 3.85), (.25, 4.15), (.38, 6.25), (.55, 6.4), (.9, 6.25), (.96, 6.0), (1, 4.4)],
        ta=.25, tra=.38, trb=.96, tb=1.0, pillars=[.5, .72], side=(.31, .93), roofw=.77,
        head=(.06, (4,)), tail=(.96, (4, 5)),
        rim=dict(spokes=5, style="mesh", lr=.66, color=(.75, .77, .8, 1), pair=.12), slick=False),
}

MATS2 = ["ShellBody", "ShellGlass", "Headlight", "Taillight", "ShellTrim"]


def _section(s, t):
    """Setengah penampang (x >= 0): 10 titik dari tengah kolong ke tengah atap."""
    half = s["W"] / 2
    w = half * li(s["plan"], t)
    zb, zs, zbelt, ztop = li(s["low"], t), li(s["sh"], t), li(s["belt"], t), li(s["top"], t)
    cab = max(0.0, min(1.0, (ztop - zbelt - 0.2) / 1.0))  # 0 = kap/bagasi, 1 = kabin
    wr = w * (0.86 + (s["roofw"] - 0.86) * cab)
    wbelt = w * 0.975
    zedge = ztop - (0.1 + 0.05 * cab)
    return [
        (0.0, zb), (w * 0.86, zb), (w * 0.985, zb + 0.32 * (zs - zb)), (w, zs),
        (w * 0.99, zs + 0.6 * (zbelt - zs)), (wbelt, zbelt),
        (wr + (wbelt - wr) * 0.4, zbelt + 0.55 * (zedge - zbelt)), (wr, zedge), (wr * 0.55, ztop), (0.0, ztop),
    ]


def _stations(s):
    ts = {round(i / 30, 4) for i in range(31)}
    for key in ("ta", "tra", "trb", "tb"):
        ts.add(round(s[key], 4))
    ts.add(round(s["side"][0], 4))
    ts.add(round(s["side"][1], 4))
    for p in s["pillars"]:
        ts.add(round(p - 0.014, 4))
        ts.add(round(p + 0.014, 4))
    ts.add(round(s["head"][0], 4))
    ts.add(round(s["tail"][0], 4))
    out = sorted(t for t in ts if 0 <= t <= 1)
    # buang stasiun yang terlalu rapat
    res = [out[0]]
    for t in out[1:]:
        if t - res[-1] > 0.006:
            res.append(t)
    return res


def _mat_for(s, tm, k):
    ta, tra, trb, tb = s["ta"], s["tra"], s["trb"], s["tb"]
    if k == 0:
        return 4
    if k in (7, 8):
        if ta < tm < tra or trb < tm < tb:
            return 1
        return 0
    if k in (5, 6):
        a, b = s["side"]
        if a < tm < b and not any(abs(tm - p) < 0.014 for p in s["pillars"]):
            return 1
        return 0
    ht, hk = s["head"]
    if tm < ht and k in hk:
        return 2
    tt, tk = s["tail"]
    if tm > tt and k in tk:
        return 3
    return 0


def body_v2(s, name="C_body"):
    L = s["L"]
    ts = _stations(s)
    bm = bmesh.new()
    rings = []
    for t in ts:
        y = -L / 2 + t * L
        sec = _section(s, t)
        ring = [bm.verts.new((x, y, z)) for (x, z) in sec]
        ring += [bm.verts.new((-sec[j][0], y, sec[j][1])) for j in range(K - 2, 0, -1)]
        rings.append(ring)
    n = len(rings[0])
    for i in range(len(rings) - 1):
        tm = (ts[i] + ts[i + 1]) / 2
        for j in range(n):
            k = j if j <= K - 2 else (n - 1 - j)
            f = bm.faces.new([rings[i][j], rings[i][(j + 1) % n], rings[i + 1][(j + 1) % n], rings[i + 1][j]])
            f.material_index = _mat_for(s, tm, k)
            f.smooth = True
    def close(ring, dy, material):
        # tutup ujung dengan dua cincin menyusut (bukan satu n-gon) supaya tepi tidak bergerigi setelah subdivisi
        cx = 0.0
        cz = sum(v.co.z for v in ring) / len(ring)
        prev = ring
        for scale, off in ((0.72, dy * 0.5), (0.3, dy)):
            cur = [bm.verts.new((v.co.x * scale, v.co.y + off, cz + (v.co.z - cz) * scale)) for v in ring]
            for j in range(n):
                f = bm.faces.new([prev[j], prev[(j + 1) % n], cur[(j + 1) % n], cur[j]])
                f.material_index = material
                f.smooth = True
            prev = cur
        f = bm.faces.new(prev)
        f.material_index = material

    close(rings[0], -0.12, 4)
    close(rings[-1], 0.12, 0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for key in MATS2:
        c, rg, mt = MATS[key]
        ob.data.materials.append(mat("M_" + key, c, rg, mt))
    bpy.context.view_layer.objects.active = ob
    md = ob.modifiers.new("ss", "SUBSURF")
    md.levels = 1
    md.boundary_smooth = "PRESERVE_CORNERS"
    bpy.ops.object.modifier_apply(modifier="ss")
    return ob


def cut_arches(s, ob):
    wy = s["wb"] / 2
    cutters = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            w = s["wf"] if sy < 0 else s["wr"]
            cutters.append(cylinder_x("Arch", (sx * (s["W"] / 2), sy * wy, s["r"]), s["r"] + 0.24, (s["W"] / 2 - s["track"] + w / 2 + 0.25) * 2, 32))
    for a in cutters:
        md = ob.modifiers.new("cut", "BOOLEAN")
        md.operation = "DIFFERENCE"
        md.object = a
        md.solver = "EXACT"
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="cut")
    for a in cutters:
        bpy.data.objects.remove(a)


def arch_lip(name, x, y, r, tube=0.13, flare=0.0, seg=18):
    """Bibir spatbor: busur setengah lingkaran di sisi luar lubang roda. flare > 0 = spatbor lebar (widebody)."""
    bm = bmesh.new()
    sgn = 1 if x > 0 else -1
    prof = [(-tube, 0), (0, tube), (tube + flare, tube * 0.6), (tube + flare, -tube * 0.8), (0, -tube)]
    rings = []
    for i in range(seg + 1):
        a = math.radians(-12 + 204 * i / seg)
        ring = []
        for (dx, dr) in prof:
            rr = r + dr
            ring.append(bm.verts.new((x + sgn * dx, y + math.cos(a) * rr, math.sin(a) * rr + r_center[0])))
        rings.append(ring)
    m = len(prof)
    for i in range(seg):
        for j in range(m):
            bm.faces.new([rings[i][j], rings[i][(j + 1) % m], rings[i + 1][(j + 1) % m], rings[i + 1][j]])
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


r_center = [1.2]


def separate_by_material(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="MATERIAL")
    bpy.ops.object.mode_set(mode="OBJECT")
    out = {}
    for o in bpy.context.selected_objects:
        if o.type != "MESH" or len(o.data.polygons) == 0:
            continue
        idx = o.data.polygons[0].material_index
        nm = o.data.materials[idx].name[2:] if o.data.materials[idx] else "ShellBody"
        m = o.data.materials[idx]
        o.data.materials.clear()
        o.data.materials.append(m)
        out[nm] = o
    return out


def door_seam(s, t, k0=2, k1=5):
    """Garis pintu: pita hitam tipis mengikuti penampang di stasiun t."""
    y = -s["L"] / 2 + t * s["L"]
    objs = []
    for sx in (-1, 1):
        sec = _section(s, t)
        pts = [(sx * (sec[k][0] * 0.985 + 0.0), y, sec[k][1]) for k in range(k0, k1 + 1)]
        objs.append(tube_path("seam", pts, (0.07, 0.07)))
    return objs


def yq(s, t):
    return -s["L"] / 2 + t * s["L"]


# ---------------------------------------------------------------- detail khas
def _mirrors(s, P, tint="trim"):
    t = s["ta"] + 0.06
    zc = li(s["belt"], t) + 0.45
    w = s["W"] / 2 * li(s["plan"], t)
    for sx in (-1, 1):
        P["body" if tint == "body" else "trim"].append(box("mir", (sx * (w + 0.35), yq(s, t), zc), (0.8, 0.5, 0.42), 0.14))
        P["trim"].append(box("mirs", (sx * (w + 0.05), yq(s, t) + 0.05, zc - 0.15), (0.35, 0.25, 0.15), 0.04))


def _handles(s, P, ts):
    for t in ts:
        w = s["W"] / 2 * li(s["plan"], t)
        z = li(s["belt"], t) - 0.45
        for sx in (-1, 1):
            P["trim"].append(box("hd", (sx * (w * 0.992), yq(s, t), z), (0.1, 0.55, 0.13), 0.03))


def _bumper_front(s, P, bar_z, bar_h, mouth=True, width=0.92):
    """Palang bumper sewarna bodi melintang di muka (mulut gril hitam terlihat di atas/bawahnya)."""
    L, half = s["L"], s["W"] / 2 * li(s["plan"], 0.0)
    P["body"].append(box("bf", (0, -L / 2 - 0.02, bar_z), (half * 2 * width, 0.5, bar_h), 0.14))
    P["trim"].append(box("lip", (0, -L / 2 + 0.25, li(s["low"], 0.03) - 0.12), (half * 2 * 0.98, 1.0, 0.16), 0.05))


def _plate(s, P, front=True, z=None):
    L = s["L"]
    y = -L / 2 - 0.3 if front else L / 2 + 0.08
    zc = z if z is not None else (li(s["sh"], 0) + 0.0 if front else li(s["sh"], 1) + 0.5)
    P["accent"].append(box("plat", (0, y, zc), (1.9, 0.08, 0.55), 0.02))


def kit2_jaz(s, P):
    L, half = s["L"], s["W"] / 2
    # muka: gril hitam atas di antara lampu + palang bumper kuning + mulut bawah
    _bumper_front(s, P, 1.72, 0.55)
    P["grille"].append(box("chrome", (0, -L / 2 - 0.05, 2.38), (half * 0.9, 0.3, 0.12), 0.04))
    for sx in (-1, 1):
        P["trim"].append(box("fog", (sx * half * 0.6, -L / 2 + 0.05, 1.22), (0.9, 0.5, 0.42), 0.1))
        P["body"].append(box("skirt", (sx * (half * 0.985), 0.2, 0.92), (0.28, L * 0.46, 0.36), 0.08))
    # spoiler atap (slot Spoiler)
    zr = li(s["top"], 0.93)
    sp = box("rs", (0, yq(s, 0.955), zr + 0.02), (half * 1.45, 1.15, 0.16), 0.06)
    P["spoiler"].append(sp)
    for sx in (-1, 1):
        P["spoiler"].append(box("rse", (sx * half * 0.72, yq(s, 0.955), zr - 0.12), (0.1, 1.1, 0.34), 0.03))
    # diffuser belakang bersirip
    P["trim"].append(box("dif", (0, L / 2 - 0.1, 1.05), (half * 1.5, 0.7, 0.62), 0.08))
    for i in range(5):
        P["trim"].append(box("fin", ((i - 2) * 0.75, L / 2 + 0.2, 0.92), (0.08, 0.9, 0.5), 0.02))
    P["body"].append(box("br", (0, L / 2 + 0.02, 1.85), (half * 1.78, 0.45, 0.6), 0.14))
    P["grille"].append(rod("exh", (half * 0.55, L / 2 - 0.5, 1.0), (half * 0.55, L / 2 + 0.45, 0.98), 0.2, 12))
    _plate(s, P, False, 2.75)
    _mirrors(s, P, "body")
    _handles(s, P, [.47, .68])
    for t in (.33, .565, .79):
        P["trim"] += door_seam(s, t)


def kit2_estilo(s, P):
    L, half = s["L"], s["W"] / 2
    _bumper_front(s, P, 1.62, 0.5)
    P["trim"].append(box("gr", (0, -L / 2 - 0.06, 2.12), (1.9, 0.3, 0.26), 0.06))  # gril kecil di tengah
    P["body"].append(box("hoodlip", (0, -L / 2 - 0.02, 2.2), (half * 1.5, 0.4, 0.14), 0.05))
    for sx in (-1, 1):
        P["body"].append(box("skirt", (sx * (half * 0.985), 0.2, 0.88), (0.26, L * 0.48, 0.34), 0.08))
        P["trim"].append(box("fog", (sx * half * 0.58, -L / 2 + 0.05, 1.18), (0.8, 0.5, 0.36), 0.1))
    zr = li(s["top"], 0.82)
    sp = box("rs", (0, yq(s, 0.85), zr + 0.12), (half * 1.5, 1.2, 0.14), 0.05)
    sp.rotation_euler = (math.radians(-9), 0, 0)
    P["spoiler"].append(sp)
    for sx in (-1, 1):
        P["spoiler"].append(box("rse", (sx * half * 0.6, yq(s, 0.84), zr - 0.02), (0.14, 0.7, 0.3), 0.04))
    P["body"].append(box("br", (0, L / 2 + 0.02, 1.6), (half * 1.8, 0.45, 0.62), 0.14))
    P["grille"].append(rod("exh", (-half * 0.5, L / 2 - 0.5, 0.95), (-half * 0.5, L / 2 + 0.4, 0.92), 0.22, 12))
    _plate(s, P, False, 2.45)
    _mirrors(s, P, "body")
    _handles(s, P, [.56])
    for t in (.40, .625):
        P["trim"] += door_seam(s, t)


def _evo_common(s, P, wide):
    L, half = s["L"], s["W"] / 2
    # mulut trapesium besar: bingkai sewarna bodi di kiri-kanan + palang tengah
    for sx in (-1, 1):
        b = box("jaw", (sx * half * 0.5, -L / 2 - 0.05, 1.55), (0.45, 0.5, 1.5), 0.1)
        b.rotation_euler = (0, math.radians(-sx * 22), 0)
        P["body"].append(b)
        P["trim"].append(box("fog", (sx * half * 0.66, -L / 2 + 0.1, 1.2), (0.9, 0.5, 0.5), 0.1))
        P["body"].append(box("skirt", (sx * (half * 0.99), 0.2, 0.86), (0.3, L * 0.47, 0.34), 0.08))
    P["body"].append(box("bf", (0, -L / 2 - 0.04, 1.62), (half * 0.9, 0.45, 0.3), 0.08))
    P["trim"].append(box("lip", (0, -L / 2 + 0.2, li(s["low"], 0.03) - 0.12), (half * 2 * 0.76 + (0.6 if wide else 0), 1.2, 0.14), 0.04))
    # ventilasi kap
    zc = li(s["top"], 0.17)
    P["trim"].append(box("vent", (0, yq(s, 0.17), zc + 0.03), (2.3, 1.5, 0.12), 0.04))
    P["body"].append(box("br", (0, L / 2 + 0.02, 1.7), (half * 1.8, 0.45, 0.7), 0.14))
    P["trim"].append(box("dif", (0, L / 2 - 0.05, 0.98), (half * 1.3, 0.7, 0.5), 0.08))
    P["grille"].append(rod("exh", (half * 0.5, L / 2 - 0.5, 1.0), (half * 0.5, L / 2 + 0.45, 0.98), 0.3, 12))
    _plate(s, P, False, 2.6)
    _handles(s, P, [.5, .64])
    for t in (.37, .575, .72):
        P["trim"] += door_seam(s, t)


def kit2_lanser(s, P):
    L, half = s["L"], s["W"] / 2
    _evo_common(s, P, True)
    _mirrors(s, P, "trim")
    zdt = li(s["top"], 0.95)
    # sayap GT besar: dua tiang miring + bilah + sekat ujung
    for sx in (-1, 1):
        P["spoiler"].append(rod("st", (sx * 1.7, L / 2 - 1.5, zdt), (sx * 1.9, L / 2 - 0.3, zdt + 1.7), 0.09, 8))
        P["spoiler"].append(rod("st2", (sx * 1.7, L / 2 - 0.7, zdt), (sx * 1.9, L / 2 - 0.2, zdt + 1.7), 0.09, 8))
        P["spoiler"].append(box("ep", (sx * 3.35, L / 2 - 0.1, zdt + 1.65), (0.1, 1.6, 0.95), 0.03))
        # aksen kuning: garis rok, kanard, garis kap
        P["accent"].append(box("ac1", (sx * (half * 1.0), 0.2, 0.7), (0.32, L * 0.4, 0.08), 0.02))
        c = box("can", (sx * half * 0.86, -L / 2 + 0.55, 1.5), (0.9, 0.9, 0.07), 0.02)
        c.rotation_euler = (math.radians(12), 0, 0)
        P["accent"].append(c)
        st = box("stripe", (sx * 0.7, yq(s, 0.12), li(s["top"], 0.12) + 0.03), (0.28, 3.0, 0.06), 0.02)
        P["accent"].append(st)
    wing = box("wing", (0, L / 2 - 0.1, zdt + 1.75), (6.7, 1.4, 0.13), 0.05)
    wing.rotation_euler = (math.radians(-7), 0, 0)
    P["spoiler"].append(wing)
    P["accent"].append(box("lipy", (0, -L / 2 - 0.3, li(s["low"], 0.03) - 0.02), (half * 1.7, 0.12, 0.08), 0.02))
    # atap bergaris kuning
    for dx in (-0.5, 0.5):
        P["accent"].append(box("roofs", (dx, yq(s, 0.57), li(s["top"], 0.57) + 0.0), (0.3, 3.0, 0.06), 0.02))


def kit2_lanser9(s, P):
    L, half = s["L"], s["W"] / 2
    _evo_common(s, P, False)
    _mirrors(s, P, "body")
    zdt = li(s["top"], 0.95)
    for sx in (-1, 1):
        P["body"].append(box("ws", (sx * 2.55, L / 2 - 0.75, zdt + 0.55), (0.45, 1.1, 1.2), 0.1))
    P["spoiler"].append(box("wing", (0, L / 2 - 0.7, zdt + 1.2), (5.6, 1.15, 0.14), 0.05))
    # generator pusaran di ujung atap
    for i in range(7):
        P["body"].append(box("vg", ((i - 3) * 0.6, yq(s, 0.675), li(s["top"], 0.675) + 0.05), (0.08, 0.35, 0.14), 0.02))


def _suv_common(s, P, chrome):
    L, half = s["L"], s["W"] / 2
    zr = li(s["top"], 0.6)
    for sx in (-1, 1):
        P["trim"].append(box("rail", (sx * half * 0.66, yq(s, 0.63), zr + 0.12), (0.16, L * 0.42, 0.14), 0.04))
        for t in (.45, .82):
            P["trim"].append(box("rf", (sx * half * 0.66, yq(s, t), li(s["top"], t) + 0.03), (0.2, 0.3, 0.2), 0.04))
        P["trim"].append(box("step", (sx * (half * 1.0), 0.3, li(s["low"], 0.5) + 0.05), (0.55, L * 0.42, 0.18), 0.05))
        # pelindung spatbor hitam
        for sy, w in ((-1, s["wf"]), (1, s["wr"])):
            r_center[0] = s["r"]
            P["trim"].append(arch_lip("fl", sx * (half * 1.0), sy * s["wb"] / 2, s["r"] + 0.3, 0.16, 0.12))
    zf = li(s["sh"], 0)
    P["body"].append(box("bf", (0, -L / 2 - 0.03, zf - 0.55), (half * 1.9, 0.5, 0.75), 0.16))
    P["trim"].append(box("skid", (0, -L / 2 + 0.05, li(s["low"], 0) + 0.1), (half * 1.3, 0.7, 0.4), 0.08))
    for i, z in enumerate(chrome):
        P["grille"].append(box("ch%d" % i, (0, -L / 2 - 0.08, z), (half * 1.35, 0.3, 0.14), 0.04))
    P["body"].append(box("br", (0, L / 2 + 0.03, li(s["sh"], 1) - 0.5), (half * 1.9, 0.5, 0.8), 0.16))
    P["spoiler"].append(box("rs", (0, yq(s, 0.975), li(s["top"], 0.955) + 0.02), (half * 1.4, 1.0, 0.14), 0.05))
    _plate(s, P, False, li(s["sh"], 1) + 0.6)
    _mirrors(s, P, "body")
    _handles(s, P, [.45, .65])
    for t in (.335, .535, .735):
        P["trim"] += door_seam(s, t)


def kit2_pajera(s, P):
    L, half = s["L"], s["W"] / 2
    zf = li(s["belt"], 0)
    _suv_common(s, P, [zf - 0.25, zf - 0.6])
    # "perisai" depan: dua siku krom tegak di kiri-kanan gril + lampu kabut tegak di sudut
    for sx in (-1, 1):
        b = box("shield", (sx * half * 0.56, -L / 2 - 0.08, zf - 1.15), (0.16, 0.3, 1.5), 0.04)
        b.rotation_euler = (0, math.radians(sx * 16), 0)
        P["grille"].append(b)
        P["head"].append(box("fogv", (sx * half * 0.74, -L / 2 + 0.02, zf - 1.25), (0.5, 0.35, 1.0), 0.08))
    P["grille"].append(rod("exh", (half * 0.55, L / 2 - 0.6, 1.5), (half * 0.55, L / 2 + 0.4, 1.48), 0.26, 12))


def kit2_innofa(s, P):
    L, half = s["L"], s["W"] / 2
    zf = li(s["belt"], 0)
    _suv_common(s, P, [zf - 0.3, zf - 0.62, zf - 0.94, zf - 1.26])
    for sx in (-1, 1):
        P["head"].append(box("fog", (sx * half * 0.68, -L / 2 + 0.02, li(s["low"], 0) + 0.55), (0.7, 0.35, 0.3), 0.08))


KITS2 = {"jaz": kit2_jaz, "estilo": kit2_estilo, "lanser": kit2_lanser, "lanser9": kit2_lanser9,
         "pajera": kit2_pajera, "innofa": kit2_innofa}


def build2(key):
    s = V2[key]
    for o in list(bpy.data.objects):
        if o.get("car") is not None or o.name.startswith("C_"):
            bpy.data.objects.remove(o, do_unlink=True)
    r_center[0] = s["r"]
    L, half = s["L"], s["W"] / 2
    body = body_v2(s)
    cut_arches(s, body)
    parts = separate_by_material(body)
    P = dict(body=[], trim=[], grille=[], head=[], tail=[], spoiler=[], extra=[], accent=[])
    # ruang roda gelap + bibir spatbor
    P["trim"].append(box("tub", (0, 0, (li(s["low"], .5) + li(s["sh"], .5)) / 2 + 0.2), ((s["track"] - 0.2) * 2, L * 0.86, li(s["sh"], .5) - li(s["low"], .5) + 0.5), 0.1))
    wide = 0.22 if key == "lanser" else 0.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            if key not in ("pajera", "innofa"):
                P["body"].append(arch_lip("lip", sx * (half * (1.0 if not wide else 0.99)), sy * s["wb"] / 2, s["r"] + 0.26, 0.12, wide))
    KITS2[key](s, P)
    out = {}

    def merge(name, base, extra_list):
        objs = ([base] if base else []) + extra_list
        if not objs:
            return
        for o in objs:
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
            o.select_set(False)
        ob = join(objs, name) if len(objs) > 1 else objs[0]
        ob.name = name
        out[name] = ob

    merge("ShellBody", parts.get("ShellBody"), P["body"])
    merge("ShellGlass", parts.get("ShellGlass"), [])
    merge("ShellTrim", parts.get("ShellTrim"), P["trim"])
    merge("Headlight", parts.get("Headlight"), P["head"])
    merge("Taillight", parts.get("Taillight"), P["tail"])
    merge("ShellGrille", None, P["grille"])
    merge("ShellAccent", None, P["accent"])
    merge("Spoiler", None, P["spoiler"])
    merge("Extra", None, P["extra"])
    for nm, ob in out.items():
        key_m = nm if nm in MATS else "Accent"
        c, rg, mt = MATS[key_m]
        ob.data.materials.clear()
        ob.data.materials.append(mat("M_" + key_m, c, rg, mt))
        for p in ob.data.polygons:
            p.use_smooth = True
        ob.data.use_auto_smooth = True
        ob.data.auto_smooth_angle = math.radians(42)
    bm_ = out["ShellBody"].data.materials[0]
    pn = next(n for n in bm_.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    pn.inputs["Base Color"].default_value = s["color"]
    pn.inputs["Roughness"].default_value = 0.22
    pn.inputs["Metallic"].default_value = 0.3
    if "ShellAccent" in out:
        am = mat("M_AccentCar", (0.95, 0.72, 0.03, 1) if key == "lanser" else (0.9, 0.9, 0.9, 1), 0.4, 0.0)
        out["ShellAccent"].data.materials.clear()
        out["ShellAccent"].data.materials.append(am)
    # roda
    rim = s["rim"]
    wy = s["wb"] / 2
    for sy, tag, w in ((-1, "WF", s["wf"]), (1, "WR", s["wr"])):
        t = tire_obj(tag + "_Tire", s["r"], w, s["slick"] and tag == "WR")
        rm = rim_obj(tag + "_Rim", s["r"], w, rim["spokes"], style=rim["style"], pair=rim.get("pair", 0.0), lr=rim["lr"])
        for o in (t, rm):
            o.location = (-s["track"], sy * wy, s["r"])
        t.data.materials.clear()
        t.data.materials.append(mat("M_Ban", (0.03, 0.03, 0.035, 1), 0.9, 0.0))
        rm.data.materials.clear()
        rm.data.materials.append(mat("M_Velg_" + key, rim["color"], 0.35, 0.6))
        out[tag + "_Tire"] = t
        out[tag + "_Rim"] = rm
    for nm, ob in out.items():
        ob.name = nm
        ob["car"] = key
    return out


def show_wheels(key):
    """Salinan roda sisi kanan + belakang-kiri untuk render saja (tidak ikut diekspor)."""
    made = []
    for nm in ("WF_Tire", "WF_Rim", "WR_Tire", "WR_Rim"):
        o = bpy.data.objects[nm]
        c = o.copy()
        c.name = "C_tmp_" + nm
        if "car" in c:
            del c["car"]
        c.location = (-o.location.x, o.location.y, o.location.z)
        bpy.context.collection.objects.link(c)
        made.append(c)
    return made
