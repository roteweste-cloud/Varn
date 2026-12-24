"""Rechnet die Kulisse eines Orts mit Blender in Streifen und legt die Ebenen als .npy ab.
blender -b --factory-startup -P tools/kulisse/rechne.py -- <ort> <ziel> [--ppm 96] [--proben 64] [--feld sx0,sy0,sx1,sy1] [--rohbau datei.json] [--nur r,c;r,c] [--schau]
Achsen wie im Spiel: x rechts, y hoch, z nach vorn. In Blender (x, -z, y). Der Blick ist fest: 50 Grad nach unten, 45 Grad gedreht."""
import bpy, sys, os, math, json, time, importlib
import numpy as np
from mathutils import Matrix, Vector
HIER = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HIER, os.path.join(HIER, "orte")]
A = sys.argv[sys.argv.index("--") + 1:]
def wahl(n, sonst): return A[A.index(n) + 1] if n in A else sonst
ORT, ZIEL = A[0], os.path.abspath(A[1]); PPM = float(wahl("--ppm", 96)); PROBEN = int(wahl("--proben", 64)); KACHEL = int(wahl("--stueck", 1024)); RAND = 32
S, C, Q = math.sin(math.radians(50)), math.cos(math.radians(50)), math.sqrt(0.5)
RE, HO, HI = Vector((Q, Q, 0)), Vector((-S * Q, S * Q, C)), Vector((C * Q, -C * Q, S))   # rechts, hoch, zum Auge
def schirm(x, y, z):
    v = Vector((x, -z, y)); return v.dot(RE), v.dot(HO)
BEL = 1.0
GRUPPEN = ["haupt", "grund", "flacker", "schalt"]

def szene():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    s.render.engine = "CYCLES"; c = s.cycles; c.device = "CPU"; c.samples = PROBEN; c.use_adaptive_sampling = True; c.adaptive_threshold = 0.03; c.use_denoising = False
    c.max_bounces = 5; c.diffuse_bounces = 3; c.glossy_bounces = 2; c.transmission_bounces = 2; c.transparent_max_bounces = 8; c.caustics_reflective = False; c.caustics_refractive = False; c.sample_clamp_indirect = 4.0; c.blur_glossy = 1.0
    s.render.use_persistent_data = True; s.view_settings.view_transform = "Raw"; s.render.film_transparent = False; s.render.threads_mode = "AUTO"
    for g in GRUPPEN: s.view_layers[0].lightgroups.add(name=g)
    return s

def kamera(s, feld):
    x0, y0, x1, y1 = feld; b, h = x1 - x0, y1 - y0; d = bpy.data.cameras.new("Auge"); d.type = "ORTHO"; d.ortho_scale = max(b, h); d.clip_end = 600; o = bpy.data.objects.new("Auge", d); s.collection.objects.link(o)
    m = Matrix((RE, HO, HI)).transposed().to_4x4(); m.translation = RE * (x0 + x1) / 2 + HO * (y0 + y1) / 2 + HI * 250; o.matrix_world = m; s.camera = o
    s.render.resolution_x, s.render.resolution_y = round(b * PPM), round(h * PPM); s.render.resolution_percentage = 100; return s.render.resolution_x, s.render.resolution_y

def knoten(s, genau):
    """Ausgabe der Ebenen, die farbigen entrauscht"""
    s.use_nodes = True; t = s.node_tree; t.nodes.clear(); rl = t.nodes.new("CompositorNodeRLayers"); f = t.nodes.new("CompositorNodeOutputFile"); f.format.file_format = "OPEN_EXR_MULTILAYER"; f.format.color_depth = "32"; f.format.exr_codec = "ZIP"
    f.base_path = os.path.join(ZIEL, "_stueck_"); f.file_slots.clear() if hasattr(f, "file_slots") else None; f.layer_slots.clear(); t.nodes.new("CompositorNodeComposite")
    def dazu(name, aus):
        f.layer_slots.new(name); t.links.new(aus, f.inputs[name])
    if genau:
        dazu("ort", rl.outputs["Position"]); dazu("normal", rl.outputs["Normal"]); dazu("albedo", rl.outputs["DiffCol"])
    else:
        for n, p in [("bild", "Image")] + [(g, "Combined_" + g) for g in GRUPPEN if g != "grund"]:
            e = t.nodes.new("CompositorNodeDenoise"); e.prefilter = "ACCURATE" if n == "bild" else "FAST"; t.links.new(rl.outputs[p], e.inputs["Image"]); t.links.new(rl.outputs["Denoising Normal"], e.inputs["Normal"]); t.links.new(rl.outputs["Denoising Albedo"], e.inputs["Albedo"]); dazu(n, e.outputs["Image"])

