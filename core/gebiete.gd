class_name Gebiete
## Alle spielbaren Gebiete und der Wechsel zwischen ihnen.
const D := {
	"kai": {"name": "Laternenkai", "schlag": 0, "unter": "Varn, am Abend vor der Langen Ebbe", "szene": "res://world/kai.tscn"},
	"watt": {"name": "Das Watt", "schlag": 1, "unter": "Der erste Schlag", "szene": "res://world/watt.tscn"},
	"markt": {"name": "Ertrunkener Markt", "schlag": 2, "unter": "Der zweite Schlag", "szene": "res://world/market.tscn"},
	"archiv": {"name": "Das Gezeitenarchiv", "schlag": 3, "unter": "Der dritte Schlag", "szene": "res://world/archiv.tscn"},
	"turm": {"name": "Der Glockenturm", "schlag": 5, "unter": "Der fünfte Schlag", "szene": "res://world/turm.tscn"},
	"flut": {"name": "Das Meer kommt zurück", "schlag": 6, "unter": "Der sechste Schlag", "szene": "res://world/flut.tscn"},
}
static func lade() -> void: (Engine.get_main_loop() as SceneTree).change_scene_to_file("res://ui/title.tscn" if State.bau_fehlt else str(D[State.gebiet].szene))
