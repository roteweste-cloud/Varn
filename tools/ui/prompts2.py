"""Zweite Runde: Vorlagen und Prompts fuer Faehigkeiten, Passive, Werte, Oberflaeche und Ganzfiguren.
Aufruf: python tools/ui/prompts2.py   schreibt art_raw/gemini/vorlagen2/ und art_raw/gemini/prompts2.html"""
import base64, html, io
from pathlib import Path
import numpy as np
from PIL import Image
from boegen import *
from prompts import KOPF, FUSS
from symbole import C
W = Path(__file__).resolve().parents[2]; Z = W / 'art_raw/gemini'; V = Z / 'vorlagen2'; U = W / 'art/ui'; GRUND = (18, 24, 28)
ZEIT = "a classic late-1990s isometric fantasy role-playing game"
STIL2 = "Image 2 is the style sample: finished paintings of the same game. Match their painting technique, light, contrast and dark rich colours exactly, but do not copy their content."
NIE = "No text, no letters, no numbers, no signature, no watermark. Avoid: 3D render, vector art, flat icon, mobile game look, cartoon, neon glow."
def kachelstil(n, sp, ze, passiv):
    return (f"Hand-painted {'passive talent' if passiv else 'spell and combat skill'} icon sheet for {ZEIT}, traditional oil and gouache with visible brushwork, like the painted spell icons and portraits of that era.\n\n"
     f"Image 1 is the exact layout: {n} square tiles, {sp} columns and {ze} rows, separated by thin straight black lines. Keep number, size and position of all tiles and of the black lines exactly as they are. "
     + ("The tiles in it are empty and only show the place and the colour. Paint one motif into each tile. " if passiv else "The symbols in it are crude placeholders. Repaint every tile completely, following the list below. ") + STIL2 + "\n\n"
     "Every tile is a small complete painting that fills its square edge to edge. One single large motif in the centre, filling about two thirds, against a dark, simple, smoky background. Strong contrast of light and dark, warm light from the upper left, the glow in the colour named in the list, corners darker. "
     "It must be recognisable at the size of a fingernail: big clear shapes, nothing tiny. "
     + ("These are quiet, permanent talents: calmer than combat skills, almost in one colour with bronze accents, no explosions of light. The corners of each tile will be cut off, so keep them dark and empty. " if passiv else "")
     + "No frames, no borders and no rounded corners inside the tiles. " + NIE + "\nFormat " + ('3:2' if (sp, ze) == (6, 4) else '5:4') + " landscape, highest resolution.\n\nThe tiles, row by row from left to right:")
WSTIL = (f"Sheet of small painted emblems for the character screen of {ZEIT}, traditional oil and gouache, hand-painted like the item illustrations of that era.\n\nImage 1 is the exact layout: 30 separate objects in a strict grid of 6 columns and 5 rows. Keep number and position exactly. The symbols in it are crude placeholders, repaint every one completely, following the list below. " + STIL2 + "\n\n"
 "One object centred in each cell with generous empty space around it, all of about the same size, nothing touches a neighbour. They will be shown very small: bold simple silhouettes, bright highlights, saturated colours, no thin details. Background everywhere the same perfectly flat very dark blue-grey (#12181C), no grid lines, no shadows on the ground, no frames. " + NIE + "\nFormat 5:4 landscape, highest resolution.\n\nThe objects, row by row from left to right:")
def uistil(q):
    id, t, f, sp, ze, art, text, teile = q; vor = id != 'ui7'
    s = f"Hand-painted interface graphics for {ZEIT} that takes place in a drowned North Sea town: worn bronze with verdigris in the grooves, dark slate, old leather, traces of sea salt. Rich, heavy, hand-crafted, painted in oil and gouache with crisp edges and convincing metal highlights, warm light from the upper left.\n\n"
    if vor: s += "Image 1 shows the exact layout, shapes and proportions as crude computer graphics. Keep every shape, size and position, but repaint everything as beautiful, detailed, hand-crafted material. "
    s += (STIL2 if vor else STIL2.replace('Image 2', 'The attached image')) + "\n\n" + text + "\n"
    s += '\n'.join(f'- {b[0].upper() + b[1:]}.' for _, b in teile if b) + "\n\n"
    if art in ('rahmen', 'dinge') and id != 'ui8': s += "Background, and everything inside the empty frames: perfectly flat very dark blue-grey (#12181C), no shadow, no glow, no texture. " if art == 'rahmen' else "Background everywhere perfectly flat very dark blue-grey (#12181C), no shadow, no glow. Nothing touches a neighbour. "
    return s + "Seen exactly from the front, no perspective, perfectly symmetrical and straight. " * (art in ('rahmen', 'dinge')) + NIE + f"\nFormat {f}, highest resolution."
