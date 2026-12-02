"""Generator mobil balap untuk ROBLOCK CITY (Blender 3.6, lewat execute_blender_code).

    exec(open(r'D:\\ROBLOX STUDIO\\tools\\blender\\mobil_balap.py').read())
    parts = build('jaz')          # 'jaz' (hatchback drag), 'drift', 'rally', 'super'
    export_car('jaz')             # -> assets/blender/balap_<id>.fbx

Satuan 1 unit = 1 stud (3,7 stud per meter). Depan = -Y, atas = +Z, roda menyentuh tanah di z=0.
Bagian yang diekspor (satu objek per bahan, nama baku dipakai pemasang dan bengkel modifikasi):
  ShellBody (cat, atribut Paint=body), ShellGlass, ShellTrim (plastik hitam), ShellGrille (krom/perak),
  Headlight (lampu depan kiri+kanan jadi satu, slot Headlight), Taillight (slot Taillight),
  Spoiler (slot Spoiler), WheelieBar / Extra (aksesori), dan roda: WF_Tire WF_Rim (depan kiri),
  WR_Tire WR_Rim (belakang kiri). Roda lain disalin pemasang (VehicleBuilder).
Nama merek asli TIDAK dipakai: nama permainan "Jaz RS Drag", "Silvi S15" dst.
"""
import bpy, bmesh, math
from mathutils import Vector

_base = open(r"D:\ROBLOX STUDIO\tools\blender\mobil_modern.py", encoding="utf-8").read()
exec(_base.split("def build(key")[0])  # smooth, interp, make_mesh, ring_section, loft, box, cylinder_x, join
_roda = open(r"D:\ROBLOX STUDIO\tools\blender\roda.py", encoding="utf-8").read()
exec(_roda.split("def build(name")[0])  # lathe, spoke

OUT = r"D:\ROBLOX STUDIO\assets\blender"

# ---------------------------------------------------------------- spesifikasi
# L panjang, W lebar, wb jarak sumbu, r jari-jari roda, track jarak tengah roda ke sumbu
# deck: (t, z) tinggi permukaan kap/bagasi; roof tinggi atap; ta,tra,trb,tb = awal kaca depan, awal atap, akhir atap, akhir kaca belakang
# noseW/tailW: skala lebar ujung depan/belakang; wf/wr lebar roda depan/belakang
SPECS = {
    "jaz": dict(L=14.8, W=6.3, wb=9.36, r=1.2, track=2.5, zb=0.8, roof=5.15,
                deck=[(0, 2.55), (0.08, 2.85), (0.30, 3.7), (0.9, 4.15), (1, 4.1)],
                ta=0.30, tra=0.45, trb=0.79, tb=0.955, noseW=0.72, tailW=0.78, lipF=0.45, lipR=0.4,
                wf=0.8, wr=1.5, spokesF=5, spokesR=6, slick=True),
    "drift": dict(L=16.2, W=6.6, wb=9.6, r=1.25, track=2.6, zb=0.7, roof=4.85,
                  deck=[(0, 2.35), (0.1, 2.7), (0.36, 3.3), (0.82, 3.65), (1, 3.55)],
                  ta=0.37, tra=0.52, trb=0.66, tb=0.79, noseW=0.7, tailW=0.76, lipF=0.5, lipR=0.45,
                  wf=1.2, wr=1.5, spokesF=5, spokesR=5, slick=False),
    "rally": dict(L=15.8, W=6.6, wb=9.3, r=1.35, track=2.6, zb=1.25, roof=5.8,
                  deck=[(0, 3.0), (0.1, 3.3), (0.32, 3.95), (0.88, 4.3), (1, 4.2)],
                  ta=0.31, tra=0.47, trb=0.7, tb=0.9, noseW=0.74, tailW=0.8, lipF=0.55, lipR=0.45,
                  wf=1.3, wr=1.3, spokesF=5, spokesR=5, slick=False),
    "super": dict(L=16.6, W=7.2, wb=10.2, r=1.25, track=2.85, zb=0.6, roof=4.55,
                  deck=[(0, 2.0), (0.12, 2.45), (0.4, 3.1), (0.8, 3.3), (1, 3.2)],
                  ta=0.4, tra=0.52, trb=0.64, tb=0.76, noseW=0.62, tailW=0.72, lipF=0.45, lipR=0.4,
                  wf=1.4, wr=1.7, spokesF=10, spokesR=10, slick=False),
    "estilo": dict(L=15.0, W=6.3, wb=9.5, r=1.2, track=2.5, zb=0.7, roof=4.85,
                   deck=[(0, 2.3), (0.08, 2.6), (0.36, 3.3), (0.9, 3.75), (1, 3.65)],
                   ta=0.36, tra=0.5, trb=0.74, tb=0.93, noseW=0.74, tailW=0.8, lipF=0.45, lipR=0.4,
                   wf=0.9, wr=1.5, spokesF=5, spokesR=6, slick=True),
    "lanser": dict(L=16.8, W=6.6, wb=9.7, r=1.25, track=2.6, zb=0.75, roof=5.3,
                   deck=[(0, 2.5), (0.08, 2.85), (0.33, 3.5), (0.82, 3.85), (1, 3.75)],
                   ta=0.33, tra=0.47, trb=0.68, tb=0.82, noseW=0.74, tailW=0.8, lipF=0.5, lipR=0.45,
                   wf=1.3, wr=1.5, spokesF=6, spokesR=6, slick=False),
    "pajera": dict(L=17.6, W=6.75, wb=10.3, r=1.5, track=2.6, zb=1.15, roof=6.45,
                   deck=[(0, 3.4), (0.07, 3.85), (0.27, 4.5), (0.88, 4.7), (1, 4.6)],
                   ta=0.28, tra=0.38, trb=0.88, tb=0.985, noseW=0.86, tailW=0.9, lipF=0.5, lipR=0.45,
                   wf=1.1, wr=1.7, spokesF=6, spokesR=6, slick=True),
    "innofa": dict(L=17.5, W=6.75, wb=10.1, r=1.35, track=2.6, zb=1.0, roof=6.5,
                   deck=[(0, 3.15), (0.08, 3.55), (0.26, 4.2), (0.9, 4.4), (1, 4.3)],
                   ta=0.27, tra=0.37, trb=0.9, tb=0.985, noseW=0.84, tailW=0.88, lipF=0.45, lipR=0.45,
                   wf=1.2, wr=1.2, spokesF=5, spokesR=5, slick=False),

}


