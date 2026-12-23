"""Zeichnet alle Rahmen, Tafeln, Knoepfe und Balken nach art/ui/. Masse in Bildschirmpunkten mal 2 (Q).
Aufruf: python tools/ui/rahmen.py [namen ...]
Achtung: Ohne Namen ueberschreibt der Lauf die gemalten Teile aus gemini2.py."""
import sys, os
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from stoff import *
Z = Path(__file__).resolve().parents[2] / 'art/ui'; Q = 2; S = 2     # Q: Aufloesung im Spiel, S: Ueberabtastung beim Rechnen
G = Q * S
def sichern(n, im): im.save(Z / f'{n}.png', optimize=True); return n
def kordel(lauf, quer, breit, takt, hoehe):
    """Gedrehtes Tau als Relief. lauf = Laengsrichtung"""
    t = np.clip(1 - (quer / (breit / 2)) ** 2, 0, 1); p = ((lauf + quer * 0.9) / takt) % 1.0; return np.sqrt(t) * hoehe * (0.55 + 0.45 * np.sqrt(np.clip(1 - (2 * p - 1) ** 2, 0, 1)))
def welle(lauf, quer, breit, takt):
    """Laufende Wellen (Laufender Hund) als Band: 1 = Metall, 0 = Vertiefung"""
    u = ((lauf / takt) % 1.0) * 2 - 1; v = quer / (breit / 2); r = np.hypot(u * 0.95 - 0.12, v * 0.80 - 0.10); w = np.arctan2(v * 0.80 - 0.10, u * 0.95 - 0.12); sp = np.sin(w + r * 7.2 + 0.6); return stufe(-0.25, 0.25, sp) * stufe(1.0, 0.86, np.abs(v))

def seiten(x, y, B, H, d):
    """Laengskoordinate entlang der naechsten Kante"""
    dx = np.minimum(x, B - x); dy = np.minimum(y, H - y); return np.where(dy < dx, x, y)

