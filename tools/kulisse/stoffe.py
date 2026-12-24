"""Stoffe fuer die Kulisse, alle gerechnet. Muster haften an der Welt (Stein, Putz, Schlick) oder am Teil (Holz, ueber lok)."""
import bpy
class K:
    """Kleiner Helfer, um Knoten kurz zu verdrahten"""
    def __init__(s, name):
        s.m = bpy.data.materials.new(name); s.m.use_nodes = True; s.t = s.m.node_tree; s.t.nodes.clear(); s.aus = s.t.nodes.new("ShaderNodeOutputMaterial"); s.b = s.t.nodes.new("ShaderNodeBsdfPrincipled"); s.t.links.new(s.b.outputs[0], s.aus.inputs[0])
    def n(s, art, werte=None, **ein):
        k = s.t.nodes.new("ShaderNode" + art)
        for a, w in ein.items(): setattr(k, a, w)
        for a, w in (werte or {}).items(): s.an(w, k.inputs[a])
        return k
    def an(s, w, ziel):
        if isinstance(w, bpy.types.NodeSocket): s.t.links.new(w, ziel)
        elif isinstance(w, bpy.types.Node): s.t.links.new(w.outputs[0], ziel)
        elif isinstance(w, tuple) and len(w) == 3 and ziel.type == "RGBA": ziel.default_value = (*w, 1)
        else: ziel.default_value = w
    def ton(s, i): a = s.n("Attribute", attribute_name="ton"); return s.n("SeparateXYZ", {0: a.outputs["Vector"]}).outputs[i]
    def ort(s, mass=(1, 1, 1), lok=False):
        q = s.n("Attribute", attribute_name="lok").outputs["Vector"] if lok else s.n("NewGeometry").outputs["Position"]; return s.n("Mapping", {"Vector": q, "Scale": mass}).outputs[0]
    def rausch(s, mass, detail=5.0, rauh=0.6, ort=None, verzerrt=0.0): return s.n("TexNoise", {"Vector": ort or s.ort(), "Scale": mass, "Detail": detail, "Roughness": rauh, "Distortion": verzerrt}).outputs[0]
    def stufe(s, w, a, b, c=0.0, d=1.0): return s.n("MapRange", {"Value": w, "From Min": a, "From Max": b, "To Min": c, "To Max": d}, clamp=True).outputs[0]
    def mal(s, a, b, art="MULTIPLY"): k = s.n("Math", operation=art); s.an(a, k.inputs[0]); s.an(b, k.inputs[1]); return k.outputs[0]
    def misch(s, f, a, b, art="MIX"): k = s.n("Mix", data_type="RGBA", blend_type=art); s.an(f, k.inputs[0]); s.an(a, k.inputs[6]); s.an(b, k.inputs[7]); return k.outputs[2]
    def verlauf(s, w, farben):
        k = s.n("ValToRGB", {0: w}); e = k.color_ramp.elements
        while len(e) < len(farben): e.new(0.5)
        for i, f in enumerate(farben): e[i].position = i / max(len(farben) - 1, 1); e[i].color = (*f, 1)
        return k.outputs[0]
    def oben(s): return s.n("SeparateXYZ", {0: s.n("NewGeometry").outputs["Normal"]}).outputs[2]
    def hoehe(s): return s.n("SeparateXYZ", {0: s.n("NewGeometry").outputs["Position"]}).outputs[2]
    def ecke(s, weit=0.25): return s.n("AmbientOcclusion", {"Distance": weit}, samples=4).outputs["AO"]
    def buckel(s, h, st=0.4, weit=0.02): s.an(s.n("Bump", {"Height": h, "Strength": st, "Distance": weit}).outputs[0], s.b.inputs["Normal"])
    def fertig(s, farbe, rauh=0.8, **rest):
        s.an(farbe, s.b.inputs["Base Color"]); s.an(rauh, s.b.inputs["Roughness"])
        for a, w in rest.items(): s.an(w, s.b.inputs[a.replace("_", " ")])
        return s.m

