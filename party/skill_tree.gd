class_name SkillTree
## Grosser radialer Baum je Klasse. Jeder Pfad waechst in drei Leitern mit zwei Spuren nach aussen, dazu Raeder um grosse Knoten.
## Drei Ringe verbinden Nachbarn: b innen (mit Stiel zur Synergie), r in der Mitte, o aussen.
## Knotenarten: start, klein, mittel, gross, regel, skill, synergie, attribut
const MITTE := "mitte"
## So hoch, dass Synergie und Endfaehigkeit zusammen immer mehr als die 45 Punkte des Prologs kosten
const SYNERGIE_BRAUCHT := 14
const RADIUS := 1486.0
const ATTR := ["kraft", "gewandt", "geist", "zaeh", "gespuer"]
static var _cache := {}
var klasse := ""
var nodes := {}          # id -> {id, art, pos, pfad, name, mods, extra, skill, tiefe}
var links := {}          # id -> [ids]
var pfade: Array = []
var kacheln: Array = []   # Namen der Bilder je Pfad, bei geliehenen Pfaden die der Klasse

## Baeume der Klassen und der Gefaehrten, die einen eigenen haben
static func klassen() -> Array: return PathsHero.D.keys() + PathsParty.D.keys()
static func alle() -> Array: return klassen() + PathsEigen.D.keys()
static func quelle(k: String) -> Dictionary: return PathsHero.D[k] if PathsHero.D.has(k) else (PathsParty.D[k] if PathsParty.D.has(k) else PathsEigen.baum(k))
static func fuer(k: String) -> SkillTree:
	if not _cache.has(k):
		var t := SkillTree.new(); t.klasse = k; t._bauen(quelle(k)); _cache[k] = t
	return _cache[k]

func _neu(id: String, art: String, pos: Vector2, pfad: int, tiefe: int, name: String, mods := {}, extra := {}, skill := "") -> String:
	nodes[id] = {"id": id, "art": art, "pos": pos, "pfad": pfad, "tiefe": tiefe, "name": name, "mods": mods, "extra": extra, "skill": skill}
	links[id] = []
	return id

func _kante(a: String, b: String) -> void: links[a].append(b); links[b].append(a)

## Richtung eines Pfads. Bei sechs Pfaden liegt der erste oben rechts, so passt der Baum ins breite Bild.
func winkel(i: int) -> float: return TAU * i / pfade.size() - PI * (0.5 if pfade.size() != 6 else 1.0 / 3.0)

func _bauen(q: Dictionary) -> void:
	pfade = q.pfade; kacheln = q.get("kacheln", range(pfade.size()).map(func(i: int) -> String: return "%s_a%d_" % [klasse, i]))
	var n := pfade.size()
	_neu(MITTE, "start", Vector2.ZERO, -1, 0, q.name)
	for i in n: _pfad(i)
	for i in n:
		var j := (i + 1) % n
		_bruecke("b%d" % i, "a%d_r8" % i, "a%d_l8" % j, 7, i, j, 75.0)
		_bruecke("r%d" % i, "a%d_r13" % i, "a%d_l13" % j, 9, i, j, 25.0)
		_bruecke("o%d" % i, "a%d_r19" % i, "a%d_l19" % j, 13, i, j, 30.0)
		# Stiel nach aussen zur Synergie
		var s: Array = q.syn[i]; var mp: Vector2 = nodes["b%d_3" % i].pos; var v := mp.normalized(); var m0: Array = pfade[i].klein[0]; var m1: Array = pfade[j].klein[0]
		_neu("c%d_1" % i, "attribut", mp + v * 52.0, -1, 9, "", {ATTR[(i + 1) % 5]: 1}); _neu("c%d_2" % i, "mittel", mp + v * 106.0, -1, 10, "Grenzgang", {m0[0]: m0[1] * 1.5, m1[0]: m1[1] * 1.5} if m0[0] != m1[0] else {m0[0]: m0[1] * 3.0})
		_neu("syn%d" % i, "synergie", mp + v * 181.0, -1, 11, s[0], s[1], s[2]); nodes["syn%d" % i]["paar"] = [i, j]
		nodes["c%d_1" % i]["nah"] = i; nodes["c%d_2" % i]["nah"] = j
		_kante("b%d_3" % i, "c%d_1" % i); _kante("c%d_1" % i, "c%d_2" % i); _kante("c%d_2" % i, "syn%d" % i)

## Drei Leitern je Pfad: [Beginn, erste Nummer, Orte einer Spur (laengs, quer), Ende]
const LEITERN := [["s1", 4, [[248, 56], [290, 82], [336, 94], [390, 98], [444, 92], [490, 60]], "10"], ["s2", 11, [[690, 66], [732, 102], [782, 116], [842, 120], [900, 114], [946, 76]], "17"], ["20", 18, [[1066, 72], [1108, 122], [1160, 146], [1216, 152], [1272, 142], [1322, 80]], "18"]]
## Plaetze der grossen Knoten in "gross": drei auf den Leitern, drei als Naben der Raeder
const GROSS := {"l7": 0, "r7": 1, "l14": 2, "rl": 3, "rr": 4, "rm": 5}

