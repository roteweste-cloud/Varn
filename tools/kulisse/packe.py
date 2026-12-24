"""Macht aus den gerechneten Ebenen fertige Kacheln fuers Spiel.
python tools/kulisse/packe.py <ebenen> <ziel> [--bild fertig.png]
Kachel .kul: Kopf (5 Laengen, je 4 Byte), dann farbe, licht, normale, albedo (webp) und hoehe (webp ohne Verlust, 16 Bit in R und G).
licht = Anteil von Hauptlicht, Flackerlicht und Schaltlicht an der Helligkeit. grund.kul = Licht am Boden fuer die Figuren."""
import sys, os, json, struct
import numpy as np, cv2
A = sys.argv[1:]; HER, HIN = (A + ["", ""])[:2]
STUECK, RAND = 1024, 8; H0, H1 = -10.0, 50.0; WEISS = 4.0
def hell(a): return a @ np.array([0.2126, 0.7152, 0.0722], np.float32)
def srgb(x): x = np.clip(x, 0, 1); return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 1e-8), 1 / 2.4) - 0.055)
def linear(x): return np.where(x <= 0.04045, x / 12.92, np.power((x + 0.055) / 1.055, 2.4))
def entwickle(x): return (x + x * x / WEISS ** 2) / (1 + x)          # wie TONE_MAPPER_REINHARDT im Spiel
def zurueck(y): y = np.clip(y, 0, 0.9999); a = 1 - y; return WEISS ** 2 * 0.5 * (-a + np.sqrt(a * a + 4 * y / WEISS ** 2))
def webp(a, q=None): return cv2.imencode(".webp", a, [cv2.IMWRITE_WEBP_QUALITY, 101 if q is None else q])[1].tobytes()
def lade(her):
    """Ebenen, neu gemischt: --misch oder "mischung" in info.json = Staerke von Hauptlicht, Grundlicht, Laternen, Schaltlicht. Spart neues Rechnen, wenn nur die Stimmung nicht passt"""
    info = json.load(open(her + "/info.json")); m = [float(q) for q in A[A.index("--misch") + 1].split(",")] if "--misch" in A else (json.load(open(her + "/plan.json")).get("mischung", [1, 1, 1, 1]) if os.path.exists(her + "/plan.json") else [1, 1, 1, 1]); L = {n: np.load(f"{her}/{n}.npy").astype(np.float32) for n in ["bild", "haupt", "flacker", "schalt"]}
    g = np.maximum(L["bild"] - L["haupt"] - L["flacker"] - L["schalt"], 0)
    for n, k in (("haupt", m[0]), ("flacker", m[2]), ("schalt", m[3])): L[n] *= k
    L["bild"] = g * m[1] + L["haupt"] + L["flacker"] + L["schalt"]; info["mischung"] = m; L.update({n: np.load(f"{her}/{n}.npy", mmap_mode="r") for n in ["normal", "albedo", "hoehe"]}); return info, L
