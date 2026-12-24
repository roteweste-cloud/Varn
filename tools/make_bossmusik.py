"""Eigene Stuecke fuer die Bosse von Varn: python tools/make_bossmusik.py [Name ...]
Je Stueck zwei gleich lange Spuren, die taktgenau uebereinanderliegen: NAME und NAME_mehr (Steigerung). Dazu der Schlag, mit dem die
Gebietsmusik abreisst. Schneller, tiefer und schiefer als alles andere im Spiel: reibende Halbtoene, Tritonus, harte Trommeln."""
import sys
import numpy as np
from make_musik import SR, LIED, SIEBTE, Spur, hz, huelle, klang, streicher, chor, glocke, filt, pauke, rahmen, wind

def zerr(x, g): return np.tanh(x * g) / np.tanh(g)
def blech(hell): return lambda f, k: k ** -.75 * np.exp(-f / hell) * (1 + .9 * np.exp(-((f - 620) / 260) ** 2))
def stoss(s, f, dauer, hell=900, g=2.2): return zerr(klang(s, f, dauer, blech(hell), .015, dauer * .45, 0, 3, .006), g) * .5
def knurren(s, f, dauer, rau=27):
    """Tiefer Ton, der bebt und kratzt wie ein Atem in einer viel zu grossen Kehle"""
    x = klang(s, f, dauer, blech(520), .12, dauer * .5, .004, 4, .012); t = np.arange(len(x)) / SR
    return zerr(x * (1 + .8 * np.sin(2 * np.pi * rau * t + 2.5 * np.sin(2 * np.pi * .9 * t))), 3.4) * .5
def metall(s, f=410, dauer=1.0, ab=7.0):
    n = int(dauer * SR); t = np.arange(n) / SR; x = sum(a * np.sin(2 * np.pi * f * q * t + q) * np.exp(-t * ab * (.6 + .25 * q)) for q, a in ((1, 1), (1.47, .8), (2.09, .7), (2.56, .5), (3.91, .5), (5.12, .3)))
    return (x * .4 + filt(s.r.standard_normal(n), 2500, 9000) * np.exp(-t * 70) * .8) * huelle(n, .001, .1)
def stempel(s): x = pauke(s, 52, .9, 2.2); m = metall(s, 233, .9, 11) * .55; return zerr(x + m, 1.6)
def ticken(s, hoch): n = 1500; return filt(s.r.standard_normal(n), hoch * .7, hoch * 1.3) * np.exp(-np.arange(n) / 90) * 1.6
def flirren(s, toene, dauer, tempo=13.0):
    """Hohe Streicher, dicht beieinander, zitternd und lauter werdend"""
    x = sum(klang(s, hz(q), dauer, streicher(2600), .1, .12, .008, 3, .007) for q in toene); t = np.arange(len(x)) / SR
    return x * (.55 + .45 * np.sin(2 * np.pi * tempo * t)) * np.linspace(.25, 1, len(x)) ** 1.4
def wirbel(s, takt, von, bis, schritt, f, laut):
    li = np.arange(von, bis - 1e-6, schritt)
    for j, i in enumerate(li): s.rein(pauke(s, f + 2 * j, .45, 1.3), takt, i, laut * (.35 + .65 * (j + 1) / len(li)), .3 * (-1) ** j, .2)

