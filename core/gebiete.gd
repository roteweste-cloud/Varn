class_name Gebiete
## Alle spielbaren Gebiete und der Wechsel zwischen ihnen.
const D := {
	"kai": {"name": "Laternenkai", "unter": "Varn, am Abend vor der Langen Ebbe", "szene": "res://world/kai.tscn"},
	"watt": {"name": "Das Watt", "unter": "Nach dem ersten Schlag", "szene": "res://world/watt.tscn"},
	"markt": {"name": "Ertrunkener Markt", "unter": "Tiefvarn, nach dem zweiten Schlag", "szene": "res://world/market.tscn"},
}
static func lade() -> void: (Engine.get_main_loop() as SceneTree).change_scene_to_file(D[State.gebiet].szene)
