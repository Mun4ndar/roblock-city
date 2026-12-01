# Pembantu bangunan BERONGGA yang bisa dimasuki (Toko Baju, ruko, kantor polisi, kantor pekerjaan).
# exec dari skrip bangunan lewat Blender MCP. Depan = +Y, atas = +Z, 1 unit = 1 stud.
# Selain mesh, tiap dinding/perabot mencatat KOTAK TABRAKAN (COLL) yang dipakai map/BuildKompleks.luau.
exec(compile(open(r"D:\ROBLOX STUDIO\tools\blender\helpers.py", encoding="utf8").read(), "helpers.py", "exec"))
import json, math

OUT = r"D:\ROBLOX STUDIO\assets\blender"
DATA = r"D:\ROBLOX STUDIO\.claude\worktrees\mystifying-khorana-31a9c8\map\kompleks"
COLL = []
META = {"slots": [], "lights": [], "prompts": [], "signs": [], "npcs": []}


def reset(name):
    global COLL, META
    COLL = []
    META = {"slots": [], "lights": [], "prompts": [], "signs": [], "npcs": []}
    new_scene(name)


def kol(x0, x1, y0, y1, z0, z1):
    COLL.append([round(x0, 2), round(x1, 2), round(y0, 2), round(y1, 2), round(z0, 2), round(z1, 2)])


def sb(m, cx, cy, z0, sx, sy, sz, col=True):
    """kotak visual + tabrakan."""
    box(m, cx, cy, z0, sx, sy, sz)
    if col:
        kol(cx - sx / 2, cx + sx / 2, cy - sy / 2, cy + sy / 2, z0, z0 + sz)


def _split(lo, hi, ops, ai, bi):
    """pecah rentang [lo,hi] menurut bukaan (indeks ai,bi = awal/akhir sepanjang sumbu dinding)."""
    xs = sorted({lo, hi, *[o[ai] for o in ops], *[o[bi] for o in ops]})
    return [(a, b) for a, b in zip(xs, xs[1:]) if b - a > 1e-6]


def wall(m, axis, pos, a0, a1, t, z0, z1, ops=(), frame="Frame", glass="Glass"):
    """dinding lurus. axis='x': sepanjang X di y=pos; axis='y': sepanjang Y di x=pos.
    ops = (a, b, za, zb, jenis): 'g' kaca (panel + kolom), 'o' bukaan kosong (pintu). Bingkai di sekeliling bukaan."""
    def piece(a, b, za, zb):
        if zb - za < 1e-6:
            return
        if axis == "x":
            sb(m, (a + b) / 2, pos, za, b - a, t, zb - za)
        else:
            sb(m, pos, (a + b) / 2, za, t, b - a, zb - za)

    for (a, b) in _split(a0, a1, ops, 0, 1):
        cover = sorted([(o[2], o[3]) for o in ops if o[0] <= a + 1e-6 and o[1] >= b - 1e-6])
        zc = z0
        for (za, zb) in cover:
            if za > zc:
                piece(a, b, zc, za)
            zc = max(zc, zb)
        if zc < z1:
            piece(a, b, zc, z1)
    for (a, b, za, zb, kind) in ops:
        f = 0.35
        tt = t + 0.5
        if axis == "x":
            box(frame, (a + b) / 2, pos, zb - f, b - a + f, tt, f)
            box(frame, a + f / 2, pos, za, f, tt, zb - za)
            box(frame, b - f / 2, pos, za, f, tt, zb - za)
            if kind == "g":
                box(frame, (a + b) / 2, pos, za, b - a, tt, f)
                box(glass, (a + b) / 2, pos, za + f, b - a - 2 * f, 0.14, zb - za - 2 * f)
                kol(a, b, pos - 0.1, pos + 0.1, za, zb)
        else:
            box(frame, pos, (a + b) / 2, zb - f, tt, b - a + f, f)
            box(frame, pos, a + f / 2, za, tt, f, zb - za)
            box(frame, pos, b - f / 2, za, tt, f, zb - za)
            if kind == "g":
                box(frame, pos, (a + b) / 2, za, tt, b - a, f)
                box(glass, pos, (a + b) / 2, za + f, 0.14, b - a - 2 * f, zb - za - 2 * f)
                kol(pos - 0.1, pos + 0.1, a, b, za, zb)


