"""Werkstoffe der Oberflaeche: aus Hoehenfeldern werden beleuchteter Schiefer, alte Bronze, Leder und Pergament.
Licht kommt immer von oben links. Alle Felder sind numpy-Arrays (h, b), Farben (h, b, 3) von 0 bis 1."""
import numpy as np
from PIL import Image
L = np.array([-0.46, -0.62, 0.64]); L = L / np.linalg.norm(L)
def rauschen(h, b, grob, keim=0, okt=5, streck=(1.0, 1.0)):
    """Nahtloses Wolkenrauschen, Mittel 0, Streuung 1. grob = groesste Wellenlaenge in Pixeln"""
    r = np.random.default_rng(keim); fy = np.fft.fftfreq(h)[:, None] * streck[1]; fx = np.fft.fftfreq(b)[None, :] * streck[0]
    f = np.sqrt(fx * fx + fy * fy); g = 1.0 / grob; s = np.where(f < g * 0.7, 0, (np.maximum(f, 1e-6) / g) ** -1.75) * (f < g * 2 ** okt)
    x = np.fft.ifft2(np.fft.fft2(r.standard_normal((h, b))) * s).real; return (x - x.mean()) / (x.std() + 1e-9)
def weich(a, r):
    """Gausssche Unschaerfe mit gespiegeltem Rand"""
    if r <= 0: return a
    n = int(r * 3) + 1; k = np.exp(-0.5 * (np.arange(-n, n + 1) / r) ** 2); k /= k.sum()
    for ax in (0, 1):
        m = min(n, a.shape[ax] - 1); q = k[n - m:n + m + 1]; q = q / q.sum(); w = [(0, 0)] * a.ndim; w[ax] = (m, m); p = np.moveaxis(np.pad(a, w, 'reflect'), ax, -1)
        N = p.shape[-1] + 2 * m; f = np.fft.irfft(np.fft.rfft(p, N) * np.fft.rfft(q, N), N)[..., 2 * m:2 * m + a.shape[ax]]; a = np.moveaxis(f, -1, ax)
    return a
def stufe(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def misch(a, b, t): return a + (b - a) * (t[..., None] if np.ndim(t) == 2 else t)
def F(r, g, b): return np.array([r, g, b], float)
def licht(h, farbe, glanz=0.2, schaerfe=18.0, metall=0.0, hoch=1.0, tief=7.0):
    """Beleuchtet ein Hoehenfeld (Hoehe in Pixeln). farbe (h,b,3)"""
    gy, gx = np.gradient(h * hoch); nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1); nx = -gx * nz; ny = -gy * nz
    d = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1); H = L + np.array([0, 0, 1.0]); H /= np.linalg.norm(H)
    s = np.clip(nx * H[0] + ny * H[1] + nz * H[2], 0, 1) ** schaerfe
    ao = np.clip(1.0 + (h - weich(h, tief)) * hoch / tief * 0.9, 0.35, 1.15)
    um = 0.5 - 0.5 * ny                                  # Himmel oben hell, unten dunkel
    if np.ndim(glanz) == 0: glanz = np.full(h.shape, float(glanz))
    kalt = F(0.62, 0.80, 0.92); warm = F(1.12, 1.0, 0.82)
    c = farbe * (d[..., None] * warm * 1.05 + (um * 0.55 + 0.12)[..., None] * kalt) * ao[..., None]
    if metall > 0:                                       # Spiegelung eines gedachten Raums
        e = stufe(0.35, 0.95, um) * 0.8 + 0.5 * stufe(0.55, 0.72, um) * stufe(0.95, 0.75, um)
        c = c * (1 - 0.35 * metall) + farbe * (e * metall * 0.75)[..., None] * F(1.1, 1.05, 0.95) * ao[..., None]
    return c + (s * glanz)[..., None] * misch(F(1.0, 0.95, 0.85), farbe * 1.7, 0.55 * metall) * ao[..., None]
def bronze(h, keim=1, patina=0.55, gold=0.0, tief=7.0, hoch=1.0):
    """Alte Bronze: Kanten blank gerieben, Vertiefungen gruenspanig"""
    y, x = h.shape; n = rauschen(y, x, max(y, x) / 5, keim); f = rauschen(y, x, 14, keim + 1, 4)
    k = (h - weich(h, tief * 0.7)) * hoch; blank = np.clip(stufe(0.05, 1.5, k + f * 0.18) + gold, 0, 1); gruen = stufe(0.0, 1.6, -k + n * 0.55 + f * 0.25 - 0.55) * patina
    c = misch(np.broadcast_to(F(0.33, 0.235, 0.145), h.shape + (3,)), F(0.80, 0.595, 0.335), blank); c = c * (1 + 0.10 * f + 0.10 * n)[..., None]; c = misch(c, F(0.20, 0.42, 0.37) * (1 + 0.12 * f)[..., None], gruen)
    return licht(h + f * 0.10, c, 0.55 * (1 - gruen * 0.9) * (0.5 + 0.5 * blank), 26, 0.9 * (1 - 0.5 * patina), hoch, tief)