def main():
    os.makedirs(HIN, exist_ok=True); info, L = lade(HER)
    h, b = L["hoehe"].shape; bel = float(info.get("belichtung", 1.0))
    if "--bild" in A: f8 = cv2.imread(A[A.index("--bild") + 1])[..., ::-1]; assert f8.shape[:2] == (h, b), (f8.shape, h, b)
    else: f8 = (srgb(entwickle(L["bild"].astype(np.float32) * bel)) * 255 + 0.5).astype(np.uint8)
    hl = np.maximum(hell(L["bild"].astype(np.float32)), 1e-4); licht = np.stack([np.clip(hell(L[n].astype(np.float32)) / hl, 0, 1) for n in ["haupt", "flacker", "schalt"]], -1); licht = cv2.GaussianBlur(licht, (0, 0), 0.8)
    groesse = 0; nr = []
    for z in range(-(-h // STUECK)):
        for s in range(-(-b // STUECK)):
            y, x = z * STUECK - RAND, s * STUECK - RAND; n = STUECK + 2 * RAND; iy, ix = np.clip(np.arange(y, y + n), 0, h - 1), np.clip(np.arange(x, x + n), 0, b - 1)
            def aus(a): return np.asarray(a[iy[0]:iy[-1] + 1, ix[0]:ix[-1] + 1])[iy - iy[0]][:, ix - ix[0]]
            halb = lambda a: cv2.resize(a, (n // 2, n // 2), interpolation=cv2.INTER_AREA); acht = lambda a: (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)[..., ::-1]
            ho = np.round((np.clip(aus(L["hoehe"]), H0, H1) - H0) / (H1 - H0) * 65535 / 4).astype(np.uint16) * 4; hi = np.stack([np.zeros_like(ho), ho & 255, ho >> 8], -1).astype(np.uint8)
            nn = halb(aus(L["normal"]).astype(np.float32)); nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-3)
            t = [webp(aus(f8)[..., ::-1], 93), webp(acht(halb(aus(licht))), 88), webp(acht(nn * 0.5 + 0.5), 85), webp(acht(srgb(halb(aus(L["albedo"]).astype(np.float32)))), 80), webp(hi)]
            d = struct.pack("<5I", *map(len, t)) + b"".join(t); open(f"{HIN}/{z}_{s}.kul", "wb").write(d); groesse += len(d); nr.append([z, s])
    grund(L, info, f8, licht)
    json.dump({"feld": info["feld"], "ppm": info["ppm"], "groesse": [b, h], "stueck": STUECK, "rand": RAND, "h0": H0, "h1": H1, "weiss": WEISS, "kacheln": nr, "grund": info["grund"], "belichtung": bel * info["mischung"][0], "plan": json.load(open(HER + "/plan.json")) if os.path.exists(HER + "/plan.json") else {}}, open(HIN + "/ort.json", "w"))
    print("KACHELN %d, %.1f MB, %.2f MB je Kachel" % (len(nr), groesse / 1e6, groesse / 1e6 / len(nr)))

def grund(L, info, f8, licht, je=2.0):
    """Wie hell und in welcher Farbe es am Boden ist, je halbem Meter: Bild geteilt durch Eigenfarbe an waagerechten Stellen"""
    S, C, Q = np.sin(np.radians(50)), np.cos(np.radians(50)), np.sqrt(0.5); ppm = info["ppm"]; x0, y0, x1, y1 = info["feld"]; st = 4
    ho = np.asarray(L["hoehe"][::st, ::st]); n = np.asarray(L["normal"][::st, ::st], np.float32); al = np.asarray(L["albedo"][::st, ::st], np.float32); li = zurueck(linear(f8[::st, ::st].astype(np.float32) / 255)); an = licht[::st, ::st]
    sy, sx = np.meshgrid(y1 - (np.arange(ho.shape[0]) * st + 0.5) / ppm, x0 + (np.arange(ho.shape[1]) * st + 0.5) / ppm, indexing="ij")
    # p = rechts*sx + hoch*sy + vor*t, Hoehe gegeben -> t; vor = (-C*Q, -S, -C*Q), hoch = (-S*Q, C, -S*Q), rechts = (Q, 0, -Q)
    t = (C * sy - ho) / S; px = Q * sx - S * Q * sy - C * Q * t; pz = -Q * sx - S * Q * sy - C * Q * t
    gut = (n[..., 1] > 0.75) & (al.max(-1) > 0.02); gx0, gz0 = np.floor(px.min()), np.floor(pz.min()); gb, gh = int((px.max() - gx0) * je) + 1, int((pz.max() - gz0) * je) + 1
    ix, iz = ((px - gx0) * je).astype(int)[gut], ((pz - gz0) * je).astype(int)[gut]; strahl = li / np.maximum(al, 0.02); werte = np.concatenate([strahl * (1 - an[..., :1]), hell(strahl)[..., None] * an[..., :1]], -1)[gut]
    m = np.zeros((gh, gb, 4), np.float64); w = np.zeros((gh, gb)); np.add.at(m, (iz, ix), np.minimum(werte, 8)); np.add.at(w, (iz, ix), 1)
    v = (w > 3).astype(np.float32); m = (m / np.maximum(w, 1)[..., None]).astype(np.float32) * v[..., None]; m, v = cv2.GaussianBlur(m, (0, 0), 0.8), cv2.GaussianBlur(v, (0, 0), 0.8); voll = m / np.maximum(v, 1e-6)[..., None]; k = v > 0.05
    for r in (2, 5, 12, 30): mm, vv = cv2.GaussianBlur(np.where(k[..., None], voll, 0).astype(np.float32), (0, 0), r), cv2.GaussianBlur(k.astype(np.float32), (0, 0), r); neu = ~k & (vv > 0.02); voll[neu] = (mm / np.maximum(vv, 1e-6)[..., None])[neu]; k |= neu
    e = (np.sqrt(np.clip(voll / 4.0, 0, 1)) * 255).astype(np.uint8); open(HIN + "/grund.kul", "wb").write(webp(e[..., [2, 1, 0, 3]])); info["grund"] = [float(gx0), float(gz0), je, gb, gh]
if __name__ == "__main__": main()
