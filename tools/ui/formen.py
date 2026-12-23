"""Formenschatz der Symbole. Einheiten -50..50, y nach unten. Ein Element ist eine Liste von Lagen (stoff, punktlisten, wulst).
Stoffe: g Gold, s Stahl, e Eisen, f Farbe der Schule (glasig, leuchtet), h helle Farbe, k Knochen, l Leder und Holz, d dunkel"""
import re, math
import numpy as np
def pfad(d, n=14):
    """Kleiner SVG-Pfadleser: M L H V Q C Z, nur absolute Angaben. Gibt Listen von Punkten"""
    z = re.findall(r'[MLHVQCZ]|-?\d*\.?\d+', d); i = 0; aus = []; p = (0, 0); b = 'M'; akt = []
    def zahl():
        nonlocal i
        i += 1; return float(z[i - 1])
    while i < len(z):
        if z[i].isalpha(): b = z[i]; i += 1
        if b == 'Z':
            if akt: aus.append(akt); akt = []
            continue
        if b == 'M':
            if akt: aus.append(akt)
            p = (zahl(), zahl()); akt = [p]; b = 'L'; continue
        if b == 'L': p = (zahl(), zahl()); akt.append(p)
        elif b == 'H': p = (zahl(), p[1]); akt.append(p)
        elif b == 'V': p = (p[0], zahl()); akt.append(p)
        elif b == 'Q':
            q = (zahl(), zahl()); e = (zahl(), zahl())
            for k in range(1, n + 1): t = k / n; akt.append(tuple((1 - t) ** 2 * p[j] + 2 * t * (1 - t) * q[j] + t * t * e[j] for j in (0, 1)))
            p = e
        elif b == 'C':
            q = (zahl(), zahl()); r = (zahl(), zahl()); e = (zahl(), zahl())
            for k in range(1, n + 1): t = k / n; akt.append(tuple((1 - t) ** 3 * p[j] + 3 * t * (1 - t) ** 2 * q[j] + 3 * t * t * (1 - t) * r[j] + t ** 3 * e[j] for j in (0, 1)))
            p = e
    if akt: aus.append(akt)
    return aus
def P(stoff, d, w=3.0): return [(stoff, pfad(d), w)]
def kreis(stoff, x, y, r, w=3.0, ry=None, n=56): return [(stoff, [[(x + r * math.cos(2 * math.pi * k / n), y + (ry or r) * math.sin(2 * math.pi * k / n)) for k in range(n)]], w)]
def zug(stoff, pts, b0, b1=None, w=2.0, mitte=None):
    """Strich entlang einer Punktfolge mit wechselnder Breite b0 bis b1, wahlweise dickster Stelle mitte"""
    if isinstance(pts, str): pts = pfad(pts)[0]
    p = np.array(pts, float); b1 = b0 if b1 is None else b1; n = len(p); t = np.linspace(0, 1, n); b = b0 + (b1 - b0) * t if mitte is None else np.interp(t, [0, 0.5, 1], [b0, mitte, b1])
    r = np.gradient(p, axis=0); r /= np.maximum(np.hypot(r[:, 0], r[:, 1]), 1e-6)[:, None]; q = np.stack([-r[:, 1], r[:, 0]], 1) * (b / 2)[:, None]
    kap = [[(p[k][0] + b[k] / 2 * math.cos(a), p[k][1] + b[k] / 2 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 16)] for k in (0, n - 1) if b[k] > 1.2]
    return [(stoff, [list(map(tuple, p + q)) + list(map(tuple, (p - q)[::-1]))] + kap, w)]
def ringe(stoff, x, y, r, b, w=2.0, a0=0, a1=360): a = np.radians(np.linspace(a0, a1, max(int(abs(a1 - a0) / 6), 4) + 1)); return zug(stoff, [(x + r * math.cos(t), y + r * math.sin(t)) for t in a], b, w=w)
def sichel(stoff, r, b, a0, a1, x=0, y=0, w=2.5):
    """Hiebspur: Bogen, in der Mitte dick, an den Enden spitz"""
    a = np.radians(np.linspace(a0, a1, 40)); t = np.linspace(0, 1, 40); br = b * np.sin(np.pi * t ** 0.8) ** 0.8; aus = [(x + r * math.cos(v), y + r * math.sin(v)) for v in a]; inn = [(x + (r - q) * math.cos(v), y + (r - q) * math.sin(v)) for v, q in zip(a, br)]; return [(stoff, [aus + inn[::-1]], w)]
