class_name Handel
extends Ui
## Laden: links das Angebot, rechts der eigene Beutel. Der Bestand steht im Spielstand.
const LEUTE := {"ollo": ["Ollo Brandt", "Alles trocken. Fast alles ehrlich.", 7], "bente": ["Bente Karsk", "Gebraucht. Frag nicht, von wem.", 5]}
const TRANK := 12
var offen := false
var wer := ""
var _p: Party
var _roll := 0
var _ab := 0
func _ready() -> void: super(); visible = false
static func preis(it: Dictionary) -> int: return roundi(float(it.wert) * 2.2)
static func ankauf(it: Dictionary) -> int: return maxi(roundi(float(it.wert) * 0.8), 1)

func oeffne(w: String, p: Party) -> void:
	wer = w; _p = p; offen = true; visible = true; Game.menu_open = true; fokus = ""; _roll = 0; _ab = Engine.get_process_frames() + 2; Sfx.ui("pause")
	if State.waren.has(w): return
	var li := []; while li.size() < int(LEUTE[w][2]):
		var it := Items.wuerfle(State.rng, State.held().stufe() + 1, State.waffentypen(), 40.0, false, State.einzelstuecke() + li.map(func(q: Dictionary) -> String: return q.get("einzel", "")))
		if int(it.rar) > 0: li.append(it)
	State.waren[w] = li
func schliesse() -> void: offen = false; visible = false; Game.menu_open = false; Sfx.ui("zurueck"); _p = null

func _process(delta: float) -> void:
	if not offen: return
	size = get_viewport_rect().size; queue_redraw()
	if Engine.get_process_frames() < _ab: return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): schliesse(); return
	bediene(delta)
	# Der eigene Beutel rollt mit der Auswahl
	if fokus.begins_with("v"): var i := int(fokus.substr(1)); _roll = clampi(_roll, maxi(i - _zeilen() + 1, 0), i)

func _zeilen() -> int: return maxi(int((size.y - 200.0) / 52.0), 4)
func kaufe(i: int) -> void:
	var li: Array = State.waren[wer]; var it: Dictionary = li[i]
	if State.gold < preis(it) or State.beutel.size() >= State.BEUTEL_MAX: Sfx.ui("nein"); return
	State.gold -= preis(it); li.remove_at(i); State.beutel.append(it); Sfx.ui("befehl"); if li.is_empty(): fokus = "t"
	elif i >= li.size(): fokus = "k%d" % (li.size() - 1)
func trank() -> void:
	if State.gold < TRANK or State.traenke >= 9: Sfx.ui("nein"); return
	State.gold -= TRANK; State.traenke += 1; Sfx.ui("befehl")
func verkaufe(i: int) -> void:
	State.gold += ankauf(State.beutel[i]); State.beutel.remove_at(i); Sfx.ui("befehl")
	fokus = "t" if State.beutel.is_empty() else "v%d" % mini(i, State.beutel.size() - 1)

func _reihe(id_: String, r: Rect2, s: String, c: Color, g: int, tun: Callable, geht: bool) -> bool:
	var an := feld(id_, r, tun); kasten(r, GOLD if an else Color(TEAL, 0.22), 2.0 if an else 1.0); kurz(r.position + Vector2(14, 30), s, 19, c, r.size.x - 130)
	draw_string(schrift, r.position + Vector2(0, 30), "%d Gold" % g, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14, 18, GOLD if geht else RED); return an
func _draw() -> void:
	hots.clear(); if not offen: return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.03, 0.037, 0.97)); text(Vector2(40, 50), LEUTE[wer][0], 32, GOLD); text(Vector2(40, 78), LEUTE[wer][1], 18, MATT)
	draw_string(schrift, Vector2(size.x - 440, 50), "%d Gold  ·  %d Heiltränke" % [State.gold, State.traenke], HORIZONTAL_ALIGNMENT_RIGHT, 400, 22, GOLD)
	var br := (size.x - 100.0) / 3.0; text(Vector2(40, 118), "Angebot", 20, TEAL); text(Vector2(50 + br, 118), "Dein Beutel (%d)" % State.beutel.size(), 20, TEAL); var li: Array = State.waren[wer]; var wahl := {}; var y := 130.0
	_reihe("t", Rect2(40, y, br, 46), "Heiltrank", BONE, TRANK, trank, State.gold >= TRANK); y += 52
	for i in li.size(): if _reihe("k%d" % i, Rect2(40, y + i * 52, br, 46), li[i].name, Items.RAR_FARBE[int(li[i].rar)], preis(li[i]), kaufe.bind(i), State.gold >= preis(li[i])): wahl = li[i]
	for k in _zeilen():
		var i := k + _roll; if i >= State.beutel.size(): break
		var it: Dictionary = State.beutel[i]; if _reihe("v%d" % i, Rect2(50 + br, 130 + k * 52, br, 46), it.name, Items.RAR_FARBE[int(it.rar)], ankauf(it), verkaufe.bind(i), true): wahl = it
	if State.beutel.size() > _roll + _zeilen(): _reihe_mehr(br)
	var x := 60 + br * 2.0; var ry := 130.0; kasten(Rect2(x, ry, br, size.y - 210)); if fokus == "t": absatz(Vector2(x + 18, ry + 14), "Heilt 35 % des Lebens, danach noch eine Weile etwas mehr. Drei gibt es bei jeder Rast umsonst.", 18, BONE, br - 36)
	if not wahl.is_empty():
		ry += 16 + absatz(Vector2(x + 18, ry + 14), wahl.name, 23, Items.RAR_FARBE[int(wahl.rar)], br - 36); text(Vector2(x + 18, ry + 14), "%s, %s" % [Items.SLOT_NAME[wahl.slot], Items.RAR[int(wahl.rar)]], 16, MATT); ry += 26
		for s: String in Items.text(wahl): ry += absatz(Vector2(x + 18, ry), s, 18, BONE, br - 36)
		if Items.spruch(wahl) != "": ry += absatz(Vector2(x + 18, ry + 6), Items.spruch(wahl), 17, MATT, br - 36) + 6
		var traegt := State.mitglieder().filter(func(h: Hero) -> bool: return Items.passt(wahl, h)).map(func(h: Hero) -> String: return h.name); absatz(Vector2(x + 18, ry + 10), "Passt zu: " + ", ".join(traegt) if not traegt.is_empty() else "Passt zu niemandem in der Gruppe", 17, TEAL, br - 36)
		for h: Hero in State.mitglieder(): if h.ausr.has(wahl.slot) and Items.passt(wahl, h): ry += 24; absatz(Vector2(x + 18, ry + 10), "%s trägt: %s" % [h.name, h.ausr[wahl.slot].name], 16, MATT, br - 36)
	hinweise(Vector2(24, size.y - 22), [["interact", "Kaufen" if not fokus.begins_with("v") else "Verkaufen"], ["dodge" if Game.using_pad else "menu", "Gehen"]])
## Unsichtbares Feld unter der Liste, damit die Auswahl weiterrollt
func _reihe_mehr(br: float) -> void: var i := _roll + _zeilen(); feld("v%d" % i, Rect2(50 + br, 130 + _zeilen() * 52, br, 20)); text(Vector2(50 + br, 130 + _zeilen() * 52 + 16), "▼", 16, MATT, br)
