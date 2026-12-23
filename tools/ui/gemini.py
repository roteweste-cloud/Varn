"""Baut Bilder aus Gemini ein: zuschneiden, Boegen in Einzelbilder trennen, Farben angleichen.
Aufruf: python tools/ui/gemini.py <datei>=<id> ...   id = Portraet (held, hedda ...), Gemaelde (titel, kai ...) oder bogen1 bis bogen5
Ergebnis nach art_raw/gemini/fertig/ und gleich weiter nach art/ui/. Danach tools/ui/einlesen.sh"""
import sys
from pathlib import Path
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from PIL import Image, ImageDraw
from prompts import P, D, G
import bilder
from stoff import weich
W = Path(__file__).resolve().parents[2]; F = W / 'art_raw/gemini/fertig'
PORTRAET = [p[0] for p in P]; GEMAELDE = [g[0] for g in G]
def schnitt(im, bv, oben):
    """Auf das Seitenverhaeltnis bv zuschneiden, oben = Anteil des Ueberstands, der oben wegfaellt"""
    b, h = im.size; nb, nh = (b, round(b / bv)) if b / h < bv else (round(h * bv), h); x = (b - nb) // 2; y = round((h - nh) * oben); return im.crop((x, y, x + nb, y + nh))
def angleichen(im, ziel_hell, ziel_streu, satt=.92, wie=.45):
    """Helligkeit und Kontrast halb an die Reihe heranruecken, Farben leicht daempfen"""
    a = np.asarray(im.convert('RGB'), float) / 255; l = a @ np.array([.3, .59, .11]); s = 1 + wie * (np.clip(ziel_streu / max(l.std(), .02), .6, 1.6) - 1); v = ziel_hell * wie + l.mean() * (1 - wie)
    n = np.clip((l - l.mean()) * s + v, 0, 1); a = a * (n / np.maximum(l, .004))[..., None]; g = (a @ np.array([.3, .59, .11]))[..., None]; return Image.fromarray((np.clip(g + (a - g) * satt, 0, 1) * 255).astype('uint8'))
def einzeln(datei, id):
    im = Image.open(datei).convert('RGB'); F.mkdir(parents=True, exist_ok=True)
    if id in PORTRAET: angleichen(schnitt(im.crop((round(im.width * .025), round(im.height * .02), round(im.width * .975), round(im.height * .97))), 3 / 4, .15), .25, .19).save(F / f'{id}.png'); bilder.portraet(id)
    else: angleichen(schnitt(im, 1.6, .4), .20 if id != 'titel' else .16, .15).save(F / f'{id}.png'); bilder.gebiet(id)
def frei(z):
    """Ein Feld vom glatten Grund loesen: Umriss deckend, weicher Lichtschein durchscheinend. Liefert Farbe, Deckung, Maske"""
    k = max(z.shape[0] // 30, 3); r = np.concatenate([z[:k].reshape(-1, 3), z[-k:].reshape(-1, 3), z[:, :k].reshape(-1, 3), z[:, -k:].reshape(-1, 3)]); gr = np.median(r, 0); streu = np.percentile(np.abs(r - gr).max(1), 95)
    d = weich(np.abs(z - gr).max(2), 1.2); g = np.stack([weich(z[..., i], 1.6) for i in range(3)], 2); kante = np.maximum(np.abs(np.diff(g, axis=0, append=g[-1:])).max(2), np.abs(np.diff(g, axis=1, append=g[:, -1:])).max(2))
    fest = (kante > .011) & (d > streu * 1.15 + .02) | (d > .42); im = Image.fromarray(np.pad((weich(fest.astype(float), 1.6) > .32).astype('uint8') * 255, 1)).copy(); ImageDraw.floodfill(im, (0, 0), 128); f = (np.asarray(im)[1:-1, 1:-1] != 128)
    f = f & (weich(f.astype(float), z.shape[0] / 110) > .22); al = np.clip((weich(f.astype(float), 1.3) - .35) / .5, 0, 1); schein = np.clip((d - streu * 1.15 - .012) / .5, 0, 1) * (weich(f.astype(float), z.shape[0] / 14) > .02)
    loch = weich(((d < streu * 1.3 + .012) & (kante < .006)).astype(float), 2.5) > .8; loch = weich((weich(loch.astype(float), z.shape[0] / 70) > .72).astype(float), z.shape[0] / 70) > .16; loch = loch & (d < streu * 1.3 + .03) & f; al = al * (1 - np.clip(weich(loch.astype(float), 1.3) * 2 - .6, 0, 1)); schein = np.where(loch, 0, schein)
    ges = np.maximum(al, schein); c = np.where((schein > al)[..., None], np.clip((z - gr * (1 - ges[..., None])) / np.maximum(ges, .02)[..., None], 0, 1), z); return c, ges, f
def bogen(datei, nr):
    im = Image.open(datei).convert('RGB'); a = np.asarray(im, float) / 255; h, b = a.shape[:2]; F.mkdir(parents=True, exist_ok=True); rand = max(b // 200, 2)
    for i, (id, _) in enumerate(D[nr - 1][1]):
        z = a[h * (i // 3) // 3 + rand:h * (i // 3 + 1) // 3 - rand, b * (i % 3) // 3 + rand:b * (i % 3 + 1) // 3 - rand]; z, al, m = frei(z)
        if m.mean() < .01: print('  leer:', id); continue
        y, x = np.where(m); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = int(max(y1 - y0, x1 - x0) * 1.06) + 2; cy, cx = (y0 + y1) // 2, (x0 + x1) // 2
        yy, xx = np.mgrid[:z.shape[0], :z.shape[1]]; rd = np.clip((s / 2 - np.maximum(abs(yy - cy), abs(xx - cx))) / (s * .11), 0, 1); al = np.where(m, al, al * rd)
        o = Image.fromarray((np.dstack([np.clip(z * 1.12, 0, 1), al]) * 255).astype('uint8')); o = o.crop((cx - s // 2, cy - s // 2, cx - s // 2 + s, cy - s // 2 + s)).resize((512, 512), Image.LANCZOS); o.save(F / f'{id}.png'); o.resize((320, 320), Image.LANCZOS).save(W / f'art/ui/ding/{id}.png', optimize=True)
        if y0 < 2 or x0 < 2 or y1 > z.shape[0] - 3 or x1 > z.shape[1] - 3: print('  ragt aus dem Feld:', id)
def los(q):
    datei, id = q.rsplit('=', 1); print(id, '<-', Path(datei).name)
    if id.startswith('bogen'): bogen(datei, int(id[5:]))
    elif id in PORTRAET + GEMAELDE: einzeln(datei, id)
    else: print('  unbekannt:', id)
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as p: list(p.map(los, sys.argv[1:]))
