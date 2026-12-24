"""Bilder der Kampagne einbauen: python tools/ui/boegen5.py [name ...]   liest art_raw/gemini/runde5/<name>.*, Namen wie in prompts6.WER und prompts5.BILD
Boegen werden an den dunklen Trennlinien in sechs Portraets geteilt, Gemaelde und Karten auf 16:10 geschnitten. Danach tools/ui/einlesen.sh"""
import sys
from pathlib import Path
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
from prompts5 import BILD
from prompts6 import WER
from gemini import schnitt, angleichen
W = Path(__file__).resolve().parents[2]; R = W / 'art_raw/gemini/runde5'; Z = W / 'art/ui'
def linie(hell, soll, weit):
    """Dunkelste Stelle in der Naehe der erwarteten Trennlinie"""
    a = max(int(soll - weit), 0); return a + int(np.argmin(hell[a:int(soll + weit)]))
def teile(name, datei):
    im = Image.open(datei).convert('RGB'); a = np.asarray(im.convert('L'), float); h, b = a.shape
    xs = [0, linie(a.mean(0), b / 3, b * .03), linie(a.mean(0), b * 2 / 3, b * .03), b]; ys = [0, linie(a.mean(1), h / 2, h * .04), h]; r = b // 160
    for i, id in enumerate(WER[name]):
        x, y = i % 3, i // 3; q = im.crop((xs[x] + r, ys[y] + r, xs[x + 1] - r, ys[y + 1] - r)); q = angleichen(schnitt(q, 3 / 4, .1), .25, .19).resize((600, 800), Image.LANCZOS); q.save(Z / f'portraet/{id}.webp', quality=88, method=6)
def los(name):
    d = [p for p in R.glob(name + '.*')]
    if not d: return f'{name}: fehlt'
    if name in WER: teile(name, d[0])
    else:
        im = Image.open(d[0]).convert('RGB'); k = name.startswith('karte_'); im = im.crop((round(im.width * .01), round(im.height * .01), round(im.width * .99), round(im.height * .99)))
        angleichen(schnitt(im, 1.6, .4), .30 if k else .20, .15).resize((1600, 1000), Image.LANCZOS).save(Z / f'gemaelde/{name}.webp', quality=86, method=6)
    return f'{name}: gut'
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as p: print('\n'.join(p.map(los, sys.argv[1:] or list(WER) + list(BILD))))
