"""Malerischer Strich: glaettet Rauschen und Kleinkram zu Pinselflecken, haelt Kanten, legt Farbstimmung darueber.
python tools/kulisse/finish.py <ebenen> <bild.png> [--stark 0.7] [--stimmung abendgold]"""
import sys, json
import numpy as np, cv2
import packe
def kuwahara(b, r=5, q=7.0, acht=8):
    """Verallgemeinerter Kuwaharafilter: gewichtetes Mittel aus acht Sektoren, ruhige Sektoren zaehlen mehr"""
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32); w0 = np.exp(-(x * x + y * y) / (2 * (r * 0.5) ** 2)); a = np.arctan2(y, x); z = np.zeros_like(b); s = np.zeros(b.shape[:2], np.float32); q2 = b * b
    for i in range(acht):
        d = np.angle(np.exp(1j * (a - i * 2 * np.pi / acht))); k = w0 * np.exp(-(d / (np.pi / acht * 1.1)) ** 2); k[r, r] = w0[r, r] * 0.5; k = (k / k.sum()).astype(np.float32); m = cv2.filter2D(b, -1, k); v = np.maximum(cv2.filter2D(q2, -1, k) - m * m, 0).sum(-1); g = 1 / (1 + (np.sqrt(v) * 22) ** q); z += m * g[..., None]; s += g
    return z / np.maximum(s, 1e-9)[..., None]
def striche(form, richtung, keim=3, lang=17):
    """Pinselkorn, das der Form folgt: Rauschen, in vier Richtungen verwischt und nach dem Kantenverlauf gemischt"""
    n = np.random.default_rng(keim).normal(0, 1, form).astype(np.float32); n = cv2.GaussianBlur(n, (0, 0), 0.9); aus = np.zeros(form, np.float32); g = np.zeros(form, np.float32)
    for i in range(8):
        w = i * np.pi / 8; k = np.zeros((lang, lang), np.float32); m = lang // 2; cv2.line(k, (int(round(m - np.cos(w) * m)), int(round(m - np.sin(w) * m))), (int(round(m + np.cos(w) * m)), int(round(m + np.sin(w) * m))), 1, 1); k /= k.sum(); d = np.cos(richtung - w) ** 8; aus += cv2.filter2D(n, -1, k) * d; g += d
    aus /= np.maximum(g, 1e-6); return aus / aus.std()
# Waerme der mit Gemini uebermalten Probe, als Farbkurve gelernt: r g b r2 g2 b2 rg gb rb 1 -> Aenderung von r, g, b
WARM = np.array([[0.02, 0.014, -0.008, -0.001, -0.005, -0.009, -0.003, -0.007, -0.006, -0.009], [-0.008, -0.0, -0.005, -0.003, 0.001, -0.0, 0.001, 0.0, 0.001, -0.007], [-0.015, -0.012, -0.012, -0.001, 0.003, 0.002, 0.002, 0.002, 0.002, -0.017]], np.float32)
def waerme(m, k=1.15): r, g, b = m[..., 0], m[..., 1], m[..., 2]; return m + k * np.stack([r, g, b, r * r, g * g, b * b, r * g, g * b, r * b, np.ones_like(r)], -1) @ WARM.T
STIMMUNG = {"abendgold": dict(schatten=(-0.018, 0.000, 0.034), licht=(0.010, 0.006, -0.004), satt=1.06, kontrast=1.16, hell=1.0, warm=1.15), "keine": dict(schatten=(0, 0, 0), licht=(0, 0, 0), satt=1.0, kontrast=1.0, hell=1.0)}
def male(b, stark=0.7, stimmung="abendgold"):
    """b = Bild 0..1 in sRGB"""
    b = b.astype(np.float32); g = kuwahara(b, 4); gg = kuwahara(cv2.GaussianBlur(b, (0, 0), 0.8), 7); fein = b - cv2.GaussianBlur(b, (0, 0), 1.2); l = packe.hell(b); kante = np.abs(cv2.Laplacian(cv2.GaussianBlur(l, (0, 0), 1.5), cv2.CV_32F)); ruhig = np.exp(-cv2.GaussianBlur(kante, (0, 0), 4) * 60)[..., None]
    m = g * (1 - 0.55 * ruhig) + gg * 0.55 * ruhig; m = b * (1 - stark) + m * stark + fein * 0.35 * stark; ll = cv2.GaussianBlur(l, (0, 0), 2.0); gx, gy = cv2.Sobel(ll, cv2.CV_32F, 1, 0), cv2.Sobel(ll, cv2.CV_32F, 0, 1); j = [cv2.GaussianBlur(q, (0, 0), 5) for q in (gx * gx, gy * gy, gx * gy)]; ri = 0.5 * np.arctan2(2 * j[2], j[0] - j[1]) + np.pi / 2
    m = m * (1 + 0.032 * stark * np.clip(striche(l.shape, ri), -2.5, 2.5))[..., None]; e = STIMMUNG[stimmung]; l = packe.hell(m)[..., None]; t = np.clip(l * 1.6, 0, 1); m = m + np.array(e["schatten"], np.float32) * (1 - t) * np.clip(l * 8, 0, 1) + np.array(e["licht"], np.float32) * t; l = packe.hell(m)[..., None]; m = l + (m - l) * e["satt"]; m = (m - 0.34) * e["kontrast"] + 0.34; m = np.clip(m * e["hell"], 0, 1); return np.clip(waerme(m, e.get("warm", 0.0)), 0, 1)
def main():
    a = sys.argv; w = lambda n, s: a[a.index(n) + 1] if n in a else s; info, L = packe.lade(a[1]); b = L["bild"] * float(info.get("belichtung", 1)); f = male(packe.srgb(packe.entwickle(b)).astype(np.float32), float(w("--stark", 0.7)), w("--stimmung", "abendgold")); cv2.imwrite(a[2], (f[..., ::-1] * 255 + 0.5).astype(np.uint8))
if __name__ == "__main__": main()