def strahlen(stoff, n, r0, r1, b, x=0, y=0, w=2.0, kurz=None, start=-90, bogen=360):
    o = []
    for k in range(n):
        a = math.radians(start + bogen * k / (n if bogen == 360 else max(n - 1, 1))); r = r1 if kurz is None or k % 2 == 0 else kurz; c, s = math.cos(a), math.sin(a); o.append([(x + r0 * c - b * s, y + r0 * s + b * c), (x + r * c, y + r * s), (x + r0 * c + b * s, y + r0 * s - b * c)])
    return [(stoff, o, w)]
def stern(stoff, n, r0, r1, x=0, y=0, w=3.0, dreh=-90): return [(stoff, [[(x + (r1 if k % 2 == 0 else r0) * math.cos(math.radians(dreh + 180 * k / n)), y + (r1 if k % 2 == 0 else r0) * math.sin(math.radians(dreh + 180 * k / n))) for k in range(2 * n)]], w)]
def spirale(stoff, r, um, b, x=0, y=0, arme=1, start=0, w=2.0, innen=3):
    o = []
    for k in range(arme):
        t = np.linspace(0, 1, 70); a = np.radians(start + 360 * k / arme) + t * um * 2 * math.pi; q = innen + (r - innen) * t ** 0.85; o += zug(stoff, list(zip(x + q * np.cos(a), y + q * np.sin(a))), b * 0.45, b * 0.25, w, b)
    return [(stoff, [p for e in o for p in e[1]], w)]
def T(el, x=0, y=0, r=0, s=1.0, sx=None):
    """Verschieben, drehen, skalieren (sx = -1 spiegelt)"""
    c, q = math.cos(math.radians(r)), math.sin(math.radians(r)); a = s * (sx if sx is not None else 1); return [(m, [[(x + a * px * c - s * py * q, y + a * px * q + s * py * c) for px, py in l] for l in ls], w * abs(s)) for m, ls, w in el]
