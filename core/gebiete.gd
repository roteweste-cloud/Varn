class_name Gebiete
## Alle spielbaren Gebiete und der Wechsel zwischen ihnen.
const PROLOG := {
	"kai": {"name": "Laternenkai", "schlag": 0, "unter": "Varn, am Abend vor der Langen Ebbe", "szene": "res://world/kai.tscn"},
	"watt": {"name": "Das Watt", "schlag": 1, "unter": "Der erste Schlag", "szene": "res://world/watt.tscn"},
	"markt": {"name": "Ertrunkener Markt", "schlag": 2, "unter": "Der zweite Schlag", "szene": "res://world/market.tscn"},
	"archiv": {"name": "Das Gezeitenarchiv", "schlag": 3, "unter": "Der dritte Schlag", "szene": "res://world/archiv.tscn"},
	"turm": {"name": "Der Glockenturm", "schlag": 5, "unter": "Der fünfte Schlag", "szene": "res://world/turm.tscn"},
	"flut": {"name": "Das Meer kommt zurück", "schlag": 6, "unter": "Der sechste Schlag", "szene": "res://world/flut.tscn"},
}
## Gebiete der Kampagne brauchen keine eigene Szene: Ort baut sie aus Kampagne.PLAN
static var D: Dictionary = _alle()
static func _alle() -> Dictionary:
	var o := Kampagne.dazu(PROLOG, "GEBIETE")
	for g: String in o: if not PROLOG.has(g): o[g] = {"schlag": 0, "szene": "res://world/ort.tscn", "bild": "nebel"}.merged(o[g], true)
	return o
## Bild zum Gebiet: eigenes Gemaelde oder das des Themas
static func gemaelde(g: String) -> String: return "gemaelde/" + (g if Stil.gibt("gemaelde/" + g) else str(D[g].get("bild", "nebel")) if D.has(g) else "nebel")
static func prolog(g: String) -> bool: return PROLOG.has(g)
static func lade() -> void: (Engine.get_main_loop() as SceneTree).change_scene_to_file("res://ui/title.tscn" if State.bau_fehlt else str(D[State.gebiet].szene))