MOOS = [(0.022, 0.036, 0.012), (0.055, 0.078, 0.022), (0.105, 0.120, 0.036)]
def _moos(k, farbe, staerke, tief=None):
    """Moos auf allem, was nach oben zeigt, in Flecken"""
    f = k.stufe(k.rausch(0.75, 6.0, 0.68), 0.70 - staerke * 0.30, 0.78 - staerke * 0.26); o = k.stufe(k.oben(), 0.15, 0.7); m = k.mal(f, o)
    if tief is not None: m = k.mal(m, tief)
    return k.misch(k.mal(m, k.stufe(k.rausch(26.0, 3.0), 0.35, 0.55)), farbe, k.verlauf(k.rausch(9.0), MOOS))

def stein(name, farben, moos=0.4, nass=0.0, schlick=None, algen=None, boden=False):
    """Mauer- und Pflastersteine. schlick/algen = Hoehen, unter denen Dreck und Tang sitzen"""
    k = K(name); r = k.rausch(3.2, 6.0, 0.62); f = k.verlauf(k.ton(0), farben); f = k.misch(k.stufe(r, 0.3, 0.75, 0.0, 0.55), f, k.misch(0.5, f, (0.42, 0.36, 0.27)))
    f = k.misch(k.stufe(k.ton(1), 0.0, 1.0, 0.0, 0.5), f, (0.07, 0.075, 0.08), "MIX"); f = k.misch(k.stufe(k.rausch(14.0, 5.0, 0.7), 0.42, 0.7, 0.0, 0.45), f, (0.10, 0.085, 0.065)); a = k.ecke(0.16); f = k.misch(k.stufe(a, 0.25, 0.8, 0.75, 0.0), f, (0.035, 0.03, 0.026))
    if algen is not None: f = k.misch(k.mal(k.stufe(k.mal(k.hoehe(), k.mal(k.rausch(1.7), 1.6), "ADD"), algen - 0.2, algen + 1.3, 0.9, 0.0), k.stufe(k.rausch(7.0), 0.3, 0.6, 0.4, 1.0)), f, k.verlauf(k.rausch(5.0), [(0.018, 0.028, 0.012), (0.05, 0.07, 0.022), (0.085, 0.08, 0.035)]))
    if boden:   # Wege sind ausgetreten und hell, Winkel dunkel und feucht: grosse Flecken gegen das Einerlei
        f = k.misch(k.stufe(k.rausch(0.16, 5.0, 0.6), 0.44, 0.60, 0.62, 0.0), f, (0.040, 0.043, 0.050)); f = k.misch(k.stufe(k.rausch(0.42, 6.0, 0.7), 0.52, 0.68, 0.0, 0.42), f, (0.15, 0.115, 0.075))
    f = _moos(k, f, moos); k.buckel(k.mal(k.rausch(11.0, 8.0, 0.68), k.mal(k.rausch(42.0, 4.0), 0.3), "ADD"), 0.55, 0.03)
    rauh = k.stufe(k.rausch(0.8, 4.0), 0.45, 0.62, 0.82, 0.82 - nass * 0.62) if nass else 0.86; return k.fertig(f, rauh)

def holz(name, farben, moos=0.0, alt=0.5, rauh=0.72, farbig=None):
    """Maserung laeuft entlang des Teils. farbig = (Farbe, Deckkraft) fuer abgeblaetterten Anstrich"""
    k = K(name); l = k.ort((0.9, 14.0, 14.0), True); g = k.rausch(1.4, 7.0, 0.65, l, 0.6); f = k.verlauf(k.ton(0), farben); f = k.misch(k.stufe(g, 0.34, 0.62, 0.75, 0.0), f, tuple(q * 0.28 for q in farben[0])); f = k.misch(k.mal(k.stufe(k.rausch(3.0, 5.0, 0.6, l), 0.5, 0.75), alt), f, (0.34, 0.31, 0.26))
    if farbig: f = k.misch(k.stufe(k.mal(k.rausch(6.0, 6.0, 0.7, k.ort((0.5, 2.5, 2.5), True)), k.mal(k.ton(1), 0.15), "ADD"), 0.44, 0.50, farbig[1], 0.0), f, farbig[0])
    f = k.misch(k.stufe(k.ecke(0.12), 0.2, 0.8, 0.7, 0.0), f, (0.02, 0.015, 0.012))
    if moos: f = _moos(k, f, moos)
    k.buckel(g, 0.5, 0.012); return k.fertig(f, rauh)

