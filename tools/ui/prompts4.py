"""Vierte Runde: neue Gegenstaende (4 x 4) und neue Baumbilder (6 x 5) fuer 2.0. Motive stehen in fehlende_dinge.md und fehlende_kacheln.md.
Aufruf: python tools/ui/prompts4.py <zielordner> [fehlende_dinge.md fehlende_kacheln.md]   schreibt je Bogen <id>.txt (Prompt), <id>.jpg (Vorlage), dazu stil_dinge.jpg, stil_kacheln.jpg und boegen4.json"""
import json, re, sys
from pathlib import Path
from PIL import Image, ImageDraw
from prompts import DSTIL
from prompts2 import kachelstil, kachelvorlage, GRUND, U
HIER = Path(__file__).resolve().parent
def liste(p): return [[c.strip() for c in z.strip().strip('|').split('|')] for z in Path(p).read_text(encoding='utf-8').splitlines() if z.startswith('| ') and not z.startswith('| ID')]
def zeilen(l, sp): return '\n'.join(f"Row {i // sp + 1}:\n" + '\n'.join(f"{i + j + 1}. {x[1]}" for j, x in enumerate(l[i:i + sp])) for i in range(0, len(l), sp))
def main():
    z = Path(sys.argv[1]); z.mkdir(parents=True, exist_ok=True); d = sys.argv[2] if len(sys.argv) > 2 else HIER / 'fehlende_dinge.md'; k = sys.argv[3] if len(sys.argv) > 3 else HIER / 'fehlende_kacheln.md'; b = {}
    dinge = [(q[0].strip('`'), q[2]) for q in liste(d)]; kach = [(q[0].strip('`'), q[2]) for q in liste(k)]
    # Stilproben aus fertigen Bildern des Spiels
    probe = ['bergersaebel', 'kielbeil', 'treibholzstab', 'schuppenrock', 'seestiefel', 'zollhaken', 'panzer', 'lotstab', 'perlmuttring']; im = Image.new('RGB', (1536, 1536), GRUND)
    for i, n in enumerate(probe):
        p = next((q for q in (U / f'ding/{n}.png', U / f'ding/{n}.webp') if q.exists()), None)
        if p: s = Image.open(p).convert('RGBA').resize((440, 440), Image.LANCZOS); im.paste(s, (512 * (i % 3) + 36, 512 * (i // 3) + 36), s)
    im.save(z / 'stil_dinge.jpg', quality=92); im = Image.new('RGB', (1500, 1000), 'black')
    for i, p in enumerate(sorted((U / 'kachel').glob('*_k*.webp'))[::9][:24] or sorted((U / 'kachel').glob('*.webp'))[::13][:24]): im.paste(Image.open(p).convert('RGB').resize((240, 240), Image.LANCZOS), (5 + 250 * (i % 6), 5 + 250 * (i // 6)))
    im.save(z / 'stil_kacheln.jpg', quality=92)
    for i in range(0, len(dinge), 16):
        l = dinge[i:i + 16]; id = f'dinge{i // 16 + 1}'; b[id] = [q[0] for q in l]; ze = -(-len(l) // 4)
        s = DSTIL.replace('Exactly nine separate objects in a strict 3 by 3 grid', f'Exactly {len(l)} separate objects in a strict grid of 4 columns and {ze} rows')
        (z / f'{id}.txt').write_text(s + "\n\nThe attached image is the style sample: finished item paintings of the same game. Match their painting technique, light, contrast and size in the cell exactly, but do not copy their content.\n\nThe objects, row by row from left to right:\n" + zeilen(l, 4), encoding='utf-8')
    for i in range(0, len(kach), 30):
        l = kach[i:i + 30]; id = f'kacheln{i // 30 + 1}'; b[id] = [q[0] for q in l]; voll = l + [('leer', 'only dark smoke, no motif')] * (30 - len(l))
        (z / f'{id}.txt').write_text(kachelstil(30, 6, 5, True).replace('in the colour named in the list', 'in one colour that suits the motif') + '\n' + zeilen(voll, 6), encoding='utf-8'); kachelvorlage([(q[0], 'klinge', q[1]) for q in voll], 6, 5, False).save(z / f'{id}.jpg', quality=90)
    (z / 'boegen4.json').write_text(json.dumps(b, indent=1), encoding='utf-8'); print({n: len(q) for n, q in b.items()})
if __name__ == '__main__': main()