def schiefer(y, x, keim=5, hell=1.0, salz=0.35, h0=None, hoch=1.0):
    """Dunkler Schiefer mit feinen Schichten, Rissen und Salz"""
    a = rauschen(y, x, 190, keim, 6); s = rauschen(y, x, 90, keim + 1, 5, (0.35, 1.6)); f = rauschen(y, x, 7, keim + 2, 3); r = rauschen(y, x, 130, keim + 3, 4)
    riss = np.exp(-(np.abs(r) / 0.035) ** 1.3) * stufe(-0.2, 0.9, a); h = a * 0.9 + np.round(s * 2.2) * 0.35 + s * 0.35 + f * 0.13 - riss * 1.5
    if h0 is not None: h = h * 0.6 + h0
    c = F(0.115, 0.150, 0.170) * hell * (1 + 0.16 * a + 0.07 * f)[..., None]; c = misch(c, F(0.13, 0.20, 0.20) * hell, stufe(0.4, 1.8, s) * 0.5)
    c = misch(c, F(0.46, 0.54, 0.54) * hell, stufe(1.35, 2.6, r + f * 0.5) * salz)
    return licht(h, c, 0.05, 10, 0, 0.55 * hoch, 6)
def leder(y, x, keim=9, ton=(0.145, 0.105, 0.080), h0=None):
    a = rauschen(y, x, 160, keim, 5); z = rauschen(y, x, 9, keim + 1, 2); falte = rauschen(y, x, 60, keim + 2, 4, (1.3, 0.6)); h = np.abs(z) * 0.8 + falte * 0.4
    if h0 is not None: h = h * 0.8 + h0
    return licht(h, F(*ton) * (1 + 0.20 * a + 0.08 * z)[..., None], 0.07, 14, 0, 0.7, 5)
def pergament(y, x, keim=13, dunkel=False):
    a = rauschen(y, x, 260, keim, 6); f = rauschen(y, x, 5, keim + 1, 2); w = rauschen(y, x, 40, keim + 2, 4, (0.5, 1.5)); fl = stufe(1.0, 2.6, rauschen(y, x, 90, keim + 3, 5))
    c = F(0.105, 0.125, 0.128) if dunkel else F(0.76, 0.66, 0.47); q = 0.13 if dunkel else 0.07
    c = c * (1 + q * a + 0.025 * f + 0.03 * w)[..., None]; c = misch(c, c * (F(1.5, 1.3, 1.0) if dunkel else F(0.72, 0.62, 0.50)), fl * 0.5)
    return licht(a * 0.5 + w * 0.3 + f * 0.1, c, 0.02, 8, 0, 0.35, 8) * (1.0 if dunkel else 1.0)
def bild(c, a=None):
    """Farbe und Deckkraft als PIL-Bild"""
    c = np.clip(c, 0, 1); c = np.dstack([c, np.ones(c.shape[:2]) if a is None else np.clip(a, 0, 1)]); return Image.fromarray((c * 255 + 0.5).astype(np.uint8), 'RGBA')
def kleiner(im, f=2):
    """Verkleinern mit vormultiplizierter Deckkraft, damit keine dunklen Saeume entstehen"""
    a = np.asarray(im, float) / 255; al = a[..., 3:]; p = np.concatenate([a[..., :3] * al, al], 2); h, b = p.shape[0] // f, p.shape[1] // f
    p = p[:h * f, :b * f].reshape(h, f, b, f, 4).mean((1, 3)); c = np.where(p[..., 3:] > 1e-4, p[..., :3] / np.maximum(p[..., 3:], 1e-4), 0); return bild(c, p[..., 3])
def gitter(h, b): y, x = np.mgrid[0:h, 0:b].astype(float) + 0.5; return x, y
def eck(x, y, cx, cy, hb, hh, r=0.0, fase=0.0):
    """Abstand zu einem Rechteck, innen negativ. r = runde Ecken, fase = abgeschraegte Ecken"""
    dx = np.abs(x - cx) - hb; dy = np.abs(y - cy) - hh
    if r > 0: qx = dx + r; qy = dy + r; return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
    d = np.maximum(dx, dy); return np.maximum(d, (dx + dy + fase) * 0.7071) if fase > 0 else d
def wulst(d, mitte, breit, hoehe):
    """Runder Wulst entlang der Abstandslinie d = mitte"""
    t = np.clip(1 - ((d - mitte) / (breit * 0.5)) ** 2, 0, 1); return np.sqrt(t) * hoehe
def deckt(d, w=1.0): return np.clip(0.5 - d / w, 0, 1)
def schatten(maske, dx, dy, r, staerke=0.7):
    m = weich(maske, r); return np.roll(np.roll(m, int(dy), 0), int(dx), 1) * staerke
def ueber(u, ua, o, oa):
    """Farbe o mit Deckung oa ueber u mit Deckung ua"""
    a = oa + ua * (1 - oa); c = (o * oa[..., None] + u * (ua * (1 - oa))[..., None]) / np.maximum(a, 1e-4)[..., None]; return c, a