def um(el, stoff): return [(stoff, ls, w) for m, ls, w in el]
# ---------- Dinge
def schwert(kl='s'): return P(kl, 'M0 -48 L6 -38 L4.6 15 L-4.6 15 L-6 -38 Z', 4) + P('d', 'M-0.9 -34 L0.9 -34 L0.9 12 L-0.9 12 Z', .6) + P('l', 'M-3 20 L3 20 L3 37 L-3 37 Z') + P('g', 'M-19 13 Q0 20 19 13 L20 19 Q0 27 -20 19 Z') + kreis('g', 0, 41, 5.5)
def dolch(kl='s'): return P(kl, 'M0 -44 C9 -26 8 -6 6 8 L-6 8 C-8 -6 -5 -26 0 -44 Z', 4) + P('l', 'M-3.4 14 L3.4 14 L3.4 32 L-3.4 32 Z') + P('g', 'M-14 7 Q0 13 14 7 L14 13 Q0 20 -14 13 Z') + kreis('g', 0, 36, 5)
def messer(kl='s'): return P(kl, 'M0 -42 L6 -22 L4 12 L-4 12 L-5 -22 Z', 3) + P('g', 'M-7 11 L7 11 L6 16 L-6 16 Z') + P('l', 'M-3 16 L3 16 L4 36 L-4 36 Z')
def saebel(kl='s'): return P(kl, 'M20 -46 C16 -16 8 4 0 16 L-9 11 C0 -4 8 -22 20 -46 Z', 4) + P('g', 'M-18 4 C-10 10 2 18 9 22 L6 27 C-6 22 -16 14 -21 9 Z') + P('l', 'M-8 17 L-2 21 L-14 40 L-20 36 Z') + kreis('g', -17, 40, 5)
def axt(kl='s'): return zug('l', [(-14, 46), (12, -42)], 6.5) + P(kl, 'M4 -32 C18 -46 36 -40 44 -20 C44 -8 38 2 30 8 C28 -4 18 -10 -2 -12 Z', 6) + P('g', 'M1 -38 L15 -34 L9 -10 L-5 -14 Z')
def doppelaxt(kl='s'): return zug('l', [(0, 47), (0, -40)], 6.5) + P(kl, 'M3 -30 C16 -44 30 -44 38 -42 C46 -26 46 -10 38 4 C30 2 16 0 3 -12 Z', 6) + P(kl, 'M-3 -30 C-16 -44 -30 -44 -38 -42 C-46 -26 -46 -10 -38 4 C-30 2 -16 0 -3 -12 Z', 6) + P('g', 'M-6 -34 L6 -34 L6 -8 L-6 -8 Z') + kreis('g', 0, 46, 4)
def hammer(kl='e'): return zug('l', [(0, 46), (0, -22)], 7) + P(kl, 'M-28 -42 L28 -42 L32 -36 L32 -16 L28 -10 L-28 -10 L-32 -16 L-32 -36 Z', 6) + P('g', 'M-8 -44 L8 -44 L8 -8 L-8 -8 Z')
SCH = 'M0 -44 C12 -37 26 -34 37 -34 C39 0 28 28 0 46 C-28 28 -39 0 -37 -34 C-26 -34 -12 -37 0 -44 Z'
def schild(innen='f', wappen=None): return P('g', SCH, 5) + T(P(innen, SCH, 4), 0, 0, 0, 0.78) + (T(wappen, 0, -1, 0, 0.5) if wappen else [])
def rundschild(innen='l'): return kreis('g', 0, 0, 42, 5) + kreis(innen, 0, 0, 34, 3) + strahlen('g', 4, 6, 35, 3, start=-45) + kreis('g', 0, 0, 11, 6)
def glocke(kl='g'): return ringe(kl, 0, -40, 6, 4) + P(kl, 'M0 -36 C16 -34 18 -16 20 0 C22 13 28 20 36 27 L-36 27 C-28 20 -22 13 -20 0 C-18 -16 -16 -34 0 -36 Z', 9) + P('d', 'M-21 1 L21 1 L22 4 L-22 4 Z', 1) + P(kl, 'M-39 25 L39 25 L36 32 L-36 32 Z') + kreis('e', 0, 37, 7)
def harpune(kl='s'): return zug('l', [(0, 48), (0, -20)], 5) + P(kl, 'M0 -49 L10 -26 L4 -28 L4 -14 L-4 -14 L-4 -28 L-10 -26 Z', 3) + P('g', 'M-5 -15 L5 -15 L5 -8 L-5 -8 Z') + ringe('g', 0, 42, 5, 2.6)
def haken(kl='s'): return zug(kl, 'M6 -44 L6 8 C6 28 -26 28 -26 6', 7, 6) + P(kl, 'M-34 10 L-26 -14 L-15 6 L-23 4 Z') + P(kl, 'M6 -20 L20 -8 L6 -4 Z') + ringe('g', 6, -42, 6, 4)
def dreizack(kl='s'): return zug('l', [(0, 48), (0, -6)], 5) + zug(kl, 'M-22 -28 C-22 -6 -10 -4 0 -4 C10 -4 22 -6 22 -28', 5) + zug(kl, [(0, -4), (0, -34)], 5) + sum([P(kl, f'M{x} {y - 16} L{x + 8} {y + 3} L{x} {y} L{x - 8} {y + 3} Z') for x, y in ((-22, -28), (0, -33), (22, -28))], []) + P('g', 'M-6 -6 L6 -6 L6 2 L-6 2 Z')
def anker(kl='e'): return ringe('g', 0, -39, 7, 4) + zug(kl, [(0, -32), (0, 38)], 8) + zug(kl, [(-19, -20), (19, -20)], 6) + zug(kl, 'M-34 10 C-30 34 -14 40 0 40 C14 40 30 34 34 10', 5, 5, 3, 9) + P(kl, 'M-34 -4 L-22 16 L-42 18 Z') + P(kl, 'M34 -4 L42 18 L22 16 Z')
def glied(kl='e'): return ringe(kl, 0, 0, 1, 1) and zug(kl, 'M-5 -8 C-5 -16 5 -16 5 -8 L5 8 C5 16 -5 16 -5 8 L-5 -8', 4)
def kette(n=4, kl='e'): return sum([T(glied(kl), 0, -20 * (n - 1) / 2 + 20 * k, 0, 1.0 if k % 2 == 0 else 0.98, 1.0 if k % 2 == 0 else 0.35) for k in range(n)], [])
def welle(kl='f'): return P(kl, 'M-47 32 C-42 -8 -18 -38 14 -36 C36 -34 46 -16 38 0 C34 9 21 10 17 2 C14 -6 22 -12 27 -8 C24 -18 9 -17 4 -4 C-2 12 16 26 47 24 L47 33 C20 40 -20 40 -47 32 Z', 6) + zug('h', 'M-36 22 C-30 -8 -10 -28 14 -28', 1, 1, 1, 3.5)
def wogen(kl='f', n=3, b=6): return sum([zug(kl, [(x, 14 * (k - (n - 1) / 2) + 6 * math.sin(x / 9.5 + k * 0.9)) for x in np.linspace(-42 + 4 * abs(k - 1), 42 - 4 * abs(k - 1), 50)], 1, 1, 2, b) for k in range(n)], [])
def tropfen(kl='f'): return P(kl, 'M0 -42 C8 -20 26 -4 26 14 C26 29 14 40 0 40 C-14 40 -26 29 -26 14 C-26 -4 -8 -20 0 -42 Z', 9) + P('h', 'M-14 8 C-16 20 -8 28 -2 30 C-12 32 -20 22 -14 8 Z', 1.5)
def flamme(kl='f'): return P(kl, 'M3 -48 C8 -28 30 -14 29 12 C28 32 14 44 0 44 C-16 44 -29 32 -28 12 C-27 0 -18 -7 -17 -22 C-9 -16 -5 -11 -4 -4 C4 -15 7 -31 3 -48 Z', 8) + P('h', 'M3 -8 C5 4 15 10 14 23 C13 33 7 39 0 39 C-8 39 -14 32 -13 23 C-12 16 -8 13 -7 6 C-3 9 0 11 0 15 C3 9 4 1 3 -8 Z', 4)
def sonne(kl='f', n=12, r=17, R=45, k=34): return strahlen(kl, n, r + 3, R, 4.5, kurz=k) + kreis('h', 0, 0, r, 9)
def schaedel(kl='k'): return P(kl, 'M0 -38 C24 -38 33 -22 32 -4 C31 8 24 12 20 16 L19 30 C10 36 -10 36 -19 30 L-20 16 C-24 12 -31 8 -32 -4 C-33 -22 -24 -38 0 -38 Z', 10) + kreis('d', -13, -2, 9, 3, 8) + kreis('d', 13, -2, 9, 3, 8) + P('d', 'M0 6 L5 16 L-5 16 Z', 1) + P('d', 'M-9 24 L-7 24 L-7 34 L-9 34 Z M-1 24 L1 24 L1 35 L-1 35 Z M7 24 L9 24 L9 34 L7 34 Z', 1)
def laterne(kl='g'): return ringe(kl, 0, -40, 6, 3.5) + P(kl, 'M0 -36 C10 -34 18 -28 22 -20 L-22 -20 C-18 -28 -10 -34 0 -36 Z', 4) + P('f', 'M-17 -20 L17 -20 L20 26 L-20 26 Z', 3) + T(flamme('h'), 0, 6, 0, 0.42) + P(kl, 'M-20 -20 L-16 -20 L-18 28 L-23 28 Z M20 -20 L16 -20 L18 28 L23 28 Z', 2) + P(kl, 'M-26 26 L26 26 L24 38 L-24 38 Z', 4)
def kerze(): return P('k', 'M-11 -8 C-6 -11 6 -11 11 -8 L11 34 L-11 34 Z', 6) + P('k', 'M6 -9 C14 -6 14 6 11 10 L7 10 Z', 2) + P('g', 'M-24 32 L24 32 C22 42 12 46 0 46 C-12 46 -22 42 -24 32 Z', 4) + zug('d', [(0, -8), (0, -16)], 2) + T(flamme('f'), 0, -28, 0, 0.42)
def banner(kl='f'): return zug('l', [(-24, 48), (-24, -44)], 5) + kreis('g', -24, -46, 5) + P(kl, 'M-22 -40 C-4 -46 10 -30 38 -38 L30 -18 L38 4 C12 12 -4 -4 -22 4 Z', 5)
def horn(): return P('g', 'M-44 -10 C-30 20 0 26 24 2 L36 -28 L46 -2 L42 26 C10 46 -36 36 -48 -8 Z', 9) + P('l', 'M-10 17 L2 16 L4 33 L-8 34 Z', 2) + kreis('d', 41, -2, 5, 2, 18)
def auge(kl='f'): return P('k', 'M-46 0 C-26 -30 26 -30 46 0 C26 30 -26 30 -46 0 Z', 6) + kreis(kl, 0, 0, 18, 5) + kreis('d', 0, 0, 8, 2) + kreis('h', -5, -6, 3.5, 1.5)
def muenze(kl='g'): return kreis(kl, 0, 0, 30, 4) + ringe('d', 0, 0, 24, 1.6, 0.5) + T(glocke('d'), 0, 0, 0, 0.45) + T(glocke(kl), -.8, -.8, 0, 0.42)
def stiefel(kl='l'): return P(kl, 'M-16 -42 L12 -42 L10 4 C22 8 38 14 40 28 L40 34 L-18 34 Z', 8) + P('g', 'M-18 -43 L14 -43 L14 -34 L-18 -34 Z') + P('e', 'M-20 33 L42 33 L42 40 L4 40 L4 38 L-4 38 L-4 42 L-20 42 Z')
def fluegel(kl='h'): return P(kl, 'M40 -34 C10 -40 -24 -26 -42 8 C-32 2 -26 2 -22 4 C-28 12 -30 16 -30 22 C-22 14 -14 12 -8 14 C-12 20 -12 26 -10 30 C4 18 30 8 40 -34 Z', 5)
def blitz(kl='f'): return P(kl, 'M12 -48 L-26 6 L-4 6 L-14 48 L28 -10 L4 -10 L22 -48 Z', 5)
def zacke(pts, kl='f', b=7): return zug(kl, pts, b, 2, 2)
def splitter(kl='f'): return P(kl, 'M0 -46 L10 -14 L7 34 L-3 46 L-10 20 L-8 -16 Z', 5) + P('h', 'M0 -40 L2 -10 L0 30 L-6 14 L-5 -16 Z', 2)
def sanduhr(): return P('k', 'M-20 -34 L20 -34 C20 -14 5 -6 5 0 C5 6 20 14 20 34 L-20 34 C-20 14 -5 6 -5 0 C-5 -6 -20 -14 -20 -34 Z', 5) + P('f', 'M-14 -20 C-6 -24 6 -24 14 -20 C12 -10 3 -5 2 2 L-2 2 C-3 -5 -12 -10 -14 -20 Z M-16 32 C-12 18 -4 14 0 10 C4 14 12 18 16 32 Z', 3) + P('g', 'M-28 -44 L28 -44 L28 -34 L-28 -34 Z M-28 34 L28 34 L28 44 L-28 44 Z', 3)
def uhr(kl='g', h=(0, -20), m=(13, 8)): return kreis(kl, 0, 0, 43, 5) + kreis('d', 0, 0, 34, 2) + strahlen(kl, 12, 33, 26, 1.6, w=1) + zug('f', [(0, 0), h], 4.5, 3) + zug('f', [(0, 0), m], 4.5, 3) + kreis('g', 0, 0, 4.5)
def muschel(kl='f'): return P(kl, 'M0 38 C-10 34 -14 30 -16 28 C-34 14 -46 -6 -36 -20 C-30 -28 -24 -26 -20 -24 C-18 -36 -8 -40 0 -40 C8 -40 18 -36 20 -24 C24 -26 30 -28 36 -20 C46 -6 34 14 16 28 C14 30 10 34 0 38 Z', 8) + P('d', 'M-1 30 L0 -34 L1 30 Z M-4 29 L-19 -22 L-17 -23 L-2 29 Z M4 29 L19 -22 L17 -23 L2 29 Z M-7 27 L-34 -14 L-32 -16 L-5 27 Z M7 27 L34 -14 L32 -16 L5 27 Z', 0.6) + P(kl, 'M-14 30 L14 30 L10 42 L-10 42 Z')
def wolke(kl='f'): return kreis(kl, -20, 8, 18, 8) + kreis(kl, 20, 10, 17, 8) + kreis(kl, 0, -8, 23, 10) + kreis(kl, 2, 15, 18, 8)
def fass(): return P('l', 'M-22 -36 L22 -36 C32 -14 32 14 22 38 L-22 38 C-32 14 -32 -14 -22 -36 Z', 10) + P('d', 'M-9 -36 L-8 -36 C-11 -10 -11 12 -8 38 L-9 38 C-12 12 -12 -10 -9 -36 Z M9 -36 L8 -36 C11 -10 11 12 8 38 L9 38 C12 12 12 -10 9 -36 Z', 0.5) + P('e', 'M-27 -24 L27 -24 L29 -16 L-29 -16 Z M-29 18 L29 18 L27 26 L-27 26 Z', 3)
def falle(): return ringe('e', 0, 10, 34, 6, 3, 180, 360) + ringe('e', 0, 14, 34, 6, 3, 0, 180) + strahlen('s', 7, 33, 17, 4.5, 0, 10, start=190, bogen=160) + strahlen('s', 7, 33, 17, 4.5, 0, 14, start=10, bogen=160) + kreis('g', 0, 12, 8, 4) + kreis('g', -38, 12, 6) + kreis('g', 38, 12, 6)
def faust(kl='l'): return P(kl, 'M-26 -20 C-26 -28 -14 -28 -13 -21 C-12 -30 0 -30 1 -22 C3 -29 14 -28 14 -20 C17 -26 27 -23 26 -14 L26 6 C24 18 16 22 14 30 L14 42 L-18 42 L-18 28 C-28 20 -30 4 -26 -20 Z', 9) + P('d', 'M-14 -20 L-12.6 -20 L-12.6 -4 L-14 -4 Z M0 -21 L1.4 -21 L1.4 -4 L0 -4 Z M13 -19 L14.4 -19 L14.4 -4 L13 -4 Z', 0.6) + P(kl, 'M-30 2 C-20 -6 -2 -4 6 0 C10 6 6 12 0 12 L-20 14 Z', 5) + P('g', 'M-21 32 L17 32 L17 42 L-21 42 Z')
def kessel(kl='e'): return P(kl, 'M-32 -12 L32 -12 C36 16 22 34 0 34 C-22 34 -36 16 -32 -12 Z', 10) + P(kl, 'M-38 -20 L38 -20 L36 -11 L-36 -11 Z') + P(kl, 'M-22 30 L-14 34 L-20 46 L-26 44 Z M22 30 L14 34 L20 46 L26 44 Z')
def hand(kl='k'): return P(kl, 'M-20 46 L-18 26 C-30 12 -38 2 -40 -8 C-34 -14 -28 -6 -20 4 L-22 -30 C-20 -38 -12 -36 -12 -30 L-9 -6 L-7 -38 C-4 -46 4 -44 3 -36 L3 -7 L9 -33 C13 -40 20 -36 18 -29 L14 -2 L22 -18 C27 -24 33 -18 30 -12 C24 6 22 22 14 30 L14 46 Z', 6)
def herz(kl='f'): return P(kl, 'M0 40 C-24 22 -42 4 -40 -16 C-38 -34 -12 -40 0 -18 C12 -40 38 -34 40 -16 C42 4 24 22 0 40 Z', 10) + P('h', 'M-30 -12 C-30 -24 -20 -28 -14 -25 C-24 -22 -26 -16 -26 -8 Z', 1.5)
def rumpf(): return P('l', 'M-44 -12 C-20 -4 20 -4 44 -12 C40 14 22 34 0 40 C-22 34 -40 14 -44 -12 Z', 8) + P('e', 'M-42 -3 C-20 5 20 5 42 -3 L40 5 C20 13 -20 13 -40 5 Z M-34 14 C-16 20 16 20 34 14 L30 21 C14 27 -14 27 -30 21 Z', 3) + P('l', 'M-3 -46 L3 -46 L3 -6 L-3 -6 Z')
def riss(kl='d'): return zug(kl, 'M0 0 L-8 9 L-3 17 L-14 30 L-10 40', 5, 1) + zug(kl, 'M0 0 L10 7 L8 16 L20 24', 4, 1) + zug(kl, 'M0 0 L-16 4 L-26 0', 3, 1)
def netz(kl='l', kn='g'):
    o = [(kl, [], 1.4)]
    for k in range(-3, 4):
        for s in (0, 1):
            p = []
            for t in np.linspace(-1, 1, 24): u = k * 13; v = t * math.sqrt(max(46 ** 2 - u * u, 0)); f = 1 - 0.10 * (abs(t)); x, y = ((u * f + v) * 0.7071, (v - u * f) * 0.7071) if s == 0 else ((u * f - v) * 0.7071, (v + u * f) * 0.7071); p.append((x, y))
            o[0][1].extend(zug(kl, p, 2.6)[0][1])
    return o + [(kn, [l for a in range(-2, 3) for b in range(-2, 3) if a * a + b * b < 8 for l in kreis(kn, (a + b) * 9.1, (b - a) * 9.1, 2.7, n=14)[0][1]], 1.5)]
