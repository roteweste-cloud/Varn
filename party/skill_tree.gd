class_name SkillTree
## Grosser radialer Baum je Klasse. Jeder Pfad waechst als Leiter mit zwei Spuren nach aussen, Bruecken verbinden Nachbarn.
## Knotenarten: start, klein, mittel, gross, regel, skill, synergie, attribut
const MITTE := "mitte"
const SYNERGIE_BRAUCHT := 6
const ATTR := ["kraft", "gewandt", "geist", "zaeh", "gespuer"]
static var _cache := {}
var klasse := ""
var nodes := {}          # id -> {id, art, pos, pfad, name, mods, extra, skill, tiefe}
var links := {}          # id -> [ids]
var pfade: Array = []

static func quelle(k: String) -> Dictionary: return PathsHero.D[k] if PathsHero.D.has(k) else PathsParty.D[k]
static func fuer(k: String) -> SkillTree:
	if not _cache.has(k):
		var t := SkillTree.new(); t.klasse = k; t._bauen(quelle(k)); _cache[k] = t
	return _cache[k]

func _neu(id: String, art: String, pos: Vector2, pfad: int, tiefe: int, name: String, mods := {}, extra := {}, skill := "") -> String:
	nodes[id] = {"id": id, "art": art, "pos": pos, "pfad": pfad, "tiefe": tiefe, "name": name, "mods": mods, "extra": extra, "skill": skill}
	links[id] = []
	return id

func _kante(a: String, b: String) -> void: links[a].append(b); links[b].append(a)

func _bauen(q: Dictionary) -> void:
	pfade = q.pfade
	var n := pfade.size(); var spur := 58.0 if n > 4 else 84.0
	_neu(MITTE, "start", Vector2.ZERO, -1, 0, q.name)
	for i in n: _pfad(i, TAU * i / n - PI * 0.5, spur)
	for i in n:
		var j := (i + 1) % n
		_bruecke("b%d" % i, "a%d_r8" % i, "a%d_l8" % j, 5, i, j)
		_bruecke("r%d" % i, "a%d_r15" % i, "a%d_l15" % j, 9, i, j)
		var s: Array = q.syn[i]; var mp: Vector2 = nodes["b%d_2" % i].pos
		_neu("syn%d" % i, "synergie", mp + mp.normalized() * 78.0, -1, 9, s[0], s[1], s[2])
		nodes["syn%d" % i]["paar"] = [i, j]; _kante("syn%d" % i, "b%d_2" % i)

func _pfad(i: int, winkel: float, spur: float) -> void:
	var p: Dictionary = pfade[i]; var a := "a%d_" % i
	var vor := Vector2.from_angle(winkel); var quer := vor.orthogonal() * -1.0
	var ort := func(t: float, seite: float) -> Vector2: return vor * (90.0 + t * 46.0) + quer * seite
	var zaehler := [i]
	var klein := func(id: String, t: float, seite: float, tiefe: int) -> String:
		zaehler[0] += 1
		var m: Array = p.klein[zaehler[0] % p.klein.size()]
		return _neu(a + id, "klein", ort.call(t, seite), i, tiefe, "", {m[0]: m[1]})
	var mittel := func(id: String, t: float, seite: float, tiefe: int) -> String:
		var m0: Array = p.klein[tiefe % 3]; var m1: Array = p.klein[(tiefe + 1) % 3]
		return _neu(a + id, "mittel", ort.call(t, seite), i, tiefe, "Pfadwissen: " + str(p.name), {m0[0]: m0[1] * 2.0, m1[0]: m1[1] * 1.5})
	var gross := func(id: String, t: float, seite: float, tiefe: int, g: Array, art: String) -> String: return _neu(a + id, art, ort.call(t, seite), i, tiefe, g[0], g[1], g[2])
	var skill := func(id: String, t: float, k: int) -> String:
		var sid: String = p.skills[k][0]
		return _neu(a + id, "skill", ort.call(t, 0.0), i, int(t), Abilities.D[sid].name, {}, {}, sid)
	# Stamm bis zur ersten Faehigkeit
	_kante(MITTE, klein.call("1", 1, 0, 1)); _kante(a + "1", klein.call("2", 2, 0, 2)); _kante(a + "2", skill.call("s1", 3, 0))
	# erste Leiter 4-9, zweite Leiter 11-16
	for teil: Array in [["s1", 4, 9, "s2", 10, 1], ["s2", 11, 16, "17", 17, -1]]:
		var ende: String = skill.call("s2", 10, 1) if teil[3] == "s2" else klein.call("17", 17, 0, 17)
		for s: Array in [["l", -spur], ["r", spur]]:
			var davor: String = a + str(teil[0])
			for t: int in range(teil[1], int(teil[2]) + 1):
				var rand := 0.55 if t == int(teil[1]) or t == int(teil[2]) else 1.0
				var id := "%s%d" % [s[0], t]; var neu: String
				if t == 7: neu = gross.call(id, t, s[1], t, p.gross[0 if s[0] == "l" else 1], "gross")
				elif t == 14 and s[0] == "l": neu = gross.call(id, t, s[1], t, p.gross[2], "gross")
				elif t == 14: neu = mittel.call(id, t, s[1], t)
				else: neu = klein.call(id, t, float(s[1]) * rand, t)
				_kante(davor, neu); davor = neu
			_kante(davor, ende)
	# Seitenzweige
	_kante(a + "l5", klein.call("zl1", 5.3, -spur - 48.0, 6)); _kante(a + "zl1", mittel.call("zl2", 6.2, -spur - 84.0, 7))
	_kante(a + "r5", klein.call("zr1", 5.3, spur + 48.0, 6)); _kante(a + "zr1", mittel.call("zr2", 6.2, spur + 84.0, 7))
	_kante(a + "l12", klein.call("yl1", 12.4, -spur - 54.0, 13)); _kante(a + "yl1", mittel.call("yl2", 13.3, -spur - 96.0, 14))
	_kante(a + "r12", klein.call("k1", 12.4, spur + 54.0, 13)); _kante(a + "k1", klein.call("k2", 13.0, spur + 106.0, 14))
	_kante(a + "k2", gross.call("regel", 12.0, spur + 156.0, 15, p.regel, "regel"))
	# Ende: der staerkste Einzelskill
	_kante(a + "17", mittel.call("18", 18, 0, 18)); _kante(a + "18", klein.call("19", 19, 0, 19)); _kante(a + "19", skill.call("s3", 20.4, 2))

func _bruecke(id: String, von: String, nach: String, n: int, i: int, j: int) -> void:
	var pa: Vector2 = nodes[von].pos; var pb: Vector2 = nodes[nach].pos; var davor := von
	var wa := pa.angle(); var dw := wrapf(pb.angle() - wa, -PI, PI)
	for k in n:
		var f := (k + 1.0) / (n + 1.0)
		var pos := Vector2.from_angle(wa + dw * f) * lerpf(pa.length(), pb.length(), f)
		var c := "%s_%d" % [id, k]
		if n == 9 and k == 4:
			var at: String = ATTR[(i * 2 + n) % 5]; _neu(c, "attribut", pos, -1, 15, "", {at: 1})
		else:
			var m: Array = pfade[i if k < n / 2.0 else j].klein[k % 3]; _neu(c, "klein", pos, -1, 8 if n == 5 else 15, "", {m[0]: m[1]})
		nodes[c]["nah"] = i if k * 2 < n else j
		_kante(davor, c); davor = c
	_kante(davor, nach)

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
