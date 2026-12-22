class_name Lehre
extends Node
## Einfuehrung im Spielfluss: zeigt immer nur einen Hinweis und haekt ihn ab, sobald man es getan hat.
## Schritt = [Kennung, Text, Beginn, Ende]. Beginn und Ende sind Bedingungen. Erledigtes steht im Spielstand.
var hud: Hud
var schritte: Array = []
var _jetzt := -1
var _t := 0.0
static func neu(h: Hud, s: Array) -> Lehre: var l := Lehre.new(); l.hud = h; l.schritte = s; l.process_mode = Node.PROCESS_MODE_ALWAYS; return l
func _exit_tree() -> void: if is_instance_valid(hud): hud.lehre = ""
func _process(d: float) -> void:
	if Game.menu_open or Game.talking or hud.fade > 0.1: return
	if _jetzt < 0:
		for i in schritte.size():
			if not State.flags.has("lehre_" + str(schritte[i][0])) and (schritte[i][2] as Callable).call(): _jetzt = i; _t = 0.0; hud.lehre = schritte[i][1]; Sfx.ui("wahl"); break
		return
	_t += d
	if _t > 0.6 and (schritte[_jetzt][3] as Callable).call() or _t > 40.0: State.flags["lehre_" + str(schritte[_jetzt][0])] = 1; _jetzt = -1; hud.lehre = ""
