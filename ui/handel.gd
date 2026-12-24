class_name Handel
extends Ui
## Laden: links das Angebot, rechts der eigene Beutel. Der Bestand steht im Spielstand.
static var LEUTE: Dictionary = Kampagne.dazu(LEUTE_PROLOG, "LEUTE")
const LEUTE_PROLOG := {"ollo": ["Ollo Brandt", "Alles trocken. Fast alles ehrlich.", 8], "bente": ["Bente Karsk", "Gebraucht. Frag nicht, von wem.", 8]}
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
	wer = w; _p = p; offen = true; visible = true; Game.menu_open = true; fokus = ""; _roll = 0; _fuer = -1; _ab = Engine.get_process_frames() + 2; Sfx.ui("pause")
	if State.waren.has(w): return
	if Items.Dinge.WAREN.has(w): State.waren[w] = Items.Dinge.WAREN[w].map(Items.einzel); return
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
	for q: Array in [["fig_l", -1], ["fig_r", 1]]: if Input.is_action_just_pressed(q[0]) and fokus != "t": _fuer = posmod((_fuer if _fuer >= 0 else State.mitglieder().find(_figur_fuer(_gewaehlt()))) + int(q[1]), State.mitglieder().size()); Sfx.ui("wahl")
	var vorher := fokus; bediene(delta); if fokus != vorher and not _gewaehlt().is_empty() and _fuer >= 0 and _fuer < State.mitglieder().size() and not Items.passt(_gewaehlt(), State.mitglieder()[_fuer]): _fuer = -1
	# Der eigene Beutel rollt mit der Auswahl
	if fokus.begins_with("v"): var i := int(fokus.substr(1)); _roll = clampi(_roll, maxi(i - _zeilen() + 1, 0), i)

func _gewaehlt() -> Dictionary:
	var li: Array = State.beutel if fokus.begins_with("v") else State.waren[wer]; var i := int(fokus.substr(1)); return li[i] if fokus.left(1) in ["v", "k"] and i < li.size() else {}
func _zeilen() -> int: return maxi(int((size.y - OBEN - 32.0 - 72.0) / 58.0), 4)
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
	var an := feld(id_, r, tun); reihe(r, an); var m := Rect2(r.position + Vector2(7, 4), Vector2(44, 44)); var c := BONE; var w := r.size.x - 62 - 74
	if it.is_empty(): platz(m); symbol("trank", m.get_center(), 40)
	else: ding(m, it); c = Items.RAR_FARBE[int(it.rar)]
	zweizeilig(r.position + Vector2(62, 0), "Heiltrank" if it.is_empty() else it.name, 18, c, w, r.size.y)
	symbol("gold", r.end + Vector2(-24, -26), 26, Color.WHITE if geht else Color(1.0, 0.45, 0.4)); rechts(r.end + Vector2(-42, -19), str(g), 19, GOLD if geht else RED); return an
const OBEN := 164.0
var _fuer := -1            # Figur im Vergleich, -1 = die erste, der das Stueck passt
func _figur_fuer(it: Dictionary) -> Hero:
	var li := State.mitglieder(); if _fuer >= 0 and _fuer < li.size(): return li[_fuer]
	for h: Hero in li: if Items.passt(it, h): return h
	return li[0]
