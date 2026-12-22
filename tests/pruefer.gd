extends Node3D
var _bad := 0
var _n := 0
func ok(c: bool, t: String) -> void:
	_n += 1
	if not c: _bad += 1; print("FEHLER  ", t)
func fertig(name: String) -> void: print("TESTS %s: %d, Fehler %d" % [name, _n, _bad]); get_tree().quit(1 if _bad else 0)
