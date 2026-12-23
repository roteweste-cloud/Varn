"""Porträts, Ganzfiguren und Gemälde nach art/ui/. Liegt ein Bild aus Gemini vor (art_raw/gemini/fertig/<id>.png), nimmt es Vorrang,
sonst entsteht ein Ersatz aus dem Render (art_raw/render) mit Malfilter. Aufruf: python tools/ui/bilder.py [ids ...]
Achtung: Die Portraets im Spiel kommen aus gemaltes.py. Danach dieses laufen lassen, sonst liegt wieder die alte Fassung im Spiel."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from PIL import Image
from stoff import *
W = Path(__file__).resolve().parents[2]; R = W / 'art_raw/render'; G = W / 'art_raw/gemini/fertig'; Z = W / 'art/ui'
def kasten(a, r):
    """Mittelwert ueber ein Fenster von r+1 Pixeln, rechts unten vom Punkt"""
    s = np.pad(a, ((r, r + 1), (r, r + 1)) + ((0, 0),) * (a.ndim - 2), 'edge').cumsum(0).cumsum(1); s = np.pad(s, ((1, 0), (1, 0)) + ((0, 0),) * (a.ndim - 2)); n = r + 1; q = (s[n:, n:] - s[:-n, n:] - s[n:, :-n] + s[:-n, :-n]) / (n * n); return q
def malen(a, r=4, scharf=6.0):
    """Kuwahara-Filter: vier Fenster je Punkt, das ruhigste zaehlt am meisten. Sieht aus wie Pinselstriche"""
    h, b = a.shape[:2]; m = kasten(a, r); v = np.maximum(kasten(a * a, r) - m * m, 0).sum(2) ** 0.5 + 1e-3; o = 0; g = 0
    for dy in (0, r):
        for dx in (0, r): w = v[dy:dy + h, dx:dx + b] ** -scharf; o = o + m[dy:dy + h, dx:dx + b] * w[..., None]; g = g + w
    return o / g[..., None]
def leinwand(a, n, staerke=0.03): return a * (1 + staerke * rauschen(*a.shape[:2], 5, n, 2, (1.0, 0.45)) + staerke * 0.8 * rauschen(*a.shape[:2], 60, n + 1, 4, (0.7, 1.3)))[..., None]
GRUND = {'held': (.20, .33, .36), 'schatten': (.24, .24, .32), 'glut': (.40, .22, .12), 'hedda': (.34, .26, .18), 'sefka': (.36, .30, .20), 'iven': (.14, .32, .32), 'dorrin': (.16, .26, .38), 'maren': (.20, .30, .30), 'pell': (.36, .28, .20), 'ollo': (.30, .24, .16), 'nele': (.18, .32, .28), 'harm': (.26, .22, .20), 'jonte': (.16, .30, .36), 'bente': (.34, .24, .16), 'bergerin': (.24, .28, .22), 'zoellner': (.16, .30, .22), 'wache': (.22, .24, .28), 'stimme': (.12, .26, .34)}
def grund(h, b, id, keim):
    """Gemalter Hintergrund: Wolken, Licht von oben links, dunkle Ecken"""
    k = np.array(GRUND[id.replace('_w', '')]); x, y = gitter(h, b); w = rauschen(h, b, 300, keim, 6, (1.3, 1.0)); l = np.exp(-(((x / b - .22) / .55) ** 2 + ((y / h - .22) / .5) ** 2)); c = k * (0.42 + 0.95 * l + 0.17 * w)[..., None]; return misch(c, F(.55, .44, .30) * 0.6, np.clip(l * 0.5 + w * 0.10, 0, 0.6))
def vignette(h, b, s=0.62): x, y = gitter(h, b); d = np.hypot((x / b - .47) * 1.05, (y / h - .42) * .95); return (1 - s * stufe(.38, .85, d))[..., None]
def portraet(id):
    ziel = Z / 'portraet' / f'{id}.webp'; H, B = 800, 600
    if (G / f'{id}.png').exists(): im = Image.open(G / f'{id}.png').convert('RGB'); im = im.resize((B, H), Image.LANCZOS); a = np.asarray(im, float) / 255; a = a * vignette(H, B, .30)
    else:
        q = Image.open(R / f'brust_{id}.png').convert('RGBA').crop((130, 70, 790, 950)).resize((B, H), Image.LANCZOS); q = np.asarray(q, float) / 255; al = q[..., 3]; keim = sum(map(ord, id)); g = grund(H, B, id, keim); sil = weich(al, 26) * .45; g = g * (1 - sil * (1 - al))[..., None]; f = q[..., :3]
        f = np.clip(f, 0, 1) ** 1.08 * F(1.05, 1.0, .93); a = g * (1 - al[..., None]) + f * al[..., None]; a = malen(a, 5, 5); a = a * .72 + malen(a, 2, 4) * .28; s = a + (a - weich(a, 2.2)) * .85; a = leinwand(np.clip(s, 0, 1), keim) * vignette(H, B)
        d = a.mean(2, keepdims=True); a = d + (a - d) * .92; a = np.clip(a * 1.12, 0, 1)
    ziel.parent.mkdir(parents=True, exist_ok=True); bild(a).convert('RGB').save(ziel, quality=90, method=6)
def ganz(id):
    q = Image.open(R / f'ganz_{id}.png').convert('RGBA'); a = np.asarray(q, float) / 255; al = a[..., 3]; f = a[..., :3]; f = np.where(al[..., None] > .02, f, 0); f = malen(f, 3, 5) * .6 + f * .4; im = bild(np.clip(f * 1.08, 0, 1), al); im = im.crop((100, 40, 1000, 1480)).resize((600, 960), Image.LANCZOS); (Z / 'figur').mkdir(parents=True, exist_ok=True); im.save(Z / 'figur' / f'{id}.webp', quality=90, method=6)
def gebiet(id):
    ziel = Z / 'gemaelde' / f'{id}.webp'; H, B = 1000, 1600; ziel.parent.mkdir(parents=True, exist_ok=True)
    if (G / f'{id}.png').exists(): a = np.asarray(Image.open(G / f'{id}.png').convert('RGB').resize((B, H), Image.LANCZOS), float) / 255
    else:
        a = np.asarray(Image.open(R / f"geb_{'turm' if id == 'titel' else id}.png").convert('RGB').resize((B, H), Image.LANCZOS), float) / 255; himmel = a[8, B // 2]; keim = sum(map(ord, id)); x, y = gitter(H, B)
        nah = np.abs(a - himmel).max(2) < .022; nah = np.minimum.accumulate(nah | (y < 12), 0); m = weich(nah.astype(float), 1.5); w = rauschen(H, B, 700, keim, 7, (1.9, .7)); w2 = rauschen(H, B, 260, keim + 1, 6, (2.0, .65)); mo = np.hypot(x / B - (.70 if id != 'kai' else .86), (y / H - .17) * .625); hell = np.exp(-(mo / .20) ** 2) * .75 + np.exp(-(mo / .055) ** 2) * .9
        warm = id in ('kai', 'flut'); c = misch(F(.030, .062, .080), F(.17, .25, .28) if not warm else F(.28, .22, .20), stufe(-1.1, 1.9, w + w2 * .45 + 1.2 * (y / H - .25))); c = c + (hell * (.35 + .22 * stufe(-1, 1.4, w2)))[..., None] * F(.62, .74, .74); c = misch(c, F(.90, .92, .84), stufe(.0235, .0205, mo) * .92); c = c + (np.random.default_rng(keim).random((H, B)) > .9996)[..., None] * .4 * (w < .2)[..., None]
        a = a ** .82 * 1.12; a = a + (weich(np.clip(a - .45, 0, 1), 14) * .9); a = a * (1 - m[..., None]) + c * m[..., None]; dunst = stufe(.30, .52, y / H) * stufe(.80, .55, y / H) * .16 * (1 + .5 * w2); a = misch(a, F(.20, .30, .32), np.clip(dunst, 0, 1)); a = malen(a, 5, 4) * .8 + malen(a, 2, 4) * .2; a = a + (a - weich(a, 2.5)) * .7; a = leinwand(np.clip(a, 0, 1), keim, .022) * vignette(H, B, .5)
        if id == 'titel': a = a[:, ::-1]
    bild(a).convert('RGB').save(ziel, quality=88, method=6)
P = [p.stem[6:] for p in sorted(R.glob('brust_*.png'))]; SP = ['held', 'held_w', 'schatten', 'schatten_w', 'glut', 'glut_w', 'hedda', 'sefka', 'iven', 'dorrin']; GB = ['titel', 'kai', 'watt', 'markt', 'archiv', 'turm', 'flut']
def los(t): globals()[t[0]](t[1])
if __name__ == '__main__':
    nur = sys.argv[1:]; li = [(f, i) for f, l in (('portraet', P), ('ganz', SP), ('gebiet', GB)) for i in l if not nur or i in nur]
    with ProcessPoolExecutor(5) as p: list(p.map(los, li))
    print(len(li), 'Bilder')