func _draw() -> void:
	hots.clear(); if not offen: return
	grund(0.15); Stil.fuellend(self, Gebiete.gemaelde(State.gebiet), Rect2(0, 0, size.x, 146), Color(0.55, 0.55, 0.58), 0.55); draw_rect(Rect2(0, 0, size.x, 146), Color(0, 0, 0, 0.35)); ranke(146.0)
	portraet(Rect2(44, 12, 96, 122), Stil.sprecher(wer)); titel_(Vector2(166, 68), LEUTE[wer][0], 34); text(Vector2(166, 100), LEUTE[wer][1], 21, BONE, 0.0, kursiv)
	symbol("gold", Vector2(size.x - 54, 54), 40); rechts(Vector2(size.x - 80, 62), str(State.gold), 26, GOLD); symbol("trank", Vector2(size.x - 54, 100), 40); rechts(Vector2(size.x - 80, 108), str(State.traenke), 24, BONE)
	var br := 336.0; var x2 := 24.0 + br + 12.0; var li: Array = State.waren[wer]; var wahl := {}; titel_(Vector2(28, OBEN + 20), "Angebot", 18); titel_(Vector2(x2 + 4, OBEN + 20), "Dein Beutel", 18); rechts(Vector2(x2 + br - 4, OBEN + 20), "%d / %d" % [State.beutel.size(), State.BEUTEL_MAX], 17, MATT); var y := OBEN + 32
	_reihe("t", Rect2(24, y, br, 52), {}, TRANK, trank, State.gold >= TRANK); y += 58
	for i in li.size(): if _reihe("k%d" % i, Rect2(24, y + i * 58, br, 52), li[i], preis(li[i]), kaufe.bind(i), State.gold >= preis(li[i])): wahl = li[i]
	for k in _zeilen():
		var i := k + _roll; if i >= State.beutel.size(): break
		if _reihe("v%d" % i, Rect2(x2, OBEN + 32 + k * 58, br, 52), State.beutel[i], ankauf(State.beutel[i]), verkaufe.bind(i), true): wahl = State.beutel[i]
	if State.beutel.is_empty(): text(Vector2(x2 + 8, OBEN + 62), "Leer.", 19, MATT)
	if State.beutel.size() > _roll + _zeilen(): _reihe_mehr(x2, br)
	# Rechts: fuer wen, dann Karten und Vergleich
	var x := x2 + br + 14.0; var r := Rect2(x, OBEN + 40, size.x - x - 24, size.y - OBEN - 40 - 60)
	if wahl.is_empty(): r = Rect2(x, OBEN, size.x - x - 24, size.y - OBEN - 60); kasten(r); platz(Rect2(x + 24, r.position.y + 24, 84, 84)); symbol("trank", Vector2(x + 66, r.position.y + 66), 74); titel_(Vector2(x + 124, r.position.y + 74), "Heiltrank", 22); absatz(Vector2(x + 24, r.position.y + 126), "Heilt 35 % des Lebens, danach noch eine Weile etwas mehr. Drei gibt es bei jeder Rast umsonst.", 19, BONE, r.size.x - 48)
	else:
		var h := _figur_fuer(wahl); var leute := State.mitglieder(); var bl := taste_(Vector2(x, OBEN + 4), taste("fig_l"), 24); var fx := x + bl + 8; var fb := (r.size.x - bl * 2.0 - 16.0) / leute.size()
		for i in leute.size():
			var q: Hero = leute[i]; var f := Rect2(fx + i * fb, OBEN - 2, fb - 6, 36); Stil.drei(self, "reihe_an" if q == h else "reihe", f, 146.0); text(f.position + Vector2(0, 24), q.name, 16, (Color(1.0, 0.90, 0.66) if q == h else BONE) if Items.passt(wahl, q) else Color(MATT, 0.5), f.size.x)
		taste_(Vector2(r.end.x - bl, OBEN + 4), taste("fig_r"), 24); var kopf := "Im Beutel" if fokus.begins_with("v") else "Im Angebot"
		if Items.passt(wahl, h): var wo := Items.platz_fuer(wahl, h); gegenueber(r, wahl, h.ausr.get(wo, {}), h, kopf, "%s trägt" % h.name)
		else: var kr := Rect2(r.position, Vector2(r.size.x, 0)); kr.size.y = dingkarte(kr, wahl, kopf, false) + 6; dingkarte(kr, wahl, kopf); absatz(Vector2(x + 18, kr.end.y + 14), ("%s kann das nicht tragen." if _fuer >= 0 else "%s und auch sonst niemand in der Gruppe kann das tragen.") % h.name, 18, WERTFARBE.buerde, r.size.x - 36)
	hinweise(Vector2(24, size.y - 18), [["interact", "Kaufen" if not fokus.begins_with("v") else "Verkaufen"], ["dodge" if Game.using_pad else "menu", "Gehen"]])
## Unsichtbares Feld unter der Liste, damit die Auswahl weiterrollt
func _reihe_mehr(x: float, br: float) -> void: var i := _roll + _zeilen(); var y := OBEN + 32 + _zeilen() * 58; feld("v%d" % i, Rect2(x, y, br, 16)); text(Vector2(x, y + 10), "▼", 16, GOLD, br)
