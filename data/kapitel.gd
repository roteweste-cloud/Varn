class_name Kapitel
## Was ein Abschnitt des Spiels hergibt. Alle Grenzen stehen hier, spaetere Kapitel heben sie an.
## schwellen = Erfahrung je Stufe, start/je_stufe = Baumpunkte, plaetze = von Anfang an offene Plaetze fuer gelernte Faehigkeiten,
## kampf = Kraft der Gegner je Gebiet gegenueber den Werten in world/, die mit ausgebauten Gruppen rechnen. Eingestellt mit dem Geschichtenbot
## boss = Lebenskraft der grossen Bosse, ihr Schaden bleibt
## tiefe = so weit reicht der Baum aus dem Nebel, zufall = gewuerfelte Ausruestung faellt und steht im Laden
## Ab Kapitel 1: boden = Mindeststufe beim Beginn, hoch = hoechste Stufe, klein = kleine Gruppe nach den Regeln des Prologs. Zahlen aus dem Gesamtplan
static var D: Dictionary = _alle()
static func _alle() -> Dictionary:
	var o := GRUND.duplicate(true); for k: String in GRUND: o[k].merge({"boden": 1, "hoch": 99, "klein": true, "bis": 99, "xp_f": 1.0})
	for q: Array in [["k1", 4, 9], ["k2", 9, 12], ["m1", 12, 15], ["m2", 15, 18], ["m3", 18, 22], ["k6", 22, 25], ["k7", 25, 28], ["k8", 27, 30]]:
		var s := [0, 170, 460, 900]; while s.size() < int(q[2]): s.append(s[-1] + 1000)
		o[q[0]] = {"name": q[0], "schwellen": s, "start": -12, "je_stufe": 7, "plaetze": 2, "tiefe": 99, "ausbau": true, "zufall": false, "trank": 0.09, "kampf": {}, "boss": {}, "boden": q[1], "hoch": q[2], "klein": false, "bis": 25, "xp_f": 2.4}
	return o
## Erfahrung: Jedes Kapitel gibt so viel, wie seine Stufen brauchen. Gerechnet aus allem, was darin steht, damit nichts von Hand abgestimmt werden muss
const INHALT := {"k1": [["k1"]], "k2": [["k2"]], "m1": [["tr"], ["si"], ["um"]], "m2": [["tr"], ["si"], ["um"]], "m3": [["tr", "zs"], ["si", "zs"], ["um", "zs"]], "k6": [["sa"]], "k7": [["an"]], "k8": [["f"]]}
static var _f := {}
static func xp(n: int) -> int: return n if GRUND.has(jetzt) else roundi(n * faktor(jetzt))
static func deckel() -> int: return 1 << 30 if GRUND.has(jetzt) else int(D[jetzt].schwellen[-1]) + 600
static func faktor(k: String) -> float:
	if _f.has(k): return _f[k]
	var s := 0.0; for li: Array in INHALT[k]: for t: String in li: s += vorrat(t) / float(INHALT[k].size())
	_f[k] = clampf(1000.0 * (int(D[k].hoch) - int(D[k].boden)) * 1.12 / maxf(s, 1.0), 0.2, 12.0); return _f[k]
## Alle Erfahrung eines Kapitelteils: Gegner und Auftraege
static func vorrat(t: String) -> float:
	var s := 0.0
	for g: String in Kampagne.PLAN: if g.begins_with(t + "_"): for f: Dictionary in Kampagne.PLAN[g].get("feinde", []): for q: Array in f.liste: s += float(Abilities.UNITS[q[0]].xp)
	for q: String in Quests.D: if q.begins_with(t + "_"): s += float(Quests.D[q].lohn.get("xp", 0))
	return s
## Kraft der Gegner nach Stufe der Hauptfigur, eingestellt mit dem Bot
static func gegner(stufe: int) -> float: return 0.75 + 0.105 * maxi(stufe - 4, 0) + 0.0035 * pow(maxi(stufe - 4, 0), 2.0)
## Feineinstellung je Kapitelteil, gemessen mit tools/eichen.sh: [Schaden und Kraft, Leben gewoehnlicher Gegner, Leben der Bosse].
## Ziel auf "Abenteuer" mit voller Gruppe: ein Kampf 10 bis 25 s, ein Boss 50 bis 100 s, der Schwaechste faellt dabei unter die Haelfte
const MASS := {"k1": [1.2, 4.2, 3.6], "k2": [1.4, 5.5, 3.5], "tr": [2.0, 7.0, 2.0], "si": [2.0, 6.0, 1.6], "um": [2.0, 6.5, 2.0], "zs": [1.55, 5.5, 1.6], "sa": [1.7, 7.0, 2.0], "an": [1.6, 7.0, 2.6], "f": [1.6, 7.0, 3.6]}
static func mass(g: String) -> Array: return MASS.get(g.get_slice("_", 0), [1.0, 1.0, 1.0])
static var zaeh := [1.0, 1.0]   # Leben im jetzigen Gebiet: gewoehnlich, Boss
const GRUND := {
	"prolog": {"name": "Prolog", "schwellen": [0, 170, 460, 900], "start": 0, "je_stufe": 3, "plaetze": 0, "tiefe": 14, "ausbau": false, "zufall": false, "trank": 0.07, "kampf": {"watt": 0.8, "markt": 0.8, "archiv": 0.6, "turm": 0.5, "flut": 0.6}, "boss": {"zoellner": 0.9, "stimme": 0.85}},
	"weite": {"name": "Das weite Meer", "schwellen": [0, 110, 290, 560, 930, 1420], "start": 8, "je_stufe": 7, "plaetze": 4, "tiefe": 99, "ausbau": true, "zufall": true, "trank": 0.0, "kampf": {}, "boss": {}},
}
## Punkte, die jeder in der Geschichte geoeffnete Platz mitbringt. Genug fuer genau eine erste Faehigkeit
const JE_PLATZ := 3
static var jetzt := "prolog"
static var probe := 0.0   # Schalter --kraft des Bots, ersetzt den Wert des Gebiets
static func kampf(g: String) -> float: return probe if probe > 0.0 else float(D[jetzt].kampf.get(g, 1.0))
static func wert(k: String) -> Variant: return D[jetzt][k]
## Plaetze fuer gelernte Faehigkeiten, der Reihe nach. Sind alle offen, darf man mehr lernen, als man traegt
const PLAETZE := ["skill1", "skill2", "skill3", "ult"]
static func offen() -> int: return mini(int(D[jetzt].plaetze) + State.plaetze, PLAETZE.size())
static func platz_offen(s: String) -> bool: return not s in PLAETZE or PLAETZE.find(s) < offen()
