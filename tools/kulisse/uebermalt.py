"""Legt eine uebermalte Fassung (Gemini) passgenau auf das gerechnete Bild. Umrisse und Tiefe bleiben die des Bildes, Farbe und Pinselstrich kommen vom Gemaelde.
python tools/kulisse/uebermalt.py <bild.png> <gemalt.png> <ziel.png> [--stark 0.85]"""
import sys
import numpy as np, cv2
def grau(a): return cv2.cvtColor(a, cv2.COLOR_BGR2GRAY)
def gleich(a):   # Helligkeit oertlich angleichen, damit nur die Formen verglichen werden
    a = a.astype(np.float32); m = cv2.GaussianBlur(a, (0, 0), 24); s = np.sqrt(cv2.GaussianBlur((a - m) ** 2, (0, 0), 24)) + 6; return np.clip((a - m) / s * 42 + 128, 0, 255).astype(np.uint8)
def passe_an(b, g, breite=1600):
    h, w = b.shape[:2]; f = breite / w; kl = (breite, round(h * f)); A, B = gleich(grau(cv2.resize(b, kl, interpolation=cv2.INTER_AREA))), gleich(grau(cv2.resize(g, kl, interpolation=cv2.INTER_AREA)))
    M = np.eye(2, 3, dtype=np.float32); _, M = cv2.findTransformECC(A, B, M, cv2.MOTION_AFFINE, (3, 80, 1e-5), None, 5)
    B1 = cv2.warpAffine(B, M, kl, flags=cv2.INTER_LINEAR + cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE); d = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); d.setFinestScale(1); fl = cv2.GaussianBlur(d.calc(A, B1, None), (0, 0), 3)
    y, x = np.mgrid[0:kl[1], 0:kl[0]].astype(np.float32); x1, y1 = x + fl[..., 0], y + fl[..., 1]; X, Y = M[0, 0] * x1 + M[0, 1] * y1 + M[0, 2], M[1, 0] * x1 + M[1, 1] * y1 + M[1, 2]
    # Wie gut passen die Formen nach dem Verschieben?
    B2 = cv2.remap(B, X, Y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).astype(np.float32); a = A.astype(np.float32); k = lambda q: cv2.GaussianBlur(q, (0, 0), 9); ma, mb = k(a), k(B2); ncc = (k(a * B2) - ma * mb) / np.sqrt((k(a * a) - ma * ma + 20) * (k(B2 * B2) - mb * mb + 20))
    gut = cv2.GaussianBlur(np.clip((ncc - 0.15) / 0.35, 0, 1), (0, 0), 6); sx = g.shape[1] / kl[0]; sy = g.shape[0] / kl[1]
    gr = lambda q: cv2.resize(q, (w, h), interpolation=cv2.INTER_CUBIC); aus = cv2.remap(g, gr(X) * sx + (sx - 1) / 2, gr(Y) * sy + (sy - 1) / 2, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    print("VERSATZ im Mittel %.1f, hoechstens %.1f Bildpunkte, passend %.0f %%" % (np.hypot(X - x, Y - y).mean() / f, np.hypot(X - x, Y - y).max() / f, gut.mean() * 100)); return aus, np.clip(gr(gut), 0, 1)
def mische(b, g, gut, stark=0.85):
    b, g = b.astype(np.float32), g.astype(np.float32); m = (gut * stark)[..., None]; tief = lambda q, s: cv2.GaussianBlur(q, (0, 0), s)
    # grob: Farbe des Gemaeldes ueberall, mittel: wo die Formen passen, fein: Zeichnung des Bildes, vom Gemaelde nur ein Teil
    bg, gg = tief(b, 14), tief(g, 14); bm, gm = tief(b, 1.6), tief(g, 1.6); return np.clip(bg + (gg - bg) * stark + (bm - bg) * (1 - m) + (gm - gg) * m + (b - bm) * (1 - 0.35 * m) + (g - gm) * 0.8 * m, 0, 255).astype(np.uint8)
if __name__ == "__main__":
    b, g = cv2.imread(sys.argv[1]), cv2.imread(sys.argv[2]); g, gut = passe_an(b, g); st = float(sys.argv[sys.argv.index("--stark") + 1]) if "--stark" in sys.argv else 0.85; cv2.imwrite(sys.argv[3], mische(b, g, gut, st))
