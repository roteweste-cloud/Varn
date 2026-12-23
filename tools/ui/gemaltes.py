"""Gemalte Bogen aus Gemini (art_raw/gemini/runde3, Teile auf reinem Magenta) freistellen und als Oberflaeche nach art/ui bringen.
Aufruf: python tools/ui/gemaltes.py [--nach <ordner>] [teil ...]   Teile sind die Funktionen in TEILE. Die Beschreibungen der Bilder stehen in prompts3.md."""
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path
import cv2, numpy as np
from PIL import Image
W = Path(__file__).resolve().parents[2]; Q = W / 'art_raw/gemini/runde3'; Z = W / 'art/ui'
F = lambda *a: np.array(a, np.float32)
stufe = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

# --- Werkzeug --- Alle Bilder: float RGBA 0..1, Farbe mit Deckkraft vormultipliziert
@lru_cache(None)
def roh(n): return np.asarray(Image.open(Q / f'{n}.png').convert('RGB'), np.float32) / 255
@lru_cache(None)
def frei(n):
    """Magenta herausrechnen: Bild = a * Farbe + (1 - a) * Magenta. Schatten auf dem Magenta bleiben als Schatten erhalten"""
    c = roh(n); k = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]; a = 1 - np.clip((k - .07) / .83, 0, 1); a[a < .06] = 0
    f = c - (1 - a)[..., None] * F(1, 0, 1); g = f[..., 1]; rand = cv2.dilate((a < .97).astype('uint8'), np.ones((7, 7), 'uint8')) > 0   # der rosa Schimmer reicht ein paar Pixel in die Teile hinein
    for i in (0, 2): f[..., i] = np.where(rand, np.minimum(f[..., i], g * (1.55 if i == 0 else .82)), np.minimum(f[..., i], g * 1.15 + .01) if i == 2 else f[..., i])
    f[..., 1] = np.where(rand, np.minimum(f[..., 1], np.maximum(f[..., 0], f[..., 2])), f[..., 1])
    r = np.dstack([np.clip(f, 0, 1) * (a > 0)[..., None], a]); r[:2] = r[-2:] = r[:, :2] = r[:, -2:] = 0; return r
def stueck(n, x0, y0, x1, y1):
    """Ein Teil des Bogens, auf seinen Umriss beschnitten"""
    t = frei(n)[y0:y1, x0:x1]; m = cv2.morphologyEx((t[..., 3] > .4).astype('uint8'), cv2.MORPH_OPEN, np.ones((3, 3), 'uint8')); y, x = np.where(m); return t[max(y.min() - 1, 0):y.max() + 2, max(x.min() - 1, 0):x.max() + 2].copy()
def gross(t, b, h): b, h = round(b), round(h); return np.clip(cv2.resize(t, (b, h), interpolation=cv2.INTER_AREA if b * h < t.shape[0] * t.shape[1] else cv2.INTER_CUBIC), 0, 1)
def mal(t, s): return gross(t, t.shape[1] * s, t.shape[0] * s)
def sichern(ziel, n, t, webp=False):
    a = t[..., 3:4] if t.shape[2] == 4 else None; c = t[..., :3] / np.maximum(a, 1e-3) if a is not None else t; im = Image.fromarray((np.clip(np.dstack([c, a]) if a is not None else c, 0, 1) * 255 + .5).astype('uint8')); p = ziel / n; p.parent.mkdir(parents=True, exist_ok=True)
    if webp: im.save(f'{p}.webp', quality=92, method=6)
    else: im.save(f'{p}.png', optimize=True)
def ueber(u, o): return o + u * (1 - o[..., 3:4])
def blende(a, b, w): w = w[None, :, None]; return a * (1 - w) + b * w
def farbig(t, ton, wie=1.0, hell=1.0):
    """Licht und Schatten behalten, Farbe ersetzen. ton = Dunkel, Mitte, Hell"""
    a = np.maximum(t[..., 3:4], 1e-3); c = t[..., :3] / a; l = np.clip((c @ F(.35, .55, .10)) * hell, 0, 1); n = np.dstack([np.interp(l, (0, .10, .38, .85), (0, ton[0][i], ton[1][i], ton[2][i])) for i in range(3)]).astype(np.float32); return np.dstack([(c + (n - c) * wie) * a, t[..., 3]])
