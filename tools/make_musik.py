"""Erzeugt die Musik von Varn, alles selbst berechnet: python tools/make_musik.py [Name ...]
Alle Stuecke teilen Takt (7/4 bei 84), Laenge (8 Takte = 40 s) und Harmonie, deshalb lassen sich Gebiet, Kampf und Boss
jederzeit uebereinanderlegen. Das Lied hat je Takt sechs Toene, der siebte fehlt. Erst im Abspann erklingt er.
Alles wird ringfoermig geschrieben (auch der Hall), so hat keine Schleife eine Naht."""
import os, sys, wave
import numpy as np
SR, BEAT, N = 24000, 60 / 84, 24000 * 40
AUS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "musik")
STUFE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
def hz(n):
    if not isinstance(n, str): return 440 * 2 ** ((n - 69) / 12)
    v = STUFE[n[0]] + (n.count("#") - n.count("b")) + 12 * (int(n[-1]) + 1); return 440 * 2 ** ((v - 69) / 12)
HARM = [("D2", ["D3", "A3", "F4"]), ("D2", ["D3", "A3", "E4"]), ("Bb1", ["Bb2", "F3", "D4"]), ("C2", ["C3", "G3", "E4"]),
        ("D2", ["D3", "A3", "F4"]), ("G1", ["G2", "D3", "Bb3"]), ("A1", ["A2", "E3", "C#4"]), ("D2", ["D3", "A3", "D4"])]
LIED = ["A4 D5 C5 A4 G4 F4", "G4 A4 F4 E4 D4 D4", "F4 Bb4 A4 F4 G4 D4", "E4 G4 C5 Bb4 G4 E4", "A4 D5 E5 F5 E5 D5", "Bb4 D5 C5 Bb4 A4 G4", "A4 C#5 E5 D5 C#5 A4", "D5 A4 F4 E4 D4 D4"]
SIEBTE = ["D4", "A3", "Bb3", "C4", "A4", "D4", "E4", "F#4"]

