"""Probe: Ausschnitt des Laternenkais im Abendgold. Hafenplatz mit Lizenzamt, Fachwerkhaeusern, Kaimauer, trockenem Hafen."""
import numpy as np, math
import netz as nz
from netz import V, zu, dreh, rauschen
from baukasten import Bau, Y
PLAN = {}
BELICHTUNG = 1.12
MISCHUNG = [1.2, 0.85, 3.6, 1.8]
WEGE = [[(5.1, 9.4), (4.6, 4.0), (1.2, -1.4), (-2.6, -3.6), (-7.2, -8.0), (-7.3, -13)], [(1.2, -1.4), (6.0, -4.6), (13.2, -4.4)], [(-0.6, -1.6), (-3.2, 1.4), (-8.0, 1.9), (-12, 2.6), (-17, 2.0), (-24, 2.0)]]
def am_weg(x, z, weit=0.95):
    for w in WEGE:
        for (a, b), (c, d) in zip(w[:-1], w[1:]):
            t = min(max(((x - a) * (c - a) + (z - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2), 0), 1)
            if math.hypot(x - a - (c - a) * t, z - b - (d - b) * t) < weit + 0.18 * float(rauschen(x, z, 1.4, 8)): return True
    return False
WEST, OST, NORD, SUED, TIEF = -17.0, 14.0, -10.0, 10.0, -3.2
TREPPE = (3.4, 6.8)

def baue(s, roh):
    nz.saat(11); b = Bau(s)
    b.sonne((0.56, -0.50, -0.66), 10.5, (1.0, 0.70, 0.42), 1.0); b.himmel((0.10, 0.20, 0.50), (0.27, 0.35, 0.60), (0.95, 0.58, 0.40), (-0.7, 0.7), 1.05)
    haeuser(b); kai(b); hafen(b); platz(b); b.fertig()
    PLAN.update(fest=b.feste, orte=b.orte, lampen=b.lampen, licht=b.licht, rauch=b.rauch, wasser=TIEF - 0.24); return [-21.0, -17.0, 21.0, 19.0]

def haeuser(b):
    # Nordzeile
    b.haus(-16.6, -18.5, -8.8, NORD, unten=3.1, oben=(2.75, 2.6), dach=5.0, first="z", putz="putz", loch_s=[(1.5, 1.1, 0.9, 1.15, True), (6.6, 1.1, 0.9, 1.15, True)], tuer_s=(4.0, "tuer_gruen"), fen_s=[[(1.6, 1.0, 1.25, 0.95), (4.2, 1.3, 1.3, 0.9), (6.7, 1.0, 1.25, 0.95)], [(2.4, 0.9, 1.1, 0.9), (6.2, 0.9, 1.1, 0.9)]], fen_o=[[(2.0, 1.0, 1.2, 0.95), (5.5, 1.0, 1.2, 0.95)], [(3.5, 1.0, 1.1, 0.9)]], loch_o=[(4.0, 1.2, 0.8, 1.0, True)], kamin=(1.6, 3.6, 2.3, 3.6), laeden="tuer_gruen")
    b.haus(-5.8, -18.5, 4.6, NORD, unten=3.3, oben=(2.9,), dach=5.2, first="x", putz="putz_ocker", loch_s=[(1.6, 1.15, 1.1, 1.3, True), (8.6, 1.15, 1.1, 1.3, True)], tuer_s=(5.2, "tuer_rot"), fen_s=[[(1.4, 1.2, 1.35, 0.95), (3.9, 1.2, 1.35, 0.95), (6.9, 1.2, 1.35, 0.95), (9.4, 1.0, 1.35, 0.95)]], fen_o=[[(2.4, 1.0, 1.2, 0.95), (6.0, 1.0, 1.2, 0.95)]], loch_o=[(2.4, 1.2, 0.9, 1.1, True)], gauben=[(2.7, 1.1), (7.9, 1.1)], kamin=(5.4, 3.0, 3.2, 3.4), sack=0.22)
    b.haus(6.0, -17.0, 12.4, NORD + 0.4, unten=2.9, oben=(2.6,), dach=4.7, first="z", putz="putz_rosa", art="ziegel", loch_s=[(1.3, 1.0, 0.9, 1.05, True)], tuer_s=(3.6, "blau"), fen_s=[[(1.7, 1.0, 1.2, 0.95), (4.9, 1.0, 1.2, 0.95)]], fen_o=[[(1.7, 0.9, 1.1, 0.95), (4.4, 1.1, 1.2, 0.95)]], loch_o=[(2.0, 1.0, 0.9, 1.0, True), (5.0, 1.0, 0.9, 1.0, True)], kamin=(1.2, 3.6, 2.4, 3.0), laeden="blau")
    # Westzeile
    b.haus(-25.5, -7.6, WEST, 0.6, unten=3.0, oben=(2.7,), dach=4.8, first="x", putz="putz_rosa", art="schiefer", tuer_o=(2.4, "tuer_rot"), loch_o=[(5.6, 1.05, 1.3, 1.25, True)], loch_s=[(6.4, 1.1, 0.9, 1.1, True), (3.0, 1.1, 0.9, 1.1, True)], fen_o=[[(1.8, 1.1, 1.3, 0.9), (4.4, 1.1, 1.3, 0.9), (6.9, 1.0, 1.3, 0.9)]], fen_s=[[(5.8, 1.1, 1.25, 0.95), (2.6, 1.1, 1.25, 0.95)]], kamin=(4.5, 2.6, 3.2, 3.0), laeden="tuer_rot")
    b.haus(-27.5, 3.4, WEST - 1.2, 9.2, unten=2.8, oben=(), dach=4.0, first="x", art="ziegel", tuer_o=(3.0, "tuer_gruen"), loch_s=[(6.5, 1.1, 0.9, 1.0, True)])
    # Dahinter
    b.haus(-9.0, -31.0, 1.0, -22.5, y=1.0, unten=3.5, oben=(2.8, 2.6), dach=5.5, first="z", putz="putz"); b.haus(4.0, -30.0, 13.0, -20.5, unten=4.5, oben=(2.7,), dach=5.0, first="x", putz="putz_ocker", loch_s=[(3.0, 0.0, 2.6, 3.2, True)], fen_s=[[(2.0, 1.0, 1.2, 0.9), (6.0, 1.0, 1.2, 0.9)]]); b.haus(-24.0, -20.0, -18.0, -11.0, unten=3.2, oben=(2.7,), dach=4.6, first="z", putz="putz_ocker", art="ziegel", fen_s=[[(3.0, 1.1, 1.2, 0.9)]]); b.haus(-34.0, -20.0, -26.0, -10.5, unten=3.2, oben=(2.7,), dach=4.6, first="x", putz="putz")
    # Durchgang zwischen Haus 1 und Amt: Bogen, darueber Fachwerkstube
    b.mauer((-8.8, 0, NORD - 1.6), (1, 0, 0), (0, 0, 1), 3.0, 3.4, [(1.5, 0.0, 1.9, 2.9, True)], dick=1.2); b.fachwand((-8.7, 3.4, NORD - 1.5), (1, 0, 0), (0, 0, 1), 2.9, 2.3, [(1.45, 1.0, 1.1, 0.8)], "putz", an=1.0); b.satteldach(V(-7.3, 5.7, NORD - 3.6), (0, 0, 1), (1, 0, 0), 4.2, 3.0, 1.9, 0.1, 0.4, sack=0.0); b.n("dunkel").kasten((-7.3, 1.6, NORD - 4.4), (2.8, 3.2, 0.1)); b.laterne((-7.3, 2.15, NORD - 0.9), kraft=50); b.n("eisen").zug([(-7.3, 2.5, NORD - 0.9), (-7.3, 2.95, NORD - 1.4)], 0.012, ecken=5)
    b.ranke((-16.6, 0, NORD + 0.02), (1, 0, 0), (0, 0, 1), 2.4, 7.4, 2600); b.ranke((12.42, 0, NORD + 0.4), (0, 0, -1), (1, 0, 0), 3.0, 5.0, 1500)
    for m, g in (((-12.7, 3, -14.2), (7.9, 6, 8.6)), ((-0.6, 3, -14.2), (10.5, 6, 8.6)), ((9.2, 3, -13.3), (6.5, 6, 7.5)), ((-7.3, 3, -14.0), (3.2, 6, 5.0)), ((-21.2, 3, -3.5), (8.6, 6, 8.4)), ((-23.0, 3, 6.3), (9.5, 6, 6.0)), ((-22, 3, -14), (11, 6, 9))): b.fest(m, g)

def kai(b):
    gross = dict(art="kai", reihe=(0.32, 0.50), lang=(0.45, 1.15), vor=0.05, dick=0.5)
    b.mauer((-31, TIEF - 0.7, SUED), (1, 0, 0), (0, 0, 1), 31 + OST, -TIEF + 0.52, **gross); b.mauer((OST, TIEF - 0.7, SUED), (0, 0, -1), (1, 0, 0), 42, -TIEF + 0.52, **gross)
    b.kaikante((-31, 0, SUED), (TREPPE[0] - 0.4, 0, SUED), (0, 0, 1)); b.kaikante((TREPPE[1] + 0.4, 0, SUED), (OST, 0, SUED), (0, 0, 1)); b.kaikante((OST, 0, SUED - 0.9), (OST, 0, -32), (1, 0, 0))
    # Ebbtreppe
    x0, x1 = TREPPE; m = (x0 + x1) / 2; l = 5.6; b.treppe((m, 0.02, SUED - 0.55), (m, TIEF + 0.05, SUED + l), x1 - x0, 16)
    for x, n in ((x1, 1), (x0, -1)):
        for i in range(6): z = SUED + (i + 0.5) * l / 6; h = -TIEF * (1 - (i + 0.2) / 6) + 0.95; b.mauer((x + 0.45 * (n > 0), TIEF - 0.5, z + l / 12 + 0.01), (0, 0, -1), (1, 0, 0), l / 6 + 0.02, h + 0.5 - 0.15, dick=0.45, ecken=False, art="kai", reihe=(0.26, 0.42), lang=(0.3, 0.6)); b.n("platten").kasten((x + 0.225, TIEF + h - 0.08, z), (0.62, 0.2, l / 6 - 0.02), None, 0.04, 0.012)
        b.mauer((x + (0 if n > 0 else 0) - 0.0, TIEF - 0.5, SUED + l), (1, 0, 0), (0, 0, 1), 0.45, 1.5, dick=0.4, art="kai", reihe=(0.26, 0.42), lang=(0.3, 0.6)); p = V(x + 0.22, 0, SUED - 0.35); b.mauer(p + V(-0.42, -0.3, 0.42), (1, 0, 0), (0, 0, 1), 0.84, 2.1, dick=0.4, reihe=(0.24, 0.36), art="kai"); b.mauer(p + V(0.42, -0.3, 0.42), (0, 0, -1), (1, 0, 0), 0.84, 2.1, dick=0.4, reihe=(0.24, 0.36), art="kai"); b.n("platten").kasten(p + Y * 1.86, (1.08, 0.18, 1.08), None, 0.05, 0.01); b.laterne(p + Y * 2.32, 0.6, 0.17, 95); b.fest(p + Y, (0.95, 3, 0.95))
    # Kailaterne auf dem Eckpfeiler
    p = V(OST - 1.3, 0, SUED - 1.3); b.orte["laterne"] = [float(p[0]), 0.0, float(p[2])]; h = 0.0
    for g, hh in ((2.2, 0.55), (1.6, 2.3)):
        for u, n in (((1, 0, 0), (0, 0, 1)), ((0, 0, -1), (1, 0, 0)), ((-1, 0, 0), (0, 0, -1)), ((0, 0, 1), (-1, 0, 0))): b.mauer(p + V(0, h - 0.1, 0) + np.array(n) * g / 2 - np.array(u) * g / 2, u, n, g, hh + 0.1, art="kai", reihe=(0.26, 0.40), lang=(0.3, 0.7), dick=0.4)
        b.n("platten").kasten(p + Y * (h + hh + 0.06), (g + 0.24, 0.18, g + 0.24), None, 0.05, 0.01); h += hh + 0.12
    e = b.n("eisen"); e.drehform(p + Y * h, [(0.55, 0), (0.5, 0.08), (0.22, 0.16), (0.16, 0.34), (0.3, 0.44), (0.62, 0.5), (0.62, 0.56), (0.5, 0.58)], None, 8); h += 0.58
    for i in range(8): a = (i + 0.5) * math.pi / 4; d = V(math.cos(a), 0, math.sin(a)); e.zug([p + Y * h + d * 0.50, p + Y * (h + 1.25) + d * 0.64], 0.030, ecken=6)
    e.drehform(p + Y * (h + 1.25), [(0.78, 0), (0.76, 0.08), (0.52, 0.34), (0.26, 0.5), (0.18, 0.72), (0.09, 0.76), (0.07, 0.95), (0.13, 1.02), (0.07, 1.12), (0.004, 1.32)], None, 8); b.n("flamme", "schalt").drehform(p + Y * h, [(0.001, 0.12), (0.17, 0.25), (0.20, 0.5), (0.11, 0.8), (0.001, 1.0)], None, 12); b.lampe(p + Y * (h + 0.55), 1500, (1.0, 0.62, 0.28), "schalt", 0.2); b.fest(p + Y, (2.3, 3, 2.3))
    # Boden unter den Fuessen, Kanten
    b.feste += [[-4.0, -0.5, 0, 36, 1.0, 20, 0, 0], [-23, -0.5, 2.0, 12, 1.0, 3, 0, 0]]
    b.fest((-13.8, 1, SUED - 0.15), (2 * (TREPPE[0] - 0.2 + 13.8), 4, 0.4)); b.fest(((TREPPE[1] + OST) / 2 + 0.2, 1, SUED - 0.15), (OST - TREPPE[1], 4, 0.4)); b.fest((OST - 0.15, 1, -5), (0.4, 4, 30)); b.fest((m, 1, SUED + 0.2), (4, 4, 0.3)); b.orte["treppe"] = [m, 0.0, SUED - 1.6]
    for x in (-15.5, -10.5, -1.6, 9.2): poller(b, V(x, 0, SUED - 0.55))
    for z in (4.0, -2.2, -8.5): poller(b, V(OST - 0.55, 0, z))

def poller(b, p): b.n("eisen").drehform(p, [(0.24, 0), (0.17, 0.06), (0.14, 0.32), (0.21, 0.42), (0.22, 0.50), (0.12, 0.56), (0.001, 0.57)], None, 14); b.ring(p + Y * 0.22, 0.17, 0.024, 4); b.fest(p + Y * 0.4, (0.5, 1.2, 0.5))

def grund(x, z):
    r = np.minimum(np.abs(z - 21 - 3.2 * np.sin(x * 0.17)), np.abs(x - 24.5 - 2.5 * np.sin(z * 0.21))); h = TIEF + 0.34 * rauschen(x, z, 5.5, 2, 5) + 0.10 * rauschen(x, z, 1.1, 5, 4); return h - 0.75 * np.exp(-(r / 1.7) ** 2)

def hafen(b):
    gx, gz = np.arange(-36, 48, 0.16), np.arange(-34, 46, 0.16); X, Z = np.meshgrid(gx, gz, indexing="ij"); H = grund(X, Z); innen = (X < OST - 0.9) & (Z < SUED - 0.9); H = np.where(innen, TIEF - 1.5, H); b.n("schlick").gitter(np.stack([X, H, Z], -1)[:, ::-1][:, ::-1].transpose(1, 0, 2)); b.n("pfuetze").gitter([[V(x, TIEF - 0.24, z) for x in (-40, 50)] for z in (SUED - 0.5, 50)]); b.n("pfuetze").gitter([[V(x, TIEF - 0.24, z) for x in (OST - 0.5, 50)] for z in (-40, SUED - 0.5)])
    b.boot((-7.5, TIEF - 0.12, 16.2), 18, 8.6, 2.9, 1.35, neig=13, mast=7.6, rand="blau"); b.boot((-15.0, TIEF - 0.08, 14.2), -24, 5.0, 1.8, 0.8, neig=-14, rand="tuer_rot"); b.boot((11.2, TIEF - 0.05, 14.6), 152, 4.6, 1.7, 0.75, neig=16, rand="tuer_gruen"); b.boot((18.0, TIEF - 0.1, 3.0), 78, 7.4, 2.5, 1.15, neig=-12, mast=6.6, rand="tuer_rot"); b.boot((17.4, TIEF, -6.5), 100, 4.4, 1.6, 0.75, neig=10, rand="blau")
    for a, e in (((-1.6, 0.25, SUED - 0.5), (-4.2, TIEF + 1.5, 15.2)), ((-10.5, 0.25, SUED - 0.5), (-11.0, TIEF + 1.5, 14.8)), ((OST - 0.5, 0.25, 4.0), (17.6, TIEF + 1.4, 6.0)), ((OST - 0.5, 0.25, -2.2), (17.7, TIEF + 1.3, -0.5)), ((-15.5, 0.25, SUED - 0.5), (-16.8, TIEF + 0.9, 13.6))): b.n("tau").tau(a, e, 0.022, 0.45)
    for x in np.arange(-19, OST - 0.5, 2.9):
        if not TREPPE[0] - 1 < x < TREPPE[1] + 1.2: b.pfahl((x, TIEF - 0.4, SUED + 0.33), zu(3.9, 4.6), 0.15)
    for z in np.arange(SUED - 1.5, -14, -3.1): b.pfahl((OST + 0.33, TIEF - 0.4, z), zu(3.9, 4.6), 0.15)
    for i in range(120):
        x, z = (zu(-22, 16), SUED + abs(nz.Z.normal(0, 3.2)) + 0.7) if i % 2 else (OST + abs(nz.Z.normal(0, 3.0)) + 0.7, zu(-14, 14)); r = min(abs(nz.Z.normal(0, 0.28)) + 0.09, 0.9)
        if not (TREPPE[0] - 0.8 < x < TREPPE[1] + 1.2 and z < 16.6): b.fels((x, float(grund(x, z)) - r * 0.15, z), r, zu(0.45, 0.8))
    for p, a in (((-3.4, 13.2), 30), ((9.4, 17.6), -20), ((20.5, 8.0), 60)): q = V(p[0], float(grund(*p)) + 0.04, p[1]); d = dreh(a) @ V(1, 0, 0); b.n("nassholz").balken(q - d * 1.6, q + d * 1.6, 0.22, 0.2)
    q = V(-12.5, float(grund(-12.5, 18.6)), 18.6); [b.n("eisen").zug(w, r, ecken=8) for w, r in (([q + V(0, 0.1, 0), q + V(0.5, 0.9, 0.1), q + V(0.9, 1.55, 0.2)], 0.06), ([q + V(-0.6, 0.45, 0.35), q + V(-0.25, 0.08, 0.15), q, q + V(0.2, 0.06, -0.35), q + V(0.35, 0.40, -0.75)], 0.06))]

def platz(b):
    raus = lambda x, z: ((x < WEST - 0.1 and not 0.5 < z < 3.5) or (z < NORD + 0.1 and not -8.7 < x < -5.9 and x < 12.5) or (TREPPE[0] < x < TREPPE[1] and z > SUED - 0.95))
    pf = (WEST - 14, NORD - 12.0, OST - 0.75, SUED - 0.75); gross = b.pflaster(*pf, 0.56, lambda x, z: raus(x, z) or not am_weg(x, z, 0.85), stoff="platten", hoch=0.075, fuge=False); b.pflaster(*pf, 0.255, raus, besetzt=gross); b.n("pfuetze").gitter([[V(x, -0.055, z) for x in (WEST - 7, OST - 0.8)] for z in (NORD, SUED - 0.8)])
    gx, gz = np.meshgrid(np.arange(-45, OST - 0.6, 0.5), np.arange(-45, SUED - 0.6, 0.5), indexing="ij"); b.n("erde").gitter(np.stack([gx, -0.10 + 0.05 * rauschen(gx, gz, 2.0, 4) - 0.12 * ((gx > WEST) & (gz > NORD)), gz], -1).transpose(1, 0, 2))
    b.baum((-13.4, 0, 0.4), 6.2, 2.3); b.fest((-13.4, 1, 0.4), (0.9, 3, 0.9)); b.baum((-20.5, 0, -9.2), 7.0, 2.4, 7000); b.waesche((WEST + 0.5, 5.3, -6.5), (-16.4, 6.0, NORD + 0.8), 0.3)
    for w in range(5): q = w * 1.2566 + 0.4; d = V(math.cos(q), 0, math.sin(q)); o = V(-d[2], 0, d[0]); m = V(-13.4, 0, 0.4) + d * 1.05; b.n("grauholz").balken(m - o * 0.66 + Y * 0.46, m + o * 0.66 + Y * 0.46, 0.36, 0.06); [b.n("grauholz").balken(m + o * k, m + o * k + Y * 0.44, 0.3, 0.08) for k in (-0.5, 0.5)]
    b.fest((-13.4, 0.5, 0.4), (2.5, 1, 2.5))
    # Lizenzamt unter der petrolfarbenen Plane
    a = V(-0.9, 0, -5.6); b.orte["amt"] = a.tolist(); b.tisch(a, 2.6, 1.0); b.tisch(a + V(-3.0, 0, 0.5), 1.7, 0.8, yaw=14); b.fest(a + Y * 0.5, (2.7, 1.2, 1.1)); b.fest(a + V(-3.0, 0.5, 0.5), (1.8, 1.2, 1.0), 14); ek = [(-4.6, 3.45, -9.5), (2.4, 3.55, -9.5), (2.5, 2.95, -7.5), (-4.7, 2.85, -7.4)]
    b.plane(ek, "petrol", 0.20); [b.pfahl((x, 0, z), h + 0.35, 0.065, "grauholz") for x, h, z in ek]; [b.n("tau").tau((x, h, z), (x + d, 0.02, z + 1.3), 0.012, 0.03) for (x, h, z), d in zip(ek[2:], (0.7, -0.7))]; [b.fest((x, 1, z), (0.3, 2, 0.3)) for x, h, z in ek]
    for x in (-4.9, 3.7): b.banner((x, 6.1, NORD + 0.75), (1, 0, 0), 1.0, 2.7, "petrol")
    R = dreh(8); p = a + Y * 0.86
    for x, z, w in ((-0.9, 0.1, 10), (0.2, 0.22, -8), (0.75, -0.2, 20)): b.n("papier").kaesten([p + V(x, 0.0, z)], [[0.42, 0.012, 0.30]], dreh(w), 0.002)
    for i in range(6): b.n(("tuer_rot", "blau", "holz")[i % 3]).kaesten([p + V(-0.35, 0.03 + i * 0.055, -0.22)], [[0.34, 0.05, 0.25]], dreh(zu(-20, 20)), 0.008)
    b.n("papier").drehform(p + V(1.05, -0.02, 0.12), [(0.028, 0), (0.028, 0.16), (0.001, 0.16)], None, 10); b.n("flamme").drehform(p + V(1.05, 0.15, 0.12), [(0.001, 0), (0.018, 0.02), (0.001, 0.07)], None, 8); b.lampe(p + V(1.05, 0.35, 0.12), 16); b.laterne((-0.2, 2.25, -7.6), kraft=60); b.n("tau").zug([(-0.2, 2.55, -7.6), (-0.2, 2.85, -7.6)], 0.01, ecken=4); b.kiste(a + V(-1.9, 0, -1.2), 0.9, 0.75, 0.6, 5); b.kiste(a + V(2.0, 0, -0.9), 0.7, 0.6, 0.6, -20); b.fest(a + V(-1.9, 0.5, -1.2), (0.9, 1, 0.7))
    # Fischstand im Osten, gestreifte Plane
    c = V(9.6, 0, -6.1); b.tisch(c, 2.8, 1.0); b.fest(c + Y * 0.5, (2.9, 1.2, 1.1)); ek = [(7.9, 3.0, -9.1), (11.4, 3.1, -9.1), (11.5, 2.55, -7.2), (7.8, 2.5, -7.2)]; b.plane(ek, "streifen", 0.16); [b.pfahl((x, 0, z), h + 0.2, 0.055, "holz", False) for x, h, z in ek]; [b.fest((x, 1, z), (0.3, 2, 0.3)) for x, h, z in ek]
    for x in (-0.95, 0.0): b.korb(c + V(x, 0.84, 0.05), 0.33, 0.18, "fisch")
    for i in range(9): b.fisch(c + V(0.55 + (i % 5) * 0.16, 0.89, -0.25 + 0.5 * (i // 5)), 80 + zu(-12, 12), 0.34)
    b.korb((7.2, 0, -5.6), 0.36, 0.34, "apfel"); b.korb((7.9, 0, -4.9), 0.32, 0.3, "apfel"); b.sack((12.0, 0, -5.6), 0.30); b.sack((12.4, 0, -6.2), 0.27); b.laterne((9.6, 2.1, -7.3), kraft=50)
    # Kran
    k = V(-4.6, 0, 7.6); b.orte["kran"] = k.tolist(); h = b.n("grauholz"); b.pfahl(k, 4.6, 0.19, "grauholz"); h.balken(k + V(0, 3.9, -1.7), k + V(0, 4.9, 4.1), 0.2, 0.24); h.balken(k + V(0, 2.2, 0.1), k + V(0, 4.35, 2.1), 0.15, 0.15); [h.balken(k + V(math.cos(q) * 1.2, 0, math.sin(q) * 1.2), k + Y * 1.5, 0.15, 0.15) for q in (0.8, 2.4, 3.9, 5.5)]; b.n("holz").drehform(k + V(0, 4.75, 4.0), [(0.03, -0.05), (0.17, -0.05), (0.13, 0), (0.17, 0.05), (0.03, 0.05)], dreh(0, 0, 90), 14); b.n("tau").zug([k + V(0, 4.6, 4.05), k + V(0, 0.9, 4.05)], 0.02, ecken=6); b.fest(k + Y, (0.9, 3, 0.9)); b.sack(k + V(0, -0.35, 4.05), 0.42); b.n("tau").zug([k + V(0, 0.9, 4.05), k + V(0.2, 0.4, 4.1)], 0.018, ecken=5)
    # Wagen
    w = V(-12.2, 0, -5.6); q = dreh(24); A = lambda *x: w + q @ V(*x); hz = b.n("holz")
    for i in range(6): hz.balken(A(-1.3, 0.85, (i - 2.5) * 0.23), A(1.3, 0.85, (i - 2.5) * 0.23), 0.21, 0.05)
    for z in (-1, 1): hz.balken(A(-1.3, 1.1, z * 0.7), A(1.35, 1.15, z * 0.72), 0.05, 0.38); hz.balken(A(1.2, 0.72, z * 0.35), A(3.0, 0.25, z * 0.30), 0.09, 0.09); m = A(-0.2, 0.6, z * 0.88); t = np.linspace(0, 2 * np.pi, 25); hz.zug([m + q @ V(math.cos(o) * 0.58, math.sin(o) * 0.58, 0) for o in t], 0.05, 0.05, q @ V(0, 0, 1), 4); b.n("eisen").zug([m + q @ V(math.cos(o) * 0.63, math.sin(o) * 0.63, 0) for o in t], 0.03, 0.012, q @ V(0, 0, 1), 4); [hz.balken(m, m + q @ V(math.cos(o) * 0.56, math.sin(o) * 0.56, 0), 0.05, 0.05, q @ V(0, 0, 1)) for o in np.arange(10) * math.pi / 5]
    b.fass(A(-0.7, 0.88, 0.1), 0.28, 0.75); b.fass(A(0.05, 0.88, -0.2), 0.28, 0.75, 40); b.sack(A(0.75, 0.88, 0.1), 0.3); b.fest(w + Y * 0.6, (2.9, 1.4, 1.9), 24)
    # Faesser, Kisten, Netze
    for x, z, y in ((-15.9, -8.6, 0), (-15.2, -9.0, 30), (-15.4, -8.1, 60), (5.3, -8.9, 0), (4.7, -9.3, 20), (12.9, -3.0, 0), (12.6, -3.8, 50), (-16.2, 5.4, 0)): b.fass((x, 0, z), 0.31, 0.88, y); b.fest((x, 0.5, z), (0.65, 1, 0.65))
    b.fass((-15.5, 0, 6.1), 0.31, 0.88, 70, True); b.fest((-15.5, 0.5, 6.1), (0.9, 1, 0.8))
    for x, z, y, g in ((1.0, 5.6, 14, 0.95), (2.1, 6.3, 48, 0.8), (0.3, 6.6, -8, 0.75), (-9.0, 6.9, 20, 0.9), (-8.0, 7.6, -12, 0.75), (12.2, 0.6, 5, 0.85), (12.4, 1.7, 30, 0.7), (-15.8, -1.0, 80, 0.8)): b.kiste((x, 0, z), g, g * 0.82, g * 0.85, y); b.fest((x, 0.5, z), (g, 1, g), y)
    b.kiste((1.2, 0.78, 5.7), 0.62, 0.5, 0.55, 40); b.sack((-7.2, 0, 6.9), 0.30); b.sack((1.7, 0, 5.1), 0.27); b.taurolle((-2.9, 0, 6.3)); b.taurolle((8.4, 0, 8.3), 0.33); b.taurolle((12.8, 0, 3.4), 0.3); b.taurolle((-13.1, 0, 8.0), 0.3)
    for x in (-13.6, -10.0): b.pfahl((x, 0, 4.6), 2.1, 0.07, "grauholz"); b.fest((x, 1, 4.6), (0.3, 2, 0.3))
    b.n("grauholz").balken((-13.8, 1.95, 4.6), (-9.8, 1.95, 4.6), 0.09, 0.09); b.netzbahn((-13.5, 1.95, 4.66), (-10.1, 1.95, 4.66), 1.5); b.fest((-11.8, 1, 4.6), (3.6, 2, 0.4))
    b.n("grauholz").balken((-16.6, 0.45, -5.2), (-16.6, 0.45, -3.4), 0.42, 0.07); [b.n("grauholz").balken((-16.6, 0, z), (-16.6, 0.45, z), 0.35, 0.08) for z in (-5.0, -3.6)]
    # Laternen und Ketten
    L = [(-9.0, 1.2, 135), (4.2, 0.6, 200), (-1.4, 8.6, 160), (12.6, -1.4, 250)]
    for x, z, y in L: b.laternenpfahl((x, 0, z), y); b.fest((x, 1, z), (0.5, 3, 0.5))
    b.kette((-16.4, 5.2, -2.6), (-9.0, 3.2, 1.2), 7, 0.55); b.kette((-9.0, 3.2, 1.2), (4.2, 3.2, 0.6), 11, 0.8); b.kette((4.2, 3.2, 0.6), (12.6, 3.2, -1.4), 8, 0.6); b.kette((-9.0, 3.2, 1.2), (-3.0, 5.6, -9.1), 8, 0.7); b.kette((4.2, 3.2, 0.6), (8.4, 5.0, -8.9), 8, 0.6); b.kette((-9.0, 3.2, 1.2), (-1.4, 3.2, 8.6), 8, 0.6)
    # Brunnen als Mitte des Platzes, Reusen und Ballen am Kai, Wagen mit Heu
    b.brunnen((-5.4, 0, -1.6)); b.orte["brunnen"] = [-5.4, 0.0, -1.6]
    for x, z, y in ((-13.6, 7.2, 20), (-14.4, 7.9, -15), (-14.0, 8.6, 5), (6.9, 8.4, 70), (12.7, 5.2, 85), (12.2, 5.9, 60)): b.reuse((x, 0.02, z), 0.95, 0.24, y)
    b.reuse((-13.9, 0.44, 7.7), 0.9, 0.23, 8); b.fest((-14.0, 0.5, 7.9), (1.6, 1.0, 1.9))
    for x, z, y in ((10.9, 3.4, 10), (11.6, 4.1, -35)): b.kiste((x, 0, z), 0.95, 0.5, 0.7, y); b.fest((x, 0.5, z), (0.9, 1, 0.8), y); [b.fisch((x - 0.3 + 0.1 * i, 0.52, z + zu(-0.1, 0.1)), 80 + zu(-20, 20), 0.36) for i in range(7)]
    b.netzbahn((-9.6, 0.55, 8.9), (-7.4, 0.62, 9.0), 0.5, 22, 8)
    for i in range(9): b.n(("sack", "segel")[i % 2]).kaesten([V(6.2 + (i % 3) * 0.62, 0.17 + 0.32 * (i // 3 % 2), -8.3 + zu(-0.1, 0.1) + 0.5 * (i // 6))], [[0.56, 0.30, 0.42]], dreh(zu(-9, 9)), 0.06)
    b.fest((6.8, 0.5, -8.1), (2.0, 1.0, 1.0))
    # Rinne vom Brunnen zum Kai
    for i in range(26): t = i / 26; q = V(-5.4 + 0.5 * math.sin(t * 5), 0.012, 0.8 + t * 8.0); b.n("kai").kaesten([q + V(-0.24, 0.0, 0), q + V(0.24, 0.0, 0)], [[0.16, 0.10, 0.29]] * 2, dreh(zu(-5, 5)), 0.03)
    # Wirtshausschild
    b.n("eisen").zug([(-9.6, 4.6, NORD + 0.7), (-9.6, 4.7, NORD + 1.9)], 0.022, ecken=6); b.n("holz").kasten((-9.6, 4.05, NORD + 1.35), (0.07, 0.75, 1.0), None, 0.03); b.n("messing").drehform((-9.55, 4.05, NORD + 1.35), [(0.001, 0), (0.24, 0), (0.24, 0.03), (0.001, 0.03)], dreh(0, 0, -90), 16)
    for i in range(420):
        x, z = zu(WEST, OST - 1), zu(NORD, SUED - 1); w = min(x - WEST, z - NORD, SUED - 0.8 - z)
        if w < 0.35 or zu(0, 1) < 0.06: b.gras((x, 0.0, z), 7, 0.11)
