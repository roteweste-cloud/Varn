"""Netze aus Rechnung: viele kleine Teile (Steine, Bretter, Taue) je Stoff in einem Gitter gesammelt.
Alle Masse in Spielachsen (x rechts, y hoch, z nach vorn). Jeder Punkt traegt ton (zwei Zufallszahlen und eine Marke) und lok (Lage im Teil, lange Achse zuerst)."""
import bpy, math
import numpy as np
Z = np.random.default_rng(7)
def saat(n):
    global Z
    Z = np.random.default_rng(n)
def zu(a, b, n=None): return Z.uniform(a, b, n)
def V(*a): return np.array(a, float)
def einheit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def dreh(yaw=0.0, nick=0.0, roll=0.0):
    """Grad. yaw um die Hochachse, nick um x, roll um z"""
    a, b, c = map(math.radians, (yaw, nick, roll)); ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]]) @ np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])
def achsen(u, n):
    """Drehung, deren x-Achse u und z-Achse n ist"""
    u, n = einheit(u), einheit(n); return np.stack([u, np.cross(n, u), n], 1)

# Gefaster Quader: 24 Punkte, 26 Flaechen
_E = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)
_VS = np.repeat(_E, 3, 0); _VA = np.tile(np.eye(3), (8, 1))
def _flaechen():
    ix = {(tuple(e.astype(int)), a): i * 3 + a for i, e in enumerate(_E) for a in range(3)}; q, t = [], []
    def rein(pk, li):
        p = np.array([_VS[i] * (1 - 0.2 * (1 - _VA[i])) for i in pk]); n = np.cross(p[1] - p[0], p[2] - p[0])
        li.append(pk if n @ p.mean(0) > 0 else pk[::-1])
    for a in range(3):
        b, c = [k for k in range(3) if k != a]
        for s in (-1, 1):
            r = []
            for sb, sc in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                e = [0, 0, 0]; e[a], e[b], e[c] = s, sb, sc; r.append(ix[(tuple(e), a)])
            rein(r, q)
        for sb in (-1, 1):
            for sc in (-1, 1):
                e0, e1 = [0, 0, 0], [0, 0, 0]; e0[a], e1[a] = -1, 1
                for e in (e0, e1): e[b], e[c] = sb, sc
                rein([ix[(tuple(e0), b)], ix[(tuple(e1), b)], ix[(tuple(e1), c)], ix[(tuple(e0), c)]], q)
    for e in _E.astype(int): rein([ix[(tuple(e), 0)], ix[(tuple(e), 1)], ix[(tuple(e), 2)]], t)
    return np.array(q), np.array(t)
_QQ, _QT = _flaechen()

