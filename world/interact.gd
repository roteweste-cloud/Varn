class_name Interact
extends Node3D
## Etwas zum Benutzen: Figur, Kiste, Laterne, Lager.
var text := ""
var tun := Callable()
var wenn := Callable()
var weite := 0.0
var zeichen := "punkt"      # Zeichen auf der Karte, leer = keines
var ziel := ""              # Gebiet, in das ein Ausgang fuehrt
static func neu(at: Vector3, t: String, was: Callable, bedingung := Callable(), w := 0.0) -> Interact:
	var i := Interact.new(); i.position = at; i.text = t; i.tun = was; i.wenn = bedingung; i.weite = w; i.add_to_group("benutzbar"); return i
func bereit() -> bool: return not wenn.is_valid() or wenn.call()
