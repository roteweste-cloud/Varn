"""Musik der Orte aus der Kampagne, alles selbst berechnet: python tools/make_ortsmusik.py [Name ...]
Gleicher Takt, gleiche Laenge und gleiche Grundtoene wie make_musik.py, damit die Kampfschicht jederzeit darueberpasst. Eigen sind je Ort die Akkorde
ueber den Grundtoenen, die Klangfarben, der Puls und eine eigene Weise. Je weiter der Weg, desto mehr vom Lied steckt darin."""
import sys
import numpy as np
from make_musik import *
from make_musik import HARM
def ak(*z): return [q.split() for q in z]
#            D            D            Bb           C            D            G            A            D
KARR = ak("D3 A3 D4", "D3 G3 A3", "Bb2 F3 Bb3", "C3 G3 C4", "D3 A3 F4", "G2 D3 G3", "A2 E3 A3", "D3 A3 D4")          # leer, gerade, wie Balken
TREIB = ak("D3 A3 F#4", "D3 B3 F#4", "Bb2 F3 D4", "C3 G3 E4", "D3 A3 F#4", "G3 B3 D4", "A2 E3 C#4", "D3 A3 F#4")       # Dur, Tanz auf Planken
SIRR = ak("D3 A3 E4", "D3 F3 C4", "Bb2 F3 A3", "C3 G3 D4", "D3 A3 E4", "G2 D3 A3", "A2 E3 G3", "D3 A3 C4")             # immer eine Sekunde zu viel
UMBRA = ak("D3 F3 A3", "D3 F3 G#3", "Bb2 D3 A3", "C3 Eb3 G3", "D3 F3 A3", "G2 Bb2 F#3", "A2 C#3 F3", "D3 F3 A3")       # eng und tief
SALM = ak("D3 A3 E4", "D3 A3 D4", "Bb2 F3 C4", "C3 G3 G4", "D3 A3 E4", "G2 D3 A3", "A2 E3 B3", "D3 A3 D4")             # offen, ohne Terz
ANSIL = ak("D3 A3 F#4", "D3 F#3 C#4", "Bb2 F3 D4", "C3 G3 B3", "D3 A3 F#4", "G2 D3 B3", "A2 E3 G3", "D3 A3 F#4")       # zu schoen
STADT = [q for _, q in HARM]
def fl(s, akk, teile, laut, hoch=1.0, an=1.2, ab=1.6, takte=range(8), bass=True, stimmen=3, hall=.6):
    for b in takte:
        for j, q in enumerate(akk[b]): s.rein(klang(s, hz(q) * hoch, T7 + 1.4, teile, an, ab, stimmen=stimmen), b, -.4, laut / (1 + .25 * j), [-.5, .1, .5][j], hall)
        if bass: s.rein(klang(s, hz(HARM[b][0]), T7 + 1.0, streicher(260), .8, 1.2, .001, 2, .002), b, -.2, laut * 1.1, 0, .2)
def weise(s, ton, laut, zeilen, hoch=1.0, links=0.0, hall=.6):
    """zeilen: je Takt 'Schlag:Ton Schlag:Ton', leer = Pause"""
    for b, z in enumerate(zeilen):
        for q in z.split(): i, n = q.split(":"); s.rein(ton(hz(n) * hoch), b, float(i), laut * (1.0 if float(i) in (0, 3) else .82) * s.r.uniform(.9, 1.05), links, hall)
def holz(s, f, dauer=.5): n = int(dauer * SR); t = np.arange(n) / SR; return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 14) + .2 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 30)) * np.exp(-t * 9) * huelle(n, .002, .1)
def floete(s, f, dauer): return klang(s, f, dauer, lambda g, k: [0, 1, .28, .10, .04][k] if k < 5 else 0, .10, .22, .010, 2, .002) + filt(s.r.standard_normal(int(dauer * SR)), f * .8, f * 2.4) * huelle(int(dauer * SR), .08, .2) * .035

def karr():   # schwere Schritte, Maennerchor, Schlaege auf Schale
    s = Spur(21); fl(s, KARR, chor("o"), .26, 1, 1.0, 1.4, stimmen=5); fl(s, KARR, streicher(500), .10, .5, 1.4, 1.6, bass=False)
    for b in range(8):
        for i, l in ((0, 1.0), (3, .7), (5, .5)): s.rein(pauke(s, 52, 1.6, .5), b, i, .42 * l, 0, .5)
        for i in (1.5, 4, 6.5): s.rein(holz(s, hz("A3") if b % 2 else hz("D4"), .6), b, i, .13, -.4 if i < 3 else .4, .6)
    weise(s, lambda f: klang(s, f, BEAT * 2.2, chor("a"), .15, .5, .005, 4), .26, ["", "", "0:D4 2:F4 3:G4 5:A4", "0:G4 3:E4", "0:D4 2:A4 3:G4 5:F4", "0:D4 3:Bb3 5:G3", "0:A3 3:C#4 5:E4", "0:D4"], hall=.7); s.fertig("karr", -23, 3.6, 2600)