class Spur:
    def __init__(s, saat): s.t = np.zeros((2, N)); s.h = np.zeros((2, N)); s.r = np.random.default_rng(saat)
    def rein(s, x, takt, schlag, laut, links=0.0, hall=0.4):
        i = (int(((takt * 7 + schlag) * BEAT) * SR) + np.arange(len(x))) % N; p = (links + 1) * np.pi / 4
        for c, g in ((0, np.cos(p)), (1, np.sin(p))): np.add.at(s.t[c], i, x * laut * g); np.add.at(s.h[c], i, x * laut * g * hall)
    def fertig(s, name, ziel_db, hall_s=3.2, dunkel=3200):
        L = int(SR * hall_s * 1.6); t = np.arange(L) / SR; f = np.fft.rfftfreq(N, 1 / SR); out = np.zeros_like(s.t)
        for c in range(2):
            ir = np.zeros(N); ir[:L] = s.r.standard_normal(L) * np.exp(-6.9 * t / hall_s) * np.minimum(t / 0.02, 1)
            H = np.fft.rfft(ir) / (1 + (f / dunkel) ** 2); H /= np.sqrt(np.mean(np.abs(H) ** 2)) * 2.2
            out[c] = np.fft.irfft(np.fft.rfft(s.t[c]) + np.fft.rfft(s.h[c]) * H * (f > 90), N)
        F = np.fft.rfft(out); F *= (f / 45) ** 2 / (1 + (f / 45) ** 2) * (1 + 1.1 * f ** 2 / (f ** 2 + 1300 ** 2) + 1.6 * f ** 2 / (f ** 2 + 3500 ** 2)) * (1 - .35 / (1 + (f / 90) ** 2)); out = np.fft.irfft(F, N)
        out *= 10 ** (ziel_db / 20) / np.sqrt(np.mean(out ** 2)); out = np.tanh(out * 1.05) / 1.05
        os.makedirs(AUS, exist_ok=True); w = wave.open(os.path.join(AUS, name + ".wav"), "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(out, -1, 1).T * 32000).astype("<i2").tobytes()); w.close()
        k = SR * 5; naht = np.abs(out[:, 0] - out[:, -1]).max(); print(f"{name:8s} Spitze {np.abs(out).max():.2f}  RMS {20*np.log10(np.sqrt(np.mean(out**2))):.1f} dB  Naht {naht:.3f}  Takte", " ".join(f"{20*np.log10(np.sqrt(np.mean(out[:, j*k:(j+1)*k]**2))+1e-9):.0f}" for j in range(8)))

def huelle(n, an, ab):
    e = np.ones(n); a, b = min(int(an * SR), n // 2), min(int(ab * SR), n // 2)
    if a: e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    if b: e[-b:] = np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return e
def klang(s, f, dauer, teile, an=0.5, ab=0.8, vib=0.003, stimmen=3, breite=0.004):
    """Gehaltener Ton aus Teiltoenen; teile(Frequenz, k) = Staerke"""
    n = int(dauer * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for _ in range(stimmen):
        g = f * (1 + s.r.uniform(-breite, breite)); w = 2 * np.pi * (g * t + g * vib / 5.1 * np.sin(2 * np.pi * s.r.uniform(4.2, 5.6) * t + s.r.uniform(0, 6)) / 6.28 * np.minimum(t / 0.8, 1))
        for k in range(1, 26):
            a = teile(g * k, k)
            if g * k > 9500: break
            if a > 0.002: x += a * np.sin(k * w + s.r.uniform(0, 6.28))
    return x * huelle(n, an, ab) / stimmen
def streicher(hell): return lambda f, k: (1 / k) * np.exp(-f / hell)
def chor(vokal):
    F = {"a": ((700, 130, 1.0), (1150, 160, .5), (2700, 300, .18)), "u": ((340, 90, 1.0), (800, 140, .22), (2500, 300, .05)), "o": ((480, 100, 1.0), (880, 130, .45), (2600, 300, .09))}[vokal]
    return lambda f, k: (0.10 / k + sum(g * np.exp(-((f - m) / b) ** 2 / 2) for m, b, g in F)) * 0.6
def harmonium(f, k): return [0, 1, .55, .35, .28, .12, .16, .05, .10][k] if k < 9 else 0
def zupf(s, f, dauer=2.2, hell=1.0, steif=0.0002):
    n = int(dauer * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for k in range(1, 18):
        g = f * k * np.sqrt(1 + steif * k * k)
        if g > 9000: break
        x += np.sin(2 * np.pi * g * t + s.r.uniform(0, 1)) * abs(np.sin(np.pi * k * 0.19)) / k ** (1.35 / hell) * np.exp(-t * (1.5 + 0.55 * k + f / 500))
    return x * huelle(n, 0.002, 0.2)
def glocke(s, f, dauer=6.0, hell=1.0):
    n = int(dauer * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for r, a, d in ((.5, .7, .35), (1, 1, .5), (1.19, .65, .7), (1.5, .4, .9), (2, .7, .9), (2.52, .3, 1.5), (3.01, .25, 1.9), (4.1, .18 * hell, 2.8), (5.43, .10 * hell, 4)):
        x += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) * (1 + .15 * np.sin(2 * np.pi * (.7 + r * .3) * t))
    return x * huelle(n, 0.003, 1.0) * 0.4
def filt(x, tief, hoch):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F * (f / tief) ** 2 / (1 + (f / tief) ** 2) / (1 + (f / hoch) ** 4), len(x))
def pauke(s, f=62, dauer=1.1, hart=1.0):
    n = int(dauer * SR); t = np.arange(n) / SR; ph = 2 * np.pi * np.cumsum(f * (1 + 1.6 * np.exp(-t * 34))) / SR
    return (np.sin(ph) + .35 * np.sin(1.59 * ph) * np.exp(-t * 7)) * np.exp(-t * 4.6) + hart * filt(s.r.standard_normal(n), 200, 1800) * np.exp(-t * 48) * .8
def rahmen(s, hoch=1500, ab=26, dauer=.35): n = int(dauer * SR); t = np.arange(n) / SR; return filt(s.r.standard_normal(n), hoch * .35, hoch) * np.exp(-t * ab) * 1.6 + .5 * np.sin(2 * np.pi * 185 * t) * np.exp(-t * 30)
def wind(s, laut, mitte=500):
    f = np.fft.rfftfreq(N, 1 / SR); t = np.arange(N) / N
    for c in range(2): x = np.fft.irfft(np.fft.rfft(s.r.standard_normal(N)) * np.exp(-((np.log2(np.maximum(f, 1) / mitte)) / .7) ** 2), N); s.t[c] += x / x.std() * laut * (.6 + .4 * np.sin(2 * np.pi * (3 * t + c * .2)))
T7 = 7 * BEAT
def flaeche(s, teile, laut, hoch=1.0, an=1.2, ab=1.6, takte=range(8), bass=True, stimmen=3):
    for b in takte:
        gr, ak = HARM[b]
        for j, q in enumerate(ak): s.rein(klang(s, hz(q) * hoch, T7 + 1.4, teile, an, ab, stimmen=stimmen), b, -0.4, laut / (1 + .25 * j), [-.5, .1, .5][j], .6)
        if bass: s.rein(klang(s, hz(gr), T7 + 1.0, streicher(260), .8, 1.2, .001, 2, .002), b, -0.2, laut * 1.1, 0, .2)
def lied(s, ton, laut, takte=range(8), hoch=1.0, sieben=False, hall=.6, links=0.0):
    for b in takte:
        for i, q in enumerate(LIED[b].split() + ([SIEBTE[b]] if sieben else [])): s.rein(ton(hz(q) * hoch), b, i, laut * (1.0 if i in (0, 3, 6) else .8) * s.r.uniform(.9, 1.05), links, hall)

def kai():
    s = Spur(1); flaeche(s, harmonium, .16, 1, .9, 1.2)
    for b in range(8):
        for i, k in enumerate([0, 1, 2, 1, 2, 1]): s.rein(zupf(s, hz(HARM[b][1][k]), 2.4, .9), b, i, .42 if i in (0, 3) else .30, [-.4, .2, .4][k], .35)
    lied(s, lambda f: zupf(s, f, 2.6, 1.25), .40, range(4, 8), links=.25); s.fertig("kai", -23)
def watt():
    s = Spur(2); flaeche(s, streicher(700), .22, .5 * 2, 2.0, 2.2); wind(s, .035, 420)
    for b, i, q in ((0, 6, "D4"), (2, 6, "Bb3"), (4, 6, "A3"), (6, 6, "E4")): s.rein(glocke(s, hz(q), 7), b, i, .30, .4, .9)
    lied(s, lambda f: klang(s, f, BEAT * 1.6, chor("u"), .22, .5, .006, 2), .20, (1, 5), .5, links=-.3, hall=.9); s.fertig("watt", -24, 4.2, 2400)
def markt():
    s = Spur(3); flaeche(s, chor("u"), .24, 1, 1.4, 1.8)
    for b in range(8):
        for i, k in enumerate([0, 2, 1, 2, 0, 1]): s.rein(glocke(s, hz(HARM[b][1][k]) * 4, 2.2, .4), b, i + (.5 if i % 2 else 0), .085, [-.7, .6, .1][k], .8)
        s.rein(zupf(s, hz(HARM[b][0]) * 2, 3, .7), b, 0, .5, -.1); s.rein(zupf(s, hz(HARM[b][0]) * 2, 3, .7), b, 3.5, .32, .1)
    lied(s, lambda f: klang(s, f, BEAT * 1.3, streicher(1400), .10, .35, .006, 2), .13, (2, 3, 6, 7), links=.3); s.fertig("markt", -23.5)
def archiv():
    s = Spur(4); flaeche(s, chor("o"), .26, 1, 1.6, 2.0, stimmen=4)
    for b in range(8):   # Tropfen: unregelmaessig, immer im Akkord
        for i in s.r.choice(14, 5, replace=False): s.rein(glocke(s, hz(HARM[b][1][int(s.r.integers(3))]) * 8, 1.1, .2), b, i * .5, s.r.uniform(.025, .06), s.r.uniform(-.9, .9), 1.0)
        for i in (0, 1.5, 3, 4.5): s.rein(zupf(s, hz(HARM[b][1][int(i) % 3]), 3.2, .6), b, i, .22, -.3, .6)
    lied(s, lambda f: zupf(s, f, 3.0, .75), .26, (0, 1, 4, 5), .5, links=.35, hall=.8); s.fertig("archiv", -23.5, 5.0, 2600)
def turm():
    s = Spur(5); flaeche(s, chor("o"), .22, .5, 1.6, 2.0, stimmen=4); flaeche(s, streicher(900), .08, 2, 2, 2, bass=False); wind(s, .03, 700)
    for b in range(0, 8, 2):
        for i in range(6): s.rein(glocke(s, hz("D3"), 5), b, i, .15 + .02 * i, 0, .7)
    lied(s, lambda f: klang(s, f, BEAT * 1.7, chor("u"), .2, .5, .006, 3), .24, (1, 3, 5, 7), hall=.9); s.fertig("turm", -23, 4.8, 2600)
def _trommeln(s, dicht=False):
    for b in range(8):
        for i, l in ((0, 1.0), (2, .55), (3.5, .8), (5, .6), (6, .45)): s.rein(pauke(s), b, i, .62 * l, 0, .22)
        for i in range(14 if not dicht else 28):
            j = i / (2 if not dicht else 4); s.rein(rahmen(s, s.r.uniform(1300, 1900)), b, j, (.26 if j in (0, 2, 3.5, 5) else .12) * s.r.uniform(.8, 1.1), .35 if i % 2 else -.35, .2)
def _ostinato(s, laut, hoch=1.0):
    for b in range(8):
        g = hz(HARM[b][0]) * 2 * hoch
        for i, m in enumerate([1, 1, 1.5, 1, 1, 2, 1, 1, 1.5, 1, 2, 1, 1.5, 1]):
            s.rein(klang(s, g * m, .30, streicher(1100), .012, .14, 0, 2, .005), b, i * .5, laut * (1.0 if i in (0, 4, 7, 10) else .62), -.25, .25)
def kampf():
    s = Spur(6); _trommeln(s); _ostinato(s, .42)
    for b in (3, 7):
        for i in range(6): s.rein(pauke(s, 80 + 6 * i, .5, 1.4), b, 4 + i * .5, .22 + .05 * i, .2)
    for b in range(8):
        for i in range(14): s.rein(filt(s.r.standard_normal(1600), 5000, 10500) * np.exp(-np.arange(1600) / 260), b, i * .5, (.34 if i in (0, 4, 7, 10) else .15), .5 if i % 2 else -.5, .1)
    s.fertig("kampf", -21, 1.6, 3000)
def boss():
    s = Spur(7); flaeche(s, chor("a"), .22, 1, .25, .7, stimmen=5, bass=False); flaeche(s, streicher(800), .16, .5, .1, .6)
    lied(s, lambda f: klang(s, f, BEAT * 1.05, chor("a"), .06, .2, .008, 5), .32, range(8), hall=.6)
    for b in range(8): s.rein(glocke(s, hz(HARM[b][0]) * 2, 6), b, 6, .42, 0, .6); s.rein(pauke(s, 48, 1.8, 1.6), b, 0, .7, 0, .5)
    s.fertig("boss", -21.5, 2.8, 3200)
def flucht():
    s = Spur(8); _trommeln(s, True); _ostinato(s, .36, 2); flaeche(s, streicher(1300), .13, 1, .3, .6)
    lied(s, lambda f: klang(s, f, BEAT * 1.1, streicher(2200), .05, .2, .006, 4), .22, range(8), hall=.45, links=.1); s.fertig("flucht", -20, 1.8, 3600)
def titel():
    s = Spur(9); flaeche(s, streicher(620), .18, 1, 2.0, 2.2); wind(s, .02, 380)
    lied(s, lambda f: klang(s, f, BEAT * 1.6, chor("u"), .18, .5, .006, 2), .30, range(8), hall=.9)
    for b in (3, 7): s.rein(glocke(s, hz("D3"), 8), b, 6, .22, 0, .9)
    s.fertig("titel", -22, 4.4, 2600)
def abspann():
    s = Spur(10); flaeche(s, harmonium, .11, 1, 1.0, 1.4); flaeche(s, streicher(900), .13, 1, 1.4, 1.8, bass=False)
    for b in range(8):
        for i, k in enumerate([0, 1, 2, 1, 2, 1, 2]): s.rein(zupf(s, hz("F#4") if b == 7 and k == 2 else hz(HARM[b][1][k]), 2.6, .9), b, i, .26, [-.4, .2, .4][k], .4)
    lied(s, lambda f: zupf(s, f, 3, 1.2), .36, range(8), sieben=True, links=.15); lied(s, lambda f: klang(s, f, BEAT * 1.6, chor("u"), .15, .5, .005, 3), .18, range(4, 8), sieben=True, hall=.8)
    s.fertig("abspann", -22, 3.4)
ALLE = [kai, watt, markt, archiv, turm, kampf, boss, flucht, titel, abspann]
if __name__ == "__main__":
    from concurrent.futures import ThreadPoolExecutor
    li = [f for f in ALLE if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with ThreadPoolExecutor(4) as p: [q.result() for q in [p.submit(f) for f in li]]
