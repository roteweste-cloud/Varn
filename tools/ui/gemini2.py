"""Baut die zweite Runde aus Gemini ein (Faehigkeiten, Passive, Werte, Oberflaeche, Ganzfiguren).
Aufruf in tools/ui: python gemini2.py <datei>=<id> ...   id = skills1 bis 5, passive1 bis 5, werte1/2, ui1 bis ui8, figur_<name>
[--nach <ordner>] schreibt zur Probe woandershin. Danach tools/ui/einlesen.sh. Rueckweg fuer die Oberflaeche: rahmen.py und symbole.py neu laufen lassen."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from boegen import *
from gemini import frei
from stoff import weich
W = Path(__file__).resolve().parents[2]; U = W / 'art/ui'
SEITE = 224; LOCH = ('tafel', 'rahmen_gross', 'leiste', 'ring'); VORN = {'leben': ['leben_p'], 's_schutz': ['schutz']}
RAR = [(0.66, 0.66, 0.62), (0.34, 0.70, 0.66), (0.98, 0.74, 0.34), (0.98, 0.40, 0.20)]
hell = lambda a: a @ np.array([.3, .59, .11])
def zahl(a): return Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'))
def stege(profil, soll, weite):
    """Dunkelste Stelle nahe jeder erwarteten Fuge suchen, danach alle auf ein gleichmaessiges Raster legen"""
    p = np.convolve(np.pad(profil, 4, 'edge'), np.ones(9) / 9, 'valid'); i = np.arange(1, len(soll) + 1); g = []
    for s in soll: a = max(int(s - weite), 0); f = p[a:int(s + weite)]; m = np.where(f <= f.min() + .004)[0]; g.append(a + m.mean())
    g = np.array(g); k = np.polyfit(i, g, 1); abw = np.abs(np.polyval(k, i) - g).max(); return k[0], k[1], abw
def kachelbogen(im, l, sp, ze, ziel):
    a = np.asarray(im, float) / 255; h, b = a.shape[:2]; r = kacheln(sp, ze, b, h); k = r[0][2]; s = .012 * b; g = hell(a); weiss = np.median(g[:6]) > .8   # Gemini malt die Stege manchmal weiss
    if weiss: g = 1 - g
    x0, y0 = r[0][0], r[0][1]; px, bx, ax = stege(g[int(y0):int(y0 + ze * (k + s))].mean(0), [x0 + i * (k + s) - s / 2 for i in range(1, sp)], b * .022); py, by, ay = stege(g[:, int(x0):int(x0 + sp * (k + s))].mean(1), [y0 + i * (k + s) - s / 2 for i in range(1, ze)], b * .022)
    if max(ax, ay) > b * .006: print('  Stege ungleichmaessig, bitte ansehen:', round(ax), round(ay))
    (ziel / 'kachel').mkdir(parents=True, exist_ok=True); n = SEITE; y, x = np.mgrid[:n, :n] / (n - 1); rand = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)); dkl = np.clip(rand / .05, 0, 1) ** .6 * .75 + .25
    for i, (id, *_) in enumerate(l):
        q = s * .5 + px * (.030 if weiss else .010); X = bx + px * (i % sp) + q; Y = by + py * (i // sp) + q; t = im.crop((round(X), round(Y), round(X + px - 2 * q), round(Y + py - 2 * q))).resize((n, n), Image.LANCZOS); t = np.asarray(t, float) / 255
        if t.std() < .02 and id != 'leer': print('  fast leer:', id)
        zahl(t * dkl[..., None]).save(ziel / f'kachel/{id}.webp', quality=90, method=6)
def zuschnitt(c, al, m, rand=0.0):
    y, x = np.where(m); d = int(rand * max(np.ptp(y), np.ptp(x))); s = np.s_[max(y.min() - d, 0):y.max() + 1 + d, max(x.min() - d, 0):x.max() + 1 + d]; return Image.fromarray((np.dstack([np.clip(c[s], 0, 1), al[s]]) * 255).astype('uint8'))
def einpassen(o, b, h):
    z = min(b / o.width, h / o.height); o = o.resize((max(round(o.width * z), 1), max(round(o.height * z), 1)), Image.LANCZOS); g = Image.new('RGBA', (b, h)); g.paste(o, ((b - o.width) // 2, (h - o.height) // 2)); return g
def feld(a, i, sp, ze): h, b = a.shape[:2]; r = max(b // 250, 2); return a[h * (i // sp) // ze + r:h * (i // sp + 1) // ze - r, b * (i % sp) // sp + r:b * (i % sp + 1) // sp - r]
def werte(im, l, ziel):
    a = np.asarray(im, float) / 255; (ziel / 'symbol').mkdir(parents=True, exist_ok=True)
    for i, (id, _) in enumerate(l):
        c, al, m = frei(feld(a, i, 6, 5))
        if m.mean() < .01: print('  leer:', id); continue
        o = einpassen(zuschnitt(c * 1.15, al, m, .03), 160, 160)
        for n in [id] + VORN.get(id, []): o.save(ziel / f'symbol/{n}.png', optimize=True)
def voll(m):
    """Umriss samt Innerem deckend"""
    return np.clip((weich(m.astype(float), 1.3) - .35) / .5, 0, 1)
def heller(o, ton=(1.0, .80, .46)):
    a = np.asarray(o, float) / 255; l = hell(a[..., :3])[..., None]; w = np.clip((weich(a[..., 1] - a[..., 2], 1.5)[..., None] - .01) / .07, 0, 1); c = a[..., :3] * (1 - w) + w * np.clip(a[..., :3] * 1.25 + l ** .8 * np.array(ton) * .42 + np.array(ton) * .05, 0, 1); return Image.fromarray((np.dstack([c, a[..., 3]]) * 255).astype('uint8'))
def tonen(o, ton):
    """Rahmen eines Platzes in der Farbe der Seltenheit, die Mitte nur angehaucht"""
    a = np.asarray(o, float) / 255; h, b = a.shape[:2]; y, x = np.mgrid[:h, :b]; r = np.minimum(np.minimum(x / b, 1 - x / b), np.minimum(y / h, 1 - y / h)); t = np.clip((.12 - r) / .03, 0, 1)[..., None]; l = hell(a[..., :3])[..., None]; f = np.array(ton); c = a[..., :3] * (1 - t) + np.clip(l * 1.7, 0, 1) ** .85 * f * t; m = np.exp(-(((x / b - .5) / .32) ** 2 + ((y / h - .5) / .32) ** 2))[..., None]
    return Image.fromarray((np.dstack([np.clip(c + m * f * .10 * (1 - t), 0, 1), a[..., 3]]) * 255).astype('uint8'))
def nahtlos(a):
    """Groben Helligkeitsverlauf herausrechnen und die Raender ineinander blenden"""
    n = a.shape[0]; g = np.stack([weich(np.pad(a[..., i], n // 4, 'reflect'), n / 7)[n // 4:-(n // 4), n // 4:-(n // 4)] for i in range(3)], 2); a = a / np.maximum(g, .004) * a.mean((0, 1))
    for ax in (0, 1):
        v = np.roll(a, n // 2, ax); x = np.abs(np.arange(n) / (n - 1) - .5) * 2; t = np.clip((x - .62) / .30, 0, 1); t = t * t * (3 - 2 * t); t = t.reshape((-1, 1, 1) if ax == 0 else (1, -1, 1)); a = a * (1 - t) + v * t
    return a
def neunfach(o, e, b, h):
    """Rahmen auf ein anderes Format bringen, Ecken e bleiben"""
    g = Image.new('RGBA', (b, h)); B, H = o.size
    for sx, dx, sw, dw in ((0, 0, e, e), (e, e, B - 2 * e, b - 2 * e), (B - e, b - e, e, e)):
        for sy, dy, sh, dh in ((0, 0, e, e), (e, e, H - 2 * e, h - 2 * e), (H - e, h - e, e, e)): g.paste(o.crop((sx, sy, sx + sw, sy + sh)).resize((dw, dh), Image.LANCZOS), (dx, dy))
    return g
def tau(o, e=120):
    """Kanten des Prunkrahmens zwischen den Ecken auf ganze Windungen des Taus bringen, damit das Spiel sie wiederholen kann"""
    a = np.asarray(o, float).copy(); n = a.shape[0] - 2 * e
    for dreh in range(4):
        k = a[:e, e:-e].copy(); l = hell(k[22:58, :, :3]); l -= l.mean(1, keepdims=True); w = max((float((l[:, :-j] * l[:, j:]).mean()), j) for j in range(n // 20 * 14, n // 20 * 19))[1]
        t = np.asarray(Image.fromarray(np.clip(k[:, :w], 0, 255).astype('uint8')).resize((n, e), Image.LANCZOS), float); a[:e, e:-e] = t; a = np.rot90(a).copy()
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'))
# Masse nach den gelieferten Bildern, sonst gilt das Mass des gezeichneten Teils
GROESSE = {'knopf': (412, 104), 'knopf_an': (412, 104), 'reiter': (400, 96), 'reiter_an': (400, 96), 'boss': (528, 128), 'tafel': (640, 640), 'ring': (560, 560), 'rahmen_gross': (456, 552), 'trenner': (372, 60), 'reihe': (400, 114), 'reihe_an': (400, 114), 'k_start': (208, 208), 'k_ult': (208, 208), 'k_skill': (152, 152), 'k_gross': (128, 146), 'k_regel': (176, 176), 'k_synergie': (144, 144), 'k_mittel': (88, 88), 'k_attribut': (96, 96), 'k_klein': (60, 60)}
def _filter(m, r, art): return np.asarray(Image.fromarray(m.astype('uint8') * 255).filter(art(2 * r + 1))) > 127
def _aussen(m):
    """Alles, was vom Rand her erreichbar ist, ohne m zu beruehren"""
    z = Image.fromarray(np.pad(m, 1).astype('uint8') * 255).copy(); ImageDraw.floodfill(z, (0, 0), 128); return np.asarray(z)[1:-1, 1:-1] == 128
def _inseln(m):
    """Zusammenhaengende Flaechen einer kleinen Maske: Liste von (ys, xs)"""
    m = m.copy(); h, b = m.shape; l = []
    for y0, x0 in zip(*np.where(m)):
        if not m[y0, x0]: continue
        m[y0, x0] = False; st = [(y0, x0)]; q = []
        while st:
            y, x = st.pop(); q.append((y, x))
            for v in range(max(y - 1, 0), min(y + 2, h)):
                for u in range(max(x - 1, 0), min(x + 2, b)):
                    if m[v, u]: m[v, u] = False; st.append((v, u))
        l.append(np.array(q))
    return l
def formen(a, sp, ze):
    """Teile auf einfarbigem Grund als zusammenhaengende Formen finden. Je Feld: Farbe, Deckkraft mit Innerem, Deckkraft mit Loch, Anteil des Lochs"""
    h, b = a.shape[:2]; g = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), 0); w = np.stack([weich(a[..., i], b / 1600) for i in range(3)], 2); d = np.abs(w - g).max(2)
    r = max(round(b / 340), 2); m = np.pad(d > .045, 12); m = _filter(_filter(m, r, ImageFilter.MaxFilter), r, ImageFilter.MinFilter)[12:-12, 12:-12]; k = max(b // 340, 2); hk, bk = h // k, b // k
    klein = m[:hk * k, :bk * k].reshape(hk, k, bk, k).mean((1, 3)) > .3; teile = {}; aus = {}
    for q in _inseln(klein):
        if len(q) > 6: teile.setdefault(int(q[:, 0].mean() * ze / hk) * sp + int(q[:, 1].mean() * sp / bk), []).append(q)
    for i, l in teile.items():
        q = np.concatenate(l); t = np.zeros((hk + 2, bk + 2), bool); t[q[:, 0], q[:, 1]] = True; t = np.kron(_filter(t, 1, ImageFilter.MaxFilter), np.ones((k, k), bool))[:h, :b]
        t = t & m[:t.shape[0], :t.shape[1]]; y, x = np.where(t); q = np.s_[max(y.min() - 2, 0):y.max() + 3, max(x.min() - 2, 0):x.max() + 3]; o = ~_aussen(t[q]); H, B = o.shape
        z = Image.fromarray(((d[q] < .035) & o).astype('uint8') * 255).copy(); loch = np.zeros_like(o)
        if z.getpixel((B // 2, H // 2)): ImageDraw.floodfill(z, (B // 2, H // 2), 128); loch = _filter(~_aussen(np.asarray(z) == 128), 1, ImageFilter.MaxFilter)
        o = _filter(o, 1, ImageFilter.MinFilter); aus[i] = a[q], voll(o), voll(o & ~loch), loch.mean()
    return aus
def ui(im, q, ziel):
    id, _, _, sp, ze, art, _, teile = q; a = np.asarray(im, float) / 255; ziel.mkdir(parents=True, exist_ok=True)
    if id == 'ui7':
        (ziel / 'gemaelde').mkdir(exist_ok=True); z = im.width / im.height; r0 = round(im.height * .055); im = im.crop((r0, r0, im.width - r0, im.height - r0)); z = im.width / im.height; b = np.asarray(im.resize((2048, round(2048 / z)), Image.LANCZOS), float) / 255; h, w = b.shape[:2]; y, x = np.mgrid[:h, :w]; r = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / h; b = b * min(.13 / max(hell(b).mean(), .02), 1.6); Image.fromarray((np.dstack([np.clip(b, 0, 1), np.clip(r / .12, 0, 1)]) * 255).astype('uint8')).save(ziel / 'gemaelde/seekarte.webp', quality=86, method=6); return
    if id == 'ui8': c, _, m = frei(a); zuschnitt(c, voll(m), m).resize((900, 1200), Image.LANCZOS).save(ziel / 'seite.webp', quality=90, method=6); return
    fo = {} if art == 'stoff' else formen(a, sp, ze)
    for i, (n, _) in enumerate(teile):
        z = feld(a, i, sp, ze); p = U / f'{n}.png'; alt = Image.open(p if p.exists() else U / f'symbol/{n}.png'); B, H = alt.size
        if art == 'stoff':
            k = min(z.shape[:2]); d = k // 40; t = np.asarray(zahl(z[d:k - d, d:k - d]).resize((1024, 1024), Image.LANCZOS), float) / 255; t = nahtlos(t); v = np.asarray(alt.convert('RGB'), float) / 255; l0, l1 = hell(t), hell(v); f = l1.mean() / max(l0.mean(), .01); t = t * f; t = t.mean((0, 1)) + (t - t.mean((0, 1))) * min(1.5 * l1.std() / max(l0.std() * f, .004), 1.0); zahl(t).save(ziel / f'{n}.png', optimize=True); continue
        if i not in fo: print('  fehlt:', n); continue
        c, al, mit, loch = fo[i]
        if n in LOCH:
            al = mit
            if loch < .15: print('  Rahmen innen nicht leer:', n)
        o = Image.fromarray((np.dstack([c, al]) * 255).astype('uint8')); B, H = GROESSE.get(n, (B, H)); v = o.width / o.height * H / B
        if abs(v - 1) > .06 and n not in ('haken', 'm_auftrag', 'fuellung', 'punkt', 'zeiger'): print('  verzerrt: %s %dx%d nach %dx%d' % (n, *o.size, B, H))
        if n == 'fuellung': o = o.crop((round(o.width * .22), round(o.height * .24), round(o.width * .78), round(o.height * .76)))
        o = einpassen(o, B, H) if n in ('zeiger', 'haken', 'punkt', 'm_auftrag') else o.resize((B, H), Image.LANCZOS)
        if n == 'tafel': o = tau(o)
        if n == 'leiste': neunfach(o, 32, 132, 168).save(ziel / 'rahmen_klein.png', optimize=True)
        if n == 'zeiger':
            for f2, s in (('zeiger', 40), ('zeiger_gross', 72)): o2 = Image.fromarray((np.dstack([c, al]) * 255).astype('uint8')); z2 = s / max(o2.size); o2 = o2.resize((round(o2.width * z2), round(o2.height * z2)), Image.LANCZOS); g = Image.new('RGBA', (s, s)); g.paste(o2, (0, 0)); g.save(ziel / f'{f2}.png')
            continue
        if n == 'fuellung': o = zahl(np.repeat(hell(np.asarray(o.convert('RGB'), float) / 255)[..., None], 3, 2) * 1.15)
        if n in ('haken', 'punkt', 'm_auftrag'): (ziel / 'symbol').mkdir(exist_ok=True); o.save(ziel / f'symbol/{n}.png', optimize=True); continue
        o.save(ziel / f'{n}.png', optimize=True)
        if n.startswith('k_'): heller(o).save(ziel / f'{n}_an.png', optimize=True)
        if n == 'platz':
            for j, f in enumerate(RAR): tonen(o, f).save(ziel / f'platz_{j}.png', optimize=True)
def figur(im, id, ziel):
    c, al, m = frei(np.asarray(im, float) / 255); o = zuschnitt(c * 1.06, al, m); z = min(900 / o.height, 560 / o.width); o = o.resize((round(o.width * z), round(o.height * z)), Image.LANCZOS); g = Image.new('RGBA', (600, 960)); g.paste(o, ((600 - o.width) // 2, 938 - o.height)); (ziel / 'figur').mkdir(parents=True, exist_ok=True); g.save(ziel / f'figur/{id}.webp', quality=90, method=6)
def los(q):
    datei, id, ziel = q; im = Image.open(datei).convert('RGB'); ziel = Path(ziel); print(id, '<-', Path(datei).name)
    for i, _, sp, ze, l in F:
        if i == id: return kachelbogen(im, l, sp, ze, ziel)
    for i, _, l in PASSIV:
        if i == id: return kachelbogen(im, l, 6, 5, ziel)
    for i, _, l in WERTE:
        if i == id: return werte(im, l, ziel)
    for u in UI:
        if u[0] == id: return ui(im, u, ziel)
    if id.startswith('figur_'): return figur(im, id[6:], ziel)
    print('  unbekannt:', id)
if __name__ == '__main__':
    a = sys.argv[1:]; ziel = U
    if '--nach' in a: i = a.index('--nach'); ziel = Path(a[i + 1]); a = a[:i] + a[i + 2:]
    with ProcessPoolExecutor(5) as p: list(p.map(los, [(*q.rsplit('=', 1), str(ziel)) for q in a]))
