"""Turns raw emulator screenshots into captioned Play Store images (1080×1920).

usage: python tool/frame_screenshots.py RAW_DIR
Writes store/screenshots/phone/*.png and copies raw files to store/screenshots/raw/.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'store', 'screenshots', 'phone')
RAW_OUT = os.path.join(ROOT, 'store', 'screenshots', 'raw')

CAPTIONS = [
    ('01_home', 'All your study tools,', 'one light app'),
    ('02_calculator', 'Scientific calculator', 'with live preview & history'),
    ('03_attendance', 'Know how many classes', 'you can miss'),
    ('04_marks', 'Find the score you need', 'in your finals'),
    ('05_equations', 'Solve equations', 'in seconds'),
    ('06_periodic_table', 'Periodic table &', 'science constants'),
    ('08_history', 'Every result saved', 'automatically'),
    ('10_calculator_dark', '100% offline.', 'No ads. Dark mode.'),
]

W, H = 1080, 1920
TOP = (79, 70, 229)
BOTTOM = (124, 58, 237)


def font(size, weight='Bold'):
    for p in [f'/usr/share/fonts/opentype/inter/Inter-{weight}.otf',
              '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf']:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def background():
    img = Image.new('RGB', (W, H), TOP)
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)))
    return img


def load_clean(path):
    # The integration-test binding draws a 4px frame around the surface; crop it.
    im = Image.open(path).convert('RGB')
    return im.crop((6, 6, im.width - 6, im.height - 6))


def frame(raw_path, line1, line2, out_path):
    shot = load_clean(raw_path)
    img = background()
    d = ImageDraw.Draw(img)
    f1, f2 = font(76, 'Bold'), font(56, 'SemiBold')
    for text, f, y, col in [(line1, f1, 92, (255, 255, 255)), (line2, f2, 186, (226, 224, 255))]:
        w = d.textlength(text, font=f)
        d.text(((W - w) / 2, y), text, font=f, fill=col)

    target_h = H - 330 - 40
    scale = target_h / shot.height
    sw, sh = int(shot.width * scale), target_h
    shot = shot.resize((sw, sh), Image.LANCZOS)
    x, y = (W - sw) // 2, 330
    radius = 44
    mask = Image.new('L', (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh - 1], radius=radius, fill=255)
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([x - 4, y + 10, x + sw + 4, y + sh + 18], radius=radius, fill=(20, 10, 60, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    img = Image.alpha_composite(img.convert('RGBA'), shadow).convert('RGB')
    img.paste(shot, (x, y), mask)
    img.save(out_path, optimize=True)


def main():
    raw = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(RAW_OUT, exist_ok=True)
    for name, l1, l2 in CAPTIONS:
        src = os.path.join(raw, name + '.png')
        if not os.path.exists(src):
            print('missing', src)
            continue
        load_clean(src).save(os.path.join(RAW_OUT, name + '.png'), optimize=True)
        frame(src, l1, l2, os.path.join(OUT, name + '.png'))
        print('framed', name)


if __name__ == '__main__':
    main()