def mat(name, col, rough=0.5, metal=0.0, emit=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = col
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if emit:
        p.inputs["Emission"].default_value = emit
        p.inputs["Emission Strength"].default_value = 1.5
    return m


MATS = {
    "ShellBody": ((0.85, 0.12, 0.1, 1), 0.3, 0.2),
    "ShellGlass": ((0.12, 0.2, 0.28, 1), 0.1, 0.0),
    "ShellTrim": ((0.03, 0.03, 0.035, 1), 0.6, 0.0),
    "ShellGrille": ((0.75, 0.77, 0.8, 1), 0.25, 0.9),
    "Headlight": ((0.95, 0.95, 0.8, 1), 0.1, 0.0),
    "Taillight": ((0.9, 0.05, 0.04, 1), 0.2, 0.0),
    "Spoiler": ((0.04, 0.04, 0.045, 1), 0.4, 0.0),
    "Extra": ((0.15, 0.15, 0.17, 1), 0.4, 0.6),
    "Accent": ((0.95, 0.95, 0.95, 1), 0.4, 0.0),
}


def assign(ob, key):
    c, rg, mt = MATS[key]
    ob.data.materials.clear()
    ob.data.materials.append(mat("M_" + key, c, rg, mt))


def rod(name, p0, p1, r=0.1, seg=8):
    """Batang silinder dari p0 ke p1."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=d.length, location=(a + b) / 2)
    ob = bpy.context.active_object
    ob.name = name
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.to_track_quat("Z", "Y")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def tube_path(name, pts, size, sides=4):
    """Lajur persegi (penampang size x size) mengikuti titik pts; untuk tiang kaca dan list kaca."""
    verts, faces = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        p = Vector(p)
        if i == 0:
            d = Vector(pts[1]) - p
        elif i == n - 1:
            d = p - Vector(pts[i - 1])
        else:
            d = Vector(pts[i + 1]) - Vector(pts[i - 1])
        d.normalize()
        side = Vector((1, 0, 0))
        up = d.cross(side)
        if up.length < 1e-4:
            up = Vector((0, 0, 1))
        up.normalize()
        side = up.cross(d)
        side.normalize()
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            verts.append(tuple(p + side * sx * size[0] / 2 + up * sy * size[1] / 2))
    for i in range(n - 1):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append((a, b, b + 4, a + 4))
    faces.append((3, 2, 1, 0))
    faces.append(tuple(range((n - 1) * 4, n * 4)))
    return make_mesh(name, verts, faces, flat=True)


def body_loft(s, nst=48):
    L, W = s["L"], s["W"]
    half = W / 2
    tn = 0.1
    rings = []
    for i in range(nst + 1):
        t = i / nst
        y = -L / 2 + t * L
        if t < tn:
            k = math.sqrt(max(0.0, 1 - ((tn - t) / tn) ** 2))
            sc = s["noseW"] + (1 - s["noseW"]) * k
        elif t > 1 - tn:
            k = math.sqrt(max(0.0, 1 - ((t - (1 - tn)) / tn) ** 2))
            sc = s["tailW"] + (1 - s["tailW"]) * k
        else:
            sc = 1.0
        # pinggul lebih lebar di dekat roda
        bulge = 1.0 + 0.025 * math.exp(-(((t - 0.5) * L - s["wb"] / 2) / 1.6) ** 2) + 0.025 * math.exp(-(((t - 0.5) * L + s["wb"] / 2) / 1.6) ** 2)
        zb = s["zb"] + s["lipF"] * max(0.0, (0.12 - t) / 0.12) ** 2 + s["lipR"] * max(0.0, (t - 0.88) / 0.12) ** 2
        zt = interp(s["deck"], t)
        sect = ring_section(half * sc * bulge, zb, zt, p=5.0)
        rings.append([(x, y, z) for x, z in sect])
    return loft(rings)


def y_of(s, t):
    return -s["L"] / 2 + t * s["L"]


def greenhouse(s):
    """Atap, kaca dan tiang. Kembalikan (obj_roof_body, obj_glass, pillar_pts_dict)."""
    L, W = s["L"], s["W"]
    half = W / 2
    ta, tra, trb, tb = s["ta"], s["tra"], s["trb"], s["tb"]
    n = 22
    ts = [ta + (tb - ta) * i / n for i in range(n + 1)]
    deck = s["deck"]
    verts, ids, edge_r, edge_l, belt_r = [], [], [], [], []
    for t in ts:
        y = y_of(s, t)
        zb = interp(deck, t) - 0.3
        if t < tra:
            h = interp([(ta, 0.03), (tra, s["roof"] - zb)], t)
        elif t > trb:
            h = interp([(trb, s["roof"] - zb), (tb, 0.03)], t)
        else:
            h = s["roof"] - zb
        wb_ = half * 0.9
        wt = wb_ * (0.76 if h > 1 else 0.92)
        zt = zb + h
        zm = zb + h * 0.55
        wm = wb_ * 0.94
        r = []
        for x, z in ((-wb_, zb), (wb_, zb), (wm, zm), (wt, zt), (-wt, zt), (-wm, zm)):
            r.append(len(verts))
            verts.append((x, y, z))
        ids.append(r)
        edge_r.append((wt, y, zt))
        edge_l.append((-wt, y, zt))
        belt_r.append((wb_, y, zb))
    fb, fg = [], []
    for i in range(len(ids) - 1):
        a, b = ids[i], ids[i + 1]
        tm = (ts[i] + ts[i + 1]) / 2
        for k in range(6):
            quad = (a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k])
            if k == 3 and tra <= tm <= trb:
                fb.append(quad)
            else:
                fg.append(quad)
    for idx in (0, len(ids) - 1):
        fg.append(tuple(ids[idx]))
    # sub-mesh
    def sub(name, faces):
        used = sorted({i for fc in faces for i in fc})
        rm = {o: k for k, o in enumerate(used)}
        return make_mesh(name, [verts[i] for i in used], [tuple(rm[i] for i in fc) for fc in faces])
    roof = sub("G_Roof", fb)
    glass = sub("G_Glass", fg)
    return roof, glass, dict(edge_r=edge_r, edge_l=edge_l, belt_r=belt_r, ts=ts, ids=ids, verts=verts)


def pillars(s, g):
    """Tiang A, C, rel atap dan tiang B dari tabung persegi, satu objek."""
    objs = []
    for nm, e in (("PR", g["edge_r"]), ("PL", g["edge_l"])):
        objs.append(tube_path("tube" + nm, [(x * 1.005, y, z) for x, y, z in e], (0.34, 0.34)))
    # tiang B: dari ambang sampai rel atap di tengah
    tm = (s["tra"] + s["trb"]) / 2
    for sx in (-1, 1):
        wt = max(abs(p[0]) for p in g["edge_r"])
        zt = s["roof"]
        zb = interp(s["deck"], tm) - 0.3
        wbw = s["W"] / 2 * 0.9
        objs.append(tube_path("tubeB", [(sx * wbw * 0.97, y_of(s, tm), zb), (sx * wt * 1.0, y_of(s, tm), zt)], (0.4, 0.34)))
        # tiang C tambahan: sudut belakang atap ke bahu
    return objs


def wheel_arches(s, body):
    wy = s["wb"] / 2
    arch = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            w = s["wf"] if sy < 0 else s["wr"]
            arch.append(cylinder_x("Arch", (sx * s["track"], sy * wy, s["r"]), s["r"] + 0.3, max(w, 1.0) + 1.6, 28))
    for a in arch:
        md = body.modifiers.new("cut", "BOOLEAN")
        md.operation = "DIFFERENCE"
        md.object = a
        md.solver = "EXACT"
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.modifier_apply(modifier="cut")
    for a in arch:
        bpy.data.objects.remove(a)


# ---------------------------------------------------------------- roda
def tire_obj(name, r, w, slick):
    if slick:
        half = [(-0.36, 0.0), (-0.36, 0.5), (-0.5, 0.54), (-0.5, 0.6), (-0.495, 0.78), (-0.45, 0.92), (-0.38, 0.985), (-0.3, 1.0)]
    else:
        half = [(-0.34, 0.0), (-0.34, 0.5), (-0.5, 0.55), (-0.5, 0.62), (-0.49, 0.8), (-0.42, 0.94), (-0.3, 1.0)]
    full = half + [(0.0, 1.0)] + [(-x, rr) for x, rr in reversed(half)]
    bmt = bmesh.new()
    lathe(bmt, full, seg=36)
    bmesh.ops.remove_doubles(bmt, verts=bmt.verts[:], dist=1e-5)
    bmesh.ops.recalc_face_normals(bmt, faces=bmt.faces[:])
    me = bpy.data.meshes.new(name)
    bmt.to_mesh(me)
    bmt.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ob.scale = (w, r, r)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def rim_obj(name, r, w, spokes, style="mesh", deep=0.0, pair=0.0):
    """Velg simetris dua sisi. style: mesh (jari lebar), star (jari ramping), disc (cakram dengan lubang)."""
    lx, lr = 0.5, 0.6
    bm = bmesh.new()
    for sx in (-1, 1):
        lip = [(sx * (lx + 0.015), 0.5), (sx * (lx + 0.015), lr + 0.02), (sx * (lx - 0.04), lr + 0.035),
               (sx * (lx - 0.1), lr - 0.01), (sx * (lx - 0.1), 0.5)]
        lathe(bm, lip + [lip[0]], seg=36)
        x_out = sx * (lx - 0.085)
        x_in = sx * (lx - 0.2 - deep)
        xa, xb = min(x_in, x_out), max(x_in, x_out)
        for i in range(spokes):
            base = 2 * math.pi * i / spokes + math.pi / 2
            for th in ([base] if not pair else [base - pair, base + pair]):
                k = 0.55 if pair else 1.0
                if style == "star":
                    spoke(bm, th, xa, xb, 0.1, lr - 0.08, 0.07 * k, 0.035 * k)
                elif style == "mesh":
                    spoke(bm, th, xa, xb, 0.1, lr - 0.08, 0.1 * k, 0.07 * k)
                else:
                    spoke(bm, th, xa, xb, 0.12, lr - 0.06, 0.16 * k, 0.1 * k)
        cap = [(sx * (lx - 0.27 - deep), 0.0), (sx * (lx - 0.27 - deep), 0.12), (sx * (lx - 0.22 - deep), 0.15),
               (sx * (lx - 0.1 - deep), 0.15), (sx * (lx - 0.07 - deep), 0.12), (sx * (lx - 0.07 - deep), 0.0)]
        lathe(bm, cap, seg=20)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ob.scale = (w * 1.02, r * 0.99, r * 0.99)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def clear_car(prefix):
    for o in list(bpy.data.objects):
        if o.name.startswith(prefix):
            bpy.data.objects.remove(o, do_unlink=True)


def lamp_shape(name, cx, cy, cz, w, d, h, sweep=0.0):
    """Lampu depan pipih: kotak miring ke belakang ke arah sisi (sweep > 0 = ujung luar lebih ke belakang)."""
    ob = box(name, (cx, cy, cz), (w, d, h), 0.13)
    if sweep:
        sgn = 1 if cx > 0 else -1
        for v in ob.data.vertices:
            k = (abs(v.co.x) - abs(cx)) / (w / 2)  # -1 dalam .. +1 luar
            v.co.y += sweep * (k + 1) / 2
            v.co.z -= 0.18 * (k + 1) / 2
    return ob


def build(key):
    s = SPECS[key]
    clear_car("C_")
    for o in list(bpy.data.objects):
        if o.get("car") is not None:
            bpy.data.objects.remove(o, do_unlink=True)
    L, W, half = s["L"], s["W"], s["W"] / 2
    objs = {}
    # ---- bodi
    v, f = body_loft(s)
    body = make_mesh("C_body", v, f)
    wheel_arches(s, body)
    roof, glass, g = greenhouse(s)
    pil = pillars(s, g)
    # tiang A/C ditutup ke bodi: gabungkan
    body = join([body, roof] + pil, "C_ShellBody")
    glass.name = "C_ShellGlass"
    y_front, y_rear = -L / 2, L / 2
    zdn = s["deck"][0][1]
    zdt = s["deck"][-1][1]
    trim, grille, head, tail, spoiler, extra = [], [], [], [], [], []
    # ---- trim hitam: gril bawah, lip, difuser, rok samping, spion, list kaca
    trim += [
        box("t1", (0, y_front + 0.15, s["zb"] + 0.78), (W * 0.46, 0.6, 0.62), 0.12),   # gril bawah
        box("t2", (0, y_front + 0.28, s["zb"] + 0.18), (W * 0.74, 0.9, 0.36), 0.1),    # lip depan
        box("t3", (0, y_rear - 0.25, s["zb"] + 0.35), (W * 0.7, 0.8, 0.5), 0.1),       # difuser
        box("t4", (-half * 0.95, 0, s["zb"] + 0.3), (0.28, L * 0.46, 0.4), 0.08),
        box("t5", (half * 0.95, 0, s["zb"] + 0.3), (0.28, L * 0.46, 0.4), 0.08),
    ]
    for sx in (-1, 1):
        trim.append(box("mir", (sx * half * 0.93, y_of(s, s["ta"]) + 0.1, interp(s["deck"], s["ta"]) + 0.55), (0.75, 0.55, 0.45), 0.14))
        # ban cadangan lubang fog
        trim.append(box("fog", (sx * half * 0.58, y_front + 0.1, s["zb"] + 0.62), (0.9, 0.5, 0.35), 0.1))
    # list kaca (di ambang jendela) hitam
    for sx in (-1, 1):
        belt = [(sx * x * 1.0, y, z + 0.02) for x, y, z in g["belt_r"]]
        trim.append(tube_path("belt", belt, (0.2, 0.18)))
    # ---- gril krom
    grille.append(box("g1", (0, y_front + 0.05, s["zb"] + 1.4), (W * 0.4, 0.4, 0.18), 0.05))
    grille.append(box("g2", (0, y_front + 0.05, s["zb"] + 0.4), (W * 0.52, 0.4, 0.1), 0.04))
    # ---- lampu
    for sx in (-1, 1):
        head.append(lamp_shape("hl", sx * half * 0.56, y_front + 0.12, zdn - 0.5, 1.7, 0.7, 0.55, 0.45))
        tail.append(lamp_shape("tl", sx * half * 0.74, y_rear - 0.1, zdt - 0.2, 1.3, 0.4, 1.1, -0.4))
        tail.append(box("tl2", (sx * half * 0.4, y_rear - 0.1, zdt - 0.65), (1.0, 0.35, 0.28), 0.08))
    # ---- sesuai kendaraan
    kit = KITS[key]
    kit(s, locals(), objs)
    # satukan per bahan
    out = {}
    out["ShellBody"] = body
    out["ShellGlass"] = glass
    for nm, lst in (("ShellTrim", trim), ("ShellGrille", grille), ("Headlight", head), ("Taillight", tail),
                    ("Spoiler", spoiler), ("Extra", extra)):
        if lst:
            out[nm] = join(lst, nm)
    # roda
    wy = s["wb"] / 2
    for sy, tag, w, spk in ((-1, "WF", s["wf"], s["spokesF"]), (1, "WR", s["wr"], s["spokesR"])):
        slick = s["slick"] and tag == "WR"
        t = tire_obj(tag + "_Tire", s["r"], w, slick)
        rm = rim_obj(tag + "_Rim", s["r"], w, spk, style=s.get("rimStyle", {}).get(tag, "star" if tag == "WF" else "mesh"))
        for o in (t, rm):
            o.location = (-s["track"], sy * wy, s["r"])
        out[tag + "_Tire"] = t
        out[tag + "_Rim"] = rm
    # penamaan akhir + bahan
    for nm, ob in list(out.items()):
        ob.name = nm
        for p in ob.data.polygons:
            p.use_smooth = nm not in ("Spoiler",) or True
        if nm in MATS:
            assign(ob, nm)
        elif nm.endswith("Tire"):
            ob.data.materials.clear()
            ob.data.materials.append(mat("M_Ban", (0.03, 0.03, 0.035, 1), 0.9, 0.0))
        elif nm.endswith("Rim"):
            ob.data.materials.clear()
            ob.data.materials.append(mat("M_Velg", (0.8, 0.82, 0.86, 1), 0.3, 0.9))
        ob["car"] = key
    return out


# ---------------------------------------------------------------- perlengkapan khas tiap mobil
def kit_jaz(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear = L / 2
    trim, extra, spoiler = ns["trim"], ns["extra"], ns["spoiler"]
    zb = s["zb"]
    # kap: cuping udara (hood scoop) + sirip
    zc = interp(s["deck"], 0.2)
    sc = box("scoop", (0, y_of(s, 0.2), zc + 0.25), (2.2, 2.2, 0.55), 0.18)
    ns["trim"].append(sc)
    # knalpot samping kanan (drag pipe keluar belakang)
    ex = rod("exh", (half * 0.35, y_rear - 1.0, zb + 0.45), (half * 0.35, y_rear + 0.35, zb + 0.4), 0.26, 12)
    ns["grille"].append(ex)
    # sayap GT besar (slot Spoiler)
    for sx in (-1, 1):
        spoiler.append(box("up", (sx * 1.9, y_rear - 0.4, s["deck"][-1][1] + 0.6), (0.18, 0.9, 1.2), 0.04))
        spoiler.append(box("ep", (sx * 2.8, y_rear - 0.2, s["deck"][-1][1] + 1.25), (0.08, 1.1, 0.6), 0.02))
    wing = box("wing", (0, y_rear - 0.1, s["deck"][-1][1] + 1.25), (5.4, 1.1, 0.12), 0.04)
    wing.rotation_euler = (math.radians(-8), 0, 0)
    bpy.context.view_layer.objects.active = wing
    wing.select_set(True)
    bpy.ops.object.transform_apply(rotation=True)
    spoiler.append(wing)
    # wheelie bar (slot Extra): dua batang + roda kecil
    for sx in (-1, 1):
        extra.append(rod("wb1", (sx * 1.25, y_rear - 3.4, zb + 0.4), (sx * 1.25, y_rear + 3.1, 0.75), 0.11))
        extra.append(rod("wb2", (sx * 0.6, y_rear - 2.0, zb + 0.15), (sx * 1.25, y_rear + 3.0, 0.8), 0.08))
        wcy = cylinder_x("wbw", (sx * 1.25, y_rear + 3.1, 0.5), 0.5, 0.45, 16, bevel=0.08)
        extra.append(wcy)
    extra.append(rod("wbx", (-1.25, y_rear + 3.05, 0.82), (1.25, y_rear + 3.05, 0.82), 0.09))
    # tali parasut kecil: kotak hitam di belakang atap bumper
    extra.append(box("chute", (0, y_rear - 0.1, zb + 1.5), (1.1, 0.7, 0.7), 0.1))


def kit_drift(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear = L / 2
    zdt = s["deck"][-1][1]
    for sx in (-1, 1):
        ns["spoiler"].append(box("up", (sx * 1.6, y_rear - 0.9, zdt + 0.55), (0.2, 0.9, 1.0), 0.04))
        ns["spoiler"].append(box("ep", (sx * 2.75, y_rear - 0.7, zdt + 0.95), (0.1, 1.5, 0.7), 0.03))
    ns["spoiler"].append(box("wing", (0, y_rear - 0.7, zdt + 1.05), (5.6, 1.4, 0.15), 0.05))
    zc = interp(s["deck"], 0.18)
    ns["trim"].append(box("vent1", (-1.1, y_of(s, 0.2), zc + 0.1), (1.0, 2.6, 0.12), 0.04))
    ns["trim"].append(box("vent2", (1.1, y_of(s, 0.2), zc + 0.1), (1.0, 2.6, 0.12), 0.04))
    for sx in (-1, 1):
        ns["grille"].append(rod("exh", (sx * half * 0.4, y_rear - 0.9, s["zb"] + 0.4), (sx * half * 0.4, y_rear + 0.3, s["zb"] + 0.35), 0.24, 12))
    # kanard depan
    ns["extra"].append(box("canard", (-half * 0.85, -L / 2 + 0.5, s["zb"] + 0.7), (0.9, 0.9, 0.08), 0.02))
    ns["extra"].append(box("canard2", (half * 0.85, -L / 2 + 0.5, s["zb"] + 0.7), (0.9, 0.9, 0.08), 0.02))


def kit_rally(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear = L / 2
    zdt = s["deck"][-1][1]
    zc = interp(s["deck"], 0.18)
    ns["trim"].append(box("scoop", (0, y_of(s, 0.17), zc + 0.35), (2.6, 2.6, 0.8), 0.2))
    for sx in (-1, 1):
        ns["spoiler"].append(box("up", (sx * 1.9, y_rear - 0.7, zdt + 1.0), (0.2, 0.9, 1.7), 0.04))
        ns["spoiler"].append(box("ep", (sx * 3.1, y_rear - 0.5, zdt + 1.9), (0.1, 1.9, 1.0), 0.03))
        ns["extra"].append(box("flap_f", (sx * (s["track"] + 0.1), -s["wb"] / 2 - s["r"] - 0.3, 0.75), (0.1, 0.05, 0.9), 0.01))
    ns["spoiler"].append(box("wing", (0, y_rear - 0.5, zdt + 2.0), (6.3, 1.8, 0.2), 0.05))
    # lampu tambahan di atap kap
    for i in range(4):
        ns["extra"].append(cylinder_x("aux%d" % i, ((i - 1.5) * 1.2, -L / 2 + 0.8, s["deck"][0][1] + 1.0), 0.32, 0.5, 14))
    ns["extra"].append(box("snork", (-half * 0.92, y_of(s, 0.3), 4.2), (0.35, 1.2, 1.4), 0.1))


def kit_super(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear = L / 2
    zdt = s["deck"][-1][1]
    for sx in (-1, 1):
        ns["spoiler"].append(box("up", (sx * 2.0, y_rear - 0.8, zdt + 0.7), (0.2, 1.0, 1.3), 0.04))
    ns["spoiler"].append(box("wing", (0, y_rear - 0.8, zdt + 1.35), (6.4, 1.5, 0.16), 0.05))
    ns["trim"].append(box("splitter", (0, -L / 2 + 0.6, s["zb"] + 0.05), (W * 0.9, 1.4, 0.14), 0.03))
    for sx in (-1, 1):
        ns["trim"].append(box("side_air", (sx * half * 0.99, s["wb"] * 0.18, s["zb"] + 1.2), (0.15, 1.8, 0.9), 0.05))
        ns["grille"].append(rod("exh", (sx * 0.9, y_rear - 0.8, s["zb"] + 0.9), (sx * 0.9, y_rear + 0.3, s["zb"] + 0.9), 0.3, 12))
    ns["trim"].append(box("diff", (0, y_rear - 0.2, s["zb"] + 0.4), (W * 0.65, 0.9, 0.6), 0.1))


def kit_pajera(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear, y_front = L / 2, -L / 2
    zdt = s["deck"][-1][1]
    zr = s["roof"]
    # gril depan hitam bertingkat + palang krom
    ns["trim"].append(box("gr", (0, y_front + 0.2, s["deck"][0][1] - 0.7), (W * 0.5, 0.5, 0.9), 0.1))
    ns["grille"].append(box("gc1", (0, y_front + 0.02, s["deck"][0][1] - 0.5), (W * 0.46, 0.4, 0.12), 0.04))
    ns["grille"].append(box("gc2", (0, y_front + 0.02, s["deck"][0][1] - 0.95), (W * 0.46, 0.4, 0.12), 0.04))
    # fender flare lebar (aksesori hitam di atas roda)
    wy = s["wb"] / 2
    for sx in (-1, 1):
        for sy in (-1, 1):
            ns["trim"].append(box("flare", (sx * (half + 0.05), sy * wy, s["r"] * 2 + 0.25), (0.35, s["r"] * 2.3, 0.35), 0.08))
        ns["trim"].append(box("rail", (sx * half * 0.74, 0.5, zr + 0.18), (0.18, L * 0.5, 0.22), 0.05))
    # sayap besar dan wheelie bar
    for sx in (-1, 1):
        ns["spoiler"].append(box("up", (sx * 2.0, y_rear - 0.5, zr + 0.5), (0.2, 0.9, 1.2), 0.04))
        ns["spoiler"].append(box("ep", (sx * 2.9, y_rear - 0.3, zr + 1.1), (0.08, 1.1, 0.6), 0.02))
        ns["extra"].append(rod("wb1", (sx * 1.3, y_rear - 3.6, s["zb"] + 0.4), (sx * 1.3, y_rear + 3.2, 0.75), 0.11))
        ns["extra"].append(cylinder_x("wbw", (sx * 1.3, y_rear + 3.2, 0.5), 0.5, 0.45, 16, bevel=0.08))
        ns["grille"].append(rod("exh", (sx * half * 0.45, y_rear - 1.0, s["zb"] + 0.45), (sx * half * 0.45, y_rear + 0.35, s["zb"] + 0.4), 0.28, 12))
    ns["spoiler"].append(box("wing", (0, y_rear - 0.1, zr + 1.15), (5.6, 1.1, 0.13), 0.04))
    ns["extra"].append(rod("wbx", (-1.3, y_rear + 3.15, 0.82), (1.3, y_rear + 3.15, 0.82), 0.09))


def kit_innofa(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear, y_front = L / 2, -L / 2
    zdn = s["deck"][0][1]
    zr = s["roof"]
    # gril krom besar (ciri "cumi darat"): trapesium lebar dengan bilah horizontal
    ns["grille"].append(box("gbig", (0, y_front + 0.04, zdn - 0.75), (W * 0.62, 0.35, 1.2), 0.1))
    for k in range(3):
        ns["trim"].append(box("gs%d" % k, (0, y_front - 0.05, zdn - 0.4 - k * 0.38), (W * 0.58, 0.2, 0.12), 0.03))
    ns["grille"].append(box("gbar", (0, y_front - 0.05, zdn - 1.45), (W * 0.64, 0.3, 0.14), 0.04))
    # lampu mengalir ke sisi (dipanjangkan di bagian Headlight oleh lamp_shape); rel atap + spoiler atap
    for sx in (-1, 1):
        ns["trim"].append(box("rail", (sx * half * 0.72, 0.8, zr + 0.18), (0.2, L * 0.55, 0.22), 0.05))
        ns["grille"].append(box("chr", (sx * (half + 0.02), 0.6, s["zb"] + 1.7), (0.1, 5.5, 0.15), 0.03))
    ns["spoiler"].append(box("rs", (0, y_rear - 0.5, zr - 0.2), (W * 0.62, 1.1, 0.16), 0.05))
    ns["trim"].append(box("bump", (0, y_rear - 0.1, s["zb"] + 0.55), (W * 0.74, 0.7, 0.7), 0.1))
    ns["grille"].append(rod("exh", (half * 0.5, y_rear - 0.9, s["zb"] + 0.4), (half * 0.5, y_rear + 0.25, s["zb"] + 0.38), 0.2, 10))


def kit_estilo(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear = L / 2
    zdt = s["deck"][-1][1]
    zr = s["roof"]
    for sx in (-1, 1):
        ns["spoiler"].append(box("up", (sx * 1.9, y_rear - 0.5, zdt + 0.55), (0.18, 0.9, 1.1), 0.04))
        ns["spoiler"].append(box("ep", (sx * 2.8, y_rear - 0.3, zdt + 1.15), (0.08, 1.1, 0.6), 0.02))
        ns["extra"].append(rod("wb1", (sx * 1.25, y_rear - 3.4, s["zb"] + 0.4), (sx * 1.25, y_rear + 3.0, 0.75), 0.11))
        ns["extra"].append(cylinder_x("wbw", (sx * 1.25, y_rear + 3.0, 0.5), 0.5, 0.45, 16, bevel=0.08))
    ns["spoiler"].append(box("wing", (0, y_rear - 0.3, zdt + 1.2), (5.4, 1.1, 0.12), 0.04))
    ns["extra"].append(rod("wbx", (-1.25, y_rear + 2.95, 0.82), (1.25, y_rear + 2.95, 0.82), 0.09))
    zc = interp(s["deck"], 0.2)
    ns["trim"].append(box("vent", (0, y_of(s, 0.2), zc + 0.08), (2.4, 1.6, 0.12), 0.04))
    ns["grille"].append(rod("exh", (half * 0.4, y_rear - 0.9, s["zb"] + 0.4), (half * 0.4, y_rear + 0.3, s["zb"] + 0.36), 0.26, 12))


def kit_lanser(s, ns, objs):
    L, W, half = s["L"], s["W"], s["W"] / 2
    y_rear, y_front = L / 2, -L / 2
    zdt = s["deck"][-1][1]
    for sx in (-1, 1):
        ns["spoiler"].append(box("up", (sx * 2.1, y_rear - 0.9, zdt + 0.75), (0.5, 0.9, 1.5), 0.06))
    ns["spoiler"].append(box("wing", (0, y_rear - 0.9, zdt + 1.5), (6.0, 1.3, 0.18), 0.06))
    zc = interp(s["deck"], 0.18)
    ns["trim"].append(box("vent", (0, y_of(s, 0.2), zc + 0.1), (2.8, 1.4, 0.14), 0.04))
    ns["trim"].append(box("ic", (0, y_front + 0.1, s["zb"] + 0.95), (W * 0.6, 0.5, 0.9), 0.1))
    ns["grille"].append(box("icb", (0, y_front - 0.05, s["zb"] + 0.95), (W * 0.5, 0.3, 0.5), 0.05))
    ns["grille"].append(rod("exh", (half * 0.5, y_rear - 0.9, s["zb"] + 0.45), (half * 0.5, y_rear + 0.35, s["zb"] + 0.42), 0.32, 12))
    for sx in (-1, 1):
        ns["extra"].append(box("flap", (sx * (s["track"] + 0.1), s["wb"] / 2 + s["r"] + 0.3, 0.8), (0.9, 0.06, 0.9), 0.01))


KITS = {"jaz": kit_jaz, "drift": kit_drift, "rally": kit_rally, "super": kit_super, "pajera": kit_pajera, "innofa": kit_innofa, "estilo": kit_estilo, "lanser": kit_lanser}


def export_car(key):
    bpy.ops.object.select_all(action="DESELECT")
    n = 0
    for o in bpy.data.objects:
        if o.get("car") == key:
            o.select_set(True)
            n += 1
    bpy.context.view_layer.objects.active = [o for o in bpy.data.objects if o.get("car") == key][0]
    path = OUT + "\\balap_" + key + ".fbx"
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, axis_forward="-Z", axis_up="Y", global_scale=1.0,
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="OFF",
                             path_mode="COPY", embed_textures=False)
    return path, n