GOLD = (F(.16, .07, .02), F(.80, .50, .16), F(1.0, .92, .62))
def offen(t, d=7.0, st=.8):
    """Weicher Schatten in der Oeffnung eines Rahmens, damit das Bild dahinter tief liegt"""
    zu = (t[..., 3] > .5).astype('uint8'); r = np.pad(1 - zu, 1, constant_values=1); _, l = cv2.connectedComponents(r); innen = ((l > 0) & (l != l[0, 0]))[1:-1, 1:-1]; n, l2, s, _ = cv2.connectedComponentsWithStats(innen.astype('uint8'))
    if n < 2: return t
    k = 1 + np.argmax(s[1:, 4]); m = cv2.dilate((l2 == k).astype('uint8'), np.ones((3, 3), 'uint8')); e = cv2.distanceTransform(1 - zu, cv2.DIST_L2, 5); sch = m * st * np.exp(-e / d); return ueber(np.dstack([np.zeros_like(t[..., :3]), sch]).astype(np.float32), t)
def kante(t, q, lang, nach):
    """Obere Kante eines Rahmens: linke Ecke, Mitte aus der linken Haelfte gespiegelt (laesst sich reihen), rechte Ecke. nach = weicher Uebergang in Pixeln"""
    b = t.shape[1]; halb = lang // 2; l = t[:, q:q + halb]
    if l.shape[1] < halb or q + halb > b // 2 + 2: l = gross(t[:, q:b // 2], halb, t.shape[0])
    mitte = np.concatenate([l, l[:, ::-1]], 1); re = t[:, b - q:].copy(); w = stufe(nach, 0, np.arange(q, dtype=np.float32)); return np.concatenate([t[:, :q], mitte, blende(re, t[:, :q][:, ::-1], w)], 1)
def rahmen(t, q, b, h, tief, nach=26):
    """Neunteiliger Rahmen b x h aus einem quadratischen: q = Ecke, tief = Breite des Bandes"""
    r = np.zeros((h, b, 4), np.float32); dreh = lambda x: np.transpose(x, (1, 0, 2)); w = stufe(q, q - nach, np.arange(q, dtype=np.float32))
    oben, unten = kante(t[:tief], q, b - 2 * q, nach), kante(t[::-1][:tief], q, b - 2 * q, nach)[::-1]; li, re = dreh(kante(dreh(t)[:tief], q, h - 2 * q, nach)), dreh(kante(dreh(t)[::-1][:tief], q, h - 2 * q, nach)[::-1])
    r[:tief] = oben; r[-tief:] = unten; r[q:h - q, :tief] = li[q:h - q]; r[q:h - q, -tief:] = re[q:h - q]
    # Ecken ganz aus dem Vorbild, zur Mitte hin weich in die gereihten Kanten
    for sy in (0, 1):
        for sx in (0, 1):
            e = t[:q, :q] if not sx and not sy else t[:q, -q:] if not sy else t[-q:, :q] if not sx else t[-q:, -q:]; z = r[(slice(0, q) if not sy else slice(h - q, h)), (slice(0, q) if not sx else slice(b - q, b))]
            wx = (w if not sx else w[::-1])[None, :, None]; wy = (w if not sy else w[::-1])[:, None, None]; v = np.zeros_like(e); s = re if sx else li; s = s[-q:] if sy else s[:q]
            if sx: v[:, -tief:] = s
            else: v[:, :tief] = s
            z[:] = (e * wy + v * (1 - wy)) * wx + z * (1 - wx)
    return r
def reihbar(c, e):
    """Flaeche nahtlos: Raender ueberblenden"""
    for _ in (0, 1): n = c.shape[1] - e; w = stufe(0, e, np.arange(e, dtype=np.float32))[None, :, None]; r = c[:, :n].copy(); r[:, :e] = c[:, n:] * (1 - w) + c[:, :e] * w; c = np.transpose(r, (1, 0, 2))
    return c
def takt(t, von, bis):
    """Abstand (Pixel), nach dem sich ein waagerechtes Band am aehnlichsten wiederholt"""
    d = [(np.abs(t[:, p:] - t[:, :-p]).mean(), p) for p in range(von, bis)]; return min(d)[1]
def schlinge(t, p, e):
    """Ein Takt des Bandes, Ende in den Anfang geblendet"""
    r = t[:, :p].copy(); w = stufe(0, e, np.arange(e, dtype=np.float32))[None, :, None]; r[:, :e] = t[:, p:p + e] * (1 - w) + t[:, :e] * w; return r

