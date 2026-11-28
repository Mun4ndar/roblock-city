"""Pratinjau 3D seragam: tekstur Classic Shirt/Pants dipasang ke tubuh balok Roblox (R6) dengan UV persis
templat, lalu dirender dari depan dan belakang.

    blender -b -P tools/seragam/pratinjau_seragam.py -- <folder_png> <folder_keluar>

Menguji juga arah/sambungan tiap sisi: kalau tulisan terbalik atau sisi tertukar, di sini kelihatan.
"""

import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1 :]
SRC, OUT = args[0], args[1]
os.makedirs(OUT, exist_ok=True)
TW, TH = 585, 559

# nama sisi templat: (x, y, lebar, tinggi)
TORSO = {
    "up": (231, 8, 128, 64), "right": (165, 74, 64, 128), "front": (231, 74, 128, 128),
    "left": (361, 74, 64, 128), "back": (427, 74, 128, 128), "down": (231, 204, 128, 64),
}
RARM = {
    "up": (217, 289, 64, 64), "down": (217, 485, 64, 64), "right": (19, 355, 64, 128),
    "front": (85, 355, 64, 128), "left": (151, 355, 64, 128), "back": (217, 355, 64, 128),
}
LARM = {
    "up": (308, 289, 64, 64), "down": (308, 485, 64, 64), "right": (308, 355, 64, 128),
    "front": (374, 355, 64, 128), "left": (440, 355, 64, 128), "back": (506, 355, 64, 128),
}


def uv_rect(rect):
    x, y, w, h = rect
    return x / TW, 1 - (y + h) / TH, (x + w) / TW, 1 - y / TH  # u0, v0 (bawah), u1, v1 (atas)


def make_box(name, size, center, regions, material, grow=0.0):
    """Balok: lebar X, kedalaman Y (muka = -Y), tinggi Z. Karakter menghadap -Y; sisi 'right' = -X."""
    sx, sy, sz = (s / 2 + grow for s in size)
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    # tiap sisi: 4 titik berurutan (kiri-bawah, kanan-bawah, kanan-atas, kiri-atas) menurut pandangan LUAR sisi
    faces = {
        "front": [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, -sy, sz), (-sx, -sy, sz)],
        "back": [(sx, sy, -sz), (-sx, sy, -sz), (-sx, sy, sz), (sx, sy, sz)],
        "right": [(-sx, sy, -sz), (-sx, -sy, -sz), (-sx, -sy, sz), (-sx, sy, sz)],
        "left": [(sx, -sy, -sz), (sx, sy, -sz), (sx, sy, sz), (sx, -sy, sz)],
        "up": [(-sx, sy, sz), (sx, sy, sz), (sx, -sy, sz), (-sx, -sy, sz)],  # muka di bawah gambar
        "down": [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz)],  # muka di atas gambar
    }
    for face, pts in faces.items():
        verts = [bm.verts.new(Vector(p)) for p in pts]
        f = bm.faces.new(verts)
        u0, v0, u1, v1 = uv_rect(regions[face])
        corners = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        if face in ("up",):
            # kiri-bawah gambar = (-X, muka -Y): titik pertama (-sx, +sy) ada di belakang -> gambar atas-kiri
            corners = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        if face == "down":
            corners = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        for loop, c in zip(f.loops, corners):
            loop[uv].uv = c
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.location = center
    ob.data.materials.append(material)
    bpy.context.collection.objects.link(ob)
    return ob


