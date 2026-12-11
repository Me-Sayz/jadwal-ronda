# Membuat file SVG logo di assets/icon/. Pakai: python tool/buat_logo.py assets/icon
# Lalu render SVG ke PNG 1024x1024 (misalnya Chrome headless) dan jalankan
# `flutter pub run flutter_launcher_icons`.
import sys, pathlib
out = pathlib.Path(sys.argv[1])
DEFS = '''<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="#1A237E"/><stop offset="1" stop-color="#3F51B5"/></linearGradient>
<linearGradient id="bambu" x1="0" y1="0" x2="1" y2="0">
<stop offset="0" stop-color="#F6C453"/><stop offset="0.55" stop-color="#E9A23B"/><stop offset="1" stop-color="#C77D22"/></linearGradient>
<mask id="sabit"><rect width="1024" height="1024" fill="white"/><circle cx="408" cy="336" r="84" fill="black"/></mask>
<mask id="celah"><rect width="1024" height="1024" fill="white"/><rect x="522" y="462" width="36" height="210" rx="18" fill="black"/></mask>
</defs>'''

def art(mono=False):
    c = lambda col: '#FFFFFF' if mono else col
    def star(x, y, s):
        return (f'<path d="M{x},{y-s} Q{x},{y} {x+s},{y} Q{x},{y} {x},{y+s} '
                f'Q{x},{y} {x-s},{y} Q{x},{y} {x},{y-s}Z" fill="{c("#FFF3C4")}"/>')
    p = [f'<circle cx="360" cy="372" r="96" fill="{c("#FFF3C4")}" mask="url(#sabit)"/>',
         star(300, 560, 34), star(460, 262, 24), star(706, 330, 20),
         # tali dan cincin gantungan
         f'<line x1="540" y1="366" x2="540" y2="304" stroke="{c("#F6E3B4")}" stroke-width="16" stroke-linecap="round"/>',
         f'<circle cx="540" cy="282" r="20" fill="none" stroke="{c("#F6E3B4")}" stroke-width="14"/>']
    if mono:
        p.append('<rect x="466" y="360" width="148" height="410" rx="64" fill="#FFFFFF" mask="url(#celah)"/>')
    else:
        p += ['<rect x="466" y="360" width="148" height="410" rx="64" fill="url(#bambu)"/>',
              '<rect x="466" y="418" width="148" height="14" fill="#B86E1C" opacity="0.55"/>',
              '<rect x="466" y="704" width="148" height="14" fill="#B86E1C" opacity="0.55"/>',
              '<rect x="522" y="462" width="36" height="210" rx="18" fill="#3B2410"/>']
    # pemukul (diberi jarak dari badan)
    p += [f'<line x1="752" y1="694" x2="676" y2="606" stroke="{c("#B07A3E")}" stroke-width="28" stroke-linecap="round"/>',
          f'<circle cx="664" cy="590" r="38" fill="{c("#7A4A22")}"/>']
    return '\n'.join(p)

def svg(inner, bg=True, scale=1.0):
    b = '<rect width="1024" height="1024" fill="url(#bg)"/>' if bg else ''
    # titik tengah karya ~ (508,520); skala di sekitar titik tengah kanvas
    g = f'<g transform="translate(512 512) scale({scale}) translate(-508 -520)">{inner}</g>' if inner else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" '
            f'viewBox="0 0 1024 1024">{DEFS}{b}{g}</svg>')

files = {'logo.svg': svg(art(), scale=1.4),          # logo utama + ikon Android lama
         'icon_fg.svg': svg(art(), bg=False, scale=1.1),        # adaptive foreground (zona aman)
         'icon_bg.svg': svg('', bg=True),
         'icon_mono.svg': svg(art(mono=True), bg=False, scale=1.1)}
for n, s in files.items():
    (out / n).write_text(s, encoding='utf-8')
print('ok')
