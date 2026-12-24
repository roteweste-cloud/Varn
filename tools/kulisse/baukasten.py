"""Bauteile der Kulissen: Haeuser, Mauern, Pflaster, Schiffe, Hafenkram. Jede Funktion nimmt Spielkoordinaten und legt Teile in die Netze eines Bau."""
import bpy, math
import numpy as np
import stoffe as st
import netz as nz
from netz import Netz, V, einheit, dreh, achsen, zu, rauschen
Y = V(0, 1, 0)

class Bau:
    def __init__(s, s_):
        s.s = s_; s.netze = {}; s.lampen = []; s.feste = []; s.orte = {}   # feste = Kollision [Mitte, Masse, yaw, Neigung], orte = benannte Plaetze fuers Spiel
        s.stoffe = {
            "bruch": lambda: st.stein("bruch", [(0.17, 0.155, 0.135), (0.27, 0.24, 0.195), (0.21, 0.205, 0.20), (0.33, 0.28, 0.21), (0.24, 0.20, 0.16)], 0.25),
            "kai": lambda: st.stein("kai", [(0.13, 0.13, 0.125), (0.22, 0.205, 0.18), (0.17, 0.175, 0.18), (0.27, 0.235, 0.185)], 0.45, 0.4, None, -1.6),
            "platten": lambda: st.stein("platten", [(0.20, 0.195, 0.185), (0.275, 0.255, 0.225), (0.23, 0.235, 0.24), (0.31, 0.275, 0.225)], 0.30, 0.6, boden=True),
            "pflaster": lambda: st.stein("pflaster", [(0.088, 0.092, 0.100), (0.150, 0.146, 0.142), (0.105, 0.112, 0.124), (0.195, 0.175, 0.148), (0.125, 0.108, 0.098), (0.115, 0.120, 0.118)], 0.42, 0.9, boden=True),
            "moertel": lambda: st.stein("moertel", [(0.10, 0.085, 0.066), (0.13, 0.11, 0.085)], 0.5),
            "fuge": lambda: st.stein("fuge", [(0.055, 0.046, 0.036), (0.075, 0.062, 0.046)], 0.75, 0.9),
            "fachwerk": lambda: st.holz("fachwerk", [(0.105, 0.060, 0.034), (0.070, 0.042, 0.027), (0.140, 0.082, 0.047)], 0.0, 0.25),
            "holz": lambda: st.holz("holz", [(0.23, 0.150, 0.085), (0.175, 0.115, 0.070), (0.29, 0.195, 0.115)], 0.0, 0.45),
            "grauholz": lambda: st.holz("grauholz", [(0.20, 0.165, 0.125), (0.15, 0.125, 0.10), (0.26, 0.215, 0.16)], 0.15, 0.7),
            "nassholz": lambda: st.holz("nassholz", [(0.085, 0.062, 0.043), (0.060, 0.045, 0.034), (0.11, 0.08, 0.055)], 0.45, 0.2, 0.4),
            "tuer_gruen": lambda: st.holz("tuer_gruen", [(0.17, 0.115, 0.07)], 0, 0.3, 0.65, ((0.045, 0.125, 0.105), 0.9)),
            "tuer_rot": lambda: st.holz("tuer_rot", [(0.17, 0.115, 0.07)], 0, 0.3, 0.65, ((0.24, 0.050, 0.030), 0.9)),
            "blau": lambda: st.holz("blau", [(0.17, 0.115, 0.07)], 0, 0.3, 0.6, ((0.045, 0.125, 0.170), 0.92)),
            "rumpf": lambda: st.holz("rumpf", [(0.165, 0.098, 0.052), (0.13, 0.08, 0.045), (0.20, 0.12, 0.062)], 0.12, 0.35, 0.55),
            "putz": lambda: st.putz("putz", [(0.47, 0.385, 0.265), (0.60, 0.51, 0.365)]), "putz_ocker": lambda: st.putz("putz_ocker", [(0.45, 0.295, 0.135), (0.57, 0.40, 0.20)]), "putz_rosa": lambda: st.putz("putz_rosa", [(0.43, 0.245, 0.17), (0.54, 0.34, 0.245)]),
            "schiefer": lambda: st.schiefer("schiefer", [(0.070, 0.090, 0.100), (0.115, 0.135, 0.135), (0.090, 0.090, 0.110), (0.135, 0.145, 0.130), (0.105, 0.085, 0.085)]),
            "ziegel": lambda: st.schiefer("ziegel", [(0.26, 0.085, 0.042), (0.33, 0.125, 0.060), (0.21, 0.080, 0.050), (0.36, 0.17, 0.085)], 0.5),
            "dunkel": lambda: st.einfach("dunkel", (0.012, 0.010, 0.010), 0.9), "eisen": lambda: st.metall("eisen"), "messing": lambda: st.metall("messing", (0.42, 0.27, 0.10), 0.25),
            "tau": lambda: st.einfach("tau", (0.30, 0.225, 0.125), 0.95), "netz": lambda: st.einfach("netz", (0.15, 0.125, 0.085), 0.95), "schlick": lambda: st.schlick("schlick"), "pfuetze": lambda: st.wasser("pfuetze", wellen=0.12),
            "petrol": lambda: st.stoffbahn("petrol", (0.025, 0.170, 0.165)), "rot": lambda: st.stoffbahn("rot", (0.30, 0.055, 0.035)), "segel": lambda: st.stoffbahn("segel", (0.50, 0.41, 0.28)), "streifen": lambda: st.stoffbahn("streifen", (0.44, 0.35, 0.23), (0.30, 0.070, 0.045)), "sack": lambda: st.stoffbahn("sack", (0.33, 0.245, 0.14)),
            "fenster": lambda: st.leucht("fenster", (1.0, 0.50, 0.17), 9.0), "fenster_aus": lambda: st.einfach("fenster_aus", (0.035, 0.050, 0.060), 0.12), "flamme": lambda: st.leucht("flamme", (1.0, 0.55, 0.20), 26.0), "papier": lambda: st.einfach("papier", (0.72, 0.62, 0.44), 0.9),
            "efeu": lambda: st.laub("efeu", [(0.028, 0.055, 0.014), (0.060, 0.105, 0.024), (0.12, 0.155, 0.040), (0.17, 0.11, 0.035)]), "gras": lambda: st.laub("gras", [(0.075, 0.095, 0.025), (0.155, 0.160, 0.050), (0.23, 0.19, 0.075)]), "weide": lambda: st.einfach("weide", (0.17, 0.115, 0.062), 0.8), "rinde": lambda: st.holz("rinde", [(0.10, 0.080, 0.060), (0.075, 0.060, 0.047)], 0.5, 0.4, 0.9), "herbst": lambda: st.laub("herbst", [(0.055, 0.065, 0.016), (0.13, 0.115, 0.024), (0.26, 0.135, 0.024), (0.33, 0.085, 0.020), (0.10, 0.095, 0.022)]), "erde": lambda: st.stein("erde", [(0.095, 0.072, 0.048), (0.13, 0.10, 0.065)], 1.3), "blume": lambda: st.laub("blume", [(0.55, 0.06, 0.035), (0.62, 0.20, 0.05), (0.55, 0.42, 0.10), (0.42, 0.10, 0.22)]),
            "fisch": lambda: st.einfach("fisch", (0.42, 0.45, 0.47), 0.28), "apfel": lambda: st.laub("apfel", [(0.42, 0.05, 0.03), (0.50, 0.20, 0.05), (0.34, 0.32, 0.07)]), "fels": lambda: st.stein("fels", [(0.115, 0.11, 0.105), (0.17, 0.155, 0.13), (0.14, 0.145, 0.15)], 0.6, 0.6, None, -2.6),
        }
    GLATT = {"pflaster", "schlick", "pfuetze", "tau", "netz", "petrol", "rot", "segel", "streifen", "sack", "eisen", "messing", "rumpf", "fels", "fisch", "apfel", "flamme"}
    def n(s, name, gruppe=None):
        k = (name, gruppe)
        if k not in s.netze:
            m = next((q.stoff for (a, _), q in s.netze.items() if a == name), None) or s.stoffe[name](); s.netze[k] = Netz(name, m, name in s.GLATT, gruppe or {"fenster": "grund", "flamme": "flacker"}.get(name))
        return s.netze[k]
    def fertig(s):
        for q in s.netze.values(): q.fertig()
    def lampe(s, at, kraft=60, farbe=(1.0, 0.56, 0.24), gruppe="flacker", r=0.09):
        l = bpy.data.lights.new("Lampe", "POINT"); l.energy = kraft; l.color = farbe; l.shadow_soft_size = r; o = bpy.data.objects.new("Lampe", l); s.s.collection.objects.link(o); o.location = (at[0], -at[2], at[1]); o.lightgroup = gruppe; s.lampen.append([*map(float, at), float(kraft), gruppe])

    def fest(s, m, gr, yaw=0.0, neig=0.0): s.feste.append([*map(float, m), *map(float, gr), float(yaw), float(neig)])
    def sonne(s, weg, kraft=4.0, farbe=(1.0, 0.70, 0.42), weich=1.2):
        "weg = Richtung, in die das Licht laeuft"
        from mathutils import Vector
        l = bpy.data.lights.new("Sonne", "SUN"); l.energy = kraft; l.color = farbe; l.angle = math.radians(weich); o = bpy.data.objects.new("Sonne", l); s.s.collection.objects.link(o); o.rotation_mode = "QUATERNION"; o.rotation_quaternion = Vector((weg[0], -weg[2], weg[1])).to_track_quat("-Z", "Y"); o.lightgroup = "haupt"; s.licht = {"weg": list(map(float, einheit(weg))), "kraft": kraft, "farbe": list(farbe)}
    def himmel(s, oben, unten, glut, wohin, kraft=1.0):
        "Verlauf vom Horizont zum Zenit, in Richtung wohin (x, z) glueht der Abend"
        w = bpy.data.worlds.new("Himmel"); s.s.world = w; w.use_nodes = True; t = w.node_tree; b = t.nodes["Background"]; g = t.nodes.new("ShaderNodeTexCoord"); x = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(g.outputs["Generated"], x.inputs[0]); r = t.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].color = (*unten, 1); r.color_ramp.elements[1].color = (*oben, 1); r.color_ramp.elements[1].position = 0.6; t.links.new(x.outputs[2], r.inputs[0])
        d = t.nodes.new("ShaderNodeVectorMath"); d.operation = "DOT_PRODUCT"; q = einheit(V(wohin[0], -wohin[1], 0.12)); d.inputs[1].default_value = tuple(q); t.links.new(g.outputs["Generated"], d.inputs[0]); p = t.nodes.new("ShaderNodeMapRange"); p.inputs[1].default_value = 0.45; p.inputs[2].default_value = 1.0; t.links.new(d.outputs["Value"], p.inputs[0]); m = t.nodes.new("ShaderNodeMix"); m.data_type = "RGBA"; m.inputs[7].default_value = (*glut, 1); t.links.new(p.outputs[0], m.inputs[0]); t.links.new(r.outputs[0], m.inputs[6]); no = t.nodes.new("ShaderNodeTexNoise"); mp = t.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1.6, 3.4, 5.0); t.links.new(g.outputs["Generated"], mp.inputs[0]); t.links.new(mp.outputs[0], no.inputs[0]); no.inputs["Scale"].default_value = 1.7; no.inputs["Detail"].default_value = 7; mr = t.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value = 0.42; mr.inputs[2].default_value = 0.66; t.links.new(no.outputs[0], mr.inputs[0]); mw = t.nodes.new("ShaderNodeMix"); mw.data_type = "RGBA"; mw.inputs[7].default_value = (*[q * 1.15 for q in glut], 1); t.links.new(mr.outputs[0], mw.inputs[0]); t.links.new(m.outputs[2], mw.inputs[6]); t.links.new(mw.outputs[2], b.inputs[0]); b.inputs[1].default_value = kraft; w.lightgroup = "grund"

    # --- Mauerwerk ---
    def mauer(s, p0, u, n, breit, hoch, loch=(), art="bruch", reihe=(0.20, 0.36), lang=(0.26, 0.66), vor=0.05, dick=0.35, krone=False, ecken=True):
        """Bruchsteinwand. p0 = unten links von aussen gesehen, u = nach rechts, n = nach aussen. loch = [(x, y, b, h, bogen)] mit x = Mitte"""
        p0, u, n = map(lambda q: np.asarray(q, float), (p0, u, n)); R = achsen(u, n); y = 0.0; m, g, w = [], [], []; bm, bg = [], []
        while y < hoch - 0.05:
            h = min(zu(*reihe), hoch - y); h = hoch - y if hoch - y - h < 0.12 else h; yy = y + h / 2; frei = [(0.0, breit)]
            for x, ly, b, lh, bo in loch:
                hb = b / 2
                if yy < ly or yy > ly + lh: continue
                if bo and yy > ly + lh - hb: hb = math.sqrt(max(hb * hb - (yy - (ly + lh - hb)) ** 2, 0.0))
                frei = [q for a, e in frei for q in ((a, min(e, x - hb)), (max(a, x + hb), e)) if q[1] - q[0] > 0.05]
            for a, e in frei:
                bm.append(p0 + u * (a + e) / 2 + Y * yy - n * (dick / 2 + 0.03)); bg.append((e - a, h + 0.01, dick)); x = a - (zu(0, 0.2) if a == 0 and False else 0)
                while x < e - 0.02:
                    l = zu(*lang); l = e - x if e - x - l < lang[0] * 0.7 else l
                    if ecken and (x == a or x + l >= e - 0.01): l = min(max(l, 0.34), e - x)
                    v = abs(nz.Z.normal(0, vor * 0.6)) + 0.01; m.append(p0 + u * (x + l / 2) + Y * yy + n * (v - 0.11)); g.append((l - zu(0.015, 0.035), h - zu(0.015, 0.035), 0.22)); x += l
            y += h
        s.n("moertel").kaesten(bm, np.array(bg), R, 0.004); s.n(art).kaesten(m, np.array(g), R, 0.035, 0.011)
        for x, ly, b, lh, bo in loch:
            if bo:   # Bogensteine
                k = max(int(b * 5.5), 7); c = p0 + u * x + Y * (ly + lh - b / 2)
                for i in range(k):
                    a = math.pi * (i + 0.5) / k; d = u * math.cos(a) + Y * math.sin(a); q = np.cross(n, d); s.n(art).kaesten([c + d * (b / 2 + 0.13) + n * 0.02], [[0.27, math.pi * (b / 2 + 0.13) / k - 0.02, 0.26]], [np.stack([d, q, n], 1)], 0.03, 0.008)
            else: s.n(art).kaesten([p0 + u * x + Y * (ly + lh + 0.11) + n * 0.02], [[b + 0.4, 0.24, 0.26]], R, 0.035, 0.012)
            if ly > 0.3: s.n(art).kaesten([p0 + u * x + Y * (ly - 0.07) + n * 0.07], [[b + 0.3, 0.13, 0.34]], R, 0.03, 0.006)

    def fenster(s, p, u, n, b, h, an=True, bogen=False, laeden=None, kasten=False, holz="fachwerk"):
        """p = Mitte unten"""
        p, u, n = map(lambda q: np.asarray(q, float), (p, u, n)); R = achsen(u, n); f = s.n(holz); m = p + Y * h / 2
        s.n("fenster" if an else "fenster_aus").kaesten([m - n * 0.10], [[b, h, 0.02]], R, 0.001)
        for q in (-1, 1): f.kaesten([m + u * q * (b / 2) - n * 0.02], [[0.09, h + 0.09, 0.14]], R, 0.012, 0.004); f.kaesten([m + Y * q * (h / 2) - n * 0.02], [[b + 0.18, 0.09, 0.15]], R, 0.012, 0.004)
        for i in range(1, max(round(b / 0.42), 1)): f.kaesten([m + u * (i * b / max(round(b / 0.42), 1) - b / 2) - n * 0.05], [[0.055, h, 0.08]], R, 0.01)
        if h > 0.8: f.kaesten([m + Y * h * 0.14 - n * 0.05], [[b, 0.05, 0.08]], R, 0.01)
        k = 0.15; c = []; a = math.radians(52); d1, d2 = u * math.cos(a) + Y * math.sin(a), u * math.cos(a) - Y * math.sin(a)   # Bleiruten
        for d in (d1, d2):
            q = np.cross(n, d); w = int((b + h) / k)
            for i in range(-w, w + 1):
                o = q * i * k; t = [-9.0, 9.0]
                for e, g in ((u, b / 2), (Y, h / 2)):
                    de, oe = d @ e, o @ e
                    if abs(de) < 1e-6: continue
                    x, y = sorted(((-g - oe) / de, (g - oe) / de)); t = [max(t[0], x), min(t[1], y)]
                if t[1] - t[0] > 0.04: s.n("eisen").kaesten([m + o + d * sum(t) / 2 - n * 0.083], [[t[1] - t[0], 0.013, 0.012]], [np.stack([d, q, n], 1)], 0.002)
        if laeden:
            for q in (-1, 1):
                for i in range(3): s.n(laeden).kaesten([m + u * q * (b / 2 + 0.11 + (i + 0.5) * b / 6.4) + n * 0.05], [[b / 6.4 - 0.008, h + 0.04, 0.03]], R, 0.006, 0.003)
                for y in (-0.3, 0.3): s.n(laeden).kaesten([m + u * q * (b / 2 + 0.11 + b / 4.3) + Y * h * y + n * 0.075], [[b / 2.2, 0.07, 0.025]], R, 0.006)
        if kasten:
            s.n("holz").kaesten([p + n * 0.20 - Y * 0.16], [[b + 0.1, 0.18, 0.22]], R, 0.012, 0.004)
            for i in range(int(b * 60)): q = p + u * zu(-b / 2, b / 2) + n * zu(0.10, 0.32) + Y * abs(nz.Z.normal(0, 0.08)); s.blatt("blume" if i % 3 == 0 else "efeu", q, 0.05)
        if an: s.lampe(m + n * 0.45, 5.0 * b * h, (1.0, 0.52, 0.20), "grund", 0.3)

    def blatt(s, art, p, r):
        a = nz.Z.normal(0, 1, 3); a[1] = abs(a[1]) + 0.6; a = einheit(a); t = einheit(np.cross(a, nz.Z.normal(0, 1, 3))); q = np.cross(a, t); r *= zu(0.6, 1.3); s.n(art).roh([p - t * r, p - q * r * 0.6, p + t * r, p + q * r * 0.6], [[[0, 1, 2, 3]]])

    def tuer(s, p, u, n, b=1.1, h=2.3, art="tuer_gruen", stufen=1):
        p, u, n = map(lambda q: np.asarray(q, float), (p, u, n)); R = achsen(u, n); k = 6
        for i in range(k): x = (i + 0.5) / k * b - b / 2; hh = h - b / 2 + math.sqrt(max((b / 2) ** 2 - x * x, 0.0)); s.n(art).kaesten([p + u * x + Y * hh / 2 - n * 0.16], [[b / k - 0.012, hh, 0.06]], R, 0.008, 0.002)
        for y in (0.5, 1.45): s.n("eisen").kaesten([p + Y * y - n * 0.12], [[b * 0.86, 0.06, 0.02]], R, 0.005)
        s.n("eisen").drehform(p + u * b * 0.32 + Y * 1.05 - n * 0.09, [(0.0, -0.03), (0.05, -0.02), (0.05, 0.02), (0.0, 0.03)], None, 10)
        for i in range(stufen): s.n("platten").kaesten([p + Y * (0.08 + 0.16 * (stufen - 1 - i)) + n * (0.16 + 0.30 * i)], [[b + 0.6 + 0.2 * i, 0.17, 0.42]], R, 0.03, 0.01)

    # --- Fachwerk ---
    def fachwand(s, p0, u, n, breit, hoch, fenster=(), putz="putz", giebel=0.0, abstand=1.15, an=0.8, laeden=None, streben=True):
        """Gefach mit Staendern, Riegeln, Streben. giebel = Hoehe des Dreiecks darueber. fenster = [(x, b, h, y)]"""
        p0, u, n = map(lambda q: np.asarray(q, float), (p0, u, n)); f = s.n("fachwerk"); mi = breit / 2; dk = lambda x: hoch + giebel * (1 - abs(x - mi) / mi) if giebel else hoch; P = lambda x, y, t=0.03: p0 + u * x + Y * y + n * t
        ek = [P(0, 0, 0), P(breit, 0, 0), P(breit, hoch, 0)] + ([P(mi, hoch + giebel, 0)] if giebel else []) + [P(0, hoch, 0)]; s.n(putz).platte(ek, n, 0.16)
        def bk(a, b, br=0.17, kr=0.018): f.balken(P(*a), P(*b), br, 0.13, n, 0.014, kr)
        sperr = [(x - b / 2 - 0.06, x + b / 2 + 0.06, y, y + h) for x, b, h, y in fenster]; zahl = max(round(breit / abstand), 2); xs = [0.09] + [breit * i / zahl for i in range(1, zahl)] + [breit - 0.09]
        for a, e, y0, y1 in sperr:   # Fenster sitzen zwischen eigenen Staendern
            xs = [x for x in xs if x < a - 0.25 or x > e + 0.25] + ([a, e] if y0 < hoch else [])
        xs.sort()
        for x in xs: bk((x, 0), (x, hoch), 0.18 if 0.1 < x < breit - 0.1 else 0.22)
        bk((0, 0.09), (breit, 0.09), 0.2, 0.03); bk((0, hoch - 0.08), (breit, hoch - 0.08), 0.2, 0.03); rg = hoch * 0.52
        for a, e in zip(xs[:-1], xs[1:]):
            drin = [q for q in sperr if q[0] - 0.05 <= a and e <= q[1] + 0.05 and q[2] < hoch]
            if drin: bk((a, drin[0][2] - 0.05), (e, drin[0][2] - 0.05), 0.12); bk((a, drin[0][3] + 0.05), (e, drin[0][3] + 0.05), 0.12); continue
            w = zu(0, 1)
            if streben and e - a > 0.55 and w < 0.42: q = zu(0, 1) < 0.5; bk((a + 0.05, 0.15) if q else (e - 0.05, 0.15), (e - 0.05, hoch - 0.15) if q else (a + 0.05, hoch - 0.15), 0.14, 0.06)
            elif streben and e - a > 0.55 and w < 0.56: bk((a, 0.12), (e, rg), 0.12, 0.03); bk((e, 0.12), (a, rg), 0.12, 0.03); bk((a, rg), (e, rg), 0.13)
            else: bk((a, rg), (e, rg), 0.13)
        if giebel:
            for x in np.arange(mi % 1.3 or 1.3, breit, 1.3):
                if dk(x) - hoch > 0.5 and not any(q[0] < x < q[1] and q[3] > hoch for q in sperr): bk((x, hoch), (x, dk(x) - 0.1), 0.15)
            y = hoch + giebel * 0.48; hb = mi * (1 - 0.48); bk((mi - hb, y), (mi + hb, y), 0.15, 0.03); bk((0.3, hoch), (mi * 0.62, y), 0.13, 0.05); bk((breit - 0.3, hoch), (breit - mi * 0.62, y), 0.13, 0.05)
        for x, b, h, y in fenster: s.fenster(P(x, y, 0.05), u, n, b, h, zu(0, 1) < an, laeden=laeden if y < hoch else None, kasten=laeden is not None and y < hoch and zu(0, 1) < 0.6)

    # --- Dach ---
    def dachflaeche(s, a, u, w, lang, tief, art="schiefer", sack=0.10, reihe=0.19, schief=0.02):
        """a = Traufe links von aussen, u = entlang der Traufe, w = die Schraege hinauf"""
        a, u, w = np.asarray(a, float), einheit(u), einheit(w); n = einheit(np.cross(u, w)); n = n if n[1] > 0 else -n; m, g, R = [], [], []; zahl = int(tief / reihe) + 1; ke = zu(0, 99)
        def beule(x, t): return -sack * math.sin(math.pi * np.clip(x / lang, 0, 1)) * (0.35 + 0.65 * t / tief) + 0.03 * float(rauschen(x, t, 1.6, int(ke)))
        for i in range(zahl):
            t = min(i * reihe, tief - 0.02); x = -zu(0.02, 0.12)
            while x < lang + 0.02:
                b = zu(0.15, 0.31); l = zu(0.30, 0.37)
                if zu(0, 1) > 0.012:
                    c = a + u * (x + b / 2) + w * (t + l / 2 - 0.05 + zu(-schief, schief)) + n * (0.035 + beule(x + b / 2, t) + zu(0, 0.012)); q = nz.Z.normal(0, 0.028); k = -0.075 + nz.Z.normal(0, 0.018); uu = einheit(u + w * q); ww = einheit(w - u * q + n * k); nn = np.cross(uu, ww); nn = nn if nn @ n > 0 else -nn
                    m.append(c); g.append((b - 0.008, l, zu(0.014, 0.026))); R.append(np.stack([uu, ww, nn], 1))
                x += b
        R = np.array(R); R[np.linalg.det(R) < 0, :, 0] *= -1; s.n(art).kaesten(m, np.array(g), R, 0.006, 0.004); k = 12
        s.n("dunkel").gitter([[a + u * lang * i / k + w * tief * j / 6 + n * (beule(lang * i / k, tief * j / 6) - 0.03) for j in range(7)] for i in range(k + 1)])

    def satteldach(s, m, laengs, quer, lang, breit, hoch, ueber=0.45, giebel_ueber=0.5, art="schiefer", sack=0.10, bretter=True):
        """m = Mitte auf Traufhoehe, laengs = Firstrichtung, quer = dazu rechtwinklig"""
        m, l, q = np.asarray(m, float), einheit(laengs), einheit(quer); L = lang + 2 * giebel_ueber; st_ = math.hypot(breit / 2, hoch); ts = ueber / (breit / 2) * st_; f = m + Y * hoch
        for v in (-1, 1):
            w = einheit(Y * hoch - q * v * breit / 2); a = m + q * v * breit / 2 - w * ts - l * L / 2; s.dachflaeche(a, l, w, L, st_ + ts, art, sack)
            if bretter:
                for e in (-1, 1): s.n("fachwerk").balken(a + l * (L / 2 + e * (L / 2 - 0.03)) - Y * 0.03, f + l * e * (L / 2 - 0.03) + Y * 0.0, 0.09, 0.26, np.cross(l, w) * v, 0.012, 0.02)
                for x in np.arange(0.35, L, 0.62): s.n("fachwerk").balken(a + l * x - Y * 0.08 + w * 0.02, a + l * x + w * (ts + 0.2) - Y * 0.08, 0.11, 0.13)
        k = int(L / 0.34); x = (np.arange(k) + 0.5) * L / k - L / 2; dg = -sack * np.sin(np.pi * (x / L + 0.5))
        for v in (-1, 1): w = einheit(Y * hoch - q * v * breit / 2); s.n(art).kaesten([f + l * a + Y * (d + 0.045) - w * 0.10 for a, d in zip(x, dg)], [L / k + 0.02, 0.24, 0.035], achsen(l, np.cross(l, w)) if np.cross(l, w)[1] > 0 else achsen(l, -np.cross(l, w)), 0.01, 0.006)
        return f

    def gaube(s, p, n, b=1.3, h=1.15, art="schiefer", putz="putz"):
        """Dachgaube. p = Mitte der Unterkante vorn, n = nach aussen"""
        n = einheit(n); u = np.cross(Y, n); t = 2.0; s.n(putz).kaesten([p - n * t / 2 + Y * h / 2], [[b, h, t]], achsen(u, n), 0.01); f = s.n("fachwerk")
        for q in (-1, 1): f.balken(p + u * q * (b / 2 - 0.05), p + u * q * (b / 2 - 0.05) + Y * h, 0.13, 0.12, n)
        f.balken(p - u * b / 2, p + u * b / 2, 0.13, 0.12, n); f.balken(p - u * b / 2 + Y * h, p + u * b / 2 + Y * h, 0.13, 0.12, n); s.n(putz).platte([p + u * b / 2 + Y * h, p + Y * (h + b * 0.55), p - u * b / 2 + Y * h], n, 0.1); s.fenster(p + Y * 0.22 + n * 0.02, u, n, b * 0.6, h - 0.38, zu(0, 1) < 0.7)
        s.satteldach(p + Y * h - n * (t / 2 - 0.05), n, u, t, b, b * 0.55, 0.22, 0.16, art, 0.0)

    def schornstein(s, p, h=1.8, b=0.75):
        for n in (V(0, 0, 1), V(1, 0, 0), V(0, 0, -1), V(-1, 0, 0)): u = np.cross(Y, n); s.mauer(p + n * b / 2 - u * b / 2, u, n, b, h, reihe=(0.13, 0.19), lang=(0.18, 0.34), vor=0.03, dick=0.2)
        s.rauch.append([float(q) for q in p + Y * (h + 0.6)]); s.n("platten").kaesten([p + Y * (h + 0.05)], [[b + 0.22, 0.12, b + 0.22]], None, 0.03, 0.01)
        for x in (-0.16, 0.16): s.n("ziegel").drehform(p + V(x, h + 0.1, 0), [(0.11, 0), (0.12, 0.1), (0.09, 0.38), (0.12, 0.42), (0.08, 0.42)], None, 10)

    rauch = []   # Schornsteine, aus denen es im Spiel raucht
    def haus(s, x0, z0, x1, z1, y=0.0, unten=3.0, oben=(2.7,), dach=4.2, first="x", putz="putz", art="schiefer", vor=0.35, loch_s=(), loch_o=(), fen_s=(), fen_o=(), giebel_fen=True, tuer_s=None, tuer_o=None, laeden=None, kamin=None, gauben=(), sack=0.14, an=0.75):
        """Haus mit Bruchsteinsockel und Fachwerk. Sichtbar sind Suedseite (+z) und Ostseite (+x). first = Richtung des Firsts.
        loch_* = Fenster im Sockel [(x, y, b, h, bogen)], fen_* = je Obergeschoss Liste [(x, b, h, y)], tuer_* = (x, Stoff), gauben = [(x entlang, Hoehe ueber Traufe)]"""
        ls, lo = list(loch_s), list(loch_o); u_s, n_s, u_o, n_o = V(1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(1, 0, 0)
        if tuer_s: ls.append((tuer_s[0], 0.0, 1.2, 2.35, True))
        if tuer_o: lo.append((tuer_o[0], 0.0, 1.2, 2.35, True))
        for p, u, n, b, lo_, tu in ((V(x0, y, z1), u_s, n_s, x1 - x0, ls, tuer_s), (V(x1, y, z1), u_o, n_o, z1 - z0, lo, tuer_o)):
            if unten > 0.3: s.mauer(p, u, n, b, unten, lo_)
            for x, ly, bb, h, bo in lo_:
                if ly > 0.3: s.fenster(p + u * x + Y * ly - n * 0.12, u, n, bb, h, zu(0, 1) < an, holz="holz"); s.n("dunkel").kaesten([p + u * x + Y * (ly + h / 2) - n * 0.30], [[bb + 0.5, h + 0.5, 0.05]], achsen(u, n))
            if tu: s.tuer(p + u * tu[0], u, n, 1.16, 2.32, tu[1]); s.wandlampe(p + u * (tu[0] + 1.0) + Y * 2.15, n)
        s.n("moertel").kasten(((x0 + x1) / 2 - 0.3, y + unten / 2, (z0 + z1) / 2 - 0.3), (x1 - x0 - 0.7, unten, z1 - z0 - 0.7)); yy, v = y + unten, 0.0
        for g, h in enumerate(oben):
            v += vor; a0, b0, a1, b1 = x0 - v * 0.3, z0 - v * 0.3, x1 + v, z1 + v; letzt = g == len(oben) - 1
            for x in np.arange(a0 + 0.3, a1, 0.62): s.n("fachwerk").balken(V(x, yy - 0.10, b1 - vor - 0.5), V(x, yy - 0.10, b1 + 0.10), 0.16, 0.18); s.n("fachwerk").balken(V(x, yy - 0.62, b1 - vor + 0.04), V(x, yy - 0.18, b1 - 0.02), 0.11, 0.11, (0, 1, 0), 0.012, 0.0) if int(x * 7) % 2 else None
            for z in np.arange(b1 - 0.3, b0, -0.62): s.n("fachwerk").balken(V(a1 - vor - 0.5, yy - 0.10, z), V(a1 + 0.10, yy - 0.10, z), 0.16, 0.18)
            s.n("dunkel").kasten(((a0 + a1) / 2, yy + 0.02, (b0 + b1) / 2), (a1 - a0 - 0.1, 0.05, b1 - b0 - 0.1)); gs, go = (dach, 0.0) if first == "z" else (0.0, dach)
            fs = list(fen_s[g]) if g < len(fen_s) else []; fo = list(fen_o[g]) if g < len(fen_o) else []
            if letzt and giebel_fen: (fs if first == "z" else fo).append((((a1 - a0) if first == "z" else (b1 - b0)) / 2, 0.8, 1.0, h + dach * 0.12))
            s.fachwand(V(a0, yy, b1), u_s, n_s, a1 - a0, h, fs, putz, gs if letzt else 0.0, an=an, laeden=laeden); s.fachwand(V(a1, yy, b1), u_o, n_o, b1 - b0, h, fo, putz, go if letzt else 0.0, an=an, laeden=laeden); yy += h
            s.n("moertel").kasten(((a0 + a1) / 2 - 0.2, yy - h / 2, (b0 + b1) / 2 - 0.2), (a1 - a0 - 0.6, h, b1 - b0 - 0.6))
        if not oben: a0, b0, a1, b1 = x0, z0, x1, z1
        mi = V((a0 + a1) / 2, yy, (b0 + b1) / 2)
        if first == "x": s.satteldach(mi, (1, 0, 0), (0, 0, 1), a1 - a0, b1 - b0, dach, art=art, sack=sack)
        else: s.satteldach(mi, (0, 0, 1), (1, 0, 0), b1 - b0, a1 - a0, dach, art=art, sack=sack)
        for w, hh in gauben:
            tb = (b1 - b0) / 2 if first == "x" else (a1 - a0) / 2; r = tb * (1 - hh / dach); s.gaube(V(a0 + w, yy + hh, mi[2] + r) if first == "x" else V(mi[0] + r, yy + hh, b1 - w), (0, 0, 1) if first == "x" else (1, 0, 0), art=art, putz=putz)
        if kamin: s.schornstein(V(a0 + kamin[0], yy + kamin[2], b0 + kamin[1]), kamin[3] if len(kamin) > 3 else 2.4)
        return yy + dach

    # --- Boden ---
    @staticmethod
    def senke(x, z):
        "Leichte Wellen, an wenigen Stellen eine Mulde fuer Regenwasser (Wasserspiegel -0.055)"
        n = rauschen(x, z, 3.1, 3, 5); return 0.028 * n - 0.085 * np.clip((-n - 0.30) / 0.22, 0, 1)
    def pflaster(s, x0, z0, x1, z1, mass=0.27, aus=lambda x, z: False, y=0.0, stoff="pflaster", hoch=0.07, besetzt=None, fuge=True):
        """Unregelmaessige Pflastersteine aus Zellen, darunter Fuge. aus(x, z) = hier kein Stein"""
        nx, nn = int((x1 - x0) / mass), int((z1 - z0) / (mass * 0.88)); i, j = np.meshgrid(np.arange(-1, nx + 2), np.arange(-1, nn + 2), indexing="ij"); p = np.stack([x0 + (i + 0.5 * (j % 2)) * mass, z0 + j * mass * 0.88], -1).reshape(-1, 2); p += nz.Z.uniform(-0.27, 0.27, p.shape) * mass; netz = s.n(stoff); gelegt = []
        for k, e in nz.zellen(p):
            c = e.mean(0)
            if c[0] < x0 or c[0] > x1 or c[1] < z0 or c[1] > z1 or aus(*c): continue
            if besetzt is not None and len(besetzt):
                nah = [q for q in besetzt if abs(q[0][0] - c[0]) < 1 and abs(q[0][1] - c[1]) < 1]
                if any(np.all(np.cross(np.roll(q[1], -1, 0) - q[1], c - q[1]) > -0.05 * 0.4) for q in nah): continue
            d = e - c; r = np.linalg.norm(d, axis=1); d = d * np.minimum(1, mass * 0.85 / np.maximum(r, 1e-6))[:, None]; m = len(d); g = y + float(s.senke(c[0], c[1])) + zu(-0.010, 0.010); gelegt.append((c, c + d)); kipp = nz.Z.normal(0, 0.05, 2)
            ringe = [(0.93, -0.05), (0.90, hoch * 0.45 - 0.03), (0.74, hoch * 0.85 - 0.03), (0.40, hoch - 0.03)]; v = np.concatenate([np.stack([c[0] + d[:, 0] * f, g + h + (d @ kipp) * f, c[1] + d[:, 1] * f], 1) for f, h in ringe] + [[[c[0], g + hoch - 0.028, c[1]]]])
            q = np.array([[o * m + a, o * m + (a + 1) % m, (o + 1) * m + (a + 1) % m, (o + 1) * m + a] for o in range(3) for a in range(m)])[:, ::-1]; t = np.array([[3 * m + a, 3 * m + (a + 1) % m, 4 * m] for a in range(m)])[:, ::-1]; netz.roh(v, [q, t])
        if fuge: gx, gz = np.meshgrid(np.arange(x0 - 0.1, x1 + 0.2, 0.25), np.arange(z0 - 0.1, z1 + 0.2, 0.25), indexing="ij"); s.n("fuge").gitter(np.stack([gx, y - 0.035 + s.senke(gx, gz), gz], -1).transpose(1, 0, 2))
        return gelegt
    def reuse(s, p, l=0.95, r=0.26, yaw=0.0):
        "Aalreuse aus Weiden, liegt auf der Seite"
        p = np.asarray(p, float); u = dreh(yaw) @ V(1, 0, 0); q = np.cross(u, Y); m = lambda t, w: p + u * l * (t - 0.5) + (Y * (1 + math.sin(w)) + q * math.cos(w)) * r * (1 - 0.35 * t * t) + Y * r * 0.35 * t * t * 0
        for w in np.linspace(0, 2 * math.pi, 15)[:-1]: s.n("weide").zug([m(t, w) for t in (0, 0.3, 0.6, 0.85, 1.0)], 0.011, ecken=4)
        for t in np.linspace(0.02, 1, 8): s.n("weide").zug([m(t, w) for w in np.linspace(0, 2 * math.pi, 19)], 0.017, ecken=4)
    def brunnen(s, p, r=1.35):
        "Achteckiges Becken mit Saeule und Bronzefisch"
        p = np.asarray(p, float); st = s.n("platten")
        for i in range(2): st.drehform(p + Y * (-0.05), [(0.001, 0.14 + 0.15 * (1 - i)), (r + 0.75 - 0.35 * (1 - i), 0.14 + 0.15 * (1 - i)), (r + 0.78 - 0.35 * (1 - i), 0.10 + 0.15 * (1 - i)), (r + 0.78 - 0.35 * (1 - i), 0)], dreh(22.5), 8)
        for i in range(8):
            a, b = [V(math.cos(w), 0, math.sin(w)) * r for w in ((i + 0.5) * math.pi / 4, (i + 1.5) * math.pi / 4)]; n = einheit(a + b); u = einheit(np.cross(Y, n)); l = np.linalg.norm(b - a); c = p + (a + b) / 2 + Y * 0.22
            s.mauer(c - u * l / 2 + n * 0.10, u, n, l, 0.62, art="kai", reihe=(0.26, 0.34), lang=(0.34, 0.6), dick=0.22, vor=0.03, ecken=False); s.n("platten").balken(c - u * (l / 2 + 0.05) + Y * 0.66, c + u * (l / 2 + 0.05) + Y * 0.66, 0.34, 0.11, n, 0.02, 0.0)
        s.n("pfuetze").drehform(p + Y * 0.70, [(0.001, 0), (r * 0.97, 0)], None, 24); s.n("platten").drehform(p + Y * 0.2, [(0.30, 0), (0.30, 0.5), (0.20, 0.62), (0.15, 0.8), (0.15, 1.45), (0.24, 1.56), (0.30, 1.62), (0.30, 1.72), (0.001, 1.74)], None, 16)
        k = p + Y * 1.92; s.n("messing").zug([k + V(-0.05, 0, 0), k + V(0.12, 0.22, 0.02), k + V(0.10, 0.50, 0.05), k + V(-0.10, 0.74, 0.04), k + V(-0.14, 0.92, 0.0), k + V(-0.02, 1.06, 0)], 0.15, ecken=12, spitz=(0.75, 1.1, 1.0, 0.65, 0.28, 0.12)); s.n("messing").zug([k + V(-0.26, 1.16, 0.10), k + V(-0.02, 1.02, 0), k + V(0.22, 1.18, -0.10)], 0.07, ecken=8, spitz=(0.25, 0.9, 0.25))
        for w in range(4): d = V(math.cos(w * math.pi / 2 + 0.785), 0, math.sin(w * math.pi / 2 + 0.785)); s.n("messing").zug([p + Y * 1.35 + d * 0.13, p + Y * 1.40 + d * 0.30, p + Y * 1.33 + d * 0.42], 0.028, ecken=6); s.n("pfuetze").zug([p + Y * 1.33 + d * 0.42, p + Y * 1.12 + d * 0.60, p + Y * 0.70 + d * 0.72], 0.014, ecken=6)
        for i in range(3): s.gras(p + V(math.cos(i * 2.3) * (r + 0.55), 0, math.sin(i * 2.3) * (r + 0.55)), 9, 0.14)
        s.fest(p + Y * 0.6, (2 * r + 0.9, 1.6, 2 * r + 0.9)); s.fest(p + Y * 0.6, (2 * r + 0.9, 1.6, 2 * r + 0.9), 45)
    def baum(s, p, h=6.5, r=2.6, blaetter=9000, art="herbst"):
        """Alter Baum: krummer Stamm, Aeste, Blattbueschel"""
        p = np.asarray(p, float); enden = []
        def ast(a, d, l, dick, tiefe):
            n = 7; q = [a]
            for i in range(n): d = einheit(d + nz.Z.normal(0, 0.13, 3) + V(0, 0.05, 0)); q.append(q[-1] + d * l / n)
            s.n("rinde").zug(q, dick, ecken=9 if tiefe < 2 else 5, spitz=np.linspace(1, 0.55, n + 1))
            if tiefe >= 3: enden.append(q[-1]); return
            for i in range(3 if tiefe else 5): w = zu(0, 6.28); k = q[int(zu(n * 0.55, n + 0.99))]; ast(k, einheit(d * 0.55 + V(math.cos(w), zu(0.1, 0.55), math.sin(w)) * 0.85), l * zu(0.52, 0.72), dick * 0.55, tiefe + 1)
        ast(p - Y * 0.1, V(0.08, 1, 0.05), h * 0.42, 0.24, 0)
        for i in range(6): w = i * 1.05 + 0.3; s.n("rinde").zug([p + Y * 0.45, p + V(math.cos(w) * 0.32, 0.12, math.sin(w) * 0.32), p + V(math.cos(w) * 0.8, -0.08, math.sin(w) * 0.8)], 0.11, ecken=6, spitz=(1, 0.8, 0.3))
        e = np.array(enden); m = e[nz.Z.integers(0, len(e), blaetter)] + nz.Z.normal(0, r * 0.17, (blaetter, 3)); a = nz.Z.normal(0, 1, (blaetter, 3)); a[:, 1] = np.abs(a[:, 1]) + 0.4; a /= np.linalg.norm(a, axis=1, keepdims=True); q = np.cross(a, nz.Z.normal(0, 1, (blaetter, 3))); q /= np.linalg.norm(q, axis=1, keepdims=True); o = np.cross(a, q); g = nz.Z.uniform(0.05, 0.10, (blaetter, 1)); v = np.stack([m - q * g, m - o * g * 0.6, m + q * g, m + o * g * 0.6], 1); ton = np.repeat(np.stack([nz.Z.uniform(0, 1, blaetter)] * 3, 1), 4, 0); s.n(art).roh(v, [np.arange(blaetter * 4).reshape(-1, 4)], ton)
        for i in range(260): w, d = zu(0, 6.28), abs(nz.Z.normal(0, r * 0.75)); s.blatt(art, p + V(math.cos(w) * d, zu(0.05, 0.08), math.sin(w) * d), 0.06)
    def waesche(s, a, b, haengt=0.35):
        a, b = np.asarray(a, float), np.asarray(b, float); s.n("tau").tau(a, b, 0.010, haengt, 20); l = np.linalg.norm(b - a); x = 0.5; u = einheit(b - a); i = 0
        while x < l - 0.7: t = x / l; w = zu(0.45, 0.85); h = zu(0.6, 1.05); c = a + (b - a) * (t + w / 2 / l) - Y * 4 * haengt * t * (1 - t); q = np.cross(u, Y); s.n(("segel", "rot", "sack", "petrol")[i % 4]).gitter([[c + u * (k - 0.5) * w - Y * h * j + q * (0.07 * math.sin(k * 8 + i) * j + 0.10 * j * j) for j in np.linspace(0, 1, 9)] for k in np.linspace(0, 1, 9)]); x += w + zu(0.08, 0.3); i += 1

    def kaikante(s, a, b, n, y=0.0, breit=0.85, hoch=0.26):
        """Schwere Deckplatten entlang der Kante a-b, n = zum Wasser"""
        a, b, n = map(lambda q: np.asarray(q, float), (a, b, n)); u = einheit(b - a); l = np.linalg.norm(b - a); x = 0.0
        while x < l - 0.05: t = min(zu(0.7, 1.35), l - x); t = l - x if l - x - t < 0.4 else t; s.n("platten").kaesten([a + u * (x + t / 2) + n * (0.10 - breit / 2) + Y * (y - hoch / 2 + 0.05 + zu(-0.015, 0.015))], [[t - 0.03, hoch, breit + zu(-0.05, 0.05)]], achsen(u, n), 0.045, 0.012); x += t

    def pfahl(s, p, h, r=0.14, stoff="nassholz", tau=True):
        p = np.asarray(p, float); k = V(nz.Z.normal(0, 0.03), 1, nz.Z.normal(0, 0.03)); s.n(stoff).zug([p + k * h * t for t in np.linspace(0, 1, 7)], r, ecken=10, spitz=1 + nz.Z.normal(0, 0.035, 7))
        if tau: s.ring(p + k * h * 0.86, r * 1.12, 0.022, 4)
    def ring(s, p, r, d=0.022, n=3):
        w = np.linspace(0, 2 * np.pi * n, 14 * n); s.n("tau").zug(np.stack([p[0] + np.cos(w) * r, p[1] + (w / (2 * np.pi) - n / 2) * d * 1.9, p[2] + np.sin(w) * r], 1), d, ecken=6)
    def taurolle(s, p, r=0.28): w = np.linspace(0, 2 * np.pi * 7, 90); q = r * (0.75 + 0.25 * np.sin(w * 0.9)); s.n("tau").zug(np.stack([p[0] + np.cos(w) * q, p[1] + 0.03 + w * 0.004, p[2] + np.sin(w) * q], 1), 0.024, ecken=6)

    # --- Hafenkram ---
    def fass(s, p, r=0.31, h=0.88, yaw=0.0, liegt=False):
        p = np.asarray(p, float); R = dreh(yaw, 90) if liegt else dreh(yaw); m = p + Y * (r * 1.12 if liegt else h / 2); k = 15; t = np.linspace(-1, 1, 7)
        for i in range(k):
            a, b = (i + 0.04) * 2 * np.pi / k, (i + 0.96) * 2 * np.pi / k; v = []
            for q in t: rr = r * (1 + 0.16 * (1 - q * q)); v += [[math.cos(w) * rr * f, q * h / 2, math.sin(w) * rr * f] for w, f in ((a, 1), (b, 1), (b, 0.9), (a, 0.9))]
            v = np.array(v); q = np.array([[j * 4 + e, j * 4 + (e + 1) % 4, j * 4 + 4 + (e + 1) % 4, j * 4 + 4 + e] for j in range(6) for e in range(4)]); s.n("holz").roh(v @ R.T + m, [q, [[0, 3, 2, 1], [24, 25, 26, 27]]], None, np.stack([v[:, 1] + i * 3, v[:, 0], v[:, 2]], 1))
        for y in (-0.36, -0.2, 0.2, 0.36): q = y * 2; rr = r * (1 + 0.16 * (1 - q * q)) + 0.008; s.n("eisen").drehform(m, [(rr, y * h - 0.022), (rr + 0.006, y * h), (rr, y * h + 0.022)], R, 20)
        for q in (-1, 1): s.n("holz").drehform(m, [(0.001, q * (h / 2 - 0.05)), (r * 0.93, q * (h / 2 - 0.05))], R, 14)
    def kiste(s, p, b=0.8, h=0.7, t=0.65, yaw=0.0, stoff="holz"):
        p = np.asarray(p, float); R = dreh(yaw); m, g = [], []; k = 4
        for i in range(k):
            y = (i + 0.5) / k * h
            for q in (-1, 1): m += [V(0, y, q * t / 2), V(q * b / 2, y, 0)]; g += [(b, h / k - 0.012, 0.03), (0.03, h / k - 0.012, t)]
            m.append(V(0, h, (i + 0.5) / k * t - t / 2)); g.append((b + 0.04, 0.03, t / k - 0.012))
        for x in (-1, 1):
            for z in (-1, 1): m.append(V(x * b / 2, h / 2, z * t / 2)); g.append((0.085, h + 0.02, 0.085))
        s.n(stoff).kaesten(np.array(m) @ R.T + p, np.array(g), R, 0.008, 0.004); a = lambda x, y, z: p + R @ V(x, y, z)
        s.n(stoff).balken(a(-b / 2, 0.05, t / 2 + 0.03), a(b / 2, h - 0.05, t / 2 + 0.03), 0.07, 0.025, R @ V(0, 0, 1)); s.n(stoff).balken(a(b / 2 + 0.03, 0.05, -t / 2), a(b / 2 + 0.03, h - 0.05, t / 2), 0.07, 0.025, R @ V(1, 0, 0))
    def sack(s, p, r=0.3, voll="sack"):
        n, m = 12, 9; k = nz.Z.normal(0, 0.05, (n + 1, m)); w = np.arange(n) * 2 * np.pi / n; v = [[V(p[0] + math.cos(a) * r * f * (1 + k[i, j]), p[1] + h * r, p[2] + math.sin(a) * r * f * (1 + k[i, j])) for j, (f, h) in enumerate([(0.7, 0), (1.05, 0.15), (1.12, 0.5), (1.0, 0.95), (0.72, 1.3), (0.34, 1.5), (0.26, 1.6), (0.42, 1.78), (0.3, 1.8)])] for i, a in enumerate(list(w) + [0.0])]; v[-1] = v[0]; s.n(voll).gitter(v)
    def korb(s, p, r=0.32, h=0.3, inhalt="apfel"):
        w = lambda k, q: V(p[0] + math.cos(k) * r * (0.8 + 0.2 * q), p[1] + h * q, p[2] + math.sin(k) * r * (0.8 + 0.2 * q))
        for i in range(7): s.n("tau").zug([w(a, i / 6) + Y * 0.012 * (-1) ** j for j, a in enumerate(np.linspace(0, 2 * np.pi, 25))], 0.026, ecken=6)
        for i in range(26 if inhalt else 0):
            a, q = zu(0, 6.28), math.sqrt(zu(0, 1)) * r * 0.85; c = V(p[0] + math.cos(a) * q, p[1] + h * 0.92 + 0.05 * (1 - q / r) + zu(0, 0.05), p[2] + math.sin(a) * q)
            if inhalt == "fisch": s.fisch(c, zu(0, 360), 0.32)
            else: s.n(inhalt).drehform(c, [(0.001, -0.05), (0.045, -0.035), (0.058, 0.0), (0.045, 0.035), (0.001, 0.045)], dreh(zu(0, 360), zu(-40, 40)), 9)
    def fisch(s, p, yaw=0.0, l=0.35): u = dreh(yaw) @ V(1, 0, 0); s.n("fisch").zug([np.asarray(p, float) + u * l * (t - 0.5) for t in (0, 0.15, 0.4, 0.7, 0.86, 0.9, 1.0)], 0.05 * l / 0.35, 0.03 * l / 0.35, ecken=8, spitz=(0.15, 0.7, 1.0, 0.6, 0.25, 0.3, 1.1))
    def tisch(s, p, b=2.2, t=0.9, h=0.82, yaw=0.0, stoff="holz"):
        p = np.asarray(p, float); R = dreh(yaw); a = lambda x, y, z: p + R @ V(x, y, z); k = 5
        for i in range(k): s.n(stoff).kaesten([a(0, h, (i + 0.5) / k * t - t / 2)], [[b + zu(-0.05, 0.05), 0.055, t / k - 0.012]], R, 0.01, 0.004)
        for x in (-1, 1):
            for z in (-1, 1): s.n(stoff).balken(a(x * (b / 2 - 0.12), 0, z * (t / 2 + 0.02)), a(x * (b / 2 - 0.25), h - 0.03, z * (t / 2 - 0.12)), 0.09, 0.09)
            s.n(stoff).balken(a(x * (b / 2 - 0.2), 0.25, -t / 2), a(x * (b / 2 - 0.2), 0.25, t / 2), 0.07, 0.07)
        s.n(stoff).balken(a(-b / 2 + 0.2, 0.25, 0), a(b / 2 - 0.2, 0.25, 0), 0.08, 0.08)
    def plane(s, e, stoff="petrol", sack=0.35, n=40, falten=0.045):
        """Tuch zwischen vier Ecken (a, b, c, d reihum), haengt durch"""
        a, b, c, d = (np.asarray(q, float) for q in e); t = np.linspace(0, 1, n); s.n(stoff).gitter([[(a * (1 - x) + b * x) * (1 - y) + (d * (1 - x) + c * x) * y - Y * sack * (4 * x * (1 - x) * 0.6 + 4 * y * (1 - y) * 0.6 + 0.4 * math.sin(math.pi * x) * math.sin(math.pi * y)) + Y * falten * (math.sin(x * 23 + y * 4) + 0.6 * math.sin(y * 17 - x * 6)) for y in t] for x in t])
    def banner(s, p, u, b=0.9, h=2.4, stoff="petrol", n=16):
        p, u = np.asarray(p, float), einheit(u); v = np.cross(u, Y); s.n("fachwerk").zug([p - u * (b / 2 + 0.12), p, p + u * (b / 2 + 0.12)], 0.025); s.n(stoff).gitter([[p + u * (x - 0.5) * b - Y * h * y * (1 - (0.10 if 0.3 < x < 0.7 else 0)) + v * 0.06 * math.sin(x * 9 + y * 5) * y for y in np.linspace(0, 1, n)] for x in np.linspace(0, 1, n)])
        s.n("messing").drehform(p - Y * h * 0.4 + v * 0.02 + v * 0.07, [(0.001, 0), (b * 0.24, 0), (b * 0.24, 0.015), (0.001, 0.02)], achsen(u, -Y) if False else np.stack([u, einheit(v) * 1.0, np.cross(u, einheit(v))], 1), 20)

    def laterne(s, p, h=0.42, r=0.12, kraft=45, an=True, haengt=True):
        """p = Mitte der Flamme"""
        p = np.asarray(p, float); e = s.n("eisen")
        for i in range(6): a = i * math.pi / 3; d = V(math.cos(a), 0, math.sin(a)); e.zug([p + d * r * 0.85 - Y * h * 0.4, p + d * r * 1.1 + Y * h * 0.35], 0.011, ecken=5)
        e.drehform(p, [(0.02, -h * 0.55), (r * 0.8, -h * 0.5), (r, -h * 0.4), (r * 0.8, -h * 0.38)], None, 6); e.drehform(p, [(r * 1.3, h * 0.33), (r * 1.25, h * 0.40), (r * 0.6, h * 0.62), (r * 0.25, h * 0.7), (r * 0.2, h * 0.8), (0.004, h * 0.86)], None, 6)
        if an: s.n("flamme").drehform(p, [(0.001, -h * 0.3), (r * 0.62, -h * 0.2), (r * 0.7, h * 0.05), (r * 0.4, h * 0.25), (0.001, h * 0.32)], None, 9); s.lampe(p - Y * 0.0, kraft)
    def wandlampe(s, p, n, kraft=48):
        n = einheit(n); p = np.asarray(p, float); s.n("eisen").zug([p, p + n * 0.2 + Y * 0.10, p + n * 0.42 + Y * 0.14, p + n * 0.46 + Y * 0.05], 0.016, ecken=6); s.n("eisen").zug([p - Y * 0.2, p + n * 0.15 - Y * 0.02, p + n * 0.36 + Y * 0.12], 0.011, ecken=6); s.laterne(p + n * 0.46 - Y * 0.22, 0.36, 0.10, kraft)
    def laternenpfahl(s, p, yaw=0.0, h=3.3, kraft=75):
        p = np.asarray(p, float); u = dreh(yaw) @ V(0, 0, 1); s.pfahl(p, h, 0.095, "grauholz", True); s.n("grauholz").balken(p + Y * (h - 0.22) - u * 0.35, p + Y * (h - 0.22) + u * 0.95, 0.10, 0.10); s.n("grauholz").balken(p + Y * (h - 0.85), p + Y * (h - 0.28) + u * 0.55, 0.07, 0.07)
        for i in range(3): a = i * 2.1 + 0.5; s.n("grauholz").balken(p + V(math.cos(a) * 0.5, 0, math.sin(a) * 0.5), p + Y * 0.75, 0.08, 0.08)
        s.n("eisen").zug([p + Y * (h - 0.28) + u * 0.8, p + Y * (h - 0.48) + u * 0.8], 0.008, ecken=5); s.laterne(p + Y * (h - 0.78) + u * 0.8, 0.46, 0.13, kraft)
    def kette(s, a, b, n=9, haengt=0.7, kraft=9):
        a, b = np.asarray(a, float), np.asarray(b, float); s.n("tau").tau(a, b, 0.014, haengt, 24)
        for i in range(n): t = (i + 0.7) / (n + 0.4); q = a + (b - a) * t - Y * 4 * haengt * t * (1 - t); s.n("eisen").zug([q, q - Y * 0.10], 0.006, ecken=4); s.laterne(q - Y * 0.24, 0.25, 0.07, kraft)

    # --- Boote ---
    def boot(s, p, yaw, l=6.0, b=2.1, h=1.05, neig=0.0, mast=0.0, stoff="rumpf", rand="blau", segel=None, nick=0.0):
        """Klinkerboot aus einzelnen Planken mit Spanten und Duchten. Bug nach +x, p = Kielmitte"""
        p = np.asarray(p, float); R = dreh(yaw) @ dreh(0, neig, nick); A = lambda v: p + np.asarray(v, float) @ R.T; gaenge, n = 8, 26; t = np.linspace(0, 1, n)
        def lage(q, g, aussen=1.0):   # g = 0 Kiel bis 1 Reling
            br = b / 2 * (np.sin(np.pi * np.clip(q * 0.86 + 0.14, 0, 1)) ** 0.62) * (1 if True else 0); sp = h * (1 + 0.55 * np.abs(2 * q - 0.9) ** 2.6); w = g * np.pi / 2; return np.stack([(q - 0.5) * l + 0.22 * l * 0.35 * np.where(q > 0.7, (q - 0.7) / 0.3, 0) * g, sp * (1 - np.cos(w) ** 1.15) * 0.98 + 0.02, br * np.sin(w) ** 0.72 * aussen], -1)
        for v in (-1, 1):
            for i in range(gaenge):
                g0, g1 = i / gaenge, (i + 1) / gaenge + 0.02; u0, u1 = lage(t, g0), lage(t, min(g1, 1.0)); u0, u1 = u0 * [1, 1, v], u1 * [1, 1, v]; d = V(0, 0, 0.035 * v); f = [u0 + d * 1.0, u1 + d * 0.35, u1 - d * 0.7, u0 - d * 0.2]; q = np.stack(f, 1); idx = np.array([[a * 4 + e, a * 4 + (e + 1) % 4, a * 4 + 4 + (e + 1) % 4, a * 4 + 4 + e] for a in range(n - 1) for e in range(4)]); idx = idx if v < 0 else idx[:, ::-1]
                s.n(rand if i == gaenge - 1 else stoff).roh(A(q.reshape(-1, 3)), [idx], None, np.stack([np.repeat(t * l, 4) + i * 7 + v * 31, np.tile([0, 0.12, 0.12, 0], n) + i, np.zeros(4 * n)], 1))
            s.n("holz").zug(A(lage(t, 1.0) * [1, 1, v] + [0, 0.02, 0]), 0.045, 0.035, ecken=4)
        for q in np.linspace(0.14, 0.86, 9): g = np.linspace(0, 1, 7); v = lage(np.full(7, q), g, 0.95); s.n("holz").zug(A(np.concatenate([(v * [1, 1, -1])[::-1], v[1:]]) + [0, 0.03, 0]), 0.03, 0.03, (1, 0, 0), 4)
        k = lage(t, 0.0); s.n(stoff).zug(A(np.concatenate([k - [0, 0.06, 0], [[l * 0.5 + 0.02 * l, h * 0.5, 0], [l * 0.5 + 0.09 * l, h * 1.75, 0]]])), 0.05, 0.06, (0, 0, 1), 4)
        for q in (0.24, 0.45, 0.68): v = lage(np.array([q]), 0.72)[0]; s.n("holz").balken(A(v * [1, 1, -0.97]), A(v * [1, 1, 0.97]), 0.26, 0.05, R @ Y)
        for i in range(5): z = (i - 2) * 0.2; s.n("holz").balken(A(V(-l * 0.32, 0.14, z)), A(V(l * 0.30, 0.14, z)), 0.17, 0.03, R @ Y)
        if mast:
            fu = V(l * 0.12, 0.1, 0); s.n("holz").zug(A([fu + V(0.02 * mast * q * q, mast * q, 0) for q in np.linspace(0, 1, 8)]), 0.085, ecken=10, spitz=np.linspace(1, 0.55, 8)); sp = fu + V(0.02 * mast, mast * 0.97, 0)
            for e in (V(-l * 0.2, h, b * 0.44), V(-l * 0.2, h, -b * 0.44), V(l * 0.02, h, b * 0.48), V(l * 0.02, h, -b * 0.48), V(l * 0.55, h * 1.5, 0), V(-l * 0.48, h * 1.3, 0)): s.n("tau").tau(A(sp), A(e), 0.013, 0.05)
            a, e = fu + V(-0.1, h + 0.75, 0), fu + V(-l * 0.52, h + 1.15, 0.12); s.n("holz").zug(A([a, (a + e) / 2, e]), 0.05, ecken=8); q = np.linspace(0, 1, 15); s.n(segel or "segel").zug(A([a + (e - a) * (0.05 + 0.88 * w) + V(0, 0.13 + 0.03 * math.sin(w * 24), 0.02 * math.sin(w * 17)) for w in q]), 0.15, 0.12, ecken=10, spitz=0.75 + 0.25 * np.sin(np.pi * q) + 0.07 * np.sin(q * 40))
            for w in np.linspace(0.1, 0.88, 6): c = A([a + (e - a) * w + V(0, 0.1, 0)])[0]; ax = R @ einheit(e - a); w2 = np.linspace(0, 2 * np.pi, 12); s1 = einheit(np.cross(ax, Y)); s2 = np.cross(ax, s1); s.n("tau").zug([c + s1 * math.cos(o) * 0.16 + s2 * math.sin(o) * 0.17 for o in w2], 0.012, ecken=5)
        return A

    def netzbahn(s, a, b, tief=1.4, n=34, m=16):
        """Fischernetz ueber eine Leine a-b gehaengt"""
        a, b = np.asarray(a, float), np.asarray(b, float); u = einheit(b - a); v = np.cross(u, Y); P = lambda x, y: a + (b - a) * x - Y * (tief * y * (0.85 + 0.15 * math.sin(x * 14)) + 0.18 * 4 * x * (1 - x)) + v * (0.10 * math.sin(x * 23 + y * 3) * y)
        for i in range(-m, n): s.n("netz").zug([P(np.clip((i + j) / n, 0, 1), j / m) for j in range(m + 1) if 0 <= i + j <= n] if sum(0 <= i + j <= n for j in range(m + 1)) > 1 else [P(0, 0), P(0.01, 0.01)], 0.006, ecken=4, zu_ende=False); s.n("netz").zug([P((i + m - j) / n, j / m) for j in range(m + 1) if 0 <= i + m - j <= n] if sum(0 <= i + m - j <= n for j in range(m + 1)) > 1 else [P(0, 0), P(0.01, 0.01)], 0.006, ecken=4, zu_ende=False)
        for i in range(8): s.n("apfel").drehform(P((i + 0.5) / 8, 0.98), [(0.001, -0.05), (0.05, 0), (0.001, 0.05)], None, 8)
    def ranke(s, p, u, n, breit, hoch, blaetter=900):
        """Efeu an einer Wand, unten dicht, oben licht"""
        p, u, n = map(lambda q: np.asarray(q, float), (p, u, n)); wege = []
        for i in range(max(int(breit * 3), 3)):
            x, y = zu(0, breit), 0.0; q = [(x, y)]
            while y < hoch * zu(0.55, 1.0): x += nz.Z.normal(0, 0.10); y += zu(0.08, 0.2); q.append((np.clip(x, 0, breit), y))
            wege.append(q); s.n("fachwerk").zug([p + u * a + Y * b + n * 0.03 for a, b in q] if len(q) > 1 else [p, p + Y * 0.1], 0.013, ecken=5)
        for i in range(blaetter): q = wege[i % len(wege)]; a, b = q[int(zu(0, len(q)))]; s.blatt("efeu", p + u * (a + nz.Z.normal(0, 0.13)) + Y * (b + nz.Z.normal(0, 0.10)) + n * zu(0.03, 0.17), 0.075)
    def gras(s, p, n=9, h=0.16):
        for i in range(n): a = zu(0, 6.28); d = V(math.cos(a), 0, math.sin(a)); q = np.asarray(p, float) + d * zu(0, 0.07); w = np.cross(d, Y) * 0.008; hh = h * zu(0.6, 1.4); s.n("gras").roh([q - w, q + w, q + Y * hh * 0.7 + d * hh * 0.25 + w * 0.6, q + Y * hh + d * hh * 0.6, q + Y * hh * 0.7 + d * hh * 0.25 - w * 0.6], [[[0, 1, 2, 3, 4]]])
    def fels(s, p, r=0.6, flach=0.6, stoff="fels"):
        n, m = 14, 9; k = int(zu(0, 999)); v = []
        for i in range(n + 1):
            a = (i % n) * 2 * np.pi / n; z = []
            for j in range(m): b = -0.5 + (j / (m - 1)) * (np.pi / 2 + 0.5); d = V(math.cos(a) * math.cos(b), math.sin(b) * flach, math.sin(a) * math.cos(b)); z.append(np.asarray(p, float) + d * r * (1 + 0.32 * float(rauschen(d[0] * 2 + d[1], d[2] * 2 - d[1], 1.0, k, 3))))
            v.append(z)
        s.n(stoff).gitter(np.array(v)[::-1])
    def treppe(s, a, b, breit, stufen, stoff="platten"):
        """Steintreppe von a (oben) nach b (unten)"""
        a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; f = einheit(V(d[0], 0, d[2])); q = np.cross(f, Y); t = math.hypot(d[0], d[2]) / stufen
        for i in range(stufen): c = a + d * (i + 0.5) / stufen; c[1] = a[1] + d[1] * (i + 1) / stufen; s.n(stoff).kaesten([c - Y * 0.35], [[breit, 0.7, t + 0.06]], achsen(q, f), 0.03, 0.01)
