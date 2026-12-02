"""Potong .npz hasil dae_ke_npz.py: simpan hanya segitiga yang pusatnya di dalam kotak (meter, data mentah).
Dipakai bila satu berkas unduhan berisi beberapa mobil atau properti lain.

    python tools/potong_npz.py masuk.npz keluar.npz xmin xmax ymin ymax
"""
import sys

import numpy as np


def main(src, dst, xmin, xmax, ymin, ymax):
    d = np.load(src, allow_pickle=False)
    names = [str(n) for n in d["names"]]
    out = {}
    keep_names, keep_colors, keep_tex = [], [], []
    total = 0
    for i, nm in enumerate(names):
        v, t = d["v%d" % i], d["t%d" % i]
        c = v[t].mean(axis=1)
        m = (c[:, 0] > xmin) & (c[:, 0] < xmax) & (c[:, 1] > ymin) & (c[:, 1] < ymax)
        if not m.any():
            continue
        t2 = t[m]
        used = np.unique(t2)
        remap = np.zeros(len(v), dtype=np.int32)
        remap[used] = np.arange(len(used), dtype=np.int32)
        k = len(keep_names)
        out["v%d" % k] = v[used]
        out["t%d" % k] = remap[t2]
        keep_names.append(nm)
        keep_colors.append(d["colors"][i])
        keep_tex.append(str(d["tex"][i]))
        total += len(t2)
    out["names"] = np.array(keep_names)
    out["colors"] = np.array(keep_colors, dtype=np.float32)
    out["tex"] = np.array(keep_tex)
    np.savez_compressed(dst, **out)
    print("bahan", len(keep_names), "segitiga", total)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], *[float(a) for a in sys.argv[3:7]])