# --- Tier: Schlickfresser, Aktenfresser und alles, was nur frisst. 5/4 bei 144, humpelnd in 3+3+2+2 Achteln
T_BASS = ["D2", "D2", "Eb2", "D2", "D2", "F2", "Eb2", "D2", "D2", "D2", "Eb2", "D2", "Ab2", "G2", "Eb2", "C#2"]; HINK = [(0, 1.0), (1.5, .85), (3, .75), (4, .7)]
def boss_tier():
    s = Spur(21, 144, 5, 16)
    for b, q in enumerate(T_BASS):
        f = hz(q)
        for i, l in HINK: s.rein(stoss(s, f, .42), b, i, .52 * l, -.1, .2); s.rein(pauke(s, 46, 1.0, 1.7), b, i, .74 * l, 0, .2)
        for i in np.arange(0, 5, .5): s.rein(rahmen(s, s.r.uniform(700, 1100), 20), b, i, (.10 if i in (0, 1.5, 3, 4) else .20) * s.r.uniform(.8, 1.1), .4 if int(i * 2) % 2 else -.4, .2)
        if b % 2 == 0: s.rein(knurren(s, f / 2 * (1 if b % 4 else 1.06), s.beat * 8.5, 23 + b), b, .5, .58, .25 * (-1) ** (b // 2), .4)
    for b, q in ((2, "D3"), (2, "Eb3"), (6, "F3"), (6, "Gb3"), (10, "D3"), (10, "Eb3"), (14, "Ab3"), (14, "A3")): s.rein(zerr(klang(s, hz(q), s.beat * 9, blech(1100), 1.8, .25, .002, 3, .006), 1.6), b, 0, .15, .2, .5)
    for b in (3, 7, 11): wirbel(s, b, 3, 5, .5, 58, .5)
    wirbel(s, 15, 1, 5, .25, 52, .55); s.fertig("boss_tier", -18.5, 1.7, 3000)
def boss_tier_mehr():
    s = Spur(22, 144, 5, 16)
    for b, q in enumerate(T_BASS):
        f = hz(q)
        for j in range(20): i = j / 4; s.rein(klang(s, f * 4 * [1, 1, 1.0595, 1, 1.4142][j % 5], .17, streicher(1700), .006, .07, 0, 2, .006), b, i, .30 if i in (0, 1.5, 3, 4) else .17, .35 if j % 2 else -.35, .2)
        for i, l in HINK[:2] if b % 2 else HINK: s.rein(metall(s, 180, .8, 9), b, i, .34 * l, .3, .3)
        for i in (0, 3): s.rein(klang(s, f * 4, .5, chor("a"), .02, .25, .004, 6, .012), b, i, .42, 0, .5); s.rein(klang(s, f * 4 * 1.0595, .5, chor("a"), .02, .25, .004, 5, .012), b, i, .26, .3, .5)
    for b in (2, 6, 10, 14): s.rein(flirren(s, ["D5", "Eb5", "Ab5"] if b < 14 else ["Eb5", "E5", "A5"], s.beat * 9.8), b, 0, .17, -.2, .5)
    s.fertig("boss_tier_mehr", -19.5, 1.8, 3600)

# --- Zoellner: Marsch, 4/4 bei 116. Stempel, Rechenschieber, ein Bass, der Halbton um Halbton sinkt. Die Glocke zaehlt bis sechs, dann stockt alles
Z_BASS = ["D2", "C#2", "C2", "B1", "Bb1", "A1", "Ab1", "A1"]; Z_AK = [["D3", "F3", "A3"], ["C#3", "F3", "A3"], ["C3", "F#3", "A3"], ["B2", "F3", "Ab3"], ["Bb2", "F3", "E4"], ["A2", "E3", "Bb3"], ["Ab2", "D3", "F3"], ["A2", "C#3", "Bb3"]]
def boss_zoellner():
    s = Spur(23, 116, 4, 16)
    for b in range(16):
        q = b % 8; f = hz(Z_BASS[q]); leer = q == 6   # der siebte Takt: nur das Ticken bleibt
        for j in range(16): s.rein(ticken(s, 4200 if j % 4 else 2600), b, j / 4, (.30 if j % 4 == 0 else .15) * (1.5 if leer else 1), .6 if j % 2 else -.6, .1)
        if leer: s.rein(knurren(s, f, s.beat * 4, 19), b, 0, .5, 0, .4); continue
        for i in (0, 2): s.rein(stempel(s), b, i, .80, 0, .28)
        for i in (1, 3, 3.5): s.rein(rahmen(s, 1700, 17, .4), b, i, .42 if i != 3.5 else .26, .1, .25)
        for i in (0, .75, 1.5, 2, 2.75, 3.5): s.rein(stoss(s, f * (2 if i in (.75, 2.75) else 1), .34), b, i, .50, -.15, .2)
        for j, n in enumerate(Z_AK[q]): s.rein(klang(s, hz(n), s.beat * 4.3, chor("o"), .25, .5, .003, 4, .006), b, 0, .26, [-.5, .1, .5][j], .5)
        for k in range(q + 1 if q < 6 else 1): s.rein(glocke(s, hz("D3" if q < 6 else "Ab2"), 3.2, 1.6), b, k * .5, .30, .35, .6)
    s.fertig("boss_zoellner", -18.5, 2.0, 3200)
def boss_zoellner_mehr():
    s = Spur(24, 116, 4, 16); ruf = {0: "D4 . Eb4 D4", 1: "C#4 . D4 A3", 2: "C4 . Eb4 F#4", 3: "F4 . D4 Ab3", 4: "Bb3 . E4 F4", 5: "E4 . Bb4 A4", 7: "C#5 Bb4 G4 E4"}
    for b in range(16):
        q = b % 8; f = hz(Z_BASS[q]) * 4
        if q == 6: s.rein(flirren(s, ["D5", "Eb5", "Ab5", "A5"], s.beat * 4, 16), b, 0, .30, 0, .5); wirbel(s, b, 2, 4, .125, 60, .7); continue
        for j in range(16): s.rein(klang(s, f * [1, 1, 1.189, 1, 1.414, 1, 1.189, 1.0595][j % 8], .15, streicher(1900), .005, .06, 0, 2, .005), b, j / 4, .30 if j % 4 == 0 else .18, .4 if j % 2 else -.4, .2)
        for i, n in enumerate(ruf[q].split()):
            if n != ".": s.rein(zerr(klang(s, hz(n), s.beat * (1.9 if i == 0 else .95), blech(1700), .03, .15, .004, 4, .006), 1.9), b, i, .25, .2, .45)
        for i in (0, 2): s.rein(metall(s, 330 + 40 * (q % 2), 1.0, 6), b, i, .30, -.3, .4)
        for i in (1, 3): wirbel(s, b, i, i + .5, .125, 88, .30)
    s.fertig("boss_zoellner_mehr", -19.5, 1.9, 3700)

# --- Stimmgeberin: das Lied des ganzen Spiels, 7/4 bei 126, in eine schiefe Tonart gekippt. Der fehlende siebte Ton faellt erst in der Steigerung
SCHIEF = {"E": "Eb", "A": "Ab", "G": "Gb", "C#": "C", "F#": "F"}; S_BASS = ["D2", "D2", "Bb1", "Ab1", "D2", "Gb2", "Eb2", "D2"]
def schief(n): return SCHIEF.get(n[:-1], n[:-1]) + n[-1]
def boss_stimme():
    s = Spur(25, 126, 7, 16); wind(s, .02, 900)
    for b in range(16):
        q = b % 8; f = hz(S_BASS[q])
        for i, l in ((0, 1), (2, .7), (3.5, .8), (5, .75), (6, .6)): s.rein(pauke(s, 50, 1.1, 1.8), b, i, .74 * l, 0, .3)
        for j in range(14): s.rein(stoss(s, f * [1, 2, 1, 1.0595 * 2, 1, 2, 1.0595][j % 7], .24, 800), b, j / 2, .40 if j in (0, 4, 7, 10) else .25, -.2, .2)
        for i, n in enumerate(LIED[q].split()):
            g = hz(schief(n)) * (.5 if b < 8 else 1)
            s.rein(klang(s, g, s.beat * 1.15, chor("a"), .05, .2, .010, 6, .014), b, i, .46, -.25, .6); s.rein(klang(s, g * 1.0595, s.beat * 1.1, chor("a"), .08, .2, .010, 3, .014), b, i, .15, .45, .7)
        s.rein(knurren(s, f, s.beat * 7, 31), b, 0, .26, .2, .4)
    s.fertig("boss_stimme", -18.5, 2.4, 3300)
def boss_stimme_mehr():
    s = Spur(26, 126, 7, 16)
    for b in range(16):
        q = b % 8; f = hz(S_BASS[q]) * 4; siebter = hz(schief(SIEBTE[q]))
        for j in range(28): s.rein(klang(s, f * [1, 1.0595, 1, 1.414, 1, 1.189, 1][j % 7], .14, streicher(2100), .005, .06, 0, 2, .005), b, j / 4, .28 if j % 4 == 0 else .16, .45 if j % 2 else -.45, .2)
        # der siebte Ton: Glocke, Halbton daneben, Trommel. Davor zieht alles hinauf
        for g, l in ((siebter / 2, .62), (siebter / 2 * 1.0595, .34), (siebter, .30)): s.rein(glocke(s, g, 5, 1.8), b, 6, l, 0, .7)
        s.rein(stempel(s), b, 6, .85, 0, .4); s.rein(flirren(s, ["D5", "Eb5", "Ab5"] if q % 2 else ["F5", "Gb5", "C6"], s.beat * 3, 17), b, 3, .20, .3, .5)
        noten = LIED[q].split()
        for i, n in enumerate(noten): s.rein(zerr(klang(s, hz(schief(n)), s.beat * 1.0, blech(2000), .03, .12, .005, 4, .008), 1.7), b, i + .5, .15, .35, .5)   # hetzt dem Lied einen halben Schlag hinterher
        if q in (3, 7): wirbel(s, b, 4, 6, .125, 64, .6)
    s.fertig("boss_stimme_mehr", -19.5, 2.4, 3800)

def boss_schlag():
    s = Spur(27, 60, 6, 1); n = int(.5 * SR); riss = filt(s.r.standard_normal(n), 300, 5200) * np.exp(-np.arange(n) / SR * 13)
    s.rein(riss, 0, 0, .9, 0, .5); s.rein(zerr(pauke(s, 38, 2.4, 2.6), 2.0), 0, 0, 1.1, 0, .5)
    for g, l in ((hz("D2"), 1.0), (hz("Eb2"), .7), (hz("Ab2"), .35), (hz("D3"), .4)): s.rein(glocke(s, g, 4.6, 2.0), 0, 0, l, 0, .5)
    s.fertig("boss_schlag", -17, 2.2, 3000, True)
ALLE = [boss_tier, boss_tier_mehr, boss_zoellner, boss_zoellner_mehr, boss_stimme, boss_stimme_mehr, boss_schlag]
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    li = [f for f in ALLE if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with ProcessPoolExecutor(5) as p: [q.result() for q in [p.submit(f) for f in li]]
