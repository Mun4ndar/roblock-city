"""Thumbnail (1920x1080) dan video promo 20 detik untuk pembaruan mobil balap, bengkel, dan arena drag.

Sumber: assets/promo/sumber (render mobil transparan dari Blender: mobil_<kunci>.png; tangkapan Studio: s_*.jpg).
Hasil : assets/promo/thumbnail_*.png dan assets/promo/video_promo_balap.mp4 (16:9, 30 fps, tanpa suara).
Butuh Pillow dan imageio-ffmpeg:  python tools/buat_promo_balap.py [folder_promo]
"""

import os
import subprocess
import sys

import imageio_ffmpeg
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = sys.argv[1] if len(sys.argv) > 1 else r"D:\ROBLOX STUDIO\assets\promo"
SRC = os.path.join(ROOT, "sumber")
W, H, FPS = 1920, 1080, 30
IMPACT = r"C:\Windows\Fonts\impact.ttf"
BOLD = r"C:\Windows\Fonts\segoeuib.ttf"
YELLOW = (255, 196, 40)
WHITE = (255, 255, 255)
DARK = (12, 14, 22)


def font(path, size):
    return ImageFont.truetype(path, size)


def cover(name, zoom=1.0, focus=(0.5, 0.5), blur=0.0, dim=1.0):
    img = Image.open(os.path.join(SRC, name)).convert("RGB")
    iw, ih = img.size
    ratio = W / H
    cw, ch = (int(ih * ratio), ih) if iw / ih > ratio else (iw, int(iw / ratio))
    cw, ch = int(cw / zoom), int(ch / zoom)
    left = min(max(int(iw * focus[0] - cw / 2), 0), iw - cw)
    top = min(max(int(ih * focus[1] - ch / 2), 0), ih - ch)
    out = img.crop((left, top, left + cw, top + ch)).resize((W, H), Image.LANCZOS)
    if blur:
        out = out.filter(ImageFilter.GaussianBlur(blur))
    else:
        out = out.filter(ImageFilter.UnsharpMask(radius=3, percent=60))
    if dim != 1.0:
        out = ImageEnhance.Brightness(out).enhance(dim)
    return ImageEnhance.Color(out).enhance(1.15)


_cars = {}


def car(key):
    if key not in _cars:
        img = Image.open(os.path.join(SRC, "mobil_%s.png" % key)).convert("RGBA")
        _cars[key] = img.crop(img.getbbox())
    return _cars[key]


def paste_car(canvas, key, width, cx, bottom, shadow=True):
    img = car(key)
    h = int(img.height * width / img.width)
    img = img.resize((int(width), h), Image.LANCZOS)
    x, y = int(cx - width / 2), int(bottom - h)
    if shadow:
        sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(sh)
        d.ellipse((x + width * 0.05, bottom - h * 0.16, x + width * 0.95, bottom + h * 0.05), fill=(0, 0, 0, 150))
        canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18)))
    canvas.alpha_composite(img, (x, y))


def band(canvas, top, height, alpha=170):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rectangle((0, top, W, top + height), fill=DARK + (alpha,))
    canvas.alpha_composite(layer)


def text(canvas, xy, value, size, fill=WHITE, path=IMPACT, anchor="la", stroke=6):
    ImageDraw.Draw(canvas).text(xy, value, font=font(path, size), fill=fill, anchor=anchor,
                                stroke_width=stroke, stroke_fill=DARK)


def badge(canvas, xy, value, size=54, fill=YELLOW):
    d = ImageDraw.Draw(canvas)
    f = font(IMPACT, size)
    box = d.textbbox(xy, value, font=f)
    pad = 20
    d.rounded_rectangle((box[0] - pad, box[1] - pad * 0.6, box[2] + pad, box[3] + pad * 0.6), radius=18, fill=fill)
    d.text(xy, value, font=f, fill=DARK)


def scene_cars(t=0.0):
    c = cover("s_arena.jpg", zoom=1.25 + 0.06 * t, focus=(0.62, 0.42), blur=5, dim=0.72).convert("RGBA")
    paste_car(c, "pajera", 760, 1500 + 20 * t, 800)
    paste_car(c, "lanser", 760, 430 - 20 * t, 810)
    paste_car(c, "jaz", 1180 + 30 * t, 960, 1010)
    return c


def scene_arena(t=0.0):
    c = cover("s_start.jpg", zoom=1.12 + 0.08 * t, focus=(0.5, 0.52)).convert("RGBA")
    paste_car(c, "estilo", 820, 480 + 60 * t, 1040)
    return c


