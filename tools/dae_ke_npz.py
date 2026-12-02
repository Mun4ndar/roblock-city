"""Baca Collada (.dae) keluaran SketchUp tanpa Blender (pengimpor Collada Blender 3.6 gagal membaca
instance_node berkas-berkas ini) dan tulis satu .npz berisi segitiga yang sudah ditransformasi ke dunia,
dikelompokkan per bahan.

    python -I tools/dae_ke_npz.py <model.dae> <keluaran.npz>

Isi npz: untuk tiap bahan i -> v{i} (N,3 float32, meter, sumbu Z ke atas), t{i} (M,3 int32);
"names" (daftar nama bahan), "colors" (rgba difus tiap bahan), "tex" (nama berkas tekstur atau "").
Hanya geometri yang dibaca: tidak ada skrip atau data lain yang dijalankan.
"""
import sys
import xml.etree.ElementTree as ET

import numpy as np


def strip(tag):
    return tag.rsplit("}", 1)[-1]


def main(src, dst):
    tree = ET.parse(src)
    root = tree.getroot()
    for el in root.iter():
        el.tag = strip(el.tag)
    unit = root.find("asset/unit")
    scale = float(unit.get("meter", "1")) if unit is not None else 1.0

    # bahan -> efek -> warna/tekstur
    images = {}
    for img in root.findall("library_images/image"):
        f = img.find("init_from")
        images[img.get("id")] = (f.text or "") if f is not None else ""
    effects = {}
    for eff in root.findall("library_effects/effect"):
        color = (0.8, 0.8, 0.8, 1.0)
        tex = ""
        surfaces = {}
        for np_ in eff.iter("newparam"):
            init = np_.find("surface/init_from")
            if init is not None:
                surfaces[np_.get("sid")] = init.text
            src_ = np_.find("sampler2D/source")
            if src_ is not None:
                surfaces[np_.get("sid")] = surfaces.get(src_.text, src_.text)
        dif = None
        for d in eff.iter("diffuse"):
            dif = d
            break
        if dif is not None:
            c = dif.find("color")
            if c is not None and c.text:
                vals = [float(x) for x in c.text.split()]
                color = tuple(vals + [1.0] * (4 - len(vals)))[:4]
            t = dif.find("texture")
            if t is not None:
                ref = surfaces.get(t.get("texture"), t.get("texture"))
                tex = images.get(ref, ref or "")
        alpha = 1.0
        for tr in eff.iter("transparency"):
            f = tr.find("float")
            if f is not None and f.text:
                alpha = float(f.text)
        opaque_one = True
        for tr in eff.iter("transparent"):
            opaque_one = tr.get("opaque", "A_ONE") == "A_ONE"
            c = tr.find("color")
            if c is not None and c.text:
                vals = [float(x) for x in c.text.split()]
                if not opaque_one:
                    alpha = 1.0 - (sum(vals[:3]) / 3.0) * alpha
        color = (color[0], color[1], color[2], max(0.0, min(1.0, alpha)))
        effects[eff.get("id")] = (color, tex)
    materials = {}
    for m in root.findall("library_materials/material"):
        ie = m.find("instance_effect")
        eff = effects.get(ie.get("url", "")[1:], ((0.8, 0.8, 0.8, 1.0), "")) if ie is not None else ((0.8, 0.8, 0.8, 1.0), "")
        materials[m.get("id")] = (m.get("name") or m.get("id"), eff[0], eff[1])

    # geometri: daftar (simbol bahan, posisi (N,3), segitiga (M,3))
    geoms = {}
    for g in root.findall("library_geometries/geometry"):
        mesh = g.find("mesh")
        if mesh is None:
            continue
        sources = {}
        for s in mesh.findall("source"):
            fa = s.find("float_array")
            if fa is None or not fa.text:
                continue
            acc = s.find("technique_common/accessor")
            stride = int(acc.get("stride", "3")) if acc is not None else 3
            arr = np.array(fa.text.split(), dtype=np.float64)
            sources[s.get("id")] = arr.reshape(-1, stride)
        vert_src = {}
        for v in mesh.findall("vertices"):
            for inp in v.findall("input"):
                if inp.get("semantic") == "POSITION":
                    vert_src[v.get("id")] = inp.get("source")[1:]
        parts = []
        for tri in mesh.findall("triangles"):
            p = tri.find("p")
            if p is None or not p.text:
                continue
            inputs = tri.findall("input")
            nin = max(int(i.get("offset", "0")) for i in inputs) + 1
            voff, vsrc = 0, None
            for i in inputs:
                if i.get("semantic") == "VERTEX":
                    voff = int(i.get("offset", "0"))
                    vsrc = vert_src.get(i.get("source")[1:])
            if vsrc is None or vsrc not in sources:
                continue
            idx = np.array(p.text.split(), dtype=np.int64).reshape(-1, nin)[:, voff].reshape(-1, 3)
            parts.append((tri.get("material") or "", sources[vsrc][:, :3], idx))
        geoms[g.get("id")] = parts

    lib_nodes = {}
    for n in root.findall("library_nodes//node"):
        if n.get("id"):
            lib_nodes[n.get("id")] = n
    for n in root.findall("library_visual_scenes//node"):
        if n.get("id"):
            lib_nodes.setdefault(n.get("id"), n)

    out_v, out_t, counts = {}, {}, {}

    def emit(mat_id, verts, tris):
        key = mat_id
        base = counts.get(key, 0)
        out_v.setdefault(key, []).append(verts.astype(np.float32))
        out_t.setdefault(key, []).append((tris + base).astype(np.int32))
        counts[key] = base + len(verts)

    def walk(node, mat, depth=0):
        if depth > 40:
            return
        m = mat
        for child in node:
            if child.tag == "matrix" and child.text:
                m = m @ np.array(child.text.split(), dtype=np.float64).reshape(4, 4)
            elif child.tag == "translate" and child.text:
                t = np.eye(4)
                t[:3, 3] = [float(x) for x in child.text.split()]
                m = m @ t
            elif child.tag == "scale" and child.text:
                s = np.eye(4)
                sx, sy, sz = [float(x) for x in child.text.split()]
                s[0, 0], s[1, 1], s[2, 2] = sx, sy, sz
                m = m @ s
            elif child.tag == "rotate" and child.text:
                x, y, z, a = [float(v) for v in child.text.split()]
                a = np.radians(a)
                c, s_ = np.cos(a), np.sin(a)
                n_ = np.array([x, y, z])
                n_ = n_ / (np.linalg.norm(n_) or 1.0)
                kx, ky, kz = n_
                r = np.eye(4)
                r[:3, :3] = np.array([
                    [c + kx * kx * (1 - c), kx * ky * (1 - c) - kz * s_, kx * kz * (1 - c) + ky * s_],
                    [ky * kx * (1 - c) + kz * s_, c + ky * ky * (1 - c), ky * kz * (1 - c) - kx * s_],
                    [kz * kx * (1 - c) - ky * s_, kz * ky * (1 - c) + kx * s_, c + kz * kz * (1 - c)],
                ])
                m = m @ r
        flip = np.linalg.det(m[:3, :3]) < 0
        for child in node:
            if child.tag == "instance_geometry":
                gid = child.get("url", "")[1:]
                bind = {}
                for im in child.iter("instance_material"):
                    bind[im.get("symbol")] = im.get("target", "")[1:]
                for sym, pos, idx in geoms.get(gid, []):
                    world = (pos @ m[:3, :3].T + m[:3, 3]) * scale
                    tris = idx[:, ::-1] if flip else idx
                    emit(bind.get(sym, sym), world, tris)
            elif child.tag == "instance_node":
                target = lib_nodes.get(child.get("url", "")[1:])
                if target is not None:
                    walk(target, m, depth + 1)
            elif child.tag == "node":
                walk(child, m, depth + 1)

    scene = root.find("library_visual_scenes/visual_scene")
    for n in scene.findall("node"):
        walk(n, np.eye(4))

    data = {}
    names, colors, texs = [], [], []
    for i, key in enumerate(sorted(out_v, key=lambda k: -sum(len(t) for t in out_t[k]))):
        data["v%d" % i] = np.concatenate(out_v[key])
        data["t%d" % i] = np.concatenate(out_t[key])
        name, col, tex = materials.get(key, (key or "(tanpa bahan)", (0.8, 0.8, 0.8, 1.0), ""))
        names.append(name)
        colors.append(col)
        texs.append(tex)
    data["names"] = np.array(names)
    data["colors"] = np.array(colors, dtype=np.float32)
    data["tex"] = np.array(texs)
    np.savez_compressed(dst, **data)
    total = sum(len(data["t%d" % i]) for i in range(len(names)))
    allv = np.concatenate([data["v%d" % i] for i in range(len(names))])
    print("bahan", len(names), "segitiga", total, "min", allv.min(0).round(2), "max", allv.max(0).round(2))
    for i, nme in enumerate(names[:60]):
        v = data["v%d" % i]
        print("%3d %-34s tri=%-7d rgba=%s tex=%s bbox=%s..%s" % (
            i, nme[:34], len(data["t%d" % i]), np.round(colors[i], 2).tolist(), texs[i][:24],
            v.min(0).round(2).tolist(), v.max(0).round(2).tolist()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
