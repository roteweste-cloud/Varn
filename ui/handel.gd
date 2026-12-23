class_name Handel
extends Ui
## Laden: links das Angebot, rechts der eigene Beutel. Der Bestand steht im Spielstand.
const LEUTE := {"ollo": ["Ollo Brandt", "Alles trocken. Fast alles ehrlich.", 8], "bente": ["Bente Karsk", "Gebraucht. Frag nicht, von wem.", 8]}
const TRANK := 12
var offen := false
var wer := ""
var _p: Party
var _roll := 0
var _ab := 0
func _ready() -> void: super(); visible = false
static func preis(it: Dictionary) -> int: return roundi(float(it.wert) * 2.2)
static func ankauf(it: Dictionary) -> int: return maxi(roundi(float(it.wert) * 0.6), 1)

func oeffne(w: String, p: Party) -> void:
	wer = w; _p = p; offen = true; visible = true; Game.menu_open = true; fokus = ""; _roll = 0; _ab = Engine.get_process_frames() + 2; Sfx.ui("pause")
	if State.waren.has(w): return
	# Jede Art hoechstens einmal, nur Waffen auch mehrfach
	var li := []; while li.size() < int(LEUTE[w][2]):
		var arten := li.map(func(q: Dictionary) -> String: return q.slot); var it := Items.wuerfle(State.rng, State.held().stufe() + 1, State.waffentypen(), 40.0, false, State.einzelstuecke() + li.map(func(q: Dictionary) -> String: return q.get("einzel", "")), arten.filter(func(s: String) -> bool: return s != "waffe" or arten.count(s) > 1))
		if int(it.rar) > 0: li.append(it)
	State.waren[w] = li
func schliesse() -> void: offen = false; visible = false; Game.menu_open = false; Sfx.ui("zurueck"); _p = null

func _process(delta: float) -> void:
	if not offen: return
	_spalte(); queue_redraw()
	if Engine.get_process_frames() < _ab: return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): schliesse(); return
	bediene(delta)
	# Der eigene Beutel rollt mit der Auswahl
	if fokus.begins_with("v"): var i := int(fokus.substr(1)); _roll = clampi(_roll, maxi(i - _zeilen() + 1, 0), i)

func _zeilen() -> int: return maxi(int((size.y - 262.0) / 58.0), 4)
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

func _reihe(id_: String, r: Rect2, it: Dictionary, g: int, tun: Callable, geht: bool) -> bool:
	var an := feld(id_, r, tun); reihe(r, an); var m := Rect2(r.position + Vector2(7, 4), Vector2(44, 44)); var c := BONE
	if it.is_empty(): platz(m); symbol("trank", m.get_center(), 40)
	else: ding(m, it); c = Items.RAR_FARBE[int(it.rar)]
	kurz(r.position + Vector2(62, 33), "Heiltrank" if it.is_empty() else it.name, 19, c, r.size.x - 146); symbol("gold", r.end + Vector2(-24, -26), 26, Color.WHITE if geht else Color(1.0, 0.45, 0.4)); rechts(r.end + Vector2(-42, -19), str(g), 19, GOLD if geht else RED); return an