def tex_material(name, path, skin=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.78
    if path:
        img = bpy.data.images.load(path)
        img.colorspace_settings.name = "sRGB"
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        tex.interpolation = "Closest"
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        # alpha: kain transparan -> tampilkan kulit di bawahnya
        mix = nt.nodes.new("ShaderNodeMixShader")
        trans = nt.nodes.new("ShaderNodeBsdfTransparent")
        nt.links.new(tex.outputs["Alpha"], mix.inputs[0])
        nt.links.new(trans.outputs[0], mix.inputs[1])
        nt.links.new(bsdf.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs[0])
    else:
        bsdf.inputs["Base Color"].default_value = (*skin, 1.0)
        nt.links.new(bsdf.outputs[0], out.inputs[0])
    return m


def build_character(shirt_png, pants_png, origin):
    skin = tex_material("kulit", None, skin=(0.78, 0.55, 0.38))
    shirt = tex_material("kaos", shirt_png)
    pants = tex_material("celana", pants_png)
    solid = {k: (0, 0, 0, 0) for k in ("up", "down", "right", "front", "left", "back")}
    ox, oy, oz = origin
    skin_regions = {k: (0, 0, 1, 1) for k in solid}
    # kulit (balok polos); skala template tidak dipakai
    parts = [
        ("torso", (2, 1, 2), (0, 0, 3), TORSO),
        ("rarm", (1, 1, 2), (-1.5, 0, 3), RARM),
        ("larm", (1, 1, 2), (1.5, 0, 3), LARM),
        ("rleg", (1, 1, 2), (-0.5, 0, 1), RARM),
        ("lleg", (1, 1, 2), (0.5, 0, 1), LARM),
    ]
    for name, size, c, reg in parts:
        c = (c[0] + ox, c[1] + oy, c[2] + oz)
        make_box(name + "_kulit", size, c, reg, skin)
        mat = shirt if name in ("torso", "rarm", "larm") else pants
        if name == "torso":
            make_box(name + "_celana", size, c, reg, pants, grow=0.01)
            make_box(name + "_kaos", size, c, reg, shirt, grow=0.02)
        else:
            make_box(name, size, c, reg, mat, grow=0.015)
    # kepala sederhana (kulit) + wajah
    head = make_box("kepala", (1.2, 1.2, 1.2), (ox, oy, 4.6 + oz), TORSO, skin)
    for dx in (-0.28, 0.28):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.09, location=(ox + dx, oy - 0.61, 4.7 + oz))
        e = bpy.context.object
        e.scale = (1, 0.3, 1.2)
        e.data.materials.append(tex_material("mata", None, skin=(0.03, 0.03, 0.03)))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.22, minor_radius=0.03, location=(ox, oy - 0.61, 4.4 + oz), rotation=(math.radians(90), 0, 0))
    mouth = bpy.context.object
    mouth.scale = (1, 1, 0.5)
    mouth.data.materials.append(tex_material("mulut", None, skin=(0.2, 0.05, 0.05)))


def setup_scene(yaw):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 40
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 700, 900
    sc.render.film_transparent = False
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.45, 0.52, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.1
    sc.world = w
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
    floor = bpy.context.object
    floor.data.materials.append(tex_material("lantai", None, skin=(0.36, 0.38, 0.45)))
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.2
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(50), 0, math.radians(yaw - 20))
    bpy.context.collection.objects.link(so)
    fill = bpy.data.lights.new("fill", "AREA")
    fill.energy = 280
    fill.size = 9
    fo = bpy.data.objects.new("fill", fill)
    fo.location = (math.sin(math.radians(yaw)) * -9 + 4, math.cos(math.radians(yaw)) * 9, 6)
    fo.rotation_euler = (math.radians(70), 0, math.radians(yaw + 160))
    bpy.context.collection.objects.link(fo)
    cam = bpy.data.cameras.new("cam")
    cam.lens = 70
    co = bpy.data.objects.new("cam", cam)
    d = 17.0
    co.location = (math.sin(math.radians(yaw)) * d, -math.cos(math.radians(yaw)) * d, 3.5)
    direction = Vector((0, 0, 3.0)) - co.location
    co.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(co)
    sc.camera = co


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


for job in (args[2:] or ["kurir", "mekanik", "polisi", "pemadam", "dokter"]):
    for label, yaw in (("depan", 12), ("belakang", 192)):
        clear()
        setup_scene(yaw)
        build_character(os.path.join(SRC, f"{job}_shirt.png"), os.path.join(SRC, f"{job}_pants.png"), (0, 0, 0))
        bpy.context.scene.render.filepath = os.path.join(OUT, f"{job}_{label}.png")
        bpy.ops.render.render(write_still=True)
        print("render", job, label)
