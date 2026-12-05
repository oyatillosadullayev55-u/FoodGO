"""OsonGo ilovalari ikonkalari: sumka, qoshiq va sanchqi, har ilova o'z rangida.

Ranglar tool/apps.json da. Ishga tushirish (repo ildizidan):
    python tool/generate_icons.py
"""
import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 1024


def _hex(c):
    c = c.lstrip('#')
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def art(top, bottom, rounded=True):
    top, bottom = _hex(top), _hex(bottom)
    g = Image.new('RGB', (1, S))
    for y in range(S):
        t = y / (S - 1)
        g.putpixel((0, y), tuple(int(b + (a - b) * t) for a, b in zip(top, bottom)))
    bg = g.resize((S, S)).convert('RGBA')
    d = ImageDraw.Draw(bg)
    w = (255, 255, 255, 255)
    p = bottom + (255,)
    d.arc((470, 215, 700, 470), 180, 360, fill=w, width=44)  # sumka tutqichi
    d.rounded_rectangle((360, 350, 810, 800), radius=70, fill=w)
    d.ellipse((462, 440, 548, 570), fill=p)  # qoshiq
    d.rounded_rectangle((488, 540, 522, 720), radius=17, fill=p)
    for x in (610, 646, 682):  # sanchqi
        d.rounded_rectangle((x, 440, x + 20, 540), radius=10, fill=p)
    d.rounded_rectangle((610, 515, 702, 565), radius=24, fill=p)
    d.rounded_rectangle((639, 540, 673, 720), radius=17, fill=p)
    for x, y, x2 in ((190, 455, 325), (150, 545, 325), (215, 635, 325)):
        d.rounded_rectangle((x, y, x2, y + 40), radius=20, fill=w)  # tezlik
    if rounded:
        m = Image.new('L', (S, S), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, S, S), radius=230, fill=255)
        bg.putalpha(m)
    return bg


def save(img, path, size):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path)


def main():
    apps = json.load(open(os.path.join(ROOT, 'tool', 'apps.json'), encoding='utf-8'))
    for key, app in apps.items():
        top, bottom = app['colors']
        rounded, square = art(bottom, top), art(bottom, top, rounded=False)
        base = f'apps/{key}'
        for name, size in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
            save(rounded, f'{base}/android/app/src/main/res/mipmap-{name}/ic_launcher.png', size)
        save(rounded, f'{base}/web/favicon.png', 48)
        save(rounded, f'{base}/web/icons/Icon-192.png', 192)
        save(rounded, f'{base}/web/icons/Icon-512.png', 512)
        save(square, f'{base}/web/icons/Icon-maskable-192.png', 192)
        save(square, f'{base}/web/icons/Icon-maskable-512.png', 512)
        ios = f'{base}/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png'
        if os.path.exists(os.path.join(ROOT, ios)):
            save(square.convert('RGB'), ios, 1024)
    # Ilova ichidagi logotip (mijoz rangida).
    top, bottom = apps['customer']['colors']
    save(art(bottom, top), 'packages/osongo_core/assets/icon/icon.png', 512)


if __name__ == '__main__':
    main()