def scene_overview(t=0.0):
    return cover("s_arena.jpg", zoom=1.05 + 0.1 * t, focus=(0.45 + 0.1 * t, 0.5)).convert("RGBA")


def scene_bengkel(t=0.0):
    return cover("s_mod.jpg", zoom=1.2 + 0.1 * t, focus=(0.52, 0.55)).convert("RGBA")


def scene_menu(t=0.0):
    return cover("s_bengkel_menu.jpg", zoom=1.0 + 0.05 * t, focus=(0.3, 0.5)).convert("RGBA")


def scene_family(t=0.0):
    c = cover("s_bengkel.jpg", zoom=1.1 + 0.05 * t, focus=(0.5, 0.5), blur=4, dim=0.75).convert("RGBA")
    paste_car(c, "innofa", 900, 560 - 20 * t, 960)
    paste_car(c, "estilo", 900, 1380 + 20 * t, 980)
    return c


def titled(canvas, title, sub, tag=None):
    band(canvas, 0, 250, 150)
    text(canvas, (70, 36), title, 150, YELLOW)
    if sub:
        band(canvas, H - 130, 130, 170)
        text(canvas, (70, H - 108), sub, 70, WHITE, BOLD, stroke=3)
    if tag:
        badge(canvas, (W - 520, 70), tag)
    return canvas


def thumbnails():
    made = []
    for name, base, title, sub, tag in (
        ("thumbnail_1_mobil_balap.png", scene_cars, "MOBIL BALAP BARU!", "Jaz RS Drag  •  Pajera Drag  •  Lanser Epo", "UPDATE BARU"),
        ("thumbnail_2_arena_drag.png", scene_arena, "ARENA DRAG RACE", "Balap 2 jalur  •  Paddock klub  •  Tempat nongkrong", "ADU CEPAT!"),
        ("thumbnail_3_bengkel.png", scene_bengkel, "BENGKEL MODIFIKASI", "Velg  •  Spoiler  •  Biled  •  RGB  •  Mesin", "MODIF BEBAS"),
    ):
        img = titled(base(0.5), title, sub, tag).convert("RGB")
        path = os.path.join(ROOT, name)
        img.save(path, optimize=True)
        made.append(path)
    # versi iklan persegi 1080x1080 dari thumbnail utama (potong tengah)
    hero = Image.open(made[0])
    sq = hero.crop(((W - H) // 2, 0, (W + H) // 2, H))
    sq_path = os.path.join(ROOT, "iklan_persegi_1080.png")
    sq.save(sq_path, optimize=True)
    made.append(sq_path)
    return made


PLAN = [
    (scene_cars, 3.6, "MOBIL BALAP BARU!", "Jaz RS Drag, Pajera Drag, Lanser Epo"),
    (scene_menu, 3.0, "BENGKEL MODIFIKASI", "Pilih velg, spoiler, lampu biled, dan RGB"),
    (scene_bengkel, 3.0, "MESIN STAGE 1 SAMPAI DRAG PRO", "Makin kencang untuk adu drag"),
    (scene_overview, 3.2, "ARENA DRAG RACE", "Paddock klub dan tempat nongkrong"),
    (scene_arena, 3.4, "ADU CEPAT 2 JALUR", "Lampu start, timer, dan papan skor"),
    (scene_family, 3.0, "ROBLOCK CITY", "Main sekarang bareng teman!"),
]


def video():
    out = os.path.join(ROOT, "video_promo_balap.mp4")
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H),
           "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "22", "-pix_fmt", "yuv420p",
           "-movflags", "+faststart", "-an", out]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stderr=subprocess.DEVNULL)
    total = 0
    for base, seconds, title, sub in PLAN:
        n = int(seconds * FPS)
        for i in range(n):
            t = i / max(1, n - 1)
            frame = titled(base(t), title, sub)
            # masuk/keluar memudar singkat
            fade = min(1.0, i / 6, (n - 1 - i) / 6)
            img = frame.convert("RGB")
            if fade < 1.0:
                img = ImageEnhance.Brightness(img).enhance(max(0.0, fade))
            proc.stdin.write(img.tobytes())
            total += 1
    proc.stdin.close()
    proc.wait()
    return out, total / FPS


if __name__ == "__main__":
    for p in thumbnails():
        print("gambar", p)
    path, secs = video()
    print("video", path, "%.1f detik" % secs)
