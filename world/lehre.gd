class_name Lehre
extends Node
## Einfuehrung im Spielfluss: zeigt immer nur einen Hinweis und haekt ihn ab, sobald man es getan hat.
## Schritt = [Kennung, Text oder Funktion dafuer, Beginn, Ende]. Beginn und Ende sind Bedingungen. Erledigtes steht im Spielstand.
var hud: Hud
var schritte: Array = []
var _jetzt := -1
var _t := 0.0
static func neu(h: Hud, s: Array) -> Lehre: var l := Lehre.new(); l.hud = h; l.schritte = s; l.process_mode = Node.PROCESS_MODE_ALWAYS; return l
func _exit_tree() -> void: if is_instance_valid(hud): hud.lehre = ""
func _process(d: float) -> void:
	if Game.menu_open or Game.talking or hud.fade > 0.1: return
	if _jetzt < 0:
		_t += d; if _t < 0.3: return
		_t = 0.0
		for i in schritte.size():
			if not State.flags.has("lehre_" + str(schritte[i][0])) and (schritte[i][2] as Callable).call(): _jetzt = i; _t = 0.0; hud.lehre = schritte[i][1] if schritte[i][1] is String else schritte[i][1].call(); Sfx.ui("wahl"); break
		return
	_t += d
	if _t > 0.6 and (schritte[_jetzt][3] as Callable).call() or _t > 40.0: State.flags["lehre_" + str(schritte[_jetzt][0])] = 1; _jetzt = -1; _t = -1.5; hud.lehre = ""

# --- Hinweise fuer alle Gebiete: Sie sagen, warum etwas hilft, und kommen je einmal, wenn es gerade zaehlt ---
static var _prallt := false          # ein Treffer der Gruppe ist an einem Widerstand abgeprallt
func _ready() -> void: _prallt = false; Game.damage_shown.connect(func(_p: Vector3, _n: int, k: String) -> void: if k.ends_with("+widersteht"): _prallt = true)

static func warum(p: Party) -> Array:
	var ruhe := func() -> bool: return not p.in_fight() and not Game.tactical
	return [
		["stuetzer", func() -> String: return "%s: stärkt alle Gegner ringsum. Fällt dieses Ziel zuerst, wird der Rest leichter. {target_next} legt ein Ziel fest, deine Gefährten ziehen mit." % naechster(p, "stuetzer").d.name, func() -> bool: return naechster(p, "stuetzer") != null, func() -> bool: return naechster(p, "stuetzer") == null],
		["panzer", func() -> String: return "%s: gepanzert, die meisten Treffer gleiten ab. Wucht und Fluch gehen hindurch%s. Mit gebrochener Haltung zählt der Panzer nicht." % [naechster(p, "gepanzert").d.name, _etwa(p, "gepanzert")], func() -> bool: return naechster(p, "gepanzert") != null, func() -> bool: return naechster(p, "gepanzert") == null or naechster(p, "gepanzert").is_broken()],
		["schwarm", func() -> String: return "Ein Schwarm: viele, die wenig aushalten. Was mehrere zugleich trifft, räumt sie weg%s." % _etwa(p, "schwarm"), func() -> bool: return naechster(p, "schwarm") != null, func() -> bool: return naechster(p, "schwarm") == null],
		["widerstand", "Graue Zahlen: Der Gegner widersteht dieser Art von Schaden. {tactical} hält die Zeit an, und der Zeiger zeigt, was stattdessen hilft.", func() -> bool: return _prallt and p.in_fight(), func() -> bool: return Game.tactical],
		["punkte", func() -> String: return _punkte(), func() -> bool: return ruhe.call() and _brach() >= (3 if Kapitel.jetzt == "prolog" else 6), func() -> bool: return _brach() < (1 if Kapitel.jetzt == "prolog" else 6)],
		["fund", func() -> String: var f := fund(); return "%s liegt im Beutel, und bei %s ist der Platz dafür noch leer: %s. {gruppe} öffnet das Gruppenmenü, unter Beutel legst du es an." % [f[1].name, f[0].name, _gut(f[1])], func() -> bool: return ruhe.call() and not fund().is_empty(), func() -> bool: return fund().is_empty()],
		["punkte2", func() -> String: return _punkte(), func() -> bool: return ruhe.call() and _brach() >= (6 if Kapitel.jetzt == "prolog" else 15), func() -> bool: return _brach() < (4 if Kapitel.jetzt == "prolog" else 8)]]

static func naechster(p: Party, art: String) -> Actor:
	var b: Actor = null; var l := p.leader()
	for e: Actor in l.foes(): if e.alert and e.flach(l.global_position) < 13.0 and e.d.get("eigen", {}).has(art) and (b == null or e.flach(l.global_position) < b.flach(l.global_position)): b = e
	return b
static func _etwa(p: Party, art: String) -> String: var a := Tactics.antworten(naechster(p, art), p.members); return "" if a.is_empty() else ", etwa %s von %s" % [a[0][1].name, a[0][0].d.name]

static func _brach() -> int: return State.held().punkte_frei()
## Freie Punkte mit einem Ziel, das man damit erreicht. Am liebsten etwas, das durch Panzer geht, dann etwas gegen ganze Gruppen
static func _punkte() -> String:
	var h := State.held(); var t := h.tree(); var n := h.punkte_frei(); var best := []
	for id: String in t.nodes:
		if t.nodes[id].art != "skill" or id in h.baum or h.gesperrt(id) != "": continue
		var a: Dictionary = Abilities.D[t.nodes[id].skill]; var w := t.weg(h.baum, id).size(); if w == 0 or w > n or a.chain.all(func(s: Dictionary) -> bool: return s.dmg <= 0.0): continue
		var hart: bool = a.tags.any(func(x: String) -> bool: return x in Rules.DURCHSCHLAG) or (a.has("status") and Actor.DOT.has(a.status[0])); var g := w - (40 if hart else (20 if Rules.flaechig(a) else 0))
		if best.is_empty() or g < best[0]: best = [g, a.name, "das kommt auch durch Panzer" if hart else ("das trifft ganze Gruppen" if Rules.flaechig(a) else "das lädt schneller als deine Kraft")]
	return "%d Baumpunkte liegen brach, und die Gegner werden ab hier zäher.%s {gruppe} öffnet den Baum." % [n, "" if best.is_empty() else " Sie reichen zum Beispiel für %s: %s." % [best[1], best[2]]]

## Ein Fund fuer einen leeren Platz: [Held, Gegenstand] oder leer. Waffen bleiben aussen vor, dort entscheidet der Kampfstil
static func fund() -> Array:
	for h: Hero in State.mitglieder(): for it: Dictionary in State.beutel:
		if not it.slot in ["waffe", "nebenhand"] and _gut(it) != "" and Items.plaetze(it, h).any(func(s: String) -> bool: return not h.ausr.has(s)): return [h, it]
	return []

static func _gut(it: Dictionary) -> String:
	for k: String in it.mods: if it.mods[k] > 0.0: return Texts.mod(k, it.mods[k])
	return ""

## Nach einer Niederlage: was die Gruppe noch nicht genutzt hat
static func rat() -> String:
	var b := 0; var a := 0; for h: Hero in State.mitglieder(): b += h.punkte_frei(); a += h.attr_frei
	var o := []; if b > 2: o.append("%d Baumpunkte" % b)
	if a > 1: o.append("%d Attributpunkte" % a)
	if not o.is_empty(): return "%s der Gruppe sind noch nicht verteilt." % Texts.und(o)
	return "Im Beutel liegt noch Ausrüstung für leere Plätze." if not fund().is_empty() else ""
