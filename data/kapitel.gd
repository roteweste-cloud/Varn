class_name Kapitel
## Was ein Abschnitt des Spiels hergibt. Alle Grenzen stehen hier, spaetere Kapitel heben sie an.
## schwellen = Erfahrung je Stufe, start/je_stufe = Baumpunkte, plaetze = von Anfang an offene Plaetze fuer gelernte Faehigkeiten,
## tiefe = so weit reicht der Baum aus dem Nebel, zufall = gewuerfelte Ausruestung faellt und steht im Laden
const D := {
	"prolog": {"name": "Prolog", "schwellen": [0, 170, 460, 900], "start": 0, "je_stufe": 3, "plaetze": 0, "tiefe": 14, "ausbau": false, "zufall": false, "trank": 0.07},
	"weite": {"name": "Das weite Meer", "schwellen": [0, 110, 290, 560, 930, 1420], "start": 8, "je_stufe": 7, "plaetze": 4, "tiefe": 99, "ausbau": true, "zufall": true, "trank": 0.0},
}
## Punkte, die jeder in der Geschichte geoeffnete Platz mitbringt. Genug fuer genau eine erste Faehigkeit
const JE_PLATZ := 3
static var jetzt := "prolog"
static func wert(k: String) -> Variant: return D[jetzt][k]
## Plaetze fuer gelernte Faehigkeiten, der Reihe nach. Sind alle offen, darf man mehr lernen, als man traegt
const PLAETZE := ["skill1", "skill2", "skill3", "ult"]
static func offen() -> int: return mini(int(D[jetzt].plaetze) + State.plaetze, PLAETZE.size())
static func platz_offen(s: String) -> bool: return not s in PLAETZE or PLAETZE.find(s) < offen()
