extends SceneTree
## Schreibt die Lizenztexte der Engine und ihrer Bestandteile, die jedem Paket beiliegen muessen.
func _init() -> void:
	var f := FileAccess.open("res://build/GODOT-LIZENZEN.txt", FileAccess.WRITE)
	f.store_string("Varn nutzt die Godot Engine (godotengine.org).\n\n" + Engine.get_license_text() + "\n\nBestandteile\n============\n")
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts: f.store_string("\n%s\n  %s\n  Lizenz: %s\n" % [c.name, "\n  ".join(p.copyright), p.license])
	var l := Engine.get_license_info()
	for k: String in l: f.store_string("\n\n%s\n%s\n%s\n" % [k, "-".repeat(k.length()), l[k]])
	f.close(); quit()