# --- Rahmen ---
def fenster(): return stueck('rahmen', 20, 20, 782, 782)
def tafel(z): t = mal(fenster(), .62); q = 68; sichern(z, 'tafel', rahmen(t, q, q * 2 + 440, q * 2 + 440, 50, 14))
def rahmen_gross(z): t = mal(fenster(), .44); sichern(z, 'rahmen_gross', offen(rahmen(t, 48, 336, 336, 36, 10), 8))
def fach(gold=False): t = stueck('faecher', *((441, 60, 762, 345) if gold else (40, 60, 361, 345))); return t
def ohne_mulde(t, i=30, eck=62):
    """Fach ohne Boden: Rahmen und Ranken in den Ecken bleiben, der Grund wird durchsichtig"""
    h, b = t.shape[:2]; y, x = np.mgrid[:h, :b]; ex, ey = np.minimum(x, b - 1 - x), np.minimum(y, h - 1 - y); d = np.minimum(ex, ey); l = t[..., :3].max(2); a = stufe(i + 1.5, i - 1.5, d); ranke = stufe(.30, .44, cv2.GaussianBlur(l, (0, 0), .6)) * (np.maximum(ex, ey) < eck) * (ex + ey < i * 2 + 30); return t * np.maximum(a, ranke)[..., None].astype(np.float32)
def gleich(t): h = t.shape[0] // 2; return np.concatenate([t[:h], t[:t.shape[0] - h][::-1]])   # unten wie oben: in der hellen Mulde unten rechts laesst sich die Ranke nicht vom Grund trennen
def leiste(z): t = mal(gleich(ohne_mulde(fach())), .54); sichern(z, 'leiste', offen(rahmen(t, 36, 236, 236, 34, 8), 6, .7))
def rahmen_klein(z): t = mal(gleich(ohne_mulde(fach(True), 30)), .40); sichern(z, 'rahmen_klein', offen(rahmen(t, 26, 132, 168, 26, 7), 4))
def ring(z):
    """Schmaler Ring: die geflochtene Ranke zum Kreis gebogen, vier Steine in den Himmelsrichtungen"""
    n = 1040; ra, dick = 506.0, 46.0; r = stueck('leisten', 90, 640, 712, 730)[:, 6:-6]; p = takt(r, 150, 420); b = schlinge(r, p, 12); b = mal(b, dick / b.shape[0]); mal_ = max(round(2 * np.pi * (ra - dick / 2) / b.shape[1] / 4) * 4, 4); b = np.concatenate([b] * mal_, 1); b = np.concatenate([b, b[:, :4]], 1)
    y, x = np.mgrid[:n, :n].astype(np.float32); x -= n / 2 - .5; y -= n / 2 - .5; d = np.hypot(x, y); w = (np.arctan2(y, x) / (2 * np.pi)) % 1.0
    t = cv2.remap(b, (w * (b.shape[1] - 4)).astype(np.float32), (ra - d).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0)); t = np.clip(t, 0, 1)
    for a, f in ((0, 'feuer'), (1, 'meer'), (2, 'feuer'), (3, 'meer')):
        j = np.asarray(Image.open(Z / f'juwel_{f}.png').convert('RGBA'), np.float32) / 255; j[..., :3] *= j[..., 3:4]; j = gross(j, 72, 72); cx, cy = (round(n / 2 + (ra - dick / 2) * v - 36) for v in (np.cos(a * np.pi / 2), np.sin(a * np.pi / 2))); cx, cy = np.clip(cx, 0, n - 72), np.clip(cy, 0, n - 72); t[cy:cy + 72, cx:cx + 72] = ueber(t[cy:cy + 72, cx:cx + 72], j)
    sichern(z, 'ring', offen(t, 10, .6))
# --- Knoepfe, Zeilen, Faecher ---
def platte(i): return stueck('knoepfe', 40, (85, 245, 410, 565)[i], 762, (242, 402, 560, 720)[i])
def knoepfe(z):
    for i, n in enumerate(('knopf', 'knopf_an')): t = platte(i); sichern(z, n, mal(t, 104 / t.shape[0]))
    a, b = (mal(platte(i), 1.0) for i in (2, 3)); h, w = a.shape[:2]; b = gross(b, w, h); sichern(z, 'reihe', a); sichern(z, 'reihe_an', b); y, x = np.mgrid[:h, :w]; innen = stufe(8, 24, np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)))[..., None].astype(np.float32)
    sichern(z, 'reihe_wahl', b * (1 - innen) + farbig(a, (F(.03, .08, .08), F(.14, .34, .32), F(.5, .8, .74)), .75, .9) * innen)