def treib():   # gezupft, Rahmentrommel, Floete, alles ein wenig schief
    s = Spur(22); fl(s, TREIB, harmonium, .09, 1, .4, .8)
    for b in range(8):
        for i, k in enumerate([0, 1, 2, 1, 0, 2, 1, 2, 1, 0, 2, 1, 2, 1]): s.rein(zupf(s, hz(TREIB[b][k]) * (2 if i % 5 == 2 else 1), 1.5, 1.1), b, i * .5 + s.r.uniform(-.02, .02), .30 if i in (0, 4, 7, 10) else .16, [-.5, .2, .5][k], .3)
        for i in range(14): s.rein(rahmen(s, s.r.uniform(1500, 2300), 30), b, i * .5, .15 if i in (0, 4, 7, 10) else .05, .3 if i % 2 else -.3, .2)
        for i in (0, 3.5): s.rein(pauke(s, 78, .5, .4), b, i, .18, 0, .2)
    weise(s, lambda f: floete(s, f, BEAT * 1.0), .24, ["0:A4 1:D5 2:F#5 3:E5 4:D5 5:A4", "0:B4 1:D5 2:F#5 3:D5 5:B4", "0:Bb4 1:D5 2:F5 3:D5 5:Bb4", "0:C5 1:E5 2:G5 3:E5 5:C5", "0:A5 2:F#5 3:E5 4:D5 5:E5", "0:D5 1:B4 2:G4 3:B4 5:D5", "0:C#5 2:E5 3:C#5 4:B4 5:A4", "0:D5"], links=.2, hall=.4); s.fertig("treib", -23, 2.2, 3400)
def sirr():   # hohe Glaeser in der Nacht, weite Pausen, tiefe Floete
    s = Spur(23); fl(s, SIRR, chor("u"), .22, 1, 2.0, 2.2, stimmen=4); fl(s, SIRR, streicher(1500), .035, 4, 2.4, 2.4, bass=False)
    for b in range(8):
        for i, k in ((0, 2), (1.5, 1), (3.5, 2), (5, 0)): s.rein(glocke(s, hz(SIRR[b][k]) * 4, 3.4, .25), b, i + s.r.uniform(0, .08), .075, s.r.uniform(-.8, .8), 1.0)
        s.rein(zupf(s, hz(SIRR[b][0]), 4, .6), b, 0, .30, -.1, .7)
    weise(s, lambda f: floete(s, f, BEAT * 1.9), .20, ["0:E4 3:F4 5:A4", "", "0:A4 2:G4 3:F4 5:D4", "0:G4 3:D4", "0:E4 3:A4 5:C5", "", "0:B4 2:A4 3:G4 5:E4", "0:D4"], links=-.25, hall=1.0); s.fertig("sirr", -24, 5.4, 2800)
def umbra():   # Grundwehen, ferne Glocken unter Wasser, Atem
    s = Spur(24); fl(s, UMBRA, chor("u"), .30, .5, 2.2, 2.4, stimmen=5); fl(s, UMBRA, streicher(420), .13, .5, 2.4, 2.4, bass=False); wind(s, .05, 170)
    for b in range(8):
        s.rein(pauke(s, 40, 2.4, .15), b, 0, .40, 0, .8); s.rein(pauke(s, 40, 2.0, .1), b, .8, .22, 0, .8)   # wie ein Herz
        for i in s.r.choice(7, 2, replace=False): s.rein(filt(glocke(s, hz(UMBRA[b][int(s.r.integers(3))]) * 2, 5, .1), 90, 900), b, float(i), .20, s.r.uniform(-.8, .8), 1.0)
    weise(s, lambda f: klang(s, f, BEAT * 2.6, chor("o"), .35, .8, .006, 3), .20, ["", "0:D4 3:F4 5:G#4", "", "0:G4 3:Eb4", "", "0:F#4 2:G4 3:D4", "0:C#4 3:F4", "0:D4"], hall=1.0); s.fertig("umbra", -23.5, 6.0, 1500)
def salm():   # Saegende Hoehe, einzelne Steine, kein Trost von unten
    s = Spur(25); fl(s, SALM, streicher(2400), .07, 2, 2.4, 2.4, bass=False, stimmen=4); fl(s, SALM, harmonium, .07, 1, 2.0, 2.2); wind(s, .045, 1500)
    for b in range(8):
        for i, k in ((0, 0), (2, 1), (4.5, 2)): s.rein(holz(s, hz(SALM[b][k]) * 4, .7), b, i, .15, [-.6, .1, .6][k], .9)   # ein Stein, zwei Steine
        if b % 2: s.rein(holz(s, hz(SALM[b][1]) * 4, .7), b, 4.75, .12, .5, .9)
    weise(s, lambda f: zupf(s, f, 3.4, 1.4), .34, ["0:A4 2:D5", "3:E5", "0:C5 2:F5", "3:D5 5:C5", "0:A4 2:D5 3:E5", "0:D5 3:A4", "0:B4 2:E5", ""], links=.1, hall=.9); s.fertig("salm", -24, 4.4, 4200)
