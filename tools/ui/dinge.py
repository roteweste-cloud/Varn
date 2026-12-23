"""Gezeichnete Bilder aller Gegenstaende, solange kein Gemaelde vorliegt. Schreibt nach art/ui/ding/. Aufruf: python tools/ui/dinge.py [namen ...]"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import symbole
from symbole import *
Z = Path(__file__).resolve().parents[2] / 'art/ui/ding'; S.clear()
def griff(y=20, l=17, s='l'): return P(s, f'M-3 {y} L3 {y} L3.4 {y + l} L-3.4 {y + l} Z') + zug('g', [(-3, y + 5), (3, y + 6)], 1.4) + zug('g', [(-3, y + 11), (3, y + 12)], 1.4)
def runen(y0, y1, st='f'): return [x for k in range(4) for x in zug(st, [(-1.4, y0 + (y1 - y0) * k / 3), (1.4, y0 + (y1 - y0) * k / 3 + 4)], 1.6)]
def d(name, farbe, *t, r=0, s=.94, y=0): b(name, farbe, T([l for e in t for l in e], 0, y, r, s))
d('deichschwert', 'klinge', P('s', 'M0 -49 L6.5 -40 L5.5 14 L-5.5 14 L-6.5 -40 Z', 4), P('d', 'M-1 -34 L1 -34 L1 10 L-1 10 Z', .6), griff(), P('g', 'M-20 12 L20 12 L20 20 L-20 20 Z', 4), kreis('e', 0, 41, 6), r=45)
d('bergersaebel', 'klinge', T(saebel(), 0, 0), zug('g', 'M10 26 C26 24 30 40 8 46 C-4 48 -12 44 -16 42', 3), r=8)
d('lotsenklinge', 'wasser', P('s', 'M2 -49 C10 -34 -4 -20 6 -4 L5 14 L-5 14 C-10 -4 2 -20 -6 -34 Z', 4), griff(), P('g', 'M-22 8 C-12 18 12 18 22 8 L20 18 C10 25 -10 25 -20 18 Z', 4), kreis('f', 0, 17, 4), kreis('g', 0, 41, 5), r=45)
d('zollhaken', 'rot', P('s', 'M-4 14 L-5 -22 C-6 -48 26 -52 32 -26 C24 -36 8 -34 6 -20 L5 14 Z', 4), P('s', 'M6 -10 L20 -16 L14 -2 L5 0 Z', 2), griff(), P('g', 'M-20 12 L20 12 L16 20 L-16 20 Z', 4), T(muenze(), 0, 44, 0, .22), r=35)
d('siebenschlag', 'wucht', P('s', 'M0 -49 L9 -38 L7.5 12 L-7.5 12 L-9 -38 Z', 5), runen(-30, 4), griff(), P('g', 'M-18 20 C-16 6 16 6 18 20 L22 22 L-22 22 Z', 4), T(glocke(), 0, 43, 0, .20), r=45)
d('muschelmesser', 'wurf', P('s', 'M0 -42 C10 -24 9 -4 5 10 L-5 10 C-6 -6 -6 -26 0 -42 Z', 4), T(muschel('k'), 0, 18, 180, .28), griff(27, 16), r=45)
d('schmugglerdolche', 'klinge', T(dolch(), -8, 0, 32, .88), T(dolch('e'), 8, 0, -32, .88))
d('ausbeiner', 'klinge', P('s', 'M3 -48 C6 -30 4 -10 5 10 L-4 10 C-3 -10 -6 -30 3 -48 Z', 3), P('k', 'M-5 10 L5 10 L7 38 C6 44 -6 44 -7 38 Z', 5), zug('d', [(-4, 20), (4, 20)], 1.4), zug('d', [(-4, 28), (5, 28)], 1.4), r=45)
d('schuldschein', 'fluch', T(P('k', 'M-22 -20 L22 -26 L26 22 L-18 28 Z', 3), 8, 8), T(zug('d', [(-10, -8), (16, -12)], 1.6) + zug('d', [(-9, 0), (18, -4)], 1.6) + zug('d', [(-8, 8), (10, 5)], 1.6), 8, 8), T(kreis('f', 20, 22, 8, 4), 2, 2), T(dolch('s'), 0, 0, 215, .98))
d('entermesserbeil', 'klinge', T(axt(), 0, 0, 14, .98), T(P('s', 'M8 -44 L14 -50 L16 -36 Z', 2), 6, 2))
d('plankenaxt', 'klinge', zug('l', [(-10, 47), (8, -46)], 7), P('e', 'M2 -38 L38 -42 L44 -4 L-4 -10 Z', 6), P('s', 'M34 -42 L40 -44 L47 -2 L40 -4 Z', 3), P('g', 'M-3 -40 L10 -40 L4 -8 L-8 -10 Z'))
d('kielbeil', 'klinge', T(doppelaxt(), 0, 0, 25, .96), kreis('wasser', 0, -20, 5))
d('witwenmacher', 'rot', zug('l', [(-12, 47), (6, -46)], 6.5), P('s', 'M2 -40 C20 -50 44 -38 46 -10 C48 6 40 18 32 22 C32 2 18 -6 -4 -10 Z', 7), P('g', 'M-3 -44 L12 -42 L4 -6 L-9 -8 Z'), T(herz('f'), 24, -18, 10, .22), zug('rot', 'M-10 34 C-22 36 -20 46 -30 48', 3), r=4)
d('stecheisen', 'klinge', T(harpune(), 0, 0, 0, 1), r=45)
d('walharpune', 'klinge', zug('l', [(0, 49), (0, -14)], 5.5), P('s', 'M0 -50 L16 -18 L5 -24 L4 -6 L-4 -6 L-5 -24 L-16 -18 Z', 4), P('g', 'M-6 -8 L6 -8 L5 0 L-5 0 Z'), zug('k', 'M3 4 C16 14 -12 22 4 32 C14 40 6 48 0 48', 2.6), r=45)
d('aalspeer', 'klinge', T(dreizack(), 0, 0), r=45)
d('mutters_eisen', 'rot', T(harpune(), 0, 0), runen(-44, -30, 'f'), P('f', 'M-4 -2 L4 -2 L4 10 L-4 10 Z', 2), zug('f', 'M4 4 C16 6 14 18 24 18', 3.5, 2), zug('f', 'M4 8 C12 14 8 22 16 28', 3, 1.6), r=45)
def stab(s='l'): return zug(s, 'M2 49 C-4 28 4 8 0 -14 C-2 -22 0 -26 0 -30', 7, 5.5)
d('treibholzstab', 'licht', stab(), zug('l', 'M0 -22 C-16 -26 -18 -44 -4 -48', 5.5, 2), zug('l', 'M0 -20 C14 -24 18 -36 12 -46', 5, 2), zug('g', [(-4, -4), (4, -2)], 2.4), zug('g', [(-4, 2), (4, 4)], 2.4), kreis('f', 0, -33, 6), r=28)
d('mastsplitter', 'sturm', P('l', 'M-5 49 L-6 -26 L-2 -50 L2 -30 L7 -44 L6 49 Z', 5), P('e', 'M-7 -14 L7 -14 L7 -8 L-7 -8 Z M-6 20 L7 20 L7 26 L-6 26 Z', 2), zug('k', 'M-6 -2 C8 2 -8 8 8 12', 2.4), r=30)
d('lotstab', 'wasser', stab(), ringe('g', 0, -34, 11, 3.6), kreis('f', 0, -34, 6), zug('g', [(11, -34), (18, -20)], 1.8), T(tropfen('e'), 19, -10, 0, .24), r=26)
d('lotsenlicht', 'licht', stab(), zug('g', 'M0 -28 C0 -48 24 -48 22 -34', 3.4), T(laterne(), 22, -14, 0, .46), strahlen('f', 8, 12, 19, 1.6, 22, -14), r=8)
d('senkblei', 'frost', stab('e'), zug('g', 'M0 -28 C2 -46 22 -46 20 -30', 3), P('e', 'M14 -26 L26 -26 L28 -10 L20 8 L12 -10 Z', 5), P('f', 'M16 -18 L24 -18 L20 -4 Z', 2), r=8)
WAMS = 'M-30 -36 L-12 -42 C-8 -32 8 -32 12 -42 L30 -36 L46 -4 L34 4 L27 -10 L30 42 C10 49 -10 49 -30 42 L-27 -10 L-34 4 L-46 -4 Z'
d('oelzeug', 'gold', T(P('gold', WAMS, 9), 0, 0), P('d', 'M-.9 -30 L.9 -30 L.9 44 L-.9 44 Z', .6), *[kreis('g', 5, y, 2.6) for y in (-18, -2, 14, 30)], P('gold', 'M-13 -42 C-10 -50 10 -50 13 -42 C8 -30 -8 -30 -13 -42 Z', 4))
def schuppen(st, dx, dy, r, w=2.5): return [x for j in range(9) for i in range(-3, 4) if abs(i * dx + (j % 2) * dx / 2) < 27 for x in kreis(st, i * dx + (j % 2) * dx / 2, -26 + j * dy, r, w)]
d('kettenwams', 'klinge', P('e', WAMS, 9), *[ringe('s', i * 7.4 + (j % 2) * 3.7, -26 + j * 7.4, 3.3, 1.5, 1) for j in range(10) for i in range(-3, 4)], P('l', 'M-30 14 L30 14 L30 21 L-30 21 Z'), P('g', 'M-6 12 L6 12 L6 23 L-6 23 Z'))
d('teerleder', 'klinge', P('l', WAMS, 9), zug('d', [(0, -30), (0, 44)], 1.6), *[zug('k', [(-5, y), (5, y + 5)], 2) for y in (-24, -14, -4, 6, 28)], P('e', 'M-30 14 L30 14 L30 21 L-30 21 Z'), P('g', 'M-6 12 L6 12 L6 23 L-6 23 Z'), P('l', 'M-46 -4 L-30 -36 L-18 -36 L-28 -2 Z M46 -4 L30 -36 L18 -36 L28 -2 Z', 5))
d('schuppenrock', 'wurf', P('e', WAMS, 9), schuppen('wurf', 9.4, 8, 5.4), P('g', 'M-30 -36 L-12 -42 C-8 -30 8 -30 12 -42 L30 -36 L26 -29 L14 -34 C8 -22 -8 -22 -14 -34 L-26 -29 Z', 3))
d('taufkleid', 'licht', P('k', 'M-22 -38 L-10 -42 C-6 -34 6 -34 10 -42 L22 -38 L40 -8 L28 0 L20 -14 L34 46 C14 50 -14 50 -34 46 L-20 -14 L-28 0 L-40 -8 Z', 9), P('g', 'M-34 40 C-12 45 12 45 34 40 L35 46 C14 50 -14 50 -35 46 Z', 2), zug('d', 'M-12 -8 C-6 -14 -2 -2 2 -8 C6 -14 8 -4 13 -9', 1.8), P('f', 'M-19 0 L19 0 L20 6 L-20 6 Z', 2))
d('panzer', 'gift', P('e', 'M-30 -34 L-14 -40 C-8 -30 8 -30 14 -40 L30 -34 L42 -14 L29 -4 L29 38 C10 47 -10 47 -29 38 L-29 -4 L-42 -14 Z', 11), T(muschel('k'), 0, -4, 0, .5), *[T(P('s', 'M0 -14 L5 4 L-5 4 Z', 2), x, y, r) for x, y, r in ((-38, -22, -50), (38, -22, 50), (-26, -36, -20), (26, -36, 20))], zug('f', 'M-26 24 C-10 32 10 16 27 26', 4, 3), zug('f', 'M-20 32 L-22 44', 4, 2))
d('wattstiefel', 'klinge', T(stiefel(), -12, -2, 0, .88), T(stiefel(), 10, 6, 0, .94))
d('schlicklaeufer', 'gift', P('l', 'M-16 -30 L12 -30 L12 4 C22 8 36 14 38 28 L38 34 L-18 34 Z', 8), P('k', 'M-26 33 L46 33 L44 41 L-26 41 Z', 3), *[zug('k', [(-14, y), (12, y + 6)], 3) for y in (-22, -10, 2)], y=2)
d('seestiefel', 'klinge', P('l', 'M-20 -46 L16 -46 L12 6 C24 10 40 14 42 28 L42 34 L-18 34 L-16 0 Z', 9), P('l', 'M-23 -47 L19 -47 L17 -30 L-21 -30 Z', 4), P('e', 'M-20 33 L44 33 L44 41 L6 41 L6 38 L-4 38 L-4 43 L-20 43 Z'), P('g', 'M-17 -8 L14 -8 L14 -2 L-17 -2 Z', 2))
d('ebbstiefel', 'wasser', T(stiefel('wasser'), 0, 0), zug('h', 'M-14 -20 C-6 -28 2 -12 10 -20', 1, 1, 1, 3), zug('h', 'M-14 -8 C-6 -16 2 0 10 -8', 1, 1, 1, 3), T(wogen('f', 2, 4), 0, 44, 0, .9), y=-3)
def ring_(st, stein, w=9): return ringe(st, 0, 10, 27, w, 4) + stein
d('salzring', 'frost', ring_('s', P('f', 'M-12 -20 L-6 -40 L0 -30 L5 -46 L12 -20 L6 -12 L-6 -12 Z', 4)))
d('tauring', 'klinge', ringe('l', 0, 6, 28, 12, 5), *[T(zug('k', [(-5, -3), (5, 3)], 2.4), 28 * math.cos(math.radians(a)), 6 + 28 * math.sin(math.radians(a)), a) for a in range(0, 360, 24)], P('g', 'M-9 -30 L9 -30 L9 -14 L-9 -14 Z', 4))
d('bronzering', 'gold', ring_('g', P('g', 'M-18 -26 L18 -26 L13 -10 L-13 -10 Z', 4) + zug('d', 'M-10 -18 C-4 -24 4 -12 10 -18', 2), 11))
d('perlmuttring', 'wurf', ring_('s', kreis('g', 0, -24, 14, 4) + kreis('k', 0, -25, 11, 7) + kreis('h', -4, -29, 3, 2)))
d('ring_33', 'fluch', ringe('g', 0, 8, 29, 12, 4), *[zug('d', [(24 * math.cos(math.radians(a)), 8 + 24 * math.sin(math.radians(a))), (34 * math.cos(math.radians(a)), 8 + 34 * math.sin(math.radians(a)))], 1.4) for a in range(0, 360, 11)], P('g', 'M-15 -34 L15 -34 L17 -14 L-17 -14 Z', 4), P('f', 'M-9 -30 L9 -30 L9 -18 L-9 -18 Z', 4))
d('kerzenstummel', 'licht', P('k', 'M-17 4 C-10 -2 10 -2 17 4 L18 34 L-18 34 Z', 7), P('k', 'M8 2 C20 2 20 22 16 28 L10 20 Z', 3), P('g', 'M-32 32 L32 32 C28 44 14 47 0 47 C-14 47 -28 44 -32 32 Z', 5), zug('d', [(0, 2), (1, -6)], 2.4), T(flamme(), 1, -22, 0, .48))
d('glockensplitter', 'wucht', P('g', 'M-8 -40 C10 -40 16 -24 18 -6 L8 2 L16 12 L2 20 L6 34 L-34 34 C-24 24 -22 10 -20 -6 C-18 -20 -16 -34 -8 -40 Z', 9), P('d', 'M-21 2 L6 2 L7 5 L-22 5 Z', 1), zug('f', 'M18 -6 L8 2 L16 12 L2 20 L6 34', 3, 2), zug('l', 'M-8 -40 C-14 -52 6 -52 2 -40', 3))
d('haifischzahn', 'klinge', zug('l', 'M-30 -48 C-26 -26 -10 -22 0 -22 C10 -22 26 -26 30 -48', 3.4), P('k', 'M-26 -14 C-14 -22 14 -22 26 -14 C16 4 8 26 0 46 C-8 26 -16 4 -26 -14 Z', 9), P('g', 'M-9 -24 L9 -24 L7 -13 L-7 -13 Z', 3))
d('taufmuenze', 'licht', T(muenze(), 0, 8, 0, 1.12), zug('l', 'M-20 -48 C-14 -30 -6 -28 0 -26 C6 -28 14 -30 20 -48', 3), ringe('g', 0, -26, 5, 3))
d('letzte_kerze', 'blut', P('rot', 'M-12 -8 C-6 -12 6 -12 12 -8 L13 36 L-13 36 Z', 7), P('rot', 'M4 -9 C16 -6 16 16 12 22 L7 14 Z', 3), P('g', 'M-26 34 L26 34 C22 46 12 48 0 48 C-12 48 -22 46 -26 34 Z', 5), zug('d', [(0, -8), (0, -15)], 2.4), T(flamme('licht'), 0, -30, 0, .42), zug('g', 'M-13 12 C-4 18 4 18 13 12', 2.4))
b('trank', 'blut', T(flasche(), 0, 0, 0, .96)); b('gold', 'gold', *[T(muenze(), x, y, 0, s) for x, y, s in ((-24, 18, .7), (24, 18, .7), (0, 24, .74), (-12, 0, .7), (14, -2, .7), (0, -20, .7))]); b('beutel', 'gold', T(beutel(), 0, 0, 0, .98))
def datei(n):
    f = Path(__file__).resolve().parents[2] / f'art_raw/gemini/fertig/{n}.png'   # Bild aus Gemini hat Vorrang
    if f.exists(): Image.open(f).resize((320, 320), Image.LANCZOS).save(Z / f'{n}.png', optimize=True); return
    male(n, 320).save(Z / f'{n}.png', optimize=True)
if __name__ == '__main__':
    Z.mkdir(parents=True, exist_ok=True); nur = sys.argv[1:] or list(S)
    with ProcessPoolExecutor(6) as p: list(p.map(datei, nur, chunksize=2))
    print(len(nur), 'Gegenstaende')