def tafel():
    """Grosse Tafel: Schieferkante, Bronzetau, Zierecken mit Windrose. Mitte frei, innen Schatten. Rand 60 Punkte"""
    n = 60 * 2 + 96; B = n * G; x, y = gitter(B, B); d = -eck(x, y, B / 2, B / 2, B / 2, B / 2) / G; l = seiten(x, y, B, B, d) / G
    # Stein aussen 0..18, Bronze 5..15
    stein_a = deckt(d - 18.0, 1.0 / G * 2) ; hs = np.minimum(stufe(0, 3.0, d), stufe(18.5, 15.5, d)) * 7 * S
    c = schiefer(B, B, 21, 1.55, 0.7, hs); a = stein_a
    hb = wulst(d, 6.2, 2.2, 2.4 * G) * 0.6 + wulst(d, 14.2, 2.0, 2.4 * G) * 0.6 + kordel(l, d - 10.2, 6.4, 6.0, 1.9 * G); m = deckt(np.abs(d - 10.2) - 5.2, 0.6); cb = bronze(hb, 31, 0.6, 0.0, 9.0, 0.8)
    c = c * (1 - 0.6 * weich(m, 2 * G) * (1 - m))[..., None]; c, a = ueber(c, a, cb, m)
    # Zierecken: abgeschraegte Platte mit Windrose
    for ex in (0, 1):
        for ey in (0, 1):
            cx = 19.0 if ex == 0 else n - 19.0; cy = 19.0 if ey == 0 else n - 19.0; X = x / G - cx; Y = y / G - cy; pl = eck(X, Y, 0, 0, 18, 18, 0, 9); r = np.hypot(X, Y); w = np.arctan2(Y, X)
            h = stufe(0, -2.0, pl) * 2.4 + stufe(-4.0, -3.0, pl) * -0.0 + wulst(pl, -2.6, 2.6, 1.6) + wulst(r, 11.2, 2.2, 1.5)
            st = np.abs(np.cos(w * 2)) ** 3; lang = 4.0 + 5.8 * st; kl = np.abs(np.cos(w * 2 + np.pi / 2)) ** 5; lang = np.maximum(lang, 3.0 + 4.4 * kl); stern = stufe(0.6, -0.6, r - lang); fl = np.sin(w * 4) * np.sign(np.cos(w * 4 + 1e-6))
            h += stern * (1.3 + 1.2 * np.clip(1 - r / 10, 0, 1) + 0.35 * np.sign(np.sin(w * 4))) + wulst(r, 0, 5.0, 1.8)
            mp = deckt(pl, 0.5); ce = bronze(weich(h * G * 0.62, 0.8), 41 + ex * 2 + ey, 0.62, 0, 10, 0.9); sch = weich(mp, 2.2 * G) * (1 - mp) * 0.75; c, a = ueber(c, a, np.zeros_like(c), np.roll(np.roll(sch, 2 * G // 2, 0), 2 * G // 2, 1) * (1 - mp)); c, a = ueber(c, a, ce, mp)
    inn = stufe(42.0, 17.0, d) ** 1.6 * 0.62 * (d > 17.0); c, a = ueber(np.zeros_like(c), inn, c, a)
    return sichern('tafel', kleiner(bild(c, a), S))

def leiste():
    """Schmaler Bronzerahmen fuer kleine Tafeln. Rand 16 Punkte"""
    n = 64; B = n * G; x, y = gitter(B, B); d = -eck(x, y, B / 2, B / 2, B / 2, B / 2, 0, 7 * G) / G; h = wulst(d, 1.9, 3.4, 1.5 * G) + wulst(d, 5.2, 1.3, 0.8 * G)
    m = np.maximum(deckt(np.abs(d - 1.9) - 1.7, 0.5), deckt(np.abs(d - 5.2) - 0.6, 0.4)); c = bronze(h, 51, 0.55, 0.1, 6, 0.9); a = m; c, a = ueber(np.zeros_like(c), stufe(13, 2, d) * 0.45 * (d > 0), c, a)
    for ex in (0, 1):
        for ey in (0, 1):
            X = np.abs(x / G - (6.0 if ex == 0 else n - 6.0)); Y = np.abs(y / G - (6.0 if ey == 0 else n - 6.0)); r = (X + Y) - 4.6; hh = stufe(0, -4.6, r) * 3.0 * G; mm = deckt(r * 0.707, 0.5); c, a = ueber(c, a, bronze(hh, 55, 0.3, 0.35, 6, 0.8), mm)
    return sichern('leiste', kleiner(bild(c, a), S))

def _reihe(name, an, wahl):
    """Listenzeile aus Leder mit Bronzekante. Rand 14 Punkte"""
    B, H = 200 * G, 52 * G; x, y = gitter(H, B); d = -eck(x, y, B / 2, H / 2, B / 2, H / 2, 5 * G) / G
    ton = (0.20, 0.150, 0.092) if an else ((0.12, 0.165, 0.158) if wahl else (0.108, 0.098, 0.090)); c = leder(H, B, 61, ton, stufe(1.5, 5.5, d) * 2.2 * S)
    X = x / G; Y = y / G; naht = (np.abs(d - 5.6) < 0.45) & ((seiten(X, Y, 200, 52, d) % 5.0) < 3.1); c = misch(c, c * 1.9 + F(0.05, 0.045, 0.03), weich(naht.astype(float), 0.7) * (0.8 if an else 0.45))
    hb = wulst(d, 1.3, 2.6, 1.3 * G); mb = deckt(np.abs(d - 1.3) - 1.2, 0.5); cb = bronze(hb, 63, 0.15 if an else 0.75, 0.55 if an else 0.0, 5, 0.9) * (1.25 if an else (0.95 if wahl else 0.62)); c, a = ueber(c, deckt(-d + 0.2, 0.6), cb, mb)
    if an: g = stufe(10, 1, d) * 0.30; c = c + g[..., None] * F(0.9, 0.62, 0.25) * (1 - mb)[..., None]
    return sichern(name, kleiner(bild(c, a), S))
def reihe(): return _reihe('reihe', False, False)
def reihe_an(): return _reihe('reihe_an', True, False)
def reihe_wahl(): return _reihe('reihe_wahl', False, True)

def _knopf(name, an):
    """Steinknopf mit Bronzefassung und Spitzen links und rechts. Rand 26 Punkte"""
    B, H = 180 * G, 52 * G; x, y = gitter(H, B); X = x / G; Y = y / G; d = -eck(X, Y, 90, 26, 88, 24, 0, 11)
    hs = stufe(3, 8, d) * 5 * S; c = schiefer(H, B, 71, 1.7 if an else 1.15, 0.25, hs); 
    if an: c = c * F(1.75, 1.0, 0.50) + (stufe(20, 3, d) * 0.16)[..., None] * F(1.0, 0.62, 0.22)
    c = c * (0.80 + 0.35 * stufe(52, 0, Y))[..., None]; h = wulst(d, 1.9, 3.6, 1.7 * G) + wulst(d, 5.0, 1.2, 0.7 * G); m = np.maximum(deckt(np.abs(d - 1.9) - 1.8, 0.5), deckt(np.abs(d - 5.0) - 0.55, 0.4)); cb = bronze(h, 73, 0.2 if an else 0.65, 0.5 if an else 0.0, 6, 0.9) * (1.2 if an else 0.85)
    c, a = ueber(c, deckt(-d, 0.6), cb, m)
    for ex in (0, 1):
        r = np.abs(X - (7.5 if ex == 0 else 172.5)) + np.abs(Y - 26) * 0.8 - 6.0; mm = deckt(r * 0.75, 0.5); c, a = ueber(c, a, bronze(stufe(0, -6, r) * 3.2 * G, 75, 0.25, 0.4 if an else 0.1, 6, 0.8) * (1.15 if an else 0.9), mm)
    return sichern(name, kleiner(bild(c, a), S))
def knopf(): return _knopf('knopf', False)
def knopf_an(): return _knopf('knopf_an', True)

def _reiter(name, an):
    B, H = 160 * G, 48 * G; x, y = gitter(H, B); X = x / G; Y = y / G; d = -np.maximum(eck(X, Y, 80, 34, 78, 32, 0, 14), -100); d = np.minimum(d, 200)
    c = schiefer(H, B, 81, 1.9 if an else 1.0, 0.3, stufe(3, 8, d) * 4 * S)
    if an: c = c * F(1.55, 0.92, 0.48) + (stufe(48, -4, Y) * 0.14)[..., None] * F(1.0, 0.66, 0.25)
    h = wulst(d, 1.8, 3.4, 1.6 * G); m = deckt(np.abs(d - 1.8) - 1.7, 0.5); c, a = ueber(c, deckt(-d, 0.6), bronze(h, 83, 0.2 if an else 0.7, 0.45 if an else 0.0, 6, 0.9) * (1.15 if an else 0.72), m)
    return sichern(name, kleiner(bild(c, a), S))
def reiter(): return _reiter('reiter', False)
def reiter_an(): return _reiter('reiter_an', True)

def _platz(name, farbe=None, an=False, r=6, n=72, kante=4.6):
    """Vertiefter Platz fuer Gegenstand oder Faehigkeit"""
    B = n * G; x, y = gitter(B, B); X = x / G; Y = y / G; d = -eck(X, Y, n / 2, n / 2, n / 2 - 1, n / 2 - 1, r); boden = schiefer(B, B, 91, 0.62, 0.1); tiefe = stufe(kante + 16, kante, d); boden = boden * (1 - 0.55 * tiefe)[..., None] * (0.75 + 0.5 * (X + Y) / (2 * n))[..., None]
    if farbe is not None: boden = boden + (np.exp(-((X - n / 2) ** 2 + (Y - n / 2) ** 2) / (n * 0.34) ** 2) * 0.16)[..., None] * F(*farbe)
    h = wulst(d, kante / 2 + 0.2, kante, 1.9 * G); m = deckt(np.abs(d - kante / 2 - 0.2) - kante / 2, 0.5); cb = bronze(h, 93, 0.12 if an else 0.55, 0.6 if an else 0.08, 6, 0.9) * (1.3 if an else 1.0)
    if farbe is not None: gr = cb.mean(2, keepdims=True); cb = misch(cb, gr * F(*farbe) * 2.0, 0.72)
    c, a = ueber(boden, deckt(-d, 0.6), cb, m); im = kleiner(bild(c, a), S); return sichern(name, im)
RAR = [(0.62, 0.62, 0.58), (0.30, 0.82, 0.76), (1.0, 0.76, 0.32), (1.0, 0.42, 0.20)]
def platz(): return _platz('platz')
def platz0(): return _platz('platz_0', RAR[0])
def platz1(): return _platz('platz_1', RAR[1])
def platz2(): return _platz('platz_2', RAR[2])
def platz3(): return _platz('platz_3', RAR[3])
def schein():
    """Goldener Schein um ein gewaehltes Feld, 9 Felder mit Rand 24"""
    n = 96; B = n * G; x, y = gitter(B, B); d = eck(x / G, y / G, 48, 48, 34, 34, 7); a = np.exp(-(np.maximum(d, 0) / 5.2) ** 1.25) * 0.85 * (d > -1.2) + np.exp(-(d / 1.3) ** 2); return sichern('schein', kleiner(bild(np.ones((B, B, 3)), np.clip(a, 0, 1) * stufe(14, 9, d)), S))

def balken_rahmen():
    B, H = 160 * G, 24 * G; x, y = gitter(H, B); X = x / G; Y = y / G; d = -eck(X, Y, 80, 12, 79, 11, 0, 6); h = wulst(d, 2.0, 3.8, 1.8 * G); m = deckt(np.abs(d - 2.0) - 1.9, 0.5); c, a = ueber(np.zeros((H, B, 3)) + F(0.02, 0.03, 0.035), deckt(-d, 0.6) * 0.92, bronze(h, 103, 0.5, 0.12, 6, 0.9), m)
    return sichern('balken', kleiner(bild(c, a), S))
def fuellung():
    """Fuellung der Balken, wird im Spiel eingefaerbt: Glasroehre mit Glanzkante"""
    B, H = 256, 32; x, y = gitter(H, B); v = y / H; n = rauschen(H, B, 60, 7, 4, (0.6, 1.2)); g = 0.52 + 0.42 * np.exp(-((v - 0.27) / 0.16) ** 2) + 0.12 * np.exp(-((v - 0.92) / 0.1) ** 2) - 0.22 * stufe(0.5, 0.86, v) + 0.045 * n; return sichern('fuellung', bild(np.repeat(np.clip(g, 0, 1)[..., None], 3, 2)))
def fuellschein():
    x, y = gitter(128, 128); d = np.hypot(x - 63.5, y - 63.5) / 63.5; a = np.clip(1 - d, 0, 1) ** 1.7; return sichern('fuellschein', bild(np.ones((128, 128, 3)), a))
def boss():
    """Bossleiste mit Wellenband und Glocken-Enden, 3 Felder: Rand 84"""
    B, H = 320 * G, 64 * G; x, y = gitter(H, B); X = x / G; Y = y / G; d = -eck(X, Y, 160, 32, 128, 17, 0, 8); h = wulst(d, 2.6, 5.0, 2.2 * G); m = deckt(np.abs(d - 2.6) - 2.4, 0.5); c, a = ueber(np.zeros((H, B, 3)) + F(0.02, 0.03, 0.035), deckt(-d, 0.6) * 0.92, bronze(h, 113, 0.5, 0.1, 7, 0.9), m)
    for ex in (0, 1):
        U = (X if ex == 0 else 320 - X) - 36; V = Y - 32; r = np.hypot(U, V); w = np.arctan2(V, U); st = np.abs(np.cos(w * 2)) ** 2.2; ra = 15 + 14 * st * (np.abs(U) > 0); pl = r - ra; h = stufe(0, -5, pl) * 3.2 + wulst(r, 13, 3.6, 2.4) + stufe(9.5, 0, r) * 3.6 + wulst(r, 0, 5, 1.5); mm = deckt(pl, 0.8); sch = weich(mm, 2 * G) * 0.7 * (1 - mm); c, a = ueber(c, a, np.zeros_like(c), sch); c, a = ueber(c, a, bronze(weich(h, 1.2) * G * 0.7, 115, 0.55, 0.05, 9, 0.9), mm)
    return sichern('boss', kleiner(bild(c, a), S))
def trenner():
    """Zierlinie mit Raute in der Mitte, 480 x 16 Punkte"""
    B, H = 480 * G, 16 * G; x, y = gitter(H, B); X = np.abs(x / G - 240); Y = np.abs(y / G - 8); d1 = Y - np.clip(1.1 * (1 - X / 236), 0, 1.1); r = X + Y * 1.15 - 7; r2 = np.abs(X - 13) + Y * 1.3 - 3.0; m = np.maximum(np.maximum(deckt(d1, 0.5), deckt(r * 0.7, 0.5)), deckt(r2 * 0.7, 0.5)); h = np.maximum(stufe(0, -7, r) * 4, np.maximum(stufe(0, -3, r2) * 2, stufe(1, 0, Y) * 0.6)) * G * 0.7
    return sichern('trenner', kleiner(bild(bronze(h, 121, 0.3, 0.25, 6, 0.9), m), S))
def _portraet(name, bb, hh, k):
    B, H = bb * G, hh * G; x, y = gitter(H, B); X = x / G; Y = y / G; d = -eck(X, Y, bb / 2, hh / 2, bb / 2 - 0.5, hh / 2 - 0.5, 0, k * 0.9); l = seiten(X, Y, bb, hh, d)
    h = wulst(d, k * 0.18, k * 0.34, 1.2 * G) + wulst(d, k * 0.90, k * 0.26, 1.1 * G) + (kordel(l, d - k * 0.53, k * 0.5, k * 0.5, 1.2 * G) if k > 7 else 0); m = deckt(np.abs(d - k * 0.52) - k * 0.51, 0.5); c = bronze(h, 131, 0.5, 0.1, 6, 0.9); a = m; c, a = ueber(np.zeros_like(c), stufe(k * 2.6, k * 0.9, d) * 0.6 * (d > 0), c, a)
    return sichern(name, kleiner(bild(c, a), S))
def portraet_klein(): return _portraet('rahmen_klein', 66, 84, 4.4)
def portraet_gross(): return _portraet('rahmen_gross', 228, 300, 11)
def ring():
    """Fassung der Minimap mit Wellenband, 232 Punkte. Lichte Weite: Halbmesser 92"""
    n = 232; B = n * G; x, y = gitter(B, B); X = x / G - n / 2; Y = y / G - n / 2; r = np.hypot(X, Y); w = np.arctan2(Y, X); d = r - 92
    band = welle(w / (2 * np.pi) * 36 * 13.0, -(d - 8.6), 10.0, 13.0); h = wulst(d, 1.6, 3.2, 2.0 * G) + wulst(d, 15.6, 3.6, 2.2 * G) + stufe(2.6, 3.4, d) * stufe(14.4, 13.6, d) * (0.5 + 1.1 * band) * G; m = deckt(np.abs(d - 8.7) - 8.7, 0.5); c = bronze(weich(h, 0.8), 141, 0.6, 0.0, 8, 0.85); a = m
    for k in range(4):
        q = k * np.pi / 2; U = X * np.cos(q) + Y * np.sin(q) - 101; V = -X * np.sin(q) + Y * np.cos(q); p = np.abs(U) + np.abs(V) * 1.05 - 12; mm = deckt(p * 0.7, 0.5); sch = weich(mm, 2 * G) * 0.6 * (1 - mm); c, a = ueber(c, a, np.zeros_like(c), sch); hh = stufe(0, -3, p) * 2.4 + stufe(-4, -12, p) * 3.4; c, a = ueber(c, a, bronze(hh * G * 0.7, 143 + k, 0.4, 0.15, 8, 0.9), mm)
    inn = stufe(-26, 0, d) ** 1.8 * 0.72 * (d < 1); c, a = ueber(np.zeros_like(c), inn, c, a); aus = stufe(24, 17, d) * 0.5 * (d > 16); c, a = ueber(np.zeros_like(c), aus * (1 - a), c, a)
    return sichern('ring', kleiner(bild(c, a), S))
def _knoten(name, form, n, an):
    B = n * G; x, y = gitter(B, B); X = x / G - n / 2; Y = y / G - n / 2; R = n / 2 - 3; r = np.hypot(X, Y)
    if form == 'rund': d = R - r
    elif form == 'raute': d = (R - np.abs(X) - np.abs(Y)) * 0.707 + 0.0
    elif form == 'sechs': q = np.abs(X) * 0.5 + np.abs(Y) * 0.866; d = R * 0.90 - np.maximum(q, np.abs(X))
    elif form == 'acht': d = -eck(X, Y, 0, 0, R, R, 0, R * 0.62)
    else: d = -eck(X, Y, 0, 0, R, R, 5)
    k = np.clip(n * 0.085, 2.0, 5.0); boden = schiefer(B, B, 151, 1.2 if an else 0.72, 0.15) * (1 - 0.5 * stufe(k + 8, k, d))[..., None]
    if an: boden = boden + (np.exp(-(r / (R * 0.62)) ** 2) * 0.13)[..., None] * F(1.0, 0.78, 0.42)
    h = wulst(d, k * 0.55, k * 1.1, 1.9 * G * k / 4) + (wulst(d, k * 1.7, k * 0.5, 0.8 * G) if n > 34 else 0); m = np.maximum(deckt(np.abs(d - k * 0.55) - k * 0.54, 0.5), deckt(np.abs(d - k * 1.7) - k * 0.24, 0.4) if n > 34 else 0); c, a = ueber(boden, deckt(-d, 0.6), bronze(h, 153, 0.08 if an else 0.75, 0.75 if an else 0.0, 6, 0.9) * (1.35 if an else 0.66), m)
    return sichern(f'k_{name}' + ('_an' if an else ''), kleiner(bild(c, a), S))
KN = {'klein': ('rund', 26), 'mittel': ('rund', 40), 'attribut': ('rund', 44), 'gross': ('sechs', 56), 'regel': ('raute', 68), 'synergie': ('rund', 60), 'skill': ('eck', 66), 'ult': ('acht', 84), 'start': ('rund', 92)}
def knoten(i): n = list(KN)[i // 2]; f, g = KN[n]; return _knoten(n, f, g, i % 2 == 1)
def flaechen(i):
    n = 1024
    if i == 0: c = schiefer(n, n, 5, 0.62, 0.30)
    elif i == 1: c = pergament(n, n, 13)
    elif i == 2: c = pergament(n, n, 17, True)
    else: c = leder(n, n, 9, (0.105, 0.080, 0.064))
    im = bild(c).convert('RGB'); im.save(Z / (['schiefer', 'pergament', 'dunkel', 'leder'][i] + '.png'), optimize=True); return i
def buchrand():
    """Ausgefranster, gebraeunter Pergamentrand. 9 Felder, Rand 40"""
    n = 200; B = n * G; x, y = gitter(B, B); z = rauschen(B, B, 60, 161, 6); d = -eck(x / G, y / G, n / 2, n / 2, n / 2 - 5, n / 2 - 5, 3) + z * 1.1; p = pergament(B, B, 163); a = deckt(-d * 1.0, 0.8); br = stufe(26, 0, d); c = p * (1 - 0.62 * br ** 1.7)[..., None] * misch(np.ones((B, B, 3)), F(1.0, 0.82, 0.62), br); frei = stufe(18, 34, d); return sichern('buchrand', kleiner(bild(c, a * (1 - frei)), S))
def tasten():
    """Tastenkappe (9 Felder, Rand 9), runder Knopf, Steuerkreuz"""
    n = 40; B = n * G; x, y = gitter(B, B); X = x / G; Y = y / G; d = -eck(X, Y, 20, 20, 19, 19, 6); h = stufe(0, 3.2, d) * 3 * G * 0.7 + stufe(4.5, 6.0, d) * -0.7 * G; c = licht(h + rauschen(B, B, 12, 3) * 0.15, np.broadcast_to(F(0.20, 0.235, 0.24), (B, B, 3)) * (0.85 + 0.3 * stufe(40, 0, Y))[..., None], 0.18, 16, 0.2, 0.9, 6); sichern('taste', kleiner(bild(c, deckt(-d, 0.6)), S))
    r = np.hypot(X - 20, Y - 20); d = 18.5 - r; h = wulst(d, 1.4, 2.8, 1.5 * G) + stufe(3, 9, d) * 2.0 * G * 0.8; c = bronze(h, 171, 0.35, 0.15, 6, 0.9); inn = licht(h, np.broadcast_to(F(0.10, 0.12, 0.125), (B, B, 3)), 0.45, 22, 0.3, 0.9, 6); m = stufe(2.6, 3.2, d); sichern('knauf', kleiner(bild(misch(c, inn, m), deckt(-d, 0.6)), S))
    kr = np.minimum(np.maximum(np.abs(X - 20) - 17, np.abs(Y - 20) - 6), np.maximum(np.abs(Y - 20) - 17, np.abs(X - 20) - 6)); d = -kr; h = stufe(0, 3, d) * 2.4 * G * 0.8; c = licht(h, np.broadcast_to(F(0.20, 0.235, 0.24), (B, B, 3)), 0.2, 16, 0.2, 0.9, 6); return sichern('kreuz', kleiner(bild(c, deckt(-d, 0.6)), S))
def zeiger():
    """Mauszeiger: Bronzespitze mit Schieferkern, 32 Punkte einfach und doppelt"""
    from PIL import ImageDraw
    n = 256; m = Image.new('L', (n, n), 0); ImageDraw.Draw(m).polygon([(14, 10), (14, 196), (66, 150), (104, 232), (142, 214), (104, 136), (172, 132)], fill=255); a = np.asarray(m, float) / 255; h = (weich(a, 4) + weich(a, 9) + weich(a, 16)) * a * 16; c = bronze(h, 181, 0.15, 0.45, 12, 0.9); r = weich(a, 5); sm = np.clip(r * 1.6, 0, 1); c, al = ueber(np.zeros_like(c) + 0.02, sm * 0.95, c, a); im = bild(c, al)
    for f, s in (('zeiger', 40), ('zeiger_gross', 72)): im.resize((s, s), Image.LANCZOS).save(Z / f'{f}.png')
    return 'zeiger'
ALLE = [tafel, leiste, reihe, reihe_an, reihe_wahl, knopf, knopf_an, reiter, reiter_an, platz, platz0, platz1, platz2, platz3, schein, balken_rahmen, fuellung, fuellschein, boss, trenner, portraet_klein, portraet_gross, ring, buchrand, tasten, zeiger]
def los(a): return globals()[a[0]](*a[1:])
if __name__ == '__main__':
    Z.mkdir(parents=True, exist_ok=True); nur = sys.argv[1:]
    li = [(f.__name__,) for f in ALLE] + [('knoten', i) for i in range(len(KN) * 2)] + [('flaechen', i) for i in range(4)]
    with ProcessPoolExecutor(5) as p: list(p.map(los, [q for q in li if not nur or q[0] in nur]))