const OBEN := 194.0
func _draw() -> void:
	hots.clear(); if not offen: return
	grund(0.15); Stil.fuellend(self, "gemaelde/" + State.gebiet, Rect2(0, 0, size.x, 176), Color(0.55, 0.55, 0.58), 0.55); draw_rect(Rect2(0, 0, size.x, 176), Color(0, 0, 0, 0.35)); ranke(176.0)
	portraet(Rect2(44, 22, 114, 146), Stil.sprecher(wer)); titel_(Vector2(186, 84), LEUTE[wer][0], 36); text(Vector2(186, 118), LEUTE[wer][1], 21, BONE, 0.0, kursiv)
	symbol("gold", Vector2(size.x - 54, 74), 40); rechts(Vector2(size.x - 80, 82), str(State.gold), 26, GOLD); symbol("trank", Vector2(size.x - 54, 120), 40); rechts(Vector2(size.x - 80, 128), str(State.traenke), 24, BONE)
	var br := (size.x - 100.0) / 3.0; var li: Array = State.waren[wer]; var wahl := {}; titel_(Vector2(40, OBEN + 20), "Angebot", 20); titel_(Vector2(50 + br, OBEN + 20), "Dein Beutel", 20); rechts(Vector2(46 + br * 2.0, OBEN + 20), "%d / %d" % [State.beutel.size(), State.BEUTEL_MAX], 17, MATT); var y := OBEN + 32
	_reihe("t", Rect2(40, y, br, 52), {}, TRANK, trank, State.gold >= TRANK); y += 58
	for i in li.size(): if _reihe("k%d" % i, Rect2(40, y + i * 58, br, 52), li[i], preis(li[i]), kaufe.bind(i), State.gold >= preis(li[i])): wahl = li[i]
	for k in _zeilen():
		var i := k + _roll; if i >= State.beutel.size(): break
		if _reihe("v%d" % i, Rect2(50 + br, OBEN + 32 + k * 58, br, 52), State.beutel[i], ankauf(State.beutel[i]), verkaufe.bind(i), true): wahl = State.beutel[i]
	if State.beutel.is_empty(): text(Vector2(56 + br, OBEN + 62), "Leer.", 19, MATT)
	if State.beutel.size() > _roll + _zeilen(): _reihe_mehr(br)
	var x := 62 + br * 2.0; var ry := OBEN + 22.0; var w := br - 48.0; kasten(Rect2(x, OBEN, br, size.y - OBEN - 60)); x += 24
	if fokus == "t": platz(Rect2(x, ry, 84, 84)); symbol("trank", Vector2(x + 42, ry + 42), 74); titel_(Vector2(x + 100, ry + 50), "Heiltrank", 22); ry += 100; absatz(Vector2(x, ry), "Heilt 35 % des Lebens, danach noch eine Weile etwas mehr. Drei gibt es bei jeder Rast umsonst.", 19, BONE, w)
	if not wahl.is_empty():
		ding(Rect2(x, ry, 84, 84), wahl); var hh := absatz(Vector2(x + 98, ry), wahl.name, 21, Items.RAR_FARBE[int(wahl.rar)], w - 98); hh += absatz(Vector2(x + 98, ry + hh), Items.artname(wahl), 16, MATT, w - 98); ry += maxf(hh, 84) + 10
		for z: Dictionary in Items.zeilen(wahl): ry += absatz(Vector2(x, ry), z.text, 18, {"spanne": GOLD, "eigen": MATT, "buerde": RED, "wirkung": TEAL}.get(z.art, BONE), w)
		if Items.spruch(wahl) != "": ry += absatz(Vector2(x, ry + 6), "„" + Items.spruch(wahl) + "“", 17, Color(GOLD, 0.85), w, kursiv) + 6
		trenner(Vector2(x, ry + 12), w); ry += 20; var traegt := State.mitglieder().filter(func(h: Hero) -> bool: return Items.passt(wahl, h)).map(func(h: Hero) -> String: return h.name); ry += absatz(Vector2(x, ry), "Passt zu: " + ", ".join(traegt) if not traegt.is_empty() else "Passt zu niemandem in der Gruppe", 17, TEAL if not traegt.is_empty() else RED, w)
		for h: Hero in State.mitglieder(): for p: String in Items.plaetze(wahl, h): if h.ausr.has(p): ry += absatz(Vector2(x, ry), "%s trägt: %s" % [h.name, h.ausr[p].name], 16, MATT, w)
	hinweise(Vector2(24, size.y - 18), [["interact", "Kaufen" if not fokus.begins_with("v") else "Verkaufen"], ["dodge" if Game.using_pad else "menu", "Gehen"]])
## Unsichtbares Feld unter der Liste, damit die Auswahl weiterrollt
func _reihe_mehr(br: float) -> void: var i := _roll + _zeilen(); var y := OBEN + 32 + _zeilen() * 58; feld("v%d" % i, Rect2(50 + br, y, br, 16)); text(Vector2(50 + br, y + 10), "▼", 16, GOLD, br)