class Netz:
    def __init__(self, name, stoff, glatt=False, gruppe=None): self.name, self.stoff, self.glatt, self.gruppe = name, stoff, glatt, gruppe; self.v, self.t, self.l, self.f, self.n = [], [], [], [], 0
    def roh(self, v, flaechen, ton=None, lok=None, marke=0.0):
        """v = Punkte, flaechen = Liste von Feldern (m, k) mit k Ecken"""
        v = np.asarray(v, float).reshape(-1, 3); k = len(v)
        if ton is None: ton = np.broadcast_to([zu(0, 1), zu(0, 1), marke], (k, 3))
        self.v.append(v); self.t.append(np.asarray(ton, float).reshape(-1, 3)); self.l.append(np.asarray(v if lok is None else lok, float).reshape(-1, 3))
        for f in flaechen:
            f = np.asarray(f, int)
            if f.size: self.f.append(f + self.n)
        self.n += k; return self
    def kaesten(self, m, gr, R=None, fase=0.02, wackel=0.0, ton=None, marke=0.0):
        """Viele gefaste Quader. m = Mitten (n,3), gr = volle Masse, R = Drehungen (n,3,3) oder eine"""
        m = np.atleast_2d(np.asarray(m, float)); n = len(m); h = np.broadcast_to(np.asarray(gr, float) * 0.5, (n, 3)); R = np.broadcast_to(np.eye(3) if R is None else np.asarray(R, float), (n, 3, 3))
        r = np.minimum(np.broadcast_to(np.asarray(fase, float), (n,)), h.min(1) * 0.9)[:, None, None]
        p = _VS[None] * h[:, None] - r * _VS[None] * (1 - _VA[None])
        if np.any(np.asarray(wackel) > 0): w = np.broadcast_to(np.asarray(wackel, float), (n,)); p = p + np.repeat(Z.normal(0, 1, (n, 8, 3)) * w[:, None, None], 3, 1)
        ordn = np.argsort(-h, 1); lok = np.take_along_axis(p, ordn[:, None, :].repeat(24, 1), 2) + Z.uniform(0, 90, (n, 1, 3))
        v = np.einsum("nij,nkj->nki", R, p) + m[:, None]
        if ton is None: ton = np.concatenate([Z.uniform(0, 1, (n, 2)), np.full((n, 1), marke)], 1)
        o = (np.arange(n) * 24)[:, None, None]
        return self.roh(v, [(_QQ[None] + o).reshape(-1, 4), (_QT[None] + o).reshape(-1, 3)], np.repeat(ton, 24, 0), lok)
    def kasten(self, m, gr, R=None, fase=0.02, wackel=0.0, marke=0.0): return self.kaesten([m], [gr], None if R is None else [R], fase, wackel, None, marke)
    def balken(self, a, b, breit, dick, oben=(0, 1, 0), fase=0.018, krumm=0.0, marke=0.0, teile=1):
        """Holz von a nach b, dick entlang oben. krumm biegt es leicht durch"""
        a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; l = np.linalg.norm(d); u = d / max(l, 1e-6); s = np.cross(u, einheit(oben))
        if np.linalg.norm(s) < 0.05: s = np.cross(u, (1, 0, 0.3))
        s = einheit(s); o = np.cross(s, u)
        if krumm == 0.0: return self.kaesten([(a + b) / 2], [[l, dick, breit]], [np.stack([u, o, s], 1)], fase, 0.006, None, marke)
        n = max(int(l / 0.45), 3); k = zu(-krumm, krumm, 2); t = np.linspace(0, 1, n + 1); w = np.sin(np.pi * t)
        return self.zug([a + d * q + s * k[0] * g + o * k[1] * g for q, g in zip(t, w)], breit / 2, dick / 2, oben, 4, marke=marke)
    def zug(self, punkte, r, r2=None, oben=(0, 1, 0), ecken=8, zu_ende=True, marke=0.0, spitz=None, seil=0.0):
        """Profil entlang eines Wegs: runde Taue und Masten (ecken>4) oder rechteckige Balken (ecken=4). spitz = Faktoren je Punkt"""
        p = np.asarray(punkte, float); n = len(p); r2 = r if r2 is None else r2; tan = np.gradient(p, axis=0); tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-9)
        s = np.cross(tan, np.broadcast_to(einheit(oben), tan.shape)); schwach = np.linalg.norm(s, axis=1) < 0.08; s[schwach] = np.cross(tan[schwach], (1, 0.0, 0.31)); s /= np.linalg.norm(s, axis=1, keepdims=True); o = np.cross(s, tan)
        if ecken == 4:
            f = 0.82; wk = np.array([[-1, -f], [-f, -1], [f, -1], [1, -f], [1, f], [f, 1], [-f, 1], [-1, f]]); k = 8
        else: k = ecken; w = np.arange(k) * 2 * np.pi / k; wk = np.stack([np.cos(w), np.sin(w)], 1)
        sp = np.ones(n) if spitz is None else np.asarray(spitz, float); weg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        v = p[:, None] + (s[:, None] * wk[None, :, :1] * r + o[:, None] * wk[None, :, 1:] * r2) * sp[:, None, None]; z0 = zu(0, 90)
        lok = np.stack([np.broadcast_to(weg[:, None], (n, k)) + z0, np.broadcast_to(wk[None, :, 0] * r, (n, k)) + z0, np.broadcast_to(wk[None, :, 1] * r2, (n, k))], -1)
        i = np.arange(n - 1)[:, None] * k; j = np.arange(k)[None]; q = np.stack([i + j, i + k + j, i + k + (j + 1) % k, i + (j + 1) % k], -1).reshape(-1, 4)[:, ::-1]; fl = [q]
        if zu_ende: fl += [np.arange(k)[None], (np.arange(k)[::-1] + (n - 1) * k)[None]]
        # Umlaufsinn pruefen
        t = q[0]; nn = np.cross(v.reshape(-1, 3)[t[1]] - v.reshape(-1, 3)[t[0]], v.reshape(-1, 3)[t[2]] - v.reshape(-1, 3)[t[0]])
        if nn @ (v.reshape(-1, 3)[t].mean(0) - (p[0] + p[1]) / 2) < 0: fl = [f[:, ::-1] for f in fl]
        return self.roh(v, fl, None, lok, marke)
    def tau(self, a, b, r=0.02, haengt=0.3, n=14, marke=0.0):
        a, b = np.asarray(a, float), np.asarray(b, float); t = np.linspace(0, 1, n)[:, None]; return self.zug(a + (b - a) * t - V(0, 1, 0) * 4 * haengt * t * (1 - t), r, ecken=7, marke=marke)
    def drehform(self, m, profil, R=None, n=16, marke=0.0):
        """profil = [(Radius, Hoehe)]"""
        pr = np.asarray(profil, float); w = np.arange(n) * 2 * np.pi / n; k = len(pr); v = np.stack([pr[:, None, 0] * np.cos(w), np.broadcast_to(pr[:, None, 1], (k, n)), pr[:, None, 0] * np.sin(w)], -1).reshape(-1, 3); lok = v[:, [1, 0, 2]] + zu(0, 90)
        i = np.arange(k - 1)[:, None] * n; j = np.arange(n)[None]; q = np.stack([i + j, i + n + j, i + n + (j + 1) % n, i + (j + 1) % n], -1).reshape(-1, 4)
        deckel = ([np.arange(n)[None]] if pr[0, 0] > 0.01 and abs(pr[0, 1] - pr[1, 1]) > 1e-4 else []) + ([(np.arange(n)[::-1] + (k - 1) * n)[None]] if pr[-1, 0] > 0.01 and abs(pr[-1, 1] - pr[-2, 1]) > 1e-4 else [])
        return self.roh((v @ (np.eye(3) if R is None else R).T) + np.asarray(m, float), [q] + deckel, None, lok, marke)
    def gitter(self, p, marke=0.0, doppelt=False):
        """Flaeche aus einem Punktfeld (n, m, 3)"""
        p = np.asarray(p, float); n, m = p.shape[:2]; i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij"); a = (i * m + j).ravel(); q = np.stack([a, a + 1, a + m + 1, a + m], -1); u, w = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij")
        return self.roh(p, [q], None, np.stack([u * np.linalg.norm(p[-1, 0] - p[0, 0]), w * np.linalg.norm(p[0, -1] - p[0, 0]), 0 * u], -1), marke)
    def platte(self, ecken, n, dick, marke=0.0):
        """Vieleck (gegen den Uhrzeigersinn von n aus gesehen), um dick nach hinten verlaengert"""
        e = np.asarray(ecken, float); k = len(e); n = einheit(n); nn = np.zeros(3)
        for i in range(k): nn += np.cross(e[i], e[(i + 1) % k])
        if nn @ n < 0: e = e[::-1]
        v = np.concatenate([e, e - n * dick]); s = np.array([[i, i + k, (i + 1) % k + k, (i + 1) % k] for i in range(k)]); return self.roh(v, [np.arange(k)[None], (np.arange(k)[::-1] + k)[None], s], None, v, marke)
    def fertig(self):
        if not self.n: return None
        v = np.concatenate(self.v); f = self.f; me = bpy.data.meshes.new(self.name); lp = np.concatenate([q.ravel() for q in f]); zahl = np.concatenate([np.full(len(q), q.shape[1]) for q in f]); st = np.concatenate([[0], np.cumsum(zahl)[:-1]])
        me.vertices.add(len(v)); me.vertices.foreach_set("co", np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1).astype(np.float32).ravel()); me.loops.add(len(lp)); me.loops.foreach_set("vertex_index", lp.astype(np.int32)); me.polygons.add(len(st)); me.polygons.foreach_set("loop_start", st.astype(np.int32))
        me.update(calc_edges=True)
        if self.glatt: me.polygons.foreach_set("use_smooth", np.ones(len(st), bool))
        for n, d in (("ton", self.t), ("lok", self.l)): a = me.attributes.new(n, "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", np.concatenate(d).astype(np.float32).ravel())
        me.materials.append(self.stoff); o = bpy.data.objects.new(self.name, me); bpy.context.scene.collection.objects.link(o)
        if self.gruppe: o.lightgroup = self.gruppe
        return o

