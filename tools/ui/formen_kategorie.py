"""Rahmen der kleinen Passive, eine Form je Kategorie: Raute = Angriff, Schild = Schutz, Kreis = Kraft, Tropfen = Zustand.
Graustufen, das Spiel faerbt sie ein. Aufruf im Projektordner: python tools/ui/formen_kategorie.py"""
import math
import numpy as np
from PIL import Image
N, S = 96, 4
def bogen(cx, cy, r, a, b, n=40): return [(cx + r * math.cos(a + (b - a) * i / n), cy + r * math.sin(a + (b - a) * i / n)) for i in range(n + 1)]
def bezier(p, q, r, n=30): return [((1 - t) ** 2 * p[0] + 2 * t * (1 - t) * q[0] + t * t * r[0], (1 - t) ** 2 * p[1] + 2 * t * (1 - t) * q[1] + t * t * r[1]) for t in [i / n for i in range(n + 1)]]
FORM = {
    "angriff": bezier((0, -.98), (.42, -.42), (.98, 0)) + bezier((.98, 0), (.42, .42), (0, .98)) + bezier((0, .98), (-.42, .42), (-.98, 0)) + bezier((-.98, 0), (-.42, -.42), (0, -.98)),
    "schutz": bezier((0, -.86), (.45, -.80), (.84, -.70)) + bezier((.84, -.70), (.92, .45), (0, .96)) + bezier((0, .96), (-.92, .45), (-.84, -.70)) + bezier((-.84, -.70), (-.45, -.80), (0, -.86)),
    "kraft": bogen(0, 0, .86, 0, math.tau, 90),
    "zustand": bezier((0, -.98), (.26, -.62), (.60, -.26)) + bogen(0, .18, .74, -.63, math.pi + .63) + bezier((-.60, -.26), (-.26, -.62), (0, -.98)),
}
def abstand(pts):
    """Abstand zum Rand, innen negativ"""
    k = (np.arange(N * S) + .5) / (N * S) * 2.16 - 1.08; X, Y = np.meshgrid(k, k); d = np.full(X.shape, 9.0); innen = np.zeros(X.shape, bool)
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        ex, ey = bx - ax, by - ay; l = ex * ex + ey * ey
        if l < 1e-9: continue
        t = np.clip(((X - ax) * ex + (Y - ay) * ey) / l, 0, 1); d = np.minimum(d, np.hypot(X - ax - t * ex, Y - ay - t * ey))
        c = (ay > Y) != (by > Y); innen ^= c & (X < ex * (Y - ay) / (ey if abs(ey) > 1e-12 else 1e-12) + ax)
    return np.where(innen, -d, d), X, Y
def male(pts, an):
    d, X, Y = abstand(pts); gy, gx = np.gradient(d); g = np.hypot(gx, gy) + 1e-9; gx /= g; gy /= g; w = .19
    t = np.clip(-d / w, 0, 1); neig = np.cos(t * math.pi); licht = (gx * -.55 + gy * -.83) * neig; rand = np.clip(.70 + .34 * licht + .10 * np.sin(t * math.pi), 0, 1)
    rand *= np.clip(-d / .035, .25, 1) * np.clip((w + d) / .03, .35, 1)   # dunkle Kanten aussen und innen
    r = np.hypot(X, Y - .05); mitte = (.74 - .42 * np.clip(r, 0, 1)) if an else (.115 - .05 * np.clip(r, 0, 1)); mitte = mitte * np.clip((-d - w) / .16, .35, 1)
    h = np.where(d > -w, rand, mitte); a = np.clip(.5 - d * N * S / 2.16 / S, 0, 1)
    b = np.clip(h, 0, 1).reshape(N, S, N, S); a4 = a.reshape(N, S, N, S); am = a4.mean((1, 3)); hm = (b * a4).mean((1, 3)) / np.maximum(am, 1e-6)
    v = (hm * 255).astype("uint8"); return Image.fromarray(np.dstack([v, v, v, (am * 255).astype("uint8")]), "RGBA")
for n, p in FORM.items():
    for an in (False, True): male(p, an).save("art/ui/form_%s%s.png" % (n, "_an" if an else ""))