def slot(x, y, z, name, **kw):
    d = {"at": [round(x, 2), round(y, 2), round(z, 2)], "name": name}
    d.update(kw)
    META["slots"].append(d)


def lamp(x, y, z, brightness=0.3, rng=22):
    META["lights"].append([round(x, 2), round(y, 2), round(z, 2), brightness, rng])


def sign(text, x, y, z, w, h, face="f", color=(255, 255, 255), size=None):
    """papan teks (SurfaceGui dipasang di Luau). face: f=+Y, b=-Y, r=+X, l=-X."""
    META["signs"].append({"text": text, "at": [x, y, z], "size": [w, h], "face": face, "color": list(color)})


def prompt(x, y, z, kind, text, **kw):
    d = {"at": [x, y, z], "kind": kind, "text": text}
    d.update(kw)
    META["prompts"].append(d)


def npc(x, y, name, role, outfit, **kw):
    d = {"at": [x, y], "name": name, "role": role, "outfit": outfit}
    d.update(kw)
    META["npcs"].append(d)


def _cube(key, x0, x1, y0, y1, z0, z1):
    b = bm(key)
    r = bmesh.ops.create_cube(b, size=1.0)
    bmesh.ops.scale(b, vec=(x1 - x0, y1 - y0, z1 - z0), verts=r["verts"])
    bmesh.ops.translate(b, vec=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), verts=r["verts"])


def _tag(s):
    return "".join(ch if ch.isalnum() else "~" for ch in str(s))


def finish(key, fbx, extra=None):
    """tulis penanda ke mesh (K_ = kotak tabrakan, S_ slot, L_ lampu, G_ papan, P_ tombol, N_ NPC) lalu ekspor FBX.
    Penanda jadi MeshPart kecil di Studio; BuildKompleks.luau membacanya lalu membuangnya."""
    for i, c in enumerate(COLL):
        _cube("K_%d" % i, c[0], c[1], c[2], c[3], c[4], c[5])
    for i, s in enumerate(META["slots"]):
        x, y, z = s["at"]
        _cube("S_%s_%d" % (s["name"], i), x - .1, x + .1, y - .1, y + .1, z, z + .2)
    for i, l in enumerate(META["lights"]):
        _cube("L_%d_%d_%d" % (round(l[3] * 100), l[4], i), l[0] - .1, l[0] + .1, l[1] - .1, l[1] + .1, l[2], l[2] + .2)
    for i, g in enumerate(META["signs"]):
        x, y, z = g["at"]
        c = g["color"]
        _cube("G_%s_%d_%d_%d_%d_%d_%s_%d" % (g["face"], round(g["size"][0] * 10), round(g["size"][1] * 10), c[0], c[1], c[2], _tag(g["text"]), i),
              x - .1, x + .1, y - .1, y + .1, z - .1, z + .1)
    for i, p in enumerate(META["prompts"]):
        x, y, z = p["at"]
        _cube("P_%s_%s_%d" % (p["kind"], _tag(p["text"]), i), x - .1, x + .1, y - .1, y + .1, z, z + .2)
    for i, n in enumerate(META["npcs"]):
        x, y = n["at"]
        _cube("N_%s_%s_%s_%d" % (n["role"], _tag(n["outfit"]), _tag(n["name"]), i), x - .1, x + .1, y - .1, y + .1, 0.3, 0.5)
    info = export(OUT + "\\" + fbx, None)
    info.pop("faces", None)
    info["colliders"] = len(COLL)
    info["markers"] = {k: len(v) for k, v in META.items()}
    return info