def putz(name, farben, dreck=0.5):
    """Lehmputz: fleckig, unten und in den Ecken dunkel, an manchen Stellen bis auf den Lehm abgeplatzt"""
    k = K(name); f = k.verlauf(k.stufe(k.rausch(0.7, 5.0, 0.6), 0.3, 0.7), farben); f = k.misch(k.stufe(k.rausch(4.5, 7.0, 0.7, k.ort((1.6, 1.6, 0.35))), 0.47, 0.72, 0.0, dreck), f, (0.17, 0.13, 0.085)); f = k.misch(k.stufe(k.ecke(0.5), 0.25, 0.95, 0.8, 0.0), f, (0.10, 0.075, 0.05))
    ab = k.stufe(k.rausch(1.3, 8.0, 0.62), 0.655, 0.665); f = k.misch(ab, f, k.verlauf(k.rausch(9.0), [(0.14, 0.085, 0.05), (0.25, 0.16, 0.10)])); riss = k.stufe(k.n("TexVoronoi", {"Vector": k.ort(), "Scale": 1.3}, feature="DISTANCE_TO_EDGE").outputs[0], 0.0, 0.012, 0.55, 0.0); f = k.misch(k.mal(riss, k.stufe(k.rausch(0.9), 0.5, 0.6)), f, (0.08, 0.06, 0.045))
    k.buckel(k.mal(k.rausch(9.0, 8.0, 0.65), k.mal(ab, -0.8), "ADD"), 0.45, 0.03); return k.fertig(f, 0.92)

def schiefer(name, farben, moos=0.6):
    k = K(name); f = k.verlauf(k.ton(0), farben); f = k.misch(k.stufe(k.rausch(8.0, 6.0, 0.7), 0.4, 0.7, 0.0, 0.5), f, (0.055, 0.05, 0.05)); f = k.misch(k.stufe(k.ton(1), 0.82, 0.95, 0.0, 0.7), f, (0.20, 0.11, 0.06)); f = k.misch(k.stufe(k.rausch(20.0, 3.0), 0.60, 0.68, 0.0, 0.55), f, (0.32, 0.32, 0.24))
    f = k.misch(k.stufe(k.ecke(0.1), 0.2, 0.8, 0.7, 0.0), f, (0.015, 0.015, 0.018)); f = _moos(k, f, moos); k.buckel(k.rausch(16.0, 7.0, 0.7), 0.4, 0.015); return k.fertig(f, k.stufe(k.rausch(2.0), 0.4, 0.65, 0.62, 0.42))

def schlick(name, spiegel=-3.0):
    """Hafengrund bei Ebbe: dunkel, wellig, nass glaenzend in den Senken"""
    k = K(name); h = k.hoehe(); n = k.rausch(2.4, 7.0, 0.62); f = k.verlauf(k.stufe(n, 0.3, 0.72), [(0.040, 0.030, 0.022), (0.085, 0.066, 0.047), (0.165, 0.130, 0.090)]); f = k.misch(k.stufe(k.rausch(0.45, 5.0, 0.6), 0.56, 0.7, 0.0, 0.7), f, k.verlauf(k.rausch(11.0), [(0.03, 0.045, 0.016), (0.09, 0.115, 0.035)]))
    nass = k.stufe(k.mal(h, k.mal(k.rausch(3.0), 0.10), "ADD"), spiegel + 0.05, spiegel + 0.20, 1.0, 0.0); f = k.misch(k.mal(nass, 0.65), f, (0.022, 0.020, 0.019)); w = k.n("TexWave", {"Vector": k.ort((1.0, 1.0, 1.0)), "Scale": 1.3, "Distortion": 9.0, "Detail": 3.0, "Detail Scale": 1.2}).outputs[1]
    k.buckel(k.mal(k.mal(w, k.stufe(k.rausch(0.35), 0.45, 0.6)), k.rausch(14.0, 8.0, 0.7), "ADD"), 0.6, 0.05); return k.fertig(f, k.stufe(nass, 0.0, 1.0, 0.62, 0.16))