func _pfad(i: int) -> void:
	var p: Dictionary = pfade[i]; var a := "a%d_" % i
	var vor := Vector2.from_angle(winkel(i)); var quer := vor.orthogonal() * -1.0
	var ort := func(x: float, y: float) -> Vector2: return vor * x + quer * y
	var topf: Array = p.klein + p.get("weit", []); var zaehler := [i]
	# Innen die Grundwerte des Pfads, ab der zweiten Leiter auch die aeusseren
	var klein := func(id: String, x: float, y: float, tiefe: int, m := []) -> String:
		zaehler[0] += 1
		if m.is_empty(): m = p.klein[zaehler[0] % p.klein.size()] if tiefe < 13 else topf[zaehler[0] % topf.size()]
		return _neu(a + id, "klein", ort.call(x, y), i, tiefe, "", {m[0]: m[1]})
	var mittel := func(id: String, x: float, y: float, tiefe: int) -> String:
		var m0: Array = p.klein[tiefe % 3]; var m1: Array = p.klein[(tiefe + 1) % 3]
		return _neu(a + id, "mittel", ort.call(x, y), i, tiefe, "Pfadwissen: " + str(p.name), {m0[0]: m0[1] * 2.0, m1[0]: m1[1] * 1.5})
	var gross := func(id: String, x: float, y: float, tiefe: int) -> String:
		if p.gross.size() <= GROSS[id]: return mittel.call(id, x, y, tiefe)
		var g: Array = p.gross[GROSS[id]]; return _neu(a + id, "gross", ort.call(x, y), i, tiefe, g[0], g[1], g[2])
	var skill := func(id: String, x: float, tiefe: int, k: int) -> String:
		var sid: String = p.skills[k][0]
		return _neu(a + id, "skill", ort.call(x, 0.0), i, tiefe, Abilities.D[sid].name, {}, {}, sid)
	# Der Stamm: alles, was auf der Achse liegt
	_kante(MITTE, klein.call("1", 92, 0, 1)); _kante(a + "1", klein.call("2", 136, 0, 2)); _kante(a + "2", skill.call("s1", 202, 3, 0))
	mittel.call("10", 528, 0, 10); _kante(a + "10", klein.call("11", 574, 0, 11)); _kante(a + "11", skill.call("s2", 642, 12, 1))
	klein.call("17", 984, 0, 19); _kante(a + "17", mittel.call("20", 1032, 0, 20))
	mittel.call("18", 1358, 0, 27); _kante(a + "18", klein.call("19", 1404, 0, 28)); _kante(a + "19", skill.call("s3", 1486, 29, 2))
	for le: Array in LEITERN:
		for s: Array in [["l", -1.0], ["r", 1.0]]:
			var davor: String = a + str(le[0])
			for k in 6:
				var t: int = le[1] + k; var id: String = s[0] + str(t); var x: float = le[2][k][0]; var y: float = le[2][k][1] * s[1]; var tiefe := t + (0 if t < 11 else 2 if t < 18 else 3); var neu: String
				if GROSS.has(id): neu = gross.call(id, x, y, tiefe)
				elif t in [14, 21]: neu = mittel.call(id, x, y, tiefe)
				else: neu = klein.call(id, x, y, tiefe)
				_kante(davor, neu); davor = neu
			_kante(davor, a + str(le[3]))
	for s: Array in [["l", -1.0], ["r", 1.0]]:   # Seitenzweige und das Rad neben der zweiten Leiter
		var f: float = s[1]; var z: String = "z" + s[0]; var y_: String = "y" + s[0]; var r: String = "r" + s[0]; var at: String = ATTR[(i * 2 + (0 if f < 0.0 else 3)) % 5]
		_kante(a + s[0] + "5", klein.call(z + "1", 304, 132 * f, 6)); _kante(a + z + "1", mittel.call(z + "2", 352, 151 * f, 7))
		_kante(a + s[0] + "21", klein.call(y_ + "1", 1232, 206 * f, 25)); _kante(a + y_ + "1", mittel.call(y_ + "2", 1268, 250 * f, 26))
		_kante(a + s[0] + "15", _neu(a + r + "0", "attribut", ort.call(912.0, 167.0 * f), i, 18, "", {at: 1}))
		_rad(a, r, Vector2(941, 276), Vector2(28, 108).normalized(), f, gross, klein, ort, [topf[0 if f < 0.0 else 2], topf[(3 if f < 0.0 else 5) % topf.size()]])
	# Das Rad mitten in der dritten Leiter, der Wesenszug mitten in der zweiten
	_kante(a + "20", klein.call("rm0", 1080, 0, 21)); _rad(a, "rm", Vector2(1188, 0), Vector2.RIGHT, 1.0, gross, klein, ort, [topf[1], topf[4 % topf.size()]])
	_kante(a + "s2", klein.call("k1", 712, 0, 13)); _kante(a + "k1", klein.call("k2", 758, 0, 14))
	_kante(a + "k2", _neu(a + "regel", "regel", ort.call(836.0, 0.0), i, 15, p.regel[0], p.regel[1], p.regel[2]))

