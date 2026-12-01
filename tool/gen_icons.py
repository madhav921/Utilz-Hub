"""Generates the launcher icons, Play Store icon and feature graphic.
Run: python tool/gen_icons.py  (needs Pillow). Output paths are inside the repo."""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'android/app/src/main/res')
STORE = os.path.join(ROOT, 'store')
os.makedirs(STORE, exist_ok=True)

INDIGO = (79, 70, 229)
VIOLET = (124, 58, 237)
WHITE = (255, 255, 255)
SS = 4  # supersampling


def gradient(size, c1=INDIGO, c2=VIOLET):
    w, h = size
    img = Image.new('RGB', size, c1)
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = (x + y) / (w + h - 2)
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img


def glyphs(draw, box, fg, tile_bg=None, radius_frac=0.22):
    """2×2 grid of + − × ÷ tiles drawn inside box=(x0,y0,x1,y1)."""
    x0, y0, x1, y1 = box
    size = x1 - x0
    gap = size * 0.10
    tile = (size - gap) / 2
    stroke = tile * 0.14
    arm = tile * 0.30
    for idx in range(4):
        cx0 = x0 + (idx % 2) * (tile + gap)
        cy0 = y0 + (idx // 2) * (tile + gap)
        if tile_bg is not None:
            draw.rounded_rectangle([cx0, cy0, cx0 + tile, cy0 + tile], radius=tile * radius_frac, fill=tile_bg)
        cx, cy = cx0 + tile / 2, cy0 + tile / 2
        r = stroke / 2
        if idx == 0:  # plus
            draw.rounded_rectangle([cx - arm, cy - r, cx + arm, cy + r], radius=r, fill=fg)
            draw.rounded_rectangle([cx - r, cy - arm, cx + r, cy + arm], radius=r, fill=fg)
        elif idx == 1:  # minus
            draw.rounded_rectangle([cx - arm, cy - r, cx + arm, cy + r], radius=r, fill=fg)
        elif idx == 2:  # times (rotated plus)
            layer = Image.new('L', (int(tile), int(tile)), 0)
            ld = ImageDraw.Draw(layer)
            t2 = tile / 2
            ld.rounded_rectangle([t2 - arm, t2 - r, t2 + arm, t2 + r], radius=r, fill=255)
            ld.rounded_rectangle([t2 - r, t2 - arm, t2 + r, t2 + arm], radius=r, fill=255)
            layer = layer.rotate(45, resample=Image.BICUBIC)
            draw._image.paste(Image.new('RGBA', layer.size, fg), (int(cx0), int(cy0)), layer)
        else:  # equals
            off = stroke * 0.95
            draw.rounded_rectangle([cx - arm, cy - off - r, cx + arm, cy - off + r], radius=r, fill=fg)
            draw.rounded_rectangle([cx - arm, cy + off - r, cx + arm, cy + off + r], radius=r, fill=fg)


def foreground(px, mono=False):
    """Adaptive-icon foreground: 108dp canvas, art inside the 66dp safe zone."""
    S = px * SS
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    art = S * 0.50  # well inside the 61% safe zone
    o = (S - art) / 2
    if mono:
        glyphs(d, (o, o, o + art, o + art), fg=(255, 255, 255, 255), tile_bg=None)
    else:
        glyphs(d, (o, o, o + art, o + art), fg=INDIGO + (255,), tile_bg=(255, 255, 255, 255))
    return img.resize((px, px), Image.LANCZOS)


def legacy(px, round_=False):
    S = px * SS
    bg = gradient((S, S)).convert('RGBA')
    mask = Image.new('L', (S, S), 0)
    md = ImageDraw.Draw(mask)
    if round_:
        md.ellipse([0, 0, S - 1, S - 1], fill=255)
    else:
        md.rounded_rectangle([0, 0, S - 1, S - 1], radius=S * 0.22, fill=255)
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)
    d = ImageDraw.Draw(out)
    art = S * (0.56 if round_ else 0.62)
    o = (S - art) / 2
    glyphs(d, (o, o, o + art, o + art), fg=INDIGO + (255,), tile_bg=(255, 255, 255, 255))
    return out.resize((px, px), Image.LANCZOS)


def store_icon():
    S = 512 * SS
    img = gradient((S, S)).convert('RGBA')
    d = ImageDraw.Draw(img)
    art = S * 0.58
    o = (S - art) / 2
    glyphs(d, (o, o, o + art, o + art), fg=INDIGO + (255,), tile_bg=(255, 255, 255, 255))
    return img.resize((512, 512), Image.LANCZOS).convert('RGB')


def font(size, weight='Bold'):
    for path in [f'/usr/share/fonts/opentype/inter/Inter-{weight}.otf',
                 '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf']:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def feature_graphic():
    W, H = 1024 * 2, 500 * 2
    img = gradient((W, H)).convert('RGBA')
    d = ImageDraw.Draw(img)
    # icon block on the left
    art = H * 0.52
    ox, oy = W * 0.08, (H - art) / 2
    glyphs(d, (ox, oy, ox + art, oy + art), fg=INDIGO + (255,), tile_bg=(255, 255, 255, 255))
    tx = ox + art + W * 0.06
    d.text((tx, H * 0.27), 'Utilz Hub', font=font(int(H * 0.17), 'Bold'), fill=WHITE)
    d.text((tx, H * 0.50), 'Calculator & study toolkit', font=font(int(H * 0.075), 'SemiBold'), fill=(235, 233, 255))
    d.text((tx, H * 0.63), '90+ tools · 100% offline · no ads', font=font(int(H * 0.06), 'Medium'), fill=(210, 205, 255))
    return img.resize((1024, 500), Image.LANCZOS).convert('RGB')


densities = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for name, f in densities.items():
    folder = os.path.join(RES, f'mipmap-{name}')
    os.makedirs(folder, exist_ok=True)
    legacy(int(48 * f)).save(os.path.join(folder, 'ic_launcher.png'))
    legacy(int(48 * f), round_=True).save(os.path.join(folder, 'ic_launcher_round.png'))
    foreground(int(108 * f)).save(os.path.join(folder, 'ic_launcher_foreground.png'))
    foreground(int(108 * f), mono=True).save(os.path.join(folder, 'ic_launcher_monochrome.png'))

adaptive = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""
os.makedirs(os.path.join(RES, 'mipmap-anydpi-v26'), exist_ok=True)
for n in ['ic_launcher.xml', 'ic_launcher_round.xml']:
    open(os.path.join(RES, 'mipmap-anydpi-v26', n), 'w').write(adaptive)
os.makedirs(os.path.join(RES, 'drawable'), exist_ok=True)
open(os.path.join(RES, 'drawable', 'ic_launcher_background.xml'), 'w').write("""<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:angle="315" android:startColor="#4F46E5" android:endColor="#7C3AED" android:type="linear" />
</shape>
""")
store_icon().save(os.path.join(STORE, 'icon-512.png'))
feature_graphic().save(os.path.join(STORE, 'feature-graphic-1024x500.png'))
# web favicon too (keeps the repo consistent)
web = os.path.join(ROOT, 'web')
if os.path.isdir(web):
    legacy(192).save(os.path.join(web, 'icons', 'Icon-192.png'))
    legacy(512).save(os.path.join(web, 'icons', 'Icon-512.png'))
    legacy(192).save(os.path.join(web, 'icons', 'Icon-maskable-192.png'))
    legacy(512).save(os.path.join(web, 'icons', 'Icon-maskable-512.png'))
    legacy(32).save(os.path.join(web, 'favicon.png'))
print('icons written')
