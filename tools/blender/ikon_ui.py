"""Ikon HUD datar (PNG transparan 256x256) ke assets/ikon_ui.
Jalankan: blender -b -P tools/blender/ikon_ui.py -- <folder keluar absolut>"""
import bpy, bmesh, math, os, sys

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.abspath("assets/ikon_ui")
os.makedirs(OUT, exist_ok=True)
state = {"z": 0.0}


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)
    state["z"] = 0.0


def mat(rgb):
    m = bpy.data.materials.new("m")
    m.diffuse_color = tuple((v / 255) ** 2.2 for v in rgb) + (1,)
    return m


def add_poly(pts, rgb):
    me = bpy.data.meshes.new("p")
    ob = bpy.data.objects.new("p", me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    state["z"] += 0.01
    vs = [bm.verts.new(((x - 64) / 64, (64 - y) / 64, state["z"])) for x, y in pts]
    bm.faces.new(vs)
    bm.to_mesh(me)
    bm.free()
    ob.data.materials.append(mat(rgb))


def ell(box, rgb):
    x0, y0, x1, y1 = box
    cx, cy, rx, ry = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    add_poly([(cx + rx * math.cos(t * math.pi / 24), cy + ry * math.sin(t * math.pi / 24)) for t in range(48)], rgb)


def rr(box, r, rgb):
    x0, y0, x1, y1 = box
    r = min(r, (x1 - x0) / 2, (y1 - y0) / 2)
    pts = []
    for cx, cy, a0 in [(x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)]:
        for i in range(9):
            a = math.radians(a0 + i * 10)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    add_poly(pts, rgb)


def poly(pts, rgb):
    add_poly(pts, rgb)


def render(name):
    sc = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.0
    cam.location = (0, 0, 5)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "MATERIAL"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


RED, DARK = (231, 76, 60), (45, 52, 64)


def mobil():
    clear()
    rr((14, 62, 114, 92), 10, RED)
    poly([(34, 62), (46, 38), (84, 38), (100, 62)], RED)
    poly([(42, 60), (50, 44), (62, 44), (62, 60)], (190, 228, 255))
    poly([(68, 60), (68, 44), (82, 44), (92, 60)], (190, 228, 255))
    for cx in (38, 90):
        ell((cx - 13, 78, cx + 13, 104), DARK)
        ell((cx - 6, 85, cx + 6, 97), (220, 225, 232))
    ell((100, 66, 112, 76), (255, 214, 90))
    render("mobil")


def koper():
    clear()
    rr((46, 22, 82, 46), 8, (120, 78, 40))
    rr((54, 30, 74, 46), 5, (255, 255, 255))
    rr((16, 40, 112, 102), 12, (214, 130, 40))
    rr((16, 62, 112, 70), 0, (170, 98, 24))
    rr((56, 58, 72, 76), 3, (255, 214, 90))
    render("koper")


def rumah():
    clear()
    rr((28, 56, 100, 108), 6, (255, 228, 170))
    poly([(14, 62), (64, 16), (114, 62)], (226, 84, 70))
    rr((54, 74, 76, 108), 5, (120, 78, 40))
    rr((34, 66, 50, 82), 3, (150, 210, 255))
    rr((78, 66, 94, 82), 3, (150, 210, 255))
    render("rumah")


def cakar():
    clear()
    c = (240, 110, 160)
    ell((34, 62, 94, 110), c)
    for b in [(14, 44, 40, 72), (40, 18, 66, 48), (62, 18, 88, 48), (88, 44, 114, 72)]:
        ell(b, c)
    render("cakar")


def ponsel():
    clear()
    rr((36, 10, 92, 118), 12, (60, 70, 140))
    rr((42, 22, 86, 100), 5, (170, 220, 255))
    ell((56, 104, 72, 114), (220, 225, 240))
    for i, col in enumerate([(255, 120, 100), (255, 210, 90), (100, 210, 140), (110, 160, 255)]):
        x, y = 46 + (i % 2) * 20, 30 + (i // 2) * 20
        rr((x, y, x + 16, y + 16), 4, col)
    render("ponsel")


for fn in (mobil, koper, rumah, cakar, ponsel):
    fn()