def lies(pfad):
    import OpenImageIO as oiio
    e = oiio.ImageInput.open(pfad); r = {}; sub = 0
    while e.seek_subimage(sub, 0):
        sp = e.spec(); a = e.read_image(sub, 0, 0, sp.nchannels, "float"); a = np.asarray(a).reshape(sp.height, sp.width, sp.nchannels)
        for i, n in enumerate(sp.channelnames):
            q = n.split("."); r.setdefault(q[0] if len(q) > 1 else sp.getattribute("name"), {})[q[-1]] = a[..., i]
        sub += 1
    e.close(); return {k: np.stack([v[c] for c in (("X", "Y", "Z") if "X" in v else ("R", "G", "B"))], -1) for k, v in r.items()}

def rechne(s, feld):
    os.makedirs(ZIEL, exist_ok=True); b, h = kamera(s, feld); vl = s.view_layers[0]; vl.use_pass_position = vl.use_pass_normal = vl.use_pass_diffuse_color = True; vl.cycles.denoising_store_passes = True
    s.render.use_border = s.render.use_crop_to_border = True; r = s.render; info = {"feld": feld, "ppm": PPM, "groesse": [b, h], "proben": PROBEN, "belichtung": BEL}; json.dump(info, open(os.path.join(ZIEL, "info.json"), "w"))
    def feldspeicher(n, k):
        p = os.path.join(ZIEL, n + ".npy")
        return np.lib.format.open_memmap(p, "r+" if os.path.exists(p) and "--nur" in A else "w+", dtype=np.float16 if n != "hoehe" else np.float32, shape=(h, b, k) if k > 1 else (h, b))
    L = {n: feldspeicher(n, 3) for n in ["bild", "haupt", "flacker", "schalt", "normal", "albedo"]}; L["hoehe"] = feldspeicher("hoehe", 1)
    nur = {tuple(map(int, q.split(","))) for q in wahl("--nur", "").split(";") if q}; t0 = time.time(); anz = math.ceil(h / KACHEL) * math.ceil(b / KACHEL); i = 0
    for z in range(math.ceil(h / KACHEL)):
        for c in range(math.ceil(b / KACHEL)):
            if nur and (z, c) not in nur: continue
            i += 1; x0, y0 = c * KACHEL, z * KACHEL; x1, y1 = min(b, x0 + KACHEL), min(h, y0 + KACHEL); u0, v0, u1, v1 = max(0, x0 - RAND), max(0, y0 - RAND), min(b, x1 + RAND), min(h, y1 + RAND)
            r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = u0 / b, u1 / b, 1 - v1 / h, 1 - v0 / h
            for genau in (True, False):
                knoten(s, genau); s.cycles.samples = 1 if genau else PROBEN; s.cycles.pixel_filter_type = "BOX" if genau else "BLACKMAN_HARRIS"; s.cycles.filter_width = 0.01 if genau else 1.35
                for f in os.listdir(ZIEL):
                    if f.startswith("_stueck_"): os.remove(os.path.join(ZIEL, f))
                bpy.ops.render.render(); e = lies(os.path.join(ZIEL, [f for f in os.listdir(ZIEL) if f.startswith("_stueck_")][0]))
                for n, a in e.items():
                    a = a[y0 - v0:y0 - v0 + y1 - y0, x0 - u0:x0 - u0 + x1 - x0]
                    if n == "ort": L["hoehe"][y0:y1, x0:x1] = a[..., 2]
                    elif n == "normal": L[n][y0:y1, x0:x1] = np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1)   # Weltachsen des Spiels
                    elif n in L: L[n][y0:y1, x0:x1] = np.clip(a, 0, 1000)
            print("STUECK %d/%d fertig nach %.0f s" % (i, len(nur) or anz, time.time() - t0), flush=True)
    for a in L.values(): a.flush()
    for f in os.listdir(ZIEL):
        if f.startswith("_stueck_"): os.remove(os.path.join(ZIEL, f))
    info["sekunden"] = time.time() - t0; json.dump(info, open(os.path.join(ZIEL, "info.json"), "w"))

if __name__ == "__main__":
    s = szene(); m = importlib.import_module(ORT); roh = json.load(open(wahl("--rohbau", ""))) if "--rohbau" in A else None
    t = time.time(); feld = m.baue(s, roh); BEL = getattr(m, "BELICHTUNG", 1.0); print("GEBAUT in %.0f s, %d Objekte" % (time.time() - t, len(s.objects)), flush=True)
    if hasattr(m, "PLAN"): os.makedirs(ZIEL, exist_ok=True); m.PLAN["mischung"] = getattr(m, "MISCHUNG", [1, 1, 1, 1]); json.dump(m.PLAN, open(os.path.join(ZIEL, "plan.json"), "w"))
    if "--nurplan" in A: sys.exit()
    if "--feld" in A: feld = [float(q) for q in wahl("--feld", "").split(",")]
    if "--blend" in A: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ZIEL, ORT + ".blend"))
    rechne(s, feld); print("FERTIG", flush=True)
