"""Figma uchun ekran HTML'larini yig'adi: CSS, rasmlar (base64) va ikonkalar.

    python design/figma/build.py

Natija: design/figma/out/*.html — html_to_figma'ga shu fayllar yuboriladi
va brauzerda ham ochib ko'rish mumkin.
"""
import base64
import pathlib
import re

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent
IMAGES = ROOT / 'packages/osongo_core/assets/images'
FONTS = ROOT / 'packages/osongo_core/assets/fonts'

P = '#5B21B6'
G = '#64748B'


def svg(path, color=P, size=18, fill=False):
    attrs = f'fill="{color}"' if fill else f'fill="none" stroke="{color}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"'
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" {attrs} '
            f'xmlns="http://www.w3.org/2000/svg">{path}</svg>')


ICONS = {
    'back': svg('<path d="M15 18l-6-6 6-6"/>', '#0F172A', 22),
    'tune': svg('<path d="M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12M20 18h0"/><circle cx="16" cy="6" r="2"/><circle cx="10" cy="12" r="2"/><circle cx="18" cy="18" r="2"/>', P, 22),
    'search': svg('<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>', G, 20),
    'timer': svg('<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2 2M9 2h6"/>', '#0F172A', 13),
    'heart': svg('<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>', P, 18),
    'star': svg('<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z"/>', '#F59E0B', 13, True),
    'bike': svg('<circle cx="6" cy="17" r="3"/><circle cx="18" cy="17" r="3"/><path d="M6 17l4-7h5l3 7M10 10L8 6H5"/>', G, 14),
    'share': svg('<circle cx="18" cy="5" r="2.5"/><circle cx="6" cy="12" r="2.5"/><circle cx="18" cy="19" r="2.5"/><path d="M8.2 13.2l7.6 4.4M15.8 6.4l-7.6 4.4"/>', '#0F172A', 18),
    'pin': svg('<path d="M12 21s7-6.1 7-11.5A7 7 0 0 0 5 9.5C5 14.9 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>', P, 18),
    'mappin': svg('<path d="M12 21s7-6.1 7-11.5A7 7 0 0 0 5 9.5C5 14.9 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5" fill="#fff"/>', P, 34, True),
    'plus': svg('<path d="M12 5v14M5 12h14"/>', '#FFFFFF', 18),
    'store_w': svg('<path d="M4 9l1.5-5h13L20 9M4 9h16v11H4zM9 20v-5h6v5"/>', '#FFFFFF', 20),
    'cash': svg('<rect x="3" y="6" width="18" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/>', P, 20),
    'arrow_w': svg('<path d="M5 12h14M13 6l6 6-6 6"/>', '#FFFFFF', 18),
    'check': svg('<path d="M5 12l4 4 10-10"/>', '#10B981', 14),
    'phone': svg('<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2"/>', G, 18),
    'note': svg('<path d="M4 5h16v11H8l-4 4z"/>', G, 18),
    'edit_w': svg('<path d="M4 20h4L19 9l-4-4L4 16zM14 6l4 4"/>', '#FFFFFF', 18),
    'receipt': svg('<path d="M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6"/>', P, 20),
    'bell': svg('<path d="M6 16V11a6 6 0 1 1 12 0v5l2 2H4zM10 20h4"/>', P, 20),
    'support': svg('<path d="M4 13v-1a8 8 0 0 1 16 0v1M4 13h3v5H4zM17 13h3v5h-3z"/>', P, 20),
    'info': svg('<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h0"/>', P, 20),
    'chev': svg('<path d="M9 6l6 6-6 6"/>', '#94A3B8', 18),
    'logout': svg('<path d="M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10"/>', '#EF4444', 18),
    'mail': svg('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>', G, 20),
    'lock': svg('<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>', G, 20),
    'eye': svg('<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>', G, 20),
    'guest': svg('<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>', P, 18),
    'home': svg('<path d="M4 11l8-7 8 7v9H4z"/>', 'currentColor', 22),
    'orders': svg('<path d="M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6"/>', 'currentColor', 22),
    'cart': svg('<path d="M3 4h2l2.5 11h11L21 7H7"/><circle cx="9" cy="20" r="1.5"/><circle cx="18" cy="20" r="1.5"/>', 'currentColor', 22),
    'chat': svg('<path d="M4 5h16v11H8l-4 4z"/>', 'currentColor', 22),
    'user': svg('<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>', 'currentColor', 22),
    'radar': svg('<circle cx="12" cy="12" r="3"/><circle cx="12" cy="12" r="7" opacity=".5"/><circle cx="12" cy="12" r="10" opacity=".25"/>', P, 26),
    'bolt': svg('<path d="M13 2L4 14h7l-1 8 9-12h-7z"/>', '#FFFFFF', 16, True),
    'backspace': svg('<path d="M21 5H9l-6 7 6 7h12zM12 9l6 6M18 9l-6 6"/>', '#0F172A', 22),
    'lock_p': svg('<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>', P, 20),
}

NAV = [('home', 'Bosh sahifa'), ('orders', 'Buyurtmalar'), ('cart', 'Savat'),
       ('chat', 'Xabarlar'), ('user', 'Profil')]


def nav(active):
    keys = {'home': 'home', 'profile': 'user', 'orders': 'orders', 'cart': 'cart'}
    out = []
    for icon, label in NAV:
        on = ' on' if keys.get(active) == icon else ''
        badge = '<span class="badge">2</span>' if icon == 'cart' else ''
        out.append(f'<div class="it{on}" style="position:relative">{ICONS[icon]}{badge}{label}</div>')
    return ''.join(out)


def data_uri(path):
    mime = 'image/webp' if path.suffix == '.webp' else 'image/png'
    return f'data:{mime};base64,' + base64.b64encode(path.read_bytes()).decode()


def font_face():
    rules = []
    for weight, name in [(400, 'Regular'), (500, 'Medium'), (600, 'SemiBold'), (700, 'Bold'), (800, 'ExtraBold')]:
        data = base64.b64encode((FONTS / f'PlusJakartaSans-{name}.ttf').read_bytes()).decode()
        rules.append("@font-face{font-family:'Plus Jakarta Sans';font-weight:%d;"
                     "src:url(data:font/ttf;base64,%s) format('truetype');}" % (weight, data))
    return '\n'.join(rules)


def render(name):
    html = (HERE / name).read_text(encoding='utf-8')
    css = font_face() + '\n' + (HERE / 'base.css').read_text(encoding='utf-8')
    html = html.replace('{{css}}', css)
    html = re.sub(r'\{\{ic:(\w+)\}\}', lambda m: ICONS[m.group(1)], html)
    html = re.sub(r'\{\{nav:(\w+)\}\}', lambda m: nav(m.group(1)), html)

    def image(m):
        key = m.group(1)
        if key == 'icon':
            return data_uri(ROOT / 'packages/osongo_core/assets/icon/icon.png')
        return data_uri(IMAGES / f'{key}.webp')

    html = re.sub(r'\{\{img:(\w+)\}\}', image, html)
    out = HERE / 'out' / name
    out.parent.mkdir(exist_ok=True)
    out.write_text(html, encoding='utf-8')
    return out


if __name__ == '__main__':
    for page in ('mijoz.html', 'hamkor.html'):
        if (HERE / page).exists():
            path = render(page)
            print(path.relative_to(ROOT), f'{path.stat().st_size // 1024} KB')