## Sechs kleine Knoten im Kreis um einen grossen. Hinein geht es am naechsten Punkt, zur Nabe ueber die beiden hinteren Speichen.
func _rad(a: String, r: String, m: Vector2, v: Vector2, f: float, gross: Callable, klein: Callable, ort: Callable, werte: Array) -> void:
	gross.call(r, m.x, m.y * f, 22)
	for k in 6: var o := m - v.rotated(TAU * k / 6.0) * 61.0; klein.call(r + str(k + 1), o.x, o.y * f, 19, werte[k % 2])
	for k in 6: _kante(a + r + str(k + 1), a + r + str((k + 1) % 6 + 1))
	_kante(a + r + "0", a + r + "1"); _kante(a + r + "3", a + r); _kante(a + r + "5", a + r)

func _bruecke(id: String, von: String, nach: String, n: int, i: int, j: int, bauch: float) -> void:
	var pa: Vector2 = nodes[von].pos; var pb: Vector2 = nodes[nach].pos; var davor := von
	var wa := pa.angle(); var dw := wrapf(pb.angle() - wa, -PI, PI)
	for k in n:
		var f := (k + 1.0) / (n + 1.0); var c := "%s_%d" % [id, k]; var nah := i if k * 2 < n else j; var p: Dictionary = pfade[nah]; var tiefe: int = {7: 8, 9: 15, 13: 22}[n]
		var pos := Vector2.from_angle(wa + dw * f) * (lerpf(pa.length(), pb.length(), f) + bauch * sin(PI * f))
		if n > 7 and k % 4 == (0 if n == 9 else 2): var at: String = ATTR[(i * 2 + n + k / 4) % 5]; _neu(c, "attribut", pos, -1, tiefe, "", {at: 1})
		else: var topf: Array = p.klein if n == 7 else p.klein + p.get("weit", []); var m: Array = topf[k % topf.size()]; _neu(c, "klein", pos, -1, tiefe, "", {m[0]: m[1]})
		nodes[c]["nah"] = nah
		_kante(davor, c); davor = c
	_kante(davor, nach)

## Name des gemalten Bilds eines grossen Knotens
func kachel(id: String) -> String: return kacheln[nodes[id].pfad] + id.get_slice("_", 1) if nodes[id].pfad >= 0 else "%s_%s" % [klasse, id]

func farbe(id: String) -> Color:
	var k: Dictionary = nodes[id]
	if k.pfad >= 0: return pfade[k.pfad].farbe
	if k.has("nah"): return pfade[k.nah].farbe
	if k.has("paar"): return (pfade[k.paar[0]].farbe as Color).lerp(pfade[k.paar[1]].farbe, 0.5)
	return Color(0.93, 0.74, 0.42)

## Punkte, die in einem Pfad liegen
func im_pfad(baum: Array, i: int) -> int:
	var n := 0
	for id: String in baum: if nodes.has(id) and nodes[id].pfad == i: n += 1
	return n

func erfuellt(baum: Array, id: String) -> bool:
	var k: Dictionary = nodes[id]
	return not k.has("paar") or (im_pfad(baum, k.paar[0]) >= SYNERGIE_BRAUCHT and im_pfad(baum, k.paar[1]) >= SYNERGIE_BRAUCHT)

## Kuerzester Weg vom Besitz zum Ziel (ohne Besitz, mit Ziel). Leer = nicht erreichbar.
func weg(baum: Array, ziel: String) -> Array:
	if ziel in baum or not nodes.has(ziel): return []
	var her := {}; var rand := []
	for b: String in baum: her[b] = ""; rand.append(b)
	while not rand.is_empty():
		var c: String = rand.pop_front()
		if c == ziel:
			var w := []
			while her[c] != "": w.push_front(c); c = her[c]
			return w
		for x: String in links[c]:
			if not her.has(x) and (x == ziel or nodes[x].art != "synergie"): her[x] = c; rand.append(x)
	return []

func verbunden(baum: Array) -> bool:
	if not MITTE in baum: return false
	var da := {MITTE: true}; var rand := [MITTE]
	while not rand.is_empty():
		for x: String in links[rand.pop_back()]:
			if x in baum and not da.has(x): da[x] = true; rand.append(x)
	return da.size() == baum.size()

func gueltig(baum: Array) -> bool:
	return baum.all(func(id: String) -> bool: return nodes.has(id)) and verbunden(baum) and baum.all(func(id: String) -> bool: return erfuellt(baum, id))

func darf_vergessen(baum: Array, id: String) -> bool:
	if id == MITTE or not id in baum: return false
	var r := baum.duplicate(); r.erase(id)
	return gueltig(r)

func knoten_mit(skill: String) -> String:
	for id: String in nodes: if nodes[id].skill == skill: return id
	return ""