def pfeil(kl='f'): return P(kl, 'M0 -44 L22 -14 L9 -18 L9 40 L-9 40 L-9 -18 L-22 -14 Z', 5)
def winkel(kl='f'): return P(kl, 'M0 -18 L30 14 L30 26 L0 -4 L-30 26 L-30 14 Z', 4)
def krone(): return P('g', 'M-34 26 L-40 -20 L-20 0 L0 -32 L20 0 L40 -20 L34 26 Z', 5) + P('g', 'M-34 26 L34 26 L34 36 L-34 36 Z') + kreis('f', 0, 12, 6) + kreis('f', -20, 14, 4) + kreis('f', 20, 14, 4)
def turm(): return P('e', 'M-26 -34 L-14 -34 L-14 -26 L-6 -26 L-6 -34 L6 -34 L6 -26 L14 -26 L14 -34 L26 -34 L26 -14 L20 -10 L24 42 L-24 42 L-20 -10 L-26 -14 Z', 5) + P('d', 'M-6 42 L-6 22 C-6 12 6 12 6 22 L6 42 Z', 2)
def fels(): return P('e', 'M-44 38 L-34 2 L-18 -18 L-6 -44 L14 -34 L28 -4 L42 14 L46 38 Z', 6) + P('s', 'M-6 -44 L-12 -10 L-2 14 L-18 38 L-44 38 L-34 2 L-18 -18 Z', 3)
def wal(): return P('f', 'M-44 4 C-40 -22 -4 -28 18 -8 C28 0 34 -4 36 -12 C28 -18 28 -26 30 -30 C36 -28 40 -26 42 -20 C46 -26 50 -26 50 -26 C50 -14 46 -8 42 -6 C42 14 18 28 -10 26 C-30 24 -42 16 -44 4 Z', 8) + kreis('d', -28, 2, 2.6, 1) + zug('h', 'M-42 10 C-28 16 -12 16 0 10', 1, 1, 1, 2.4)
def fisch(): return P('f', 'M-42 0 C-26 -22 8 -22 24 -2 L42 -18 L38 0 L42 18 L24 2 C8 22 -26 22 -42 0 Z', 7) + kreis('d', -26, -3, 3.4, 1)
def buch(): return P('l', 'M-42 -28 C-26 -34 -10 -32 0 -24 C10 -32 26 -34 42 -28 L42 32 C26 26 10 28 0 36 C-10 28 -26 26 -42 32 Z', 5) + P('k', 'M-36 -26 C-24 -30 -10 -28 -1.5 -20 L-1.5 28 C-10 22 -24 20 -36 25 Z M36 -26 C24 -30 10 -28 1.5 -20 L1.5 28 C10 22 24 20 36 25 Z', 4) + P('d', 'M-30 -16 L-8 -13 L-8 -11 L-30 -14 Z M-30 -5 L-8 -2 L-8 0 L-30 -3 Z M-30 6 L-8 9 L-8 11 L-30 8 Z M30 -16 L8 -13 L8 -11 L30 -14 Z M30 -5 L8 -2 L8 0 L30 -3 Z', .5)
def karte(): return P('k', 'M-42 -28 L-14 -36 L14 -28 L42 -36 L42 28 L14 36 L-14 28 L-42 36 Z', 4) + P('d', 'M-14.6 -34 L-13.4 -34 L-13.4 28 L-14.6 28 Z M13.4 -28 L14.6 -28 L14.6 34 L13.4 34 Z', .6) + zug('f', 'M-32 18 C-20 -4 -6 20 4 2 C12 -10 20 4 28 -14', 3.5) + P('f', 'M22 -26 L34 -14 L31 -11 L19 -23 Z M31 -26 L34 -23 L22 -11 L19 -14 Z', 2)
def baum(): return zug('g', [(0, 44), (0, -4)], 7, 5) + zug('g', 'M0 14 C-14 10 -26 2 -28 -14', 5, 3) + zug('g', 'M0 14 C14 10 26 2 28 -14', 5, 3) + zug('g', [(0, 0), (0, -26)], 5, 3) + sum([kreis('f', x, y, r, 5) for x, y, r in ((0, -34, 11), (-29, -20, 9), (29, -20, 9))], []) + P('g', 'M-20 46 C-10 38 10 38 20 46 Z')
def beutel(): return P('l', 'M-14 -20 C-40 0 -44 40 -20 44 L20 44 C44 40 40 0 14 -20 Z', 11) + P('l', 'M-14 -22 L-22 -42 C-10 -36 10 -36 22 -42 L14 -22 Z', 4) + zug('g', 'M-17 -20 C-6 -15 6 -15 17 -20', 6) + zug('g', 'M10 -17 C16 -6 14 2 18 10', 3)
def zahnrad(): return [('g', [[((R := 44 if k % 4 in (0, 1) else 33) * math.cos(2 * math.pi * (k + .5) / 32), R * math.sin(2 * math.pi * (k + .5) / 32)) for k in range(32)]], 5)] + kreis('d', 0, 0, 15, 2) + ringe('g', 0, 0, 16, 5)
def kompass(): return ringe('g', 0, 0, 38, 5) + strahlen('e', 4, 7, 32, 7, start=-45) + strahlen('f', 4, 7, 47, 8) + kreis('g', 0, 0, 6)
def helm(): return P('s', 'M0 -42 C24 -42 34 -22 34 0 L32 34 L12 42 L10 8 L-10 8 L-12 42 L-32 34 L-34 0 C-34 -22 -24 -42 0 -42 Z', 8) + P('g', 'M-34 -4 L34 -4 L34 6 L4 6 L3 28 L-3 28 L-4 6 L-34 6 Z') + P('g', 'M-3 -44 L3 -44 L3 -4 L-3 -4 Z')
def brust(): return P('s', 'M-30 -34 L-14 -40 C-8 -30 8 -30 14 -40 L30 -34 L40 -16 L28 -6 L28 38 C10 46 -10 46 -28 38 L-28 -6 L-40 -16 Z', 9) + P('d', 'M-0.8 -30 L0.8 -30 L0.8 40 L-0.8 40 Z', .6) + P('g', 'M-28 18 L28 18 L28 25 L-28 25 Z')
def reif(kl='g'): return ringe(kl, 0, 10, 28, 9, 4) + P('g', 'M-14 -22 L14 -22 L8 -12 L-8 -12 Z') + P('f', 'M0 -48 L15 -34 L0 -18 L-15 -34 Z', 5)
def amulett(): return zug('g', 'M-28 -46 C-26 -14 -8 -8 0 -4 C8 -8 26 -14 28 -46', 3) + kreis('g', 0, 18, 24, 5) + kreis('f', 0, 18, 15, 6)
def flasche(): return P('l', 'M-6 -46 L6 -46 L6 -34 L-6 -34 Z') + P('h', 'M-8 -36 L8 -36 L8 -14 C26 -6 34 10 30 26 C26 40 14 44 0 44 C-14 44 -26 40 -30 26 C-34 10 -26 -6 -8 -14 Z', 6) + P('f', 'M-26 8 C-12 2 10 14 27 8 C30 26 22 39 0 39 C-22 39 -30 26 -26 8 Z', 7) + P('g', 'M-10 -34 L10 -34 L10 -28 L-10 -28 Z')
def zelt(): return P('l', 'M0 -36 L44 34 L-44 34 Z', 6) + P('d', 'M0 -14 L13 34 L-13 34 Z', 2) + zug('l', [(-6, -46), (2, -32)], 3) + zug('l', [(6, -46), (-2, -32)], 3)
def tor(): return P('e', 'M-34 44 L-34 -8 C-34 -52 34 -52 34 -8 L34 44 Z', 6) + P('f', 'M-22 44 L-22 -8 C-22 -36 22 -36 22 -8 L22 44 Z', 4) + P('h', 'M-6 30 L-6 4 L-14 4 L0 -16 L14 4 L6 4 L6 30 Z', 3)
def mund(): return P('f', 'M-40 0 C-24 -20 -8 -16 0 -10 C8 -16 24 -20 40 0 C24 24 -24 24 -40 0 Z', 6) + P('d', 'M-30 0 C-12 -4 12 -4 30 0 C12 8 -12 8 -30 0 Z', 2)
def sprech(): return P('k', 'M-40 -32 L40 -32 L40 16 L4 16 L-14 38 L-12 16 L-40 16 Z', 6) + kreis('d', -18, -8, 4.5, 1) + kreis('d', 0, -8, 4.5, 1) + kreis('d', 18, -8, 4.5, 1)
def person(): return kreis('g', 0, -22, 17, 7) + P('g', 'M-34 42 C-34 12 -16 2 0 2 C16 2 34 12 34 42 Z', 8)