FSTIL = (f"Full-body character painting for the inventory screen of {ZEIT}, traditional oil and gouache by a master fantasy book-cover painter.\n\nThe attached image shows on the left the finished portrait of the character, on the right a rough 3D figure. Paint exactly this person from the portrait: same face, hair, age, clothing and materials, same painting technique, light and colours. Take only the full outfit below the chest and the boots from the 3D figure, but paint them realistic and detailed, not in its smooth 3D look.\n\n"
 "One single figure standing upright and relaxed, whole body from head to boots, front view turned slightly to the viewer's left, arms hanging a little away from the body, hands empty, no weapon. Realistic adult proportions, about seven and a half heads tall. The figure fills almost the full height, a little space above the head and below the boots. "
 "Background everywhere perfectly flat very dark blue-grey (#12181C), no ground, no shadow on the ground, no objects. " + NIE + "\nPortrait format 2:3, highest resolution.")
def liste(l, sp, farbe=True): return '\n'.join(f"Row {i // sp + 1}:\n" + '\n'.join(f"{i + j + 1}. {x[-1]}" + (f" ({FARBE[x[1]]})" if farbe else '') for j, x in enumerate(l[i:i + sp])) for i in range(0, len(l), sp))
def sym(n): p = U / f'symbol/{n}.png'; return Image.open(p).convert('RGBA') if p.exists() else None
def kachelbild(farbe, k, stark=1.0):
    y, x = np.mgrid[:k, :k] / k - .5; g = np.exp(-(x * x + y * y) / .10); c = np.array(C[farbe]); a = (.05 + .02 * c) + g[..., None] * c * .30 * stark; return Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'))