def ansil():   # Spieldose. Je Zeile faellt ein Ton mehr aus
    s = Spur(26); fl(s, ANSIL, harmonium, .11, 1, 1.4, 1.8); fl(s, ANSIL, chor("a"), .11, 1, 2.0, 2.2, bass=False, stimmen=4)
    for b in range(8):
        for i, k in enumerate([0, 1, 2, 1, 2, 1]): s.rein(zupf(s, hz(ANSIL[b][k]) * 2, 1.8, .9), b, i, .15, [-.4, .2, .4][k], .5)
        for i, n in enumerate(LIED[b % 4].replace("F4", "F#4").replace("F5", "F#5").split()):
            if i < 6 - b // 2 and not (b % 4 == 2 and "F#" in n): s.rein(glocke(s, hz(n) * 2, 2.4, .5), b, i, .13, .2, .7)
    s.fertig("ansil", -23.5, 3.8, 3600)
def schiff():   # Seemannslied ohne Worte, Knarren im Takt
    s = Spur(27); fl(s, STADT, harmonium, .13, 1, .6, 1.0)
    for b in range(8):
        for i, k in ((0, 0), (1, 1), (2, 2), (3, 0), (4, 1), (5, 2)): s.rein(zupf(s, hz(STADT[b][k]), 2.2, 1.0), b, i, .30 if i in (0, 3) else .16, [-.3, .1, .3][k], .3)
        n = int(.9 * SR); t = np.arange(n) / SR; s.rein(filt(s.r.standard_normal(n), 160, 420) * np.sin(np.pi * t / .9) ** 2 * (.5 + .5 * np.sign(np.sin(2 * np.pi * (24 + 9 * t) * t))), b, 6 if b % 2 else 2.6, .10, .5 if b % 2 else -.5, .3)
    lied(s, lambda f: klang(s, f, BEAT * 1.25, harmonium, .06, .25, .004, 2), .13, range(0, 4), links=-.15, hall=.4); lied(s, lambda f: floete(s, f, BEAT * 1.15), .15, range(4, 8), links=.2, hall=.5); s.fertig("schiff", -23.5, 2.4, 3200)
def stadt():   # Die Oberstadt: gestrichen, gemessen, mit Laeuten in der Ferne
    s = Spur(28); fl(s, STADT, streicher(1000), .17, 1, 1.0, 1.4, stimmen=4)
    for b in range(8):
        for i, k in enumerate([0, 2, 1, 2, 0, 2, 1]): s.rein(zupf(s, hz(STADT[b][k]) * 2, 1.6, .8), b, i, .20 if i in (0, 3) else .12, [-.4, .1, .4][k], .35)
    for b in (1, 5): s.rein(glocke(s, hz("D4"), 6), b, 6, .16, -.5, 1.0)
    lied(s, lambda f: klang(s, f, BEAT * 1.2, streicher(1900), .06, .25, .007, 3), .16, (0, 1, 4, 5, 6), links=.25, hall=.5); s.fertig("stadt", -23.5, 2.8, 3400)
def nacht():   # Die letzte Nacht: das ganze Lied, langsam wachsend, alle Voelker darin
    s = Spur(29); fl(s, STADT, chor("o"), .20, 1, 1.4, 1.8, stimmen=5); fl(s, STADT, streicher(800), .12, .5, 1.2, 1.4, bass=False); wind(s, .03, 380)
    for b in range(8):
        for i, l in ((0, 1.0), (3, .6), (3.5, .45), (5, .5)): s.rein(pauke(s, 50, 1.4, .5), b, i, (.24 + .03 * b) * l, 0, .4)
        s.rein(glocke(s, hz("D3"), 6), b, 6, .10 + .02 * b, 0, .9)
        if b in (2, 3): s.rein(floete(s, hz(STADT[b][2]) * 2, BEAT * 3), b, 3, .12, .4, .7)
        if b in (4, 5): [s.rein(glocke(s, hz(STADT[b][k]) * 4, 3, .25), b, k * 1.5, .07, k - 1, 1.0) for k in range(3)]
    lied(s, lambda f: klang(s, f, BEAT * 1.6, chor("a"), .12, .4, .006, 4), .21, range(0, 8), hall=.8); s.fertig("nacht", -22, 4.2, 3000)
ALLE = [karr, treib, sirr, umbra, salm, ansil, schiff, stadt, nacht]
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    li = [f for f in ALLE if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with ProcessPoolExecutor(4) as p: [q.result() for q in [p.submit(f) for f in li]]
