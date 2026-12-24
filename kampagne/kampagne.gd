class_name Kampagne
## Sammelt die Inhalte aller Kapitel nach dem Prolog. Jede Datei in TEILE ist reiner Inhalt: nur Konstanten, keine Verweise auf andere Klassen.
## Felder: GEBIETE, PLAN, QUESTS, HAUPT, CHRONIK, ORT, BOSS, SPRECHER, EREIGNISSE, UNITS, LOOKS, GEFAEHRTEN, SKILLS, FUNDE, BOSSFUND, WAREN, LEUTE, UNTERWEGS, LAGER, KARTEN, REISEN, WERKE, KAPITEL, SEITEN
const TEILE := ["welt", "k1", "k2", "tr", "si", "um", "zs", "sa", "an", "fi", "liebe"]
const ORDNER := "res://kampagne/"
static var _alle: Array = []
static func teile() -> Array:
	if _alle.is_empty(): for t: String in TEILE: if ResourceLoader.exists(ORDNER + t + ".gd"): _alle.append((load(ORDNER + t + ".gd") as GDScript).get_script_constant_map())
	return _alle
static func dazu(grund: Dictionary, feld: String) -> Dictionary:
	var o := grund.duplicate()
	for k: Dictionary in teile(): if k.has(feld): o.merge(k[feld])
	return o
static func liste(grund: Array, feld: String) -> Array:
	var o := grund.duplicate()
	for k: Dictionary in teile(): if k.has(feld): o.append_array(k[feld])
	return o
static var PLAN: Dictionary = dazu({}, "PLAN")
static var KARTEN: Dictionary = dazu({}, "KARTEN")
static var REISEN: Array = liste([], "REISEN")
static var WERKE: Dictionary = dazu({}, "WERKE")
static var SEITEN: Dictionary = dazu({}, "SEITEN")