def reiter(z):
    for n, x in (('reiter', 20), ('reiter_an', 421)):
        t = mal(stueck('faecher', x, 480, x + 361, 720), .515); q = 62; h, b = t.shape[:2]; sichern(z, n, np.concatenate([t[:, :q], gross(t[:, q:b - q], 294 - 2 * q, h), t[:, b - q:]], 1))
SELTEN = {'platz_0': (F(.10, .11, .12), F(.34, .36, .37), F(.74, .77, .78)), 'platz_1': (F(.02, .10, .09), F(.12, .42, .37), F(.56, .88, .78)), 'platz_2': GOLD, 'platz_3': (F(.16, .03, .01), F(.70, .20, .08), F(1.0, .70, .40))}
def platz(z):
    t = gross(fach(), 144, 144); sichern(z, 'platz', t); g = gross(fach(True), 144, 144); y, x = np.mgrid[:144, :144]; d = np.minimum(np.minimum(x, 143 - x), np.minimum(y, 143 - y)); rand = stufe(24, 19, d); schein = (np.exp(-np.clip(d - 20, 0, 99) / 11.) * (d > 18))[..., None]
    for n, f in SELTEN.items(): s = farbig(g, f, .80, .92); r = s * rand[..., None] + t * (1 - rand[..., None]); r[..., :3] += schein * f[1] * .30; sichern(z, n, r.astype(np.float32))
def tasten(z):
    dunkel = lambda t, k: np.dstack([t[..., :3] * k, t[..., 3]])
    for n, k, d in (('taste', (40, 40, 370, 370), .74), ('knauf', (440, 40, 770, 370), .62), ('kreuz', (30, 430, 370, 775), .95)): sichern(z, n, dunkel(gross(stueck('tasten', *k), 80, 80), d))
    j = gross(stueck('tasten', 440, 440, 770, 770), 96, 96); sichern(z, 'juwel_feuer', j); y, x = np.mgrid[:96, :96]; st = stufe(37, 34, np.hypot(x - 47.5, y - 47.5))[..., None].astype(np.float32); sichern(z, 'juwel_meer', j * (1 - st) + farbig(j, (F(.01, .10, .10), F(.08, .52, .44), F(.72, 1.0, .88)), .95, 1.05) * st)
# --- Leisten ---
def leisten(z):
    t = stueck('leisten', 20, 70, 782, 240); print('boss', t.shape); sichern(z, 'boss', offen(t, 5)); t = stueck('leisten', 56, 310, 747, 392); print('balken', t.shape); sichern(z, 'balken', offen(t, 4)); t = stueck('leisten', 20, 465, 782, 570); print('trenner', t.shape); sichern(z, 'trenner', mal(t, 60 / t.shape[0]))
    t = stueck('leisten', 90, 640, 712, 730)[:, 6:-6]; p = takt(t, 150, 420); t = schlinge(t, p, 12); print('ranke', t.shape, p); sichern(z, 'ranke', mal(t, 40 / t.shape[0]))
def saeule(z):
    t = roh('saeule')[3:-3, 218:405]; t = np.transpose(t, (1, 0, 2)); p = takt(t, 440, 780); t = schlinge(t, p, min(40, t.shape[1] - p)); print('saeule', p); t = np.transpose(t, (1, 0, 2)); sichern(z, 'saeule', gross(t, 160, t.shape[0] * 160 / t.shape[1]))
def flaechen(z):
    c = reihbar(roh('stein')[3:-3, 3:-3], 90); sichern(z, 'schiefer', gross(c * 1.05, 1200, 1200)); c = reihbar(roh('leder')[3:-3, 3:-3], 110); m = c.mean((0, 1)); sichern(z, 'dunkel', gross(m + (c - m) * .9, 1024, 1024)); sichern(z, 'leder', gross((m + (c - m) * 1.25) * F(1.75, 1.5, 1.35), 1024, 1024))
