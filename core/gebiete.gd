class_name Gebiete
## Alle spielbaren Gebiete und der Wechsel zwischen ihnen.
const D := {
	"kai": {"name": "Laternenkai", "unter": "Varn, am Abend vor der Langen Ebbe", "szene": "res://world/kai.tscn"},
	"watt": {"name": "Das Watt", "unter": "Nach dem ersten Schlag", "szene": "res://world/watt.tscn"},
	"markt": {"name": "Ertrunkener Markt", "unter": "Tiefvarn, nach dem zweiten Schlag", "szene": "res://world/market.tscn"},
	"archiv": {"name": "Das Gezeitenarchiv", "unter": "Unter Tiefvarn, nach dem dritten Schlag", "szene": "res://world/archiv.tscn"},
	"turm": {"name": "Der Glockenturm", "unter": "Nach dem fünften Schlag", "szene": "res://world/turm.tscn"},
	"flut": {"name": "Das Meer kommt zurück", "unter": "Der sechste Schlag", "szene": "res://world/flut.tscn"},
}
static func lade() -> void: (Engine.get_main_loop() as SceneTree).change_scene_to_file(D[State.gebiet].szene)
