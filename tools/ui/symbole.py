"""Zeichnet alle Symbole als vergoldetes Relief nach art/ui/symbol/. Aufruf: python tools/ui/symbole.py [namen ...]
Achtung: Ohne Namen ueberschreibt der Lauf die gemalten Teile aus gemini2.py."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from PIL import Image, ImageDraw
from stoff import *
from formen import *
Z = Path(__file__).resolve().parents[2] / 'art/ui/symbol'; N = 640; AUS = 160; M = 5.9
C = {'klinge': (0.62, 0.80, 0.92), 'blut': (0.92, 0.16, 0.14), 'sturm': (0.30, 0.86, 0.68), 'ruf': (1.0, 0.74, 0.28), 'schutz': (0.62, 0.70, 0.78), 'wucht': (1.0, 0.56, 0.22), 'schatten': (0.48, 0.62, 0.84), 'fluch': (0.68, 0.38, 0.94), 'gift': (0.50, 0.86, 0.22), 'falle': (0.95, 0.60, 0.26), 'wurf': (0.32, 0.82, 0.82), 'feuer': (1.0, 0.42, 0.10), 'licht': (1.0, 0.83, 0.40), 'wasser': (0.18, 0.56, 1.0), 'blitz': (0.62, 0.66, 1.0), 'frost': (0.56, 0.82, 1.0), 'zeit': (0.92, 0.80, 0.46), 'gold': (0.95, 0.74, 0.36), 'heil': (0.42, 0.88, 0.50), 'rot': (0.95, 0.30, 0.20)}
S = {}
def b(name, farbe, *teile): S[name] = (farbe, [l for t in teile for l in t])
# ---------- Klingenwacht
b('hieb', 'klinge', sichel('f', 44, 12, 175, 320, 2, 6), T(schwert(), 2, 2, 42, .92))
b('gezeitenschnitt', 'klinge', T(welle(), 0, 6, 0, .95), T(schwert(), 4, -4, 62, .82))
b('brandungsstoss', 'sturm', *[T(winkel(), -26 + 15 * k, 0, 90, .72) for k in range(3)], T(schwert(), 8, 0, 90, .88))
b('glockenschlag', 'wucht', ringe('f', 0, 0, 45, 4, 2, 200, 250), ringe('f', 0, 0, 45, 4, 2, 290, 340), ringe('f', 0, 0, 45, 4, 2, 20, 60), ringe('f', 0, 0, 45, 4, 2, 120, 160), T(glocke(), 0, 1, 0, .80))
b('kielwasser', 'klinge', ringe('f', 0, 0, 38, 1, 2), sichel('f', 46, 15, -80, 90), sichel('f', 46, 15, 100, 270), T(schwert(), 0, 2, 0, .74))
b('doppelflut', 'klinge', *[sichel('f', 24 + 10 * k, 9, 190, 350, 0, 18 - 2 * k) for k in range(3)], T(schwert(), 0, 8, 0, .72))
b('springflut', 'wasser', *[T(P('f', 'M0 -6 C18 -10 28 -24 20 -46 C46 -34 44 0 14 6 Z', 5), 0, 0, 90 * k) for k in range(4)], *[T(schwert(), 0, 0, 45 + 90 * k, .34) for k in range(4)], kreis('g', 0, 0, 8, 4))
b('salzschnitt', 'blut', T(dolch(), -8, -8, 45, .92), T(tropfen(), 26, 26, 0, .42), T(tropfen(), 6, 36, 0, .26))
b('aderlass', 'blut', T(herz(), 0, 4, 0, .95), T(schwert(), 0, -4, 200, .86))
b('roter_strom', 'blut', spirale('f', 46, .62, 11, arme=4), T(tropfen(), 0, 0, 0, .50))
b('gischtsprung', 'sturm', zug('f', 'M-42 30 C-34 -20 4 -44 26 -8', 2, 7, 2, 7), P('f', 'M12 -8 L42 -14 L30 14 Z', 3), strahlen('h', 7, 8, 24, 3, 30, 30, start=170, bogen=200), T(stiefel(), -6, 2, 24, .58))
b('sturmlauf', 'sturm', *[zug('f', [(-46 + 6 * abs(k), k * 14), (-4, k * 14)], 1, 5) for k in (-2, -1, 0, 1, 2)], T(stiefel(), 12, 0, 0, .86))
b('sammelruf', 'ruf', T(horn(), -12, 10, 0, .78), *[ringe('f', 16, -8, 12 + 8 * k, 4, 2, -70, 10) for k in range(3)])
b('angriffszeichen', 'ruf', ringe('f', 0, 0, 34, 4), strahlen('f', 4, 30, 47, 4), T(schwert(), 0, 0, 45, .72), T(schwert(), 0, 0, -45, .72))
b('langes_banner', 'ruf', strahlen('f', 11, 20, 48, 3, 6, -14, kurz=38), T(banner('rot'), 0, 0, 0, .98), T(sonne('g', 8, 6, 14, 11), 8, -18))
b('deichstand', 'schutz', T(schild('f'), 0, -2, 0, .98), T(wogen('h', 2, 4), 0, 4, 0, .46), P('l', 'M-46 40 L46 40 L46 47 L-46 47 Z'))
b('wellenbrecher', 'wucht', T(fels(), 10, 6, 0, .72), T(welle('wasser'), -10, 8, 0, .72), T(schwert(), 4, -10, 20, .72))
b('unverrueckbar', 'schutz', T(fels(), 0, 0, 0, 1.0), T(schild('f'), 0, 6, 0, .56))
b('nachhall', 'wucht', *[ringe('f', 0, 0, r, w, 2) for r, w in ((45, 2.6), (35, 3.8), (25, 5))], T(glocke(), 0, 0, 0, .42))
b('siebter_schlag', 'wucht', strahlen('f', 14, 26, 49, 4, kurz=40), T(glocke(), 0, 0, 0, .90), zug('d', 'M4 -26 L-4 -10 L6 0 L-6 14 L2 26', 4, 2))
# ---------- Schattenmesser
b('stichfolge', 'klinge', sichel('f', 40, 9, 190, 330, 0, 14), T(dolch(), 8, 4, 45, .82), T(dolch(), -8, 4, -45, .82))
b('kehrtwende', 'klinge', ringe('f', 0, 2, 38, 7, 2, -200, 60), P('f', 'M4 44 L30 48 L26 24 Z', 3), T(dolch(), 0, 0, 30, .72))
b('rippenstich', 'klinge', *[zug('k', f'M-4 {y} C18 {y - 8} 36 {y - 2} 38 {y + 12}', 6, 3) for y in (-30, -14, 2, 18)], zug('k', [(-4, -38), (-4, 34)], 8), T(dolch(), -10, 4, 62, .88))
b('klingentanz', 'klinge', *[x for k in range(3) for x in (sichel('f', 45, 10, 120 * k, 120 * k + 100), T(dolch(), 17 * math.cos(math.radians(120 * k - 60)), 17 * math.sin(math.radians(120 * k - 60)), 120 * k + 60, .66))])
b('tausend_stiche', 'klinge', *[T(P('f' if k % 2 else 's', 'M0 -48 L5 -24 L0 -10 L-5 -24 Z', 2), 0, 0, 30 * k, 1.0 if k % 2 == 0 else .82) for k in range(12)], T(schaedel(), 0, 0, 0, .34))
b('nebelschritt', 'schatten', zug('f', 'M-46 34 C-20 44 10 22 46 36', 1, 1, 2, 9), zug('f', 'M-44 18 C-20 28 -4 8 20 20', 1, 1, 2, 7), T(stiefel(), -8, -4, 0, .70), T(dolch(), 28, -14, 24, .60))
b('schleier', 'schatten', P('f', 'M0 -46 C26 -44 32 -18 32 0 C32 20 40 34 44 46 C26 38 14 46 0 42 C-14 46 -26 38 -44 46 C-40 34 -32 20 -32 0 C-32 -18 -26 -44 0 -46 Z', 9), P('d', 'M0 -34 C16 -32 20 -16 18 -2 C14 12 6 18 0 20 C-6 18 -14 12 -18 -2 C-20 -16 -16 -32 0 -34 Z', 4), kreis('h', -7, -6, 3, 1, 2), kreis('h', 7, -6, 3, 1, 2))
b('niemand', 'schatten', T(wolke(), 0, 14, 0, 1.05), P('k', 'M0 -44 C24 -44 28 -24 26 -4 C24 16 10 28 0 32 C-10 28 -24 16 -26 -4 C-28 -24 -24 -44 0 -44 Z', 8), P('d', 'M-19 -12 C-12 -18 -6 -14 -4 -8 C-8 -2 -16 -4 -19 -12 Z M19 -12 C12 -18 6 -14 4 -8 C8 -2 16 -4 19 -12 Z', 2), zug('d', [(-26, 20), (28, -36)], 3, 2))
b('schuldzeichen', 'fluch', P('k', 'M-28 -44 L28 -44 L28 24 C18 16 8 30 0 22 C-10 32 -18 18 -28 26 Z', 3), P('d', 'M-18 -34 L18 -34 L18 -31 L-18 -31 Z M-18 -24 L12 -24 L12 -21 L-18 -21 Z M-18 -14 L16 -14 L16 -11 L-18 -11 Z', .6), kreis('f', 4, 22, 20, 6), T(schaedel('h'), 4, 22, 0, .30))
b('eintreiben', 'fluch', T(muenze(), -12, 12, 0, .90), sichel('f', 46, 9, 200, 330, 0, 4), T(dolch(), 10, -8, 215, .92))
b('letzte_rate', 'fluch', zug('l', [(-26, 48), (14, -40)], 6), P('s', 'M16 -44 C-10 -52 -40 -30 -46 2 C-32 -20 -12 -28 10 -28 Z', 5), T(muenze('f'), 20, 20, 0, .72))
b('giftklinge', 'gift', T(dolch('s'), -4, -4, 35, .96), T(tropfen(), 6, 32, 0, .34), T(tropfen(), 28, 12, 0, .30), zug('f', 'M20 -32 C24 -14 12 -2 4 8', 5, 3, 2, 6))
b('giftwolke', 'gift', T(wolke(), 0, 4, 0, 1.12), T(schaedel(), 0, 2, 0, .54), kreis('h', -34, -24, 4, 2), kreis('h', 34, -30, 5, 2), kreis('h', 24, -40, 3, 2))
b('schwarze_muschel', 'gift', strahlen('f', 13, 20, 49, 4, kurz=40), T(um(muschel(), 'e'), 0, 0, 0, .82), kreis('f', 0, 4, 9, 4))
b('fussangel', 'falle', falle())
b('schwarzpulver', 'feuer', T(fass(), -4, 6, 0, .92), zug('l', 'M0 -28 C2 -44 14 -46 22 -38', 3), stern('f', 7, 5, 14, 28, -34), kreis('h', 28, -34, 5, 3))
b('schmugglergruss', 'feuer', stern('f', 11, 28, 49, 0, 0, 5), stern('h', 9, 16, 30, 0, -2, 4, -70), T(fass(), -18, 20, -14, .46), T(fass(), 18, 20, 14, .46), T(fass(), 0, 4, 0, .50))
b('messerfaecher', 'wurf', *[T(messer(), 40 * math.sin(math.radians(a)) * .5, 30 - 40 * math.cos(math.radians(a)) * .75, a, .80) for a in (-56, 56, -28, 28, 0)])
b('querschlaeger', 'wurf', zug('f', 'M-44 30 L-20 -30 L6 26 L22 -12', 3, 6), stern('h', 6, 4, 11, -20, -32), stern('h', 6, 4, 11, 6, 28), T(messer(), 28, -20, 24, .62))
b('klingenregen', 'wurf', *[T(messer(), x, y, 192, s) for x, y, s in ((-32, -14, .62), (30, -20, .62), (-14, 12, .66), (16, 14, .70), (0, -22, .56))], ringe('f', 0, 38, 34, 3, 1.5, 200, 340))
# ---------- Glutrufer
b('glutball', 'feuer', P('f', 'M34 -44 C30 -26 40 -4 26 16 C10 36 -22 36 -30 14 C-36 -6 -14 -10 -8 -18 C-6 -12 0 -10 4 -12 C14 -20 20 -34 34 -44 Z', 8), kreis('h', -4, 14, 16, 8))
b('flammenstoss', 'feuer', T(flamme(), -22, 8, 50, .62), T(flamme(), 0, -8, 45, .80), T(flamme(), 8, 20, 62, .60), kreis('g', -36, 36, 8, 4))
b('feuerlanze', 'feuer', zug('f', [(-42, 42), (30, -30)], 2, 13, 3, 12), P('h', 'M46 -46 L36 -8 L24 -20 L8 -34 Z', 5), zug('h', [(-30, 30), (30, -30)], 1, 4), T(flamme(), -10, 0, 30, .34), T(flamme(), 12, 12, 70, .34))
b('sonnenkern', 'feuer', T(sonne(), 0, 0, 0, 1.0), ringe('g', 0, 0, 24, 3.5))
b('zweite_sonne', 'feuer', T(sonne('f', 16, 19, 42, 33), 0, -8), T(wogen('wasser', 3, 7), 0, 26, 0, .98))
b('aschefeld', 'feuer', kreis('e', 0, 26, 46, 6, 18), P('f', 'M-34 26 L-18 20 L-8 28 L8 20 L20 30 L34 24 L22 34 L4 38 L-14 36 Z', 2), T(flamme(), -20, 4, 0, .46), T(flamme(), 20, 6, 0, .42), T(flamme(), 0, -10, 0, .66))
b('ascheatem', 'feuer', T(schaedel(), -22, 0, 0, .56), P('f', 'M-4 -4 C14 -20 28 -34 47 -40 C38 -20 48 -10 44 4 C48 14 40 26 47 42 C28 36 14 22 -4 10 Z', 6), P('h', 'M4 0 C16 -8 24 -16 34 -18 C28 -4 32 10 34 20 C24 16 14 10 4 6 Z', 3))
b('aschewinter', 'feuer', *[T(P('f', 'M0 -8 L5 -28 L0 -48 L-5 -28 Z', 3), 0, 0, 60 * k) for k in range(6)], *[T(P('f', 'M0 -26 L14 -38 L11 -26 Z M0 -26 L-14 -38 L-11 -26 Z', 2), 0, 0, 60 * k) for k in range(6)], T(flamme(), 0, -1, 0, .44))
b('glutfaust', 'feuer', T(flamme('f'), 0, -4, 0, 1.08), T(faust(), 0, 8, 0, .82))
b('schlackenhaut', 'feuer', T(schild('e'), 0, 0, 0, 1.0), zug('f', 'M-4 -30 L4 -12 L-10 0 L4 12 L-2 34', 6, 2), zug('f', 'M4 -12 L22 -20', 4, 1), zug('f', 'M-10 0 L-26 -6', 4, 1), zug('f', 'M4 12 L20 14', 4, 1))
b('hochofen', 'feuer', P('e', 'M-30 46 L-38 0 L-18 -30 L-18 -46 L18 -46 L18 -30 L38 0 L30 46 Z', 7), P('f', 'M-18 46 L-18 20 C-18 0 18 0 18 20 L18 46 Z', 4), T(flamme('h'), 0, 28, 0, .36), P('g', 'M-22 -36 L22 -36 L24 -28 L-24 -28 Z'), T(hammer('s'), 0, -12, 90, .34))
b('laternenschein', 'licht', strahlen('f', 12, 30, 49, 3.5, kurz=40), T(laterne(), 0, 0, 0, .86))
b('leuchtfeuer', 'licht', P('e', 'M-14 46 L-9 -8 L9 -8 L14 46 Z', 6), P('rot', 'M-12.5 32 L-11 16 L11 16 L12.5 32 Z', 2), P('f', 'M4 -22 L48 -40 L48 -8 Z M-4 -22 L-48 -40 L-48 -8 Z', 3), P('g', 'M-14 -12 L14 -12 L14 -6 L-14 -6 Z M-13 -32 L13 -32 L0 -46 Z', 3), P('h', 'M-9 -32 L9 -32 L9 -12 L-9 -12 Z', 4))
b('morgenrot', 'licht', strahlen('f', 9, 24, 48, 4.5, 0, 14, start=180, bogen=180, kurz=40), ringe('f', 0, 14, 20, 1), [('h', [[(20 * math.cos(math.radians(a)), 14 + 20 * math.sin(math.radians(a))) for a in range(180, 361, 6)]], 8)], zug('g', [(-46, 18), (46, 18)], 4), T(wogen('g', 2, 4), 0, 32, 0, .72))
b('dampfstoss', 'wasser', *[T(P('f', 'M0 -16 C10 -24 12 -32 4 -40 C18 -40 22 -26 12 -14 Z', 4), 0, 0, 45 * k, 1.1) for k in range(8)], T(tropfen(), 0, 0, 0, .40))
b('bruehnebel', 'wasser', T(kessel(), 0, 18, 0, .78), *[zug('f', f'M{x} 0 C{x - 12} -14 {x + 12} -26 {x} -44', 2, 1, 2, 8) for x in (-20, 0, 20)])
b('kesselbruch', 'wasser', strahlen('f', 13, 18, 49, 5, kurz=38), T(kessel(), 0, 2, 0, .82), zug('f', 'M-2 -16 L6 -4 L-6 6 L6 16 L0 30', 5, 2))
b('kettenfunke', 'blitz', zacke([(-44, -22), (-22, 14), (-10, -10), (12, 24), (20, -4), (44, 12)], b=7), kreis('h', -40, -22, 8, 5), kreis('h', -12, -12, 6, 4), kreis('h', 18, -6, 6, 4), kreis('h', 42, 12, 8, 5))
b('entladung', 'blitz', T(tropfen('wasser'), 0, 2, 0, 1.08), T(blitz(), 0, 2, 0, .92))
b('elmsfeuer', 'blitz', zug('l', [(0, 48), (0, -30)], 6, 4), zug('l', [(-26, -4), (26, -4)], 4), *[x for px, py in ((0, -34), (-28, -8), (28, -8)) for x in (strahlen('f', 9, 4, 17, 2, px, py), kreis('h', px, py, 6, 4))], zacke([(-12, 40), (-22, 22), (-14, 16), (-30, 2)], b=3), zacke([(12, 40), (22, 22), (14, 16), (30, 2)], b=3))
# ---------- Hedda
b('axthieb', 'wucht', sichel('f', 45, 11, 180, 320, 0, 6), T(axt(), -4, 2, 8, .92))
b('schildstoss', 'wucht', *[zug('f', [(14, y), (46, y * 1.5)], 6, 1) for y in (-22, -8, 8, 22)], T(rundschild(), -10, 0, 0, .86))
b('rammbock', 'sturm', *[zug('f', [(-48, y), (-10, y)], 1, 6) for y in (-22, 0, 22)], T(schild('f', sonne('g', 8, 10, 40, 28)), 12, 0, 0, .86))
b('zu_mir', 'ruf', T(schild('f'), 0, 0, 0, .98), P('g', 'M-5 -22 L5 -22 L3 8 L-3 8 Z', 3), kreis('g', 0, 18, 5))
b('schulterschluss', 'schutz', T(schild('f'), -24, 4, 0, .66), T(schild('f'), 24, 4, 0, .66), T(schild('f', krone()), 0, 0, 0, .86))
b('rumpf', 'schutz', T(rumpf(), 0, 8, 0, 1.0), T(schild('f'), 0, -10, 0, .54))
b('spaltschlag', 'wucht', T(riss('f'), 2, 6, 0, 1.0), T(axt(), 2, -6, 172, .88), P('l', 'M-46 34 L-8 34 L-12 46 L-46 46 Z M46 34 L6 34 L2 46 L46 46 Z', 3))
b('rundumschlag', 'wucht', sichel('f', 46, 13, 10, 170), sichel('f', 46, 13, 190, 350), T(doppelaxt(), 0, 0, 0, .74))
b('wrackbrecher', 'wucht', T(P('l', 'M-48 -8 L48 -8 L48 8 L-48 8 Z', 3), -6, 22, -18, .92), T(P('l', 'M-48 -8 L48 -8 L48 8 L-48 8 Z', 3), 6, 24, 20, .92), stern('f', 8, 10, 26, 0, 16), T(doppelaxt(), 0, -6, 0, .80))
b('kettenzug', 'sturm', T(kette(5), 0, 0, 45, .96), T(haken(), -14, 16, 45, .62), P('f', 'M44 -44 L18 -38 L38 -18 Z', 4))
b('ankerwurf', 'sturm', zug('f', 'M-46 -30 C-30 -46 0 -46 14 -30', 1, 6), T(anker(), 2, 2, 24, .96))
# ---------- Sefka
b('kerzenwurf', 'licht', P('f', 'M-46 40 C-24 34 -6 22 4 4 L18 16 C2 32 -20 42 -46 40 Z', 3), strahlen('f', 8, 10, 32, 3, 18, -12, kurz=24), T(flamme('h'), 18, -14, 45, .46))
b('lichtstoss', 'licht', T(hand(), 0, 8, 0, .84), ringe('f', 0, 0, 44, 4, 2, 200, 340), ringe('f', 0, 0, 36, 3, 2, 210, 330), strahlen('f', 5, 38, 49, 3, start=-130, bogen=80))
b('kerzenlicht', 'licht', strahlen('f', 11, 16, 36, 2.6, 0, -18, kurz=28), T(kerze(), 0, 4, 0, .90))
b('stundengebet', 'licht', T(uhr('g', (0, -24), (16, 0)), 0, -6, 0, .90), T(kerze(), -30, 22, 0, .50), T(kerze(), 30, 22, 0, .50), T(kerze(), 0, 24, 0, .56))
b('osterlicht', 'licht', strahlen('f', 16, 20, 49, 4, 0, -10, kurz=38), T(hand(), -20, 22, -14, .52), T(hand(), 20, 22, 14, .52, -1), T(flamme('h'), 0, -14, 0, .62))
b('lichtkreis', 'licht', ringe('f', 0, 0, 42, 6), ringe('g', 0, 0, 33, 2.5), stern('f', 8, 13, 30), kreis('h', 0, 0, 9, 5))
b('lichtbalken', 'licht', P('f', 'M-40 26 L26 -40 L40 -26 L-26 40 Z', 4), P('h', 'M-36 32 L32 -36 L36 -32 L-32 36 Z', 2), stern('h', 8, 8, 22, 32, -32), kreis('g', -34, 34, 10, 4))
b('taghell', 'licht', strahlen('f', 20, 20, 49, 4.2, kurz=40), kreis('h', 0, 0, 23, 9), T(auge('f'), 0, 0, 0, .40))
b('zweifel', 'fluch', T(schaedel(), 0, -2, 0, .84), zug('f', 'M-12 -30 C2 -40 20 -26 8 -12 C2 -6 0 -2 0 6', 6, 5), kreis('f', 0, 18, 4.5))
b('opfergabe', 'fluch', T(hand(), 0, 20, 0, .72), T(herz('blut'), 0, -20, 0, .50), T(tropfen('blut'), 0, 14, 0, .22), strahlen('f', 7, 27, 40, 2.6, 0, -20, start=180, bogen=180))
b('stille_gottes', 'fluch', ringe('f', 0, 0, 44, 4), T(glocke('e'), 0, 2, 0, .82), T(kette(5, 'g'), 0, 0, 55, .92), T(kette(5, 'g'), 0, 0, -55, .92))
# ---------- Iven
b('harpune', 'wurf', zug('f', 'M-48 20 C-30 24 -20 40 -20 48', 2, 1), T(harpune(), 0, 0, 45, 1.06), zug('l', 'M-30 30 C-44 10 -10 -6 -30 -30', 2.4))
b('widerhaken', 'wurf', zug('f', [(-46, 32), (32, -46)], 1, 4), T(haken(), 4, 2, 45, 1.0))
b('fangnetz', 'falle', T(netz('f'), 0, 0, 0, 1.0))
b('sog', 'wasser', spirale('f', 46, 1.1, 10, arme=3), kreis('d', 0, 0, 7, 2))
b('dreizack', 'wurf', *[T(harpune(), 26 * math.sin(math.radians(a)), 14 - 20 * math.cos(math.radians(a)), a, .84) for a in (-38, 38, 0)], ringe('f', 0, 46, 60, 2.5, 1, -125, -55))
b('walfang', 'blut', T(wal(), 0, 12, 0, .98), T(harpune(), 6, -14, 205, .74), T(tropfen('blut'), -8, 40, 0, .20))
b('harpunenregen', 'wurf', *[T(harpune(), x, y, 180, s) for x, y, s in ((-30, -10, .62), (30, -14, .62), (0, 2, .80))], ringe('f', 0, 30, 36, 3, 1.5, 20, 160))
b('stachelnetz', 'blut', T(netz('l', 'f'), 0, 0, 0, .92), *[T(haken(), 34 * math.cos(math.radians(a)), 34 * math.sin(math.radians(a)), a + 90, .30) for a in (-90, 0, 90, 180)])
b('schleppnetz', 'falle', T(netz('l', 'g'), 0, 0, 0, 1.06), T(fisch(), -8, -8, -20, .46), T(fisch(), 12, 14, 24, .42), T(fisch(), 18, -20, 60, .32))
b('unterstroemung', 'wasser', *[zug('f', f'M-46 {y} C-24 {y - 14} -8 {y + 14} 16 {y}', 1, 7, 2, 7) for y in (-24, 0, 24)], *[P('f', f'M12 {y - 13} L42 {y} L12 {y + 13} Z', 3) for y in (-24, 0, 24)])
b('mahlstrom', 'wasser', spirale('f', 47, 1.15, 7, arme=4, innen=9), kreis('d', 0, 0, 9, 3), T(rumpf(), 16, -16, 38, .32))
# ---------- Dorrin
b('wassergeschoss', 'wasser', T(tropfen(), 8, 8, -45, .84), zug('h', [(-44, -8), (-20, 2)], 1, 3), zug('h', [(-8, -44), (2, -20)], 1, 3), zug('h', [(-40, -40), (-26, -26)], 1, 4))
b('woge', 'wasser', T(welle(), 0, 0, 0, .94))
b('flutwelle', 'wasser', T(welle(), 6, -12, 0, .80), T(welle(), -6, 10, 0, .74), T(wogen('h', 1, 4), 0, 38, 0, .95))
b('geysir', 'wasser', P('f', 'M-9 40 C-6 10 -10 -10 -4 -34 L4 -34 C10 -10 6 10 9 40 Z', 6), *[zug('f', f'M{s * 2} -30 C{s * 10} -52 {s * 34} -44 {s * r} {y}', 6, 1, 2, 7) for s in (-1, 1) for r, y in ((24, -8), (40, 6))], P('e', 'M-44 46 L-30 30 L-12 34 L-8 46 Z M44 46 L30 30 L12 34 L8 46 Z', 4), T(tropfen('h'), -20, 12, 0, .14), T(tropfen('h'), 22, 14, 0, .14))
b('heimkehr', 'wasser', T(turm(), 2, -10, 0, .80), T(welle(), -14, 14, 0, .62), T(welle(), 18, 18, 0, .54), T(wogen('f', 1, 6), 0, 40, 0, 1.0))
b('tiefendruck', 'frost', kreis('f', 0, 0, 13, 7), *[T(P('h', 'M0 -18 L12 -34 L5 -34 L5 -47 L-5 -47 L-5 -34 L-12 -34 Z', 3), 0, 0, 90 * k) for k in range(4)], *[T(P('f', 'M0 -21 L6 -34 L-6 -34 Z', 2), 0, 0, 45 + 90 * k) for k in range(4)])
b('eissplitter', 'frost', *[T(splitter(), 34 * math.sin(math.radians(a)), 22 - 34 * math.cos(math.radians(a)), a, s) for a, s in ((-62, .56), (62, .56), (-32, .72), (32, .72), (0, .88))])
b('graben', 'frost', P('e', 'M-48 -30 L-22 -30 L-14 -8 L-18 14 L-4 42 L-48 42 Z M48 -30 L22 -30 L14 -8 L18 14 L4 42 L48 42 Z', 6), P('f', 'M-18 -30 L18 -30 L10 -8 L14 14 L0 44 L-14 14 L-10 -8 Z', 2), T(pfeil('h'), 0, 0, 180, .52))
b('geliehene_zeit', 'zeit', T(sanduhr(), 0, 0, 0, .90), T(fluegel('h'), -30, -4, 0, .46), T(fluegel('h'), 30, -4, 0, .46, -1))
b('zaehe_stunde', 'zeit', uhr('g', (0, -20), (10, 14)), *[zug('f', f'M{x} {y} L{x} {y + l}', 6, 3) for x, y, l in ((-20, 38, 8), (-4, 42, 6), (14, 40, 8))], T(spirale('f', 24, 1.6, 5), 0, 0))
b('siebte_stunde', 'zeit', strahlen('f', 12, 38, 49, 3), T(uhr(), 0, 0, 0, .86), zug('h', 'M-9 -16 L10 -16 L-2 18', 6, 5))
# ---------- Schulen und Werte
b('s_klinge', 'klinge', T(schwert(), 0, 0, 45, .94)); b('s_blut', 'blut', tropfen()); b('s_sturm', 'sturm', *[T(winkel(), 0, 18 - 18 * k, 0, 1.0) for k in range(3)]); b('s_ruf', 'ruf', T(horn(), 0, -4)); b('s_schutz', 'schutz', schild()); b('s_wucht', 'wucht', T(hammer(), 0, 0, 40, .94))
b('s_schatten', 'schatten', P('f', 'M12 -44 C-20 -44 -44 -20 -40 10 C-36 38 0 52 30 30 C2 34 -18 14 -14 -10 C-12 -26 0 -38 12 -44 Z', 8), stern('h', 4, 4, 14, 22, -16)); b('s_fluch', 'fluch', schaedel(), ); b('s_gift', 'gift', T(tropfen(), 0, 0, 0, 1.0), T(schaedel(), 0, 12, 0, .40)); b('s_falle', 'falle', falle()); b('s_wurf', 'wurf', T(messer(), 0, 0, 45, 1.05)); b('s_feuer', 'feuer', flamme()); b('s_licht', 'licht', sonne()); b('s_wasser', 'wasser', wogen('f', 3, 9)); b('s_blitz', 'blitz', blitz())
b('s_frost', 'frost', *[x for k in range(6) for x in (T(zug('f', [(0, 0), (0, -44)], 6, 4), 0, 0, 60 * k), T(P('f', 'M0 -20 L13 -32 L10 -36 L0 -27 L-10 -36 L-13 -32 Z', 2), 0, 0, 60 * k))]); b('s_zeit', 'zeit', sanduhr())
b('schaden', 'rot', T(schwert(), 0, 2, 40, .92), T(schwert(), 0, 2, -40, .92)); b('mehr', 'gold', T(krone(), 0, 0)); b('leben_p', 'blut', herz()); b('leben', 'blut', herz()); b('ruestung', 'klinge', brust()); b('haltung_p', 'ruf', T(turm(), 0, 0)); b('tempo', 'sturm', T(stiefel(), -4, 6, 0, .84), T(fluegel('f'), -20, -22, 0, .48)); b('angriff_tempo', 'klinge', T(schwert(), 10, 0, 45, .84), *[zug('f', [(-44 + 8 * k, -10 + 16 * k), (-20 + 8 * k, -34 + 16 * k)], 1, 5) for k in range(3)])
b('krit', 'rot', ringe('g', 0, 0, 34, 6), strahlen('g', 4, 24, 47, 4), kreis('f', 0, 0, 10, 5)); b('kritschaden', 'rot', stern('f', 9, 20, 47), T(schaedel(), 0, 0, 0, .46)); b('gewinn', 'gold', T(blitz('f'), 8, 0, 0, .84), T(pfeil('g'), -26, 6, 0, .60)); b('kosten', 'gold', T(muenze(), 0, 0, 0, 1.2)); b('abkling', 'zeit', uhr()); b('flaeche', 'ruf', ringe('g', 0, 0, 14, 6), *[T(pfeil('f'), 0, -32, 0, .34) and T(T(pfeil('f'), 0, -33, 0, .36), 0, 0, 90 * k) for k in range(4)])
KREUZ = 'M-12 -42 L12 -42 L12 -12 L42 -12 L42 12 L12 12 L12 42 L-12 42 L-12 12 L-42 12 L-42 -12 L-12 -12 Z'
b('heilung', 'heil', P('f', KREUZ, 6)); b('heilung_selbst', 'heil', herz('blut'), T(P('f', KREUZ, 5), 0, 0, 0, .46)); b('dauer', 'zeit', sanduhr()); b('schutz', 'schutz', schild('f')); b('lebensraub', 'blut', T(tropfen(), 0, 8, 0, .84), P('k', 'M-34 -46 L-14 -46 L-20 -14 Z M34 -46 L14 -46 L20 -14 Z', 5)); b('haltungsschaden', 'wucht', T(schild('e'), 0, 0), zug('f', 'M6 -42 L-8 -14 L8 -2 L-6 14 L2 44', 7, 4)); b('zustand_schaden', 'gift', T(schaedel(), 0, 0, 0, .72), ringe('f', 0, 0, 43, 6), strahlen('f', 4, 36, 49, 6, start=-45))
b('dornen', 'wucht', stern('e', 10, 24, 48), kreis('f', 0, 0, 14, 7)); b('rollen', 'sturm', ringe('f', 0, 0, 34, 9, 3, -60, 220), P('f', 'M2 -44 L30 -36 L10 -12 Z', 4), T(stiefel(), 0, 4, 0, .40)); b('geschosse', 'wurf', *[T(messer(), x, y, 0, .74) for x, y in ((-24, 8), (24, 8), (0, -8))]); b('durchschlag', 'wurf', T(rundschild('l'), 4, 4, 0, .80), T(pfeil('f'), 0, 0, 45, 1.05)); b('spruenge', 'blitz', T(blitz(), -14, 4, 20, .72), T(blitz(), 18, -4, 20, .72))
b('aura_schaden', 'rot', T(banner('f'), 0, 0), T(schwert(), 8, -18, 45, .34)); b('aura_schutz', 'schutz', T(banner('f'), 0, 0), T(schild('g'), 8, -18, 0, .30)); b('regen', 'heil', T(herz('blut'), -8, 8, 0, .84), T(P('f', KREUZ, 5), 26, -24, 0, .48)); b('fund', 'gold', T(beutel(), 0, 4, 0, .94), T(muenze(), 0, 14, 0, .52))
b('kraft', 'rot', faust()); b('gewandt', 'sturm', fluegel('f'), ); b('geist', 'fluch', auge()); b('zaeh', 'heil', T(herz('f'), 0, 0), T(schild('e'), 0, 0, 0, .44)); b('gespuer', 'licht', kompass()); b('regel', 'gold', T(krone(), 0, 0, 0, .9)); b('gross', 'gold', stern('f', 8, 18, 44), kreis('g', 0, 0, 12, 6)); b('synergie', 'gold', kreis('sturm', -13, 0, 25, 8), kreis('wucht', 13, 0, 25, 8), stern('h', 4, 7, 20))
# ---------- Zustaende
b('st_netz', 'falle', netz('f')); b('st_brand', 'feuer', flamme()); b('st_blutung', 'blut', T(tropfen(), -10, -4, 0, .9), T(tropfen(), 26, 22, 0, .42)); b('st_gift', 'gift', T(schaedel('f'), 0, 0)); b('st_nass', 'wasser', wogen('f', 3, 10)); b('st_kaelte', 'frost', *S['s_frost'][1:]); b('st_mark', 'fluch', ringe('f', 0, 0, 34, 8), strahlen('f', 4, 26, 49, 6), kreis('f', 0, 0, 9, 4)); b('st_schwach', 'schutz', T(schwert(), 0, 0, 180, .9), T(pfeil('rot'), 24, 6, 180, .5)); b('st_gebrochen', 'wucht', *S['haltungsschaden'][1:]); b('st_schild', 'schutz', schild('f')); b('st_buff', 'gold', *[T(winkel(), 0, 14 - 20 * k, 0, 1.0) for k in range(2)])
# ---------- Reiter und Fenster
b('r_baum', 'gold', baum()); b('r_skills', 'gold', stern('f', 4, 10, 47), stern('g', 4, 7, 26, dreh=-45), kreis('h', 0, 0, 7, 4)); b('r_beutel', 'gold', T(helm(), 0, 0, 0, .98)); b('r_taktik', 'gold', T(schwert(), -14, 0, 0, .86), T(schild(), 14, 8, 0, .66)); b('r_auftraege', 'gold', buch()); b('r_karte', 'rot', karte()); b('r_system', 'gold', zahnrad())
b('p_waffe', 'klinge', T(schwert(), 0, 0, 45, .94)); b('p_ruestung', 'klinge', brust()); b('p_stiefel', 'klinge', stiefel()); b('p_ring', 'gold', T(reif(), 0, 2, 0, .92)); b('p_talisman', 'gold', amulett()); b('trank', 'blut', flasche()); b('gold', 'gold', T(muenze(), -10, 12, 0, .82), T(muenze(), 14, 4, 0, .82), T(muenze(), 0, -14, 0, .82)); b('punkt', 'gold', stern('f', 8, 18, 46), kreis('h', 0, 0, 10, 5)); b('schloss', 'gold', zug('e', 'M-18 -6 L-18 -22 C-18 -46 18 -46 18 -22 L18 -6', 8), P('g', 'M-30 -8 L30 -8 L30 38 L-30 38 Z', 6), kreis('d', 0, 10, 6, 2), P('d', 'M-3 12 L3 12 L4 26 L-4 26 Z', 1)); b('haken', 'heil', zug('f', 'M-34 4 L-10 30 L36 -28', 11, 9)); b('kreuz_rot', 'rot', zug('f', [(-28, -28), (28, 28)], 11), zug('f', [(28, -28), (-28, 28)], 11)); b('gefallen', 'rot', schaedel()); b('kampf', 'rot', *S['schaden'][1:]); b('verkauf', 'gold', T(beutel(), -8, 6, 0, .8), T(muenze(), 24, -20, 0, .56))
# ---------- Kartenzeichen
b('m_gegner', 'rot', P('f', 'M0 -40 L40 0 L0 40 L-40 0 Z', 9), T(schaedel(), 0, -2, 0, .52)); b('m_boss', 'rot', stern('g', 8, 32, 49), kreis('f', 0, 0, 30, 6), T(schaedel(), 0, 0, 0, .62)); b('m_person', 'licht', sprech()); b('m_haendler', 'gold', T(muenze(), 0, 0, 0, 1.3)); b('m_lager', 'feuer', T(zelt(), 0, 0)); b('m_ausgang', 'wasser', tor()); b('m_beute', 'gold', beutel()); b('m_auftrag', 'gold', P('f', 'M-9 -46 L9 -46 L6 14 L-6 14 Z', 6), kreis('f', 0, 32, 9, 6)); b('m_gefallen', 'rot', kreis('rot', 0, 0, 44, 6), T(schaedel(), 0, 0, 0, .78))
STOFF = {'s': (0.54, 0.59, 0.62), 'e': (0.27, 0.31, 0.34), 'k': (0.70, 0.62, 0.48), 'l': (0.36, 0.22, 0.13), 'd': (0.035, 0.05, 0.06)}
def lage(c, a, stoff, listen, wulst, farbe, hal):
    im = Image.new('L', (N, N), 0); dr = ImageDraw.Draw(im)
    for l in listen:
        if len(l) > 2: dr.polygon([(N / 2 + x * M, N / 2 + y * M) for x, y in l], fill=255)
    bx = im.getbbox()
    if not bx: return c, a
    q = 26; x0, y0, x1, y1 = max(bx[0] - q, 0), max(bx[1] - q, 0), min(bx[2] + q, N), min(bx[3] + q, N); s = np.s_[y0:y1, x0:x1]; m = weich(np.asarray(im, float)[s] / 255, 0.7)
    r = max(wulst * M * 0.62, 1.5); h = np.zeros_like(m); g = 0
    for f in (0.35, 0.8, 1.6): h += np.clip(weich(m, r * f) * 2 - 1, 0, 1) ** 0.7 * r * f * 1.25; g += 1
    h = weich(h, 1.0); fl = rauschen(*m.shape, 40, 3, 4); fein = rauschen(*m.shape, 9, 4, 2)
    if stoff == 'g': f = bronze(h + fein * 0.12, 7, 0.28, 0.42, 9, 0.62)
    elif stoff in STOFF:
        t = np.broadcast_to(F(*STOFF[stoff]), m.shape + (3,)) * (1 + 0.10 * fl + (0.10 if stoff in 'lk' else 0.03) * fein)[..., None]; f = licht(h + fein * 0.10, t, {'s': 0.75, 'e': 0.35, 'd': 0.05}.get(stoff, 0.12), 24, {'s': 0.8, 'e': 0.45}.get(stoff, 0), 0.62, 9)
    else:
        k = np.array(C[stoff] if stoff in C else farbe, float); hell = stoff == 'h'; v = np.linspace(1, 0, m.shape[0])[:, None] * 0.45 + 0.58 + 0.05 * fl; k = k * 0.80 + k.mean() * 0.10 + F(0.055, 0.035, 0.01); alt = rauschen(*m.shape, 90, 11, 6); t = misch(k * v[..., None], F(0.93, 0.88, 0.74) * 0.92, 0.60 if hell else 0.0) * (1 + 0.10 * alt)[..., None]; t = t * misch(F(0.62, 0.56, 0.58) * np.ones(m.shape + (3,)), F(1, 1, 1), np.clip(h / (r * 2.0), 0, 1)); f = licht(h * 0.9 + alt * 0.25, t, 0.30, 16, 0, 0.62, 12) * 0.98 + t * np.clip(h / (r * 2.6), 0, 1)[..., None] * 0.20
    dk = np.clip(weich(m, 3.4) * 2.6, 0, 1) * 0.92; sch = np.roll(np.roll(weich(m, 7), 7, 0), 5, 1) * 0.55; u, ua = ueber(c[s], a[s], np.zeros_like(f) + 0.015, np.maximum(dk, sch * (a[s] > 0.02))); u, ua = ueber(u, ua, f, m); c[s] = u; a[s] = ua; hal[s] = np.maximum(hal[s], m); return c, a
def male(name, groesse=AUS):
    farbe, lagen = S[name]; k = np.array(C[farbe], float); c = np.zeros((N, N, 3)); a = np.zeros((N, N)); hal = np.zeros((N, N))
    for st, li, w in lagen: c, a = lage(c, a, st, li, w, k, hal)
    gl = np.clip(weich(hal, 9) * 0.55 + weich(hal, 26) * 0.45, 0, 1); x, y = gitter(N, N); rand = stufe(0.0, 0.10, np.minimum(np.minimum(x, N - x), np.minimum(y, N - y)) / N); gl *= rand
    vor = c * a[..., None]; out_a = a + (1 - a) * gl * 0.42; col = (vor + k * ((1 - a) * gl * 0.42)[..., None]) / np.maximum(out_a, 1e-4)[..., None]; return kleiner(bild(col, out_a), N // groesse)
def datei(name): male(name).save(Z / f'{name}.png', optimize=True)
if __name__ == '__main__':
    Z.mkdir(parents=True, exist_ok=True); nur = sys.argv[1:] or list(S)
    with ProcessPoolExecutor(6) as p: list(p.map(datei, nur, chunksize=4))
    print(len(nur), 'Symbole')
