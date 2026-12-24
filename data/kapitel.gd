class_name Kapitel
## Was ein Abschnitt des Spiels hergibt. Alle Grenzen stehen hier, spaetere Kapitel heben sie an.
## schwellen = Erfahrung je Stufe, start/je_stufe = Baumpunkte, plaetze = von Anfang an offene Plaetze fuer gelernte Faehigkeiten,
## kampf = Kraft der Gegner je Gebiet gegenueber den Werten in world/, die mit ausgebauten Gruppen rechnen. Eingestellt mit dem Geschichtenbot
## boss = Lebenskraft der grossen Bosse, ihr Schaden bleibt
## tiefe = so weit reicht der Baum aus dem Nebel, zufall = gewuerfelte Ausruestung faellt und steht im Laden
const D := {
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