def rauschen(x, z, mass=1.0, keim=0, okt=4):
    """Weiches Wertrauschen, etwa -1..1"""
    x, z = np.asarray(x, float) / mass + keim * 17.3, np.asarray(z, float) / mass - keim * 9.1; r, a, s = 0.0, 1.0, 0.0
    def h(i, j): q = np.sin(i * 127.1 + j * 311.7 + keim * 7.7) * 43758.5453; return q - np.floor(q)
    for _ in range(okt):
        i, j = np.floor(x), np.floor(z); u, w = x - i, z - j; u, w = u * u * (3 - 2 * u), w * w * (3 - 2 * w)
        r = r + a * ((h(i, j) * (1 - u) + h(i + 1, j) * u) * (1 - w) + (h(i, j + 1) * (1 - u) + h(i + 1, j + 1) * u) * w); s += a; a *= 0.5; x, z = x * 2.03 + 5.1, z * 2.03 - 3.7
    return r / s * 2 - 1

def zellen(punkte):
    """Voronoizellen zu 2D-Punkten: Liste (Index, Ecken gegen den Uhrzeigersinn), offene Randzellen entfallen"""
    from mathutils.geometry import delaunay_2d_cdt
    p = np.asarray(punkte, float); r = delaunay_2d_cdt([tuple(q) for q in p], [], [], 0, 1e-6); pk = np.array([tuple(q) for q in r[0]]); d = np.array(r[2]); her = [o[0] if o else -1 for o in r[3]]
    a, b, c = pk[d[:, 0]], pk[d[:, 1]], pk[d[:, 2]]; n = 2 * ((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])); B, D = b - a, c - a; bq, dq = (B ** 2).sum(1), (D ** 2).sum(1); n = np.where(np.abs(n) < 1e-12, 1e-12, n)
    um = a + np.stack([D[:, 1] * bq - B[:, 1] * dq, B[:, 0] * dq - D[:, 0] * bq], 1) / n[:, None]; an = [[] for _ in pk]
    for i, t in enumerate(d):
        for k in t: an[k].append(i)
    aus = []
    for i, li in enumerate(an):
        if len(li) < 3 or her[i] < 0: continue
        w = d[li]; nb = np.unique(w[w != i], return_counts=True)[1]
        if (nb == 1).any(): continue
        e = um[li]; aus.append((her[i], e[np.argsort(np.arctan2(e[:, 1] - pk[i][1], e[:, 0] - pk[i][0]))]))
    return aus