def seite(z): t = stueck('seite', 6, 6, 615, 822); m = cv2.medianBlur((t[..., :3] * 255).astype('uint8'), 21).astype(np.float32) / 255; h, b = t.shape[:2]; y, x = np.mgrid[:h, :b]; innen = stufe(8, 22, np.minimum(np.minimum(x, b - x), np.minimum(y, h - y)))[..., None] * .55; t[..., :3] = t[..., :3] * (1 - innen) + m * innen; sichern(z, 'seite', gross(t, 900, 1200), True)
def nebel(z): c = roh('nebel')[6:-6, 6:-6]; l = (c @ F(.3, .59, .11))[..., None]; sichern(z, 'gemaelde/nebel', gross(l + (c - l) * .35, 900, 1200), True)
# --- Talentbaum ---
KNOTEN = {'klein': (0, 0, 60), 'mittel': (1, 0, 88), 'attribut': (2, 0, 96), 'synergie': (0, 1, 144), 'skill': (1, 1, 152), 'gross': (2, 1, 128), 'regel': (0, 2, 176), 'ult': (1, 2, 208), 'start': (2, 2, 208)}
def knoten(z):
    for n, (i, j, g) in KNOTEN.items():
        t = stueck('medaillons', i * 267 + 4, j * 266 + 4, i * 267 + 266, j * 266 + 266); m = t[t.shape[0] // 2, :, 3] > .5; a = np.argmax(~m[np.argmax(m):]) + np.argmax(m); s = t[:, t.shape[1] // 2, 3] > .5; o = np.argmax(~s[np.argmax(s):]) + np.argmax(s); print(n, t.shape, 'Oeffnung', round(1 - 2 * a / t.shape[1], 3), round(1 - 2 * o / t.shape[0], 3))
        t = offen(gross(t, g, g * t.shape[0] / t.shape[1]), g * .045); sichern(z, 'k_' + n, t); sichern(z, f'k_{n}_an', farbig(t, GOLD, .72, 1.45))
def zeichen(z):
    for i, n in enumerate(('baum', 'skills', 'beutel', 'taktik', 'auftraege', 'karte', 'system')):
        t = stueck('zeichen', i % 3 * 267 + 3, i // 3 * 267 + 3, i % 3 * 267 + 265, i // 3 * 267 + 265); h, b = t.shape[:2]; s = max(h, b) + 4; q = np.zeros((s, s, 4), np.float32); y, x = (s - h) // 2, (s - b) // 2; q[y:y + h, x:x + b] = t; q = gross(q, 96, 96); q[..., :3] = np.minimum(q[..., :3] * 1.12, q[..., 3:4]); sichern(z, 'symbol/r_' + n, q)
# --- Portraets ---
KOEPFE = 'held held_w schatten schatten_w glut glut_w hedda sefka iven dorrin maren pell ollo harm jonte bente bergerin zoellner wache stimme'.split()
def portraet(z, n): c = roh(n)[4:-4, 4:-4]; h, b = c.shape[:2]; k = round(b * 4 / 3); k = min(k, h); y = (h - k) // 2; sichern(z, f'portraet/{n}', gross(c[y:y + k], 600, 800), True)
def nele(z):
    """Nele stammt aus einem frueheren Bogen: freigestellt vor den gemalten Nebel gesetzt und in dessen Licht getaucht"""
    im = Image.open(W / 'art_raw/gemini/fertig/nele.png').convert('RGB'); a = np.asarray(im.resize((900, round(im.height * 900 / im.width)), Image.LANCZOS), np.float32) / 255; al = figurmaske(a); h, b = a.shape[:2]; bw = .78 * b; hh = bw * 4 / 3; x0, y0 = int(np.clip(.45 * b - bw * .47, 0, b - bw)), int(np.clip(.36 * h - hh * .43, 0, h - hh)); s = (slice(y0, int(y0 + hh)), slice(x0, int(x0 + bw)))
    a = cv2.resize(a[s], (600, 800), interpolation=cv2.INTER_AREA); al = np.clip(cv2.resize(al[s], (600, 800), interpolation=cv2.INTER_AREA), 0, 1); al = stufe(.12, .92, al); g = cv2.resize(roh('nebel')[6:-6, 6:-6], (600, 800), interpolation=cv2.INTER_CUBIC); g = cv2.GaussianBlur(g, (0, 0), 2)
    l = a @ F(.3, .59, .11); hi = np.percentile(l[al > .8], 98.5); v = np.clip(l / hi, 0, 1.1); v2 = v ** .80 * .86; c = a * (v2 / np.maximum(l, .012))[..., None]; c = c + stufe(.35, .02, v2)[..., None] * F(.030, .024, .034); c = c * (F(1.05, .99, .90) * stufe(.3, .8, v2)[..., None] + (1 - stufe(.3, .8, v2))[..., None])
    w = cv2.GaussianBlur(al, (0, 0), 6); rand = np.clip(al - w, 0, 1)[..., None]; c = c + rand * cv2.GaussianBlur(g, (0, 0), 20) * 1.1; y = np.mgrid[:800, :600][0] / 800; c = c * (1 - .35 * stufe(.70, 1.0, y))[..., None]; sichern(z, 'portraet/nele', np.clip(c * al[..., None] + g * (1 - al)[..., None], 0, 1).astype(np.float32), True)
def fuehre(I, p, r, e):
    """Gefuehrter Filter: die Maske folgt den Haaren und Kanten des Bildes"""
    k = lambda x: cv2.blur(x.astype(np.float32), (2 * r + 1, 2 * r + 1), borderType=cv2.BORDER_REFLECT); mI, mp = k(I), k(p); a = (k(I * p) - mI * mp) / (k(I * I) - mI * mI + e); b = mp - a * mI; return k(a) * I + k(b)
def figurmaske(a, mehr=((.24, .20, .09, .07), (.74, .20, .10, .08))):
    """Figur vom dunklen Grund loesen: GrabCut klein gerechnet, Rand an den Haaren nachgefuehrt. mehr = Ellipsen x, y, rx, ry, die sicher dazugehoeren"""
    h, b = a.shape[:2]; kb, kh = 300, 400; k = (cv2.resize(a, (kb, kh), interpolation=cv2.INTER_AREA) ** .6 * 255).astype('uint8')[..., ::-1].copy(); m = np.full((kh, kb), cv2.GC_PR_BGD, 'uint8'); y, x = np.mgrid[:kh, :kb]; kopf = ((x - kb * .47) / (kb * .20)) ** 2 + ((y - kh * .32) / (kh * .19)) ** 2
    m[(kopf < 1.9) | (y > kh * .56) & (np.abs(x - kb * .5) < kb * .44)] = cv2.GC_PR_FGD; m[kopf < .62] = cv2.GC_FGD; m[(y > kh * .80) & (np.abs(x - kb * .5) < kb * .33)] = cv2.GC_FGD; m[(y < kh * .035) | (y < kh * .42) & ((x < kb * .06) | (x > kb * .97))] = cv2.GC_BGD
    for ex, ey, rx, ry in mehr: e = ((x / kb - ex) / rx) ** 2 + ((y / kh - ey) / ry) ** 2; m[(e < 1.15) & (m != cv2.GC_FGD)] = cv2.GC_PR_FGD; m[e < .70] = cv2.GC_FGD
    cv2.grabCut(k, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 7, cv2.GC_INIT_WITH_MASK); f = np.isin(m, (1, 3)).astype('uint8'); n, l, st, _ = cv2.connectedComponentsWithStats(f); f = (l == 1 + np.argmax(st[1:, 4])).astype('uint8'); f = cv2.morphologyEx(f, cv2.MORPH_CLOSE, np.ones((5, 5), 'uint8')); n, l, st, _ = cv2.connectedComponentsWithStats(1 - f)
    for i in range(1, n):
        if st[i, 4] < 260: f[l == i] = 1
    p = cv2.resize(f.astype(np.float32), (b, h), interpolation=cv2.INTER_CUBIC); return np.clip((fuehre(a.max(2) ** .6, np.clip(p, 0, 1), max(b // 60, 4), .0025) - .12) / .76, 0, 1)
TEILE = 'tafel rahmen_gross leiste rahmen_klein ring knoepfe reiter platz tasten leisten saeule flaechen knoten zeichen nele seite nebel'.split() + KOEPFE
def los(q): n, z = q; portraet(Path(z), n) if n in KOEPFE else globals()[n](Path(z)); return n
if __name__ == '__main__':
    a = sys.argv[1:]; ziel = Z
    if '--nach' in a: i = a.index('--nach'); ziel = Path(a[i + 1]); a = a[:i] + a[i + 2:]
    with ProcessPoolExecutor(6) as p: print(*p.map(los, [(n, str(ziel)) for n in (a or TEILE)]))