def wasser(name, farbe=(0.020, 0.032, 0.036), wellen=0.05):
    k = K(name); k.buckel(k.rausch(2.6, 4.0, 0.55, k.ort((1.0, 2.2, 1.0))), wellen, 0.05); return k.fertig(farbe, k.stufe(k.rausch(1.1, 4.0), 0.4, 0.65, 0.04, 0.16), Specular_IOR_Level=1.0, IOR=1.6)

def stoffbahn(name, farbe, streif=None):
    k = K(name); l = k.ort((1, 1, 1), True); f = k.misch(k.stufe(k.rausch(1.6, 6.0), 0.35, 0.7, 0.0, 0.6), farbe, tuple(q * 0.45 for q in farbe))
    if streif: x = k.n("SeparateXYZ", {0: l}).outputs[0]; f = k.misch(k.mal(k.mal(k.mal(x, 2.2), 1.0, "PINGPONG"), 0.5, "GREATER_THAN"), f, streif)
    f = k.misch(k.stufe(k.ecke(0.3), 0.3, 0.9, 0.5, 0.0), f, tuple(q * 0.2 for q in farbe)); f = k.misch(k.stufe(k.rausch(5.0, 6.0, 0.7), 0.55, 0.75, 0.0, 0.4), f, (0.30, 0.25, 0.18)); k.buckel(k.rausch(70.0, 2.0), 0.25, 0.004)
    m = k.fertig(f, 0.95); d = k.n("BsdfTranslucent", {"Color": f}); x = k.n("MixShader", {0: 0.25}); k.t.links.new(k.b.outputs[0], x.inputs[1]); k.t.links.new(d.outputs[0], x.inputs[2]); k.t.links.new(x.outputs[0], k.aus.inputs[0]); return m

def metall(name, farbe=(0.10, 0.095, 0.09), rost=0.5):
    k = K(name); f = k.misch(k.stufe(k.rausch(7.0, 7.0, 0.7), 0.45, 0.65, 0.0, rost), farbe, k.verlauf(k.rausch(20.0), [(0.09, 0.035, 0.015), (0.26, 0.11, 0.045)])); k.buckel(k.rausch(18.0, 5.0), 0.3, 0.01); return k.fertig(f, 0.55, Metallic=0.6)

def leucht(name, farbe, kraft):
    k = K(name); k.b.inputs["Emission Strength"].default_value = kraft; f = k.misch(k.stufe(k.rausch(2.3, 3.0), 0.35, 0.65, 0.0, 0.6), farbe, tuple(q * w for q, w in zip(farbe, (0.75, 0.5, 0.3)))); k.an(f, k.b.inputs["Emission Color"]); return k.fertig(tuple(q * 0.2 for q in farbe), 0.3)

def einfach(name, farbe, rauh=0.7, streu=0.3):
    k = K(name); return k.fertig(k.misch(k.stufe(k.ton(0), 0, 1, 0, streu * 2), farbe, tuple(q * 0.4 for q in farbe)), rauh)
def laub(name, farben):
    k = K(name); f = k.verlauf(k.ton(0), farben); m = k.fertig(f, 0.65); d = k.n("BsdfTranslucent", {"Color": f}); x = k.n("MixShader", {0: 0.4}); k.t.links.new(k.b.outputs[0], x.inputs[1]); k.t.links.new(d.outputs[0], x.inputs[2]); k.t.links.new(x.outputs[0], k.aus.inputs[0]); return m
