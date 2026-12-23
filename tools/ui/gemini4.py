"""Baut Runde 4 aus Gemini ein: neue Gegenstaende und Bilder der grossen Baeume.
Aufruf in tools/ui: python gemini4.py <ordner mit dinge1.jpeg, kacheln1.jpeg ...> <boegen4.json aus prompts4.py> [bogen ...]
Danach tools/ui/einlesen.sh."""
import json, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
from gemini import frei
from gemini2 import kachelbogen, U
RASTER = {'dinge6': (3, 2)}
def dinge(im, ids, sp, ze):
    a = np.asarray(im, float) / 255; h, b = a.shape[:2]; rand = max(b // 200, 2)
    for i, id in enumerate(ids):
        z = a[h * (i // sp) // ze + rand:h * (i // sp + 1) // ze - rand, b * (i % sp) // sp + rand:b * (i % sp + 1) // sp - rand]; z, al, m = frei(z)
        if m.mean() < .01: print('  leer:', id); continue
        y, x = np.where(m); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = int(max(y1 - y0, x1 - x0) * 1.06) + 2; cy, cx = (y0 + y1) // 2, (x0 + x1) // 2
        yy, xx = np.mgrid[:z.shape[0], :z.shape[1]]; rd = np.clip((s / 2 - np.maximum(abs(yy - cy), abs(xx - cx))) / (s * .11), 0, 1); al = np.where(m, al, al * rd)
        o = Image.fromarray((np.dstack([np.clip(z * 1.12, 0, 1), al]) * 255).astype('uint8')).crop((cx - s // 2, cy - s // 2, cx - s // 2 + s, cy - s // 2 + s)).resize((320, 320), Image.LANCZOS); o.save(U / f'ding/{id}.png', optimize=True)
        if y0 < 2 or x0 < 2 or y1 > z.shape[0] - 3 or x1 > z.shape[1] - 3: print('  ragt aus dem Feld:', id)
def los(q):
    n, datei, ids = q; print(n, len(ids), flush=True); im = Image.open(datei).convert('RGB')
    if n.startswith('dinge'): dinge(im, ids, *RASTER.get(n, (4, 4)))
    else: kachelbogen(im, [(i,) for i in ids], 6, 5, U)
if __name__ == '__main__':
    o = Path(sys.argv[1]); l = json.load(open(sys.argv[2], encoding='utf-8'))
    with ProcessPoolExecutor(4) as p: list(p.map(los, [(n, o / f'{n}.jpeg', ids) for n, ids in l.items() if (o / f'{n}.jpeg').exists() and (len(sys.argv) < 4 or n in sys.argv[3:])]))