def kachelvorlage(l, sp, ze, mit):
    b, h = FORMAT[(sp, ze)]; im = Image.new('RGB', (b, h), 'black')
    for (x, y, k), q in zip(kacheln(sp, ze, b, h), l):
        k = round(k); t = kachelbild(q[1], k, 1.0 if mit else 1.5); s = sym({'ausweichen': 'rollen', 'gesperrt': 'schloss'}.get(q[0], q[0])) if mit else None
        if s: g = round(k * .72); s = s.resize((g, g), Image.LANCZOS); t.paste(s, ((k - g) // 2, (k - g) // 2), s)
        im.paste(t, (round(x), round(y)))
    return im
def zellen(sp, ze, b, h): return [(b * (i % sp) / sp, h * (i // sp) / ze, b / sp, h / ze) for i in range(sp * ze)]
def wertevorlage(l):
    b, h = 2000, 1600; im = Image.new('RGB', (b, h), GRUND)
    for (x, y, w, q), e in zip(zellen(6, 5, b, h), l): s = sym(e[0]).resize((230, 230), Image.LANCZOS); im.paste(s, (round(x + (w - 230) / 2), round(y + (q - 230) / 2)), s)
    return im
MASS = {'1:1': (1800, 1800), '4:3': (2000, 1500), '3:4': (1350, 1800)}
def teil(n):
    p = U / f'{n}.png'; p = p if p.exists() else U / f'symbol/{n}.png'; return Image.open(p).convert('RGBA')
def uivorlage(q):
    id, t, f, sp, ze, art, text, teile = q; b, h = MASS[f]; im = Image.new('RGB', (b, h), GRUND if art != 'stoff' else (0, 0, 0))
    if id == 'ui8':
        s = Image.open(U / 'pergament.png').convert('RGB').resize((1160, 1600)); r = Image.open(U / 'buchrand.png').convert('RGBA'); g = Image.new('RGBA', (1240, 1690)); m = Image.new('RGBA', (1160, 1600)); m.paste(s, (0, 0)); g.paste(m.crop((0, 0, 1080, 1530)), (80, 80))
        e = 160; k = 320
        for sx, dx, wx, zx in ((0, 0, 80, e), (80, e, 240, 1240 - 2 * e), (320, 1240 - e, 80, e)):
            for sy, dy, wy, zy in ((0, 0, 80, e), (80, e, 240, 1690 - 2 * e), (320, 1690 - e, 80, e)):
                if (sx, sy) != (80, 80): u = r.crop((sx, sy, sx + wx, sy + wy)).resize((zx, zy), Image.LANCZOS); g.paste(u, (dx, dy), u.getchannel('A').point(lambda v: 255 if v > 90 else 0))
        im.paste(g, (55, 55), g); return im
    for (x, y, w, k), (n, _) in zip(zellen(sp, ze, b, h), teile):
        s = teil(n)
        if art == 'stoff': im.paste(s.convert('RGB').resize((round(w) - 12, round(k) - 12), Image.LANCZOS), (round(x) + 6, round(y) + 6)); continue
        if n == 'fuellung': s = s.resize((256, 48))
        if n == 'trenner': s = s.resize((960, 60))
        anteil = .94 if sp == 1 else .86 if id == 'ui3' else .80; gr = {'k_start': 1, 'k_ult': .95, 'k_skill': .80, 'k_gross': .82, 'k_regel': .90, 'k_synergie': .82, 'k_mittel': .62, 'k_attribut': .62, 'k_klein': .40}.get(n, 1); z = min(w * anteil * gr / s.width, k * anteil * gr / s.height); s = s.resize((round(s.width * z), round(s.height * z)), Image.LANCZOS)
        im.paste(s, (round(x + (w - s.width) / 2), round(y + (k - s.height) / 2)), s)
    return im
def stilbild():
    e = Z / 'fertig'; im = Image.new('RGB', (1600, 1200)); im.paste(Image.open(e / 'hedda.png').convert('RGB').resize((600, 800), Image.LANCZOS).crop((0, 0, 600, 600)), (0, 0)); im.paste(Image.open(e / 'turm.png').convert('RGB').resize((1000, 625), Image.LANCZOS).crop((0, 0, 1000, 600)), (600, 0)); im.paste(Image.open(e / 'flut.png').convert('RGB').resize((1000, 625), Image.LANCZOS).crop((0, 25, 1000, 625)), (0, 600))
    t = Image.new('RGB', (600, 600), GRUND)
    for i, n in enumerate(('siebenschlag', 'bronzering', 'schuppenrock', 'lotsenlicht')): d = Image.open(e / f'{n}.png').resize((270, 270), Image.LANCZOS); t.paste(d, (15 + i % 2 * 300, 15 + i // 2 * 300), d)
    im.paste(t, (1000, 600)); return im
def figurvorlage(id):
    im = Image.new('RGB', (1700, 1200), (46, 54, 58)); im.paste(Image.open(Z / f'fertig/{id}.png').convert('RGB').resize((900, 1200), Image.LANCZOS), (0, 0)); g = Image.open(W / f'art_raw/render/ganz_{id}.png').convert('RGBA'); g = g.resize((round(g.width * 1200 / g.height), 1200), Image.LANCZOS); x = 900 + (800 - g.width) // 2; im.paste(g, (x, 0), g); im.paste(Image.new('RGB', (4, 1200), 'black'), (900, 0)); return im
def main():
    V.mkdir(parents=True, exist_ok=True); o = []; n = 0
    def bild(im, name): im.save(V / f'{name}.jpg', quality=90); t = io.BytesIO(); g = im.copy(); g.thumbnail((1500, 1500), Image.LANCZOS); g.save(t, 'JPEG', quality=82); return 'data:image/jpeg;base64,' + base64.b64encode(t.getvalue()).decode()
    def fig(u, name, wort): return f'<figure><img alt="{wort}" src="{u}"><figcaption><a download="{name}.jpg" href="{u}">{wort} speichern</a></figcaption></figure>'
    def karte(titel, prompt, id, im=None):
        nonlocal n; n += 1; b = fig(bild(im, id), f'vorlage_{id}', 'Vorlage') if im else '<figure class="leer">nur das Stilbild anhängen</figure>'
        o.append(f'<section><label class="n"><input type="checkbox" id="r2c{n}"> {n:02d}</label><div class="t"><h3>{html.escape(titel)}</h3><pre id="p{n}">{html.escape(prompt)}</pre><button data-p="p{n}">Prompt kopieren</button> <span class="id">Name: {id}</span></div>{b}</section>')
    o.append('<h2>Das Stilbild</h2><p>Einmal speichern und bei Bild 1 bis 20 immer als <b>zweites</b> Bild anhängen. Es besteht aus deinen fertigen Bildern.</p><div class="stil">' + fig(bild(stilbild(), 'stilbild'), 'stilbild', 'Stilbild') + '</div>')
    o.append('<h2>Fähigkeiten (Bild 1 bis 5)</h2><p>104 Fähigkeiten, 20 oder 24 je Bogen. Anhängen: erst die Vorlage, dann das Stilbild.</p>')
    for id, t, sp, ze, l in F: karte(t, kachelstil(len(l), sp, ze, False) + '\n' + liste(l, sp), id, kachelvorlage(l, sp, ze, True))
    o.append('<h2>Passive (Bild 6 bis 10)</h2><p>150 benannte Knoten im Baum, 30 je Bogen. Sie erscheinen im Spiel klein, deshalb passen so viele auf ein Bild. Jede Spalte ist ein Pfad.</p>')
    for id, t, l in PASSIV: karte(t, kachelstil(30, 6, 5, True) + '\n' + liste(l, 6), id, kachelvorlage(l, 6, 5, False))
    o.append('<h2>Werte, Attribute, Reiter (Bild 11 und 12)</h2><p>Die kleinen Zeichen in Baum, Ausrüstung und Menü.</p>')
    for id, t, l in WERTE: karte(t, WSTIL + '\n' + liste(l, 6, False), id, wertevorlage(l))
    o.append('<h2>Oberfläche (Bild 13 bis 20)</h2><p>Wichtig ist hier, dass alles gerade und von vorn gemalt ist und die Rahmen innen leer bleiben. Ist etwas schief, lass es neu malen.</p>')
    for q in UI: karte(q[1], uistil(q), q[0], uivorlage(q) if q[0] != 'ui7' else None)
    o.append('<h2>Kür: Ganzfiguren (Bild 21 bis 30)</h2><p>Für die Ausrüstung. Dort stehen noch die 3D-Figuren, die neben den Porträts einfach wirken. Hier nur die eine Vorlage anhängen, <b>kein</b> Stilbild.</p>')
    for id, t in FIGUREN: karte(t, FSTIL, 'figur_' + id, figurvorlage(id))
    a = KOPF.index('<h1>'); kopf = KOPF[:a].replace('Varn: Bilder für Gemini', 'Varn: Bilder für Gemini, Runde 2').replace('.id{', '.stil{max-width:560px}.id{') + '''<h1>Varn: Runde 2, 20 Bilder und 10 zur Kür</h1><ol><li>Für jedes Bild einen <b>neuen Chat</b> öffnen.</li><li>Prompt kopieren, <b>zuerst die Vorlage, dann das Stilbild</b> anhängen, absenden.</li><li>Kurz prüfen: Stimmt die Zahl der Felder? Sind die schwarzen Stege gerade? Sonst neu malen lassen.</li><li>In voller Größe herunterladen und in den Ordner <b>art_raw/gemini/eingang</b> legen. Der Dateiname ist egal.</li></ol><p>Am besten mit Bild 1 anfangen und es mir einzeln geben. Stimmt der Stil im Spiel, passen auch die übrigen. Was fehlt, bleibt wie bisher gezeichnet.</p>'''
    (Z / 'prompts2.html').write_text(kopf + '\n'.join(o) + FUSS, encoding='utf8', newline='\n'); print(n, 'Prompts', round((Z / 'prompts2.html').stat().st_size / 1e6, 1), 'MB')
if __name__ == '__main__': main()
