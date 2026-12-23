class_name Menu
extends Ui
## Gruppenmenue mit sechs Reitern. L1/R1 Reiter, L2/R2 Figur.
const REITER := ["Baum", "Fähigkeiten", "Ausrüstung", "Taktik", "Aufträge", "System"]
const PLATZ := {"attack": "Grundangriff", "core": "Kernfähigkeit", "skill1": "Fähigkeit 1", "skill2": "Fähigkeit 2", "skill3": "Fähigkeit 3", "ult": "Ultimative"}
var reiter := 0
var wer := 0
var offen := false
var am_lager := false
var darf_speichern := Callable()
var baum: TreeView
var _slot := "attack"
var _roll := 0
var _frage := ""
var _frage_tun := Callable()
var _q := ""
var _nachricht := ""
var _nachricht_t := 0.0

func _ready() -> void:
	super(); visible = false; baum = TreeView.new(); add_child(baum); baum.visible = false

func oeffne(r: int, lager := false, figur := -1) -> void:
	reiter = r; am_lager = lager; offen = true; visible = true; Game.menu_open = true; fokus = ""; _frage = ""; wer = clampi(wer if figur < 0 else figur, 0, State.gruppe.size() - 1); Sfx.ui("pause")
	_eingabe_ab = Engine.get_process_frames() + 1
func schliesse() -> void: offen = false; visible = false; Game.menu_open = false; am_lager = false; _belegen = false; _warte = ""; Sfx.ui("zurueck"); _zu = Engine.get_process_frames()
var _eingabe_ab := 0
var _zu := 0
func h() -> Hero: return State.helden[State.gruppe[clampi(wer, 0, State.gruppe.size() - 1)]]
func melde(s: String) -> void: _nachricht = s; _nachricht_t = 2.5

func _process(delta: float) -> void:
	if not offen: return
	size = get_viewport_rect().size
	_nachricht_t -= delta
	baum.visible = reiter == 0 and _frage == ""; baum.position = Vector2(0, 104); baum.size = size - Vector2(0, 154); baum.am_lager = am_lager; baum.zeige(h())
	if _warte != "": _warte_t -= delta; _warte = "" if _warte_t <= 0.0 else _warte; queue_redraw(); return
	if Engine.get_process_frames() < _eingabe_ab: queue_redraw(); return
	if reiter != 5: _belegen = false
	if _belegen and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): _belegen = false; fokus = "tasten"; Sfx.ui("zurueck"); queue_redraw(); return
	if _frage != "":
		if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): _frage = ""; fokus = ""
		else: bediene(delta)
		queue_redraw(); return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu") or Input.is_action_just_pressed("gruppe"): schliesse(); return
	for q: Array in [["tab_l", -1], ["tab_r", 1]]: if Input.is_action_just_pressed(q[0]): reiter = posmod(reiter + int(q[1]), REITER.size()); fokus = ""; _roll = 0; Sfx.ui("wahl")
	for q: Array in [["fig_l", -1], ["fig_r", 1]]: if Input.is_action_just_pressed(q[0]) and reiter < 4: wer = posmod(wer + int(q[1]), State.gruppe.size()); Sfx.ui("wahl")
	if not Game.using_pad and Input.is_action_just_pressed("m_klick"):
		var m := get_local_mouse_position()
		for i in REITER.size(): if _reiter_r(i).has_point(m): reiter = i; fokus = ""
		if reiter < 4: for i in State.gruppe.size(): if _figur_r(i).has_point(m): wer = i
	if reiter == 0: baum.bediene_baum(delta); baum.queue_redraw()
	else: bediene(delta)
	queue_redraw()

func _reiter_r(i: int) -> Rect2: return Rect2(70 + i * 158, 8, 150, 42)
func _figur_r(i: int) -> Rect2: return Rect2(70 + i * 158, 58, 150, 38)

func _draw() -> void:
	hots.clear(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.03, 0.037, 1.0 if reiter == 0 else 0.97))
	text(Vector2(18, 37), taste("tab_l"), 20, TEAL); text(Vector2(70 + REITER.size() * 158 + 6, 37), taste("tab_r"), 20, TEAL)
	for i in REITER.size():
		var r := _reiter_r(i); if i == reiter: draw_rect(r, Color(TEAL, 0.16)); draw_rect(Rect2(r.position + Vector2(0, 40), Vector2(r.size.x, 3)), GOLD)
		text(r.position + Vector2(0, 28), REITER[i], 21, GOLD if i == reiter else MATT, r.size.x)
	draw_string(schrift, Vector2(size.x - 220, 37), "%d Gold" % State.gold, HORIZONTAL_ALIGNMENT_RIGHT, 200, 20, GOLD)
	if reiter < 4:
		text(Vector2(18 if Game.using_pad else 6, 83), taste("fig_l"), 20 if Game.using_pad else 15, TEAL); text(Vector2(70 + State.gruppe.size() * 158 + 6, 83), taste("fig_r"), 20 if Game.using_pad else 15, TEAL)
		for i in State.gruppe.size():
			var r := _figur_r(i); var q: Hero = State.helden[State.gruppe[i]]; kasten(r, GOLD if i == wer else Color(TEAL, 0.25))
			text(r.position + Vector2(12, 26), q.name, 19, BONE if i == wer else MATT); if q.punkte_frei() + q.attr_frei > 0: draw_circle(r.position + Vector2(136, 19), 5, TEAL)
	match reiter:
		1: _faehigkeiten()
		2: _ausruestung()
		3: _taktik()
		4: _auftraege()
		5: _system()
	draw_line(Vector2(0, size.y - 50), Vector2(size.x, size.y - 50), Color(TEAL, 0.3), 1.0)
	var hin: Array = [[["interact", "Lernen"], ["m_x", "Belegen"], ["m_y", "Vergessen" + ("" if am_lager else " (5 Gold)")], ["RS" if Game.using_pad else "Rad", "Zoom"]], [["interact", "Wählen"]], [["interact", "Anlegen"], ["m_x", "Zu Gold machen"]], [["interact", "Weiter"], ["m_x", "Zurück"], ["m_y", "Regel löschen"]], [], [["interact", "Wählen"]]][reiter]
	if fokus in ["vMusik", "vKlang"]: hin = [["interact", "Lauter"], ["m_x", "Leiser"]]
	hinweise(Vector2(24, size.y - 17), hin + [["dodge" if Game.using_pad else "menu", "Schließen"]])
	if _nachricht_t > 0.0: draw_string(schrift, Vector2(size.x - 520, size.y - 17), _nachricht, HORIZONTAL_ALIGNMENT_RIGHT, 500, 19, GOLD)
	if _frage != "":
		hots.clear(); draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.7)); var k := Rect2(size.x * 0.5 - 290, size.y * 0.36, 580, 170); kasten(k, GOLD, 2.0)
		draw_multiline_string(schrift, k.position + Vector2(24, 48), _frage, HORIZONTAL_ALIGNMENT_CENTER, 532, 22, 2, BONE)
		for i in 2: var r := Rect2(k.position + Vector2(40 + i * 260, 106), Vector2(240, 44)); _knopf("f%d" % i, r, ["Abbrechen", "Ja"][i], (func() -> void: _frage = ""; fokus = "") if i == 0 else (func() -> void: _frage = ""; fokus = ""; _frage_tun.call()))

func frage(s: String, tun: Callable) -> void: _frage = s; _frage_tun = tun; fokus = "f0"
func _knopf(id: String, r: Rect2, s: String, tun: Callable, x := Callable(), y := Callable(), gr := 21, c := BONE) -> bool:
	var an := feld(id, r, tun, x, y); kasten(r, GOLD if an else Color(TEAL, 0.28), 2.0); text(r.position + Vector2(0, r.size.y * 0.5 + gr * 0.36), s, gr, GOLD if an else c, r.size.x); return an

# --- Faehigkeiten ---
func _faehigkeiten() -> void:
	var q := h(); var zeig := ""
	for i in Hero.SLOTS.size():
		var s: String = Hero.SLOTS[i]; var r := Rect2(24, 116 + i * 96, 330, 86); var an := feld("p" + s, r, func() -> void: _slot = s; fokus = "l0"; _roll = 0)
		if an: _slot = s
		kasten(r, GOLD if an else (TEAL if s == _slot else Color(TEAL, 0.25)), 2.0); var id: String = q.belegung.get(s, "")
		if id != "": Icons.zeichne(self, r.position + Vector2(44, 46), Abilities.D[id], TEAL if s != "ult" else GOLD); zeig = id if an else zeig
		else: draw_dashed_line(r.position + Vector2(24, 64), r.position + Vector2(64, 24), Color(MATT, 0.5), 2)
		text(r.position + Vector2(88, 34), Abilities.D[id].name if id != "" else "leer", 21, BONE if id != "" else MATT); text(r.position + Vector2(88, 62), "%s  ·  %s" % [taste(s), PLATZ[s]], 16, MATT)
	var liste: Array = q.bekannt().filter(func(x: String) -> bool: return q.passt(_slot, x))
	text(Vector2(384, 138), "Zur Wahl für: " + PLATZ[_slot], 20, GOLD)
	if liste.is_empty(): absatz(Vector2(384, 152), "Noch nichts Passendes gelernt. Fähigkeiten liegen im Baum als große Quadrate, ultimative am Ende eines Pfads.", 18, MATT, 400)
	for i in liste.size():
		var id: String = liste[i]; var r := Rect2(384, 156 + i * 66, 400, 58); var slot := _slot
		var an := feld("l%d" % i, r, func() -> void: q.belege(slot, id); Sfx.ui("befehl"); State.geaendert.emit(); fokus = "p" + slot)
		kasten(r, GOLD if an else Color(TEAL, 0.25), 2.0); Icons.zeichne(self, r.position + Vector2(34, 31), Abilities.D[id], TEAL, 0.72); text(r.position + Vector2(70, 36), Abilities.D[id].name, 20, GOLD if q.belegung.get(_slot, "") == id else BONE)
		if an: zeig = id
	var k := Rect2(814, 116, size.x - 838, size.y - 190); kasten(k)
	if zeig != "":
		var a := q.wirksam(zeig); var y := k.position.y + 16; var w := k.size.x - 40; var x := k.position.x + 20
		y += absatz(Vector2(x, y), a.name, 27, GOLD, w) + 4; y += absatz(Vector2(x, y), a.desc, 20, BONE, w) + 10
		for z: String in Texts.faehigkeit(a, q.blatt().base): y += absatz(Vector2(x, y), z, 18, TEAL, w) + 2

# --- Ausruestung ---
func _ausruestung() -> void:
	var q := h(); var b := q.blatt(); var zeig := {}; var alt := {}
	for i in Items.SLOTS.size():
		var s: String = Items.SLOTS[i]; var it: Dictionary = q.ausr.get(s, {}); var r := Rect2(24, 116 + i * 60, 320, 52)
		var an := feld("s" + s, r, func() -> void: if State.ablegen(h(), s): Sfx.ui("zurueck"))
		kasten(r, GOLD if an else Color(TEAL, 0.25), 2.0); text(r.position + Vector2(12, 20), Items.SLOT_NAME[s], 14, MATT); kurz(r.position + Vector2(12, 42), it.get("name", "leer"), 18, Items.RAR_FARBE[int(it.rar)] if not it.is_empty() else MATT, 296)
		if an: zeig = it
	var y := 430.0
	for k: String in SkillTree.ATTR:
		var r := Rect2(24, y, 320, 34); var an := feld("a" + k, r, func() -> void:
			if q.attr_frei > 0: q.attr[k] += 1; q.attr_frei -= 1; q.geaendert(); State.geaendert.emit(); Sfx.ui("befehl")
			else: Sfx.ui("nein"))
		kasten(r, GOLD if an else Color(TEAL, 0.18)); text(r.position + Vector2(12, 23), Texts.ATTR[k], 18, BONE); text(r.position + Vector2(170, 24), str(q.attribut(k)), 20, TEAL); if q.attr_frei > 0: text(r.position + Vector2(286, 25), "+", 24, GOLD)
		if an: zeig = {"attr": k}
		y += 38
	text(Vector2(24, y + 18), "%d Attributpunkte frei" % q.attr_frei, 16, TEAL if q.attr_frei > 0 else MATT)
	# Beutel
	text(Vector2(370, 138), "Beutel  %d / %d" % [State.beutel.size(), State.BEUTEL_MAX], 20, GOLD)
	var sp := 2; var bw := 236.0; var zeilen := int((size.y - 230) / 58.0); var n := State.beutel.size(); var fi := int(fokus.substr(1)) if fokus.begins_with("i") else -1
	if fi >= n and n > 0: fokus = "i%d" % (n - 1); fi = n - 1
	if fi >= 0: _roll = clampi(_roll, fi / sp - zeilen + 1, fi / sp)
	_roll = clampi(_roll, 0, maxi(0, ceili(n / float(sp)) - zeilen))
	for i in n:
		var ze := i / sp - _roll; if ze < -1 or ze > zeilen: continue
		var it: Dictionary = State.beutel[i]; var r := Rect2(370 + (i % sp) * (bw + 8), 154 + ze * 58, bw, 50); var sichtbar := ze >= 0 and ze < zeilen
		var an := feld("i%d" % i, r, func() -> void: Sfx.ui("befehl" if State.anlegen(h(), i) else "nein"), func() -> void: State.zerlegen(i); Sfx.ui("zurueck"))
		if not sichtbar: continue
		var ok := Items.passt(it, q); kasten(r, GOLD if an else Color(Items.RAR_FARBE[int(it.rar)], 0.4 if ok else 0.12), 2.0); draw_rect(Rect2(r.position, Vector2(4, 50)), Items.RAR_FARBE[int(it.rar)])
		text(r.position + Vector2(14, 18), Items.SLOT_NAME[it.slot], 13, MATT); kurz(r.position + Vector2(14, 40), it.name, 17, Items.RAR_FARBE[int(it.rar)] if ok else Color(MATT, 0.6), bw - 22)
		if an: zeig = it; alt = q.ausr.get(it.slot, {})
	if n == 0: absatz(Vector2(370, 156), "Leer. Gegner lassen Beute fallen, die mit einer Lichtsäule markiert ist.", 18, MATT, 420)
	var kx := 866.0; var k := Rect2(kx, 116, size.x - kx - 24, size.y - 190); kasten(k); var x := kx + 18; var w := k.size.x - 36; var yy := 130.0
	if zeig.has("attr"): yy += absatz(Vector2(x, yy), Texts.ATTR[zeig.attr], 25, GOLD, w) + 6; yy += absatz(Vector2(x, yy), Texts.ATTR_TEXT[zeig.attr], 19, BONE, w) + 6; yy += absatz(Vector2(x, yy), "Attribute öffnen auch Antworten in Gesprächen.", 17, MATT, w) + 14
	elif not zeig.is_empty():
		yy += _gegenstand(zeig, x, yy, w)
		if not Items.passt(zeig, q): yy += absatz(Vector2(x, yy), "Trägt nur: " + ", ".join(State.mitglieder().filter(func(z: Hero) -> bool: return Items.passt(zeig, z)).map(func(z: Hero) -> String: return z.name)), 17, RED, w)
		if not alt.is_empty(): draw_line(Vector2(x, yy + 6), Vector2(x + w, yy + 6), Color(TEAL, 0.3)); yy += 14; yy += absatz(Vector2(x, yy), "Zurzeit angelegt", 15, MATT, w); yy += _gegenstand(alt, x, yy, w)
	var werte := [["Leben", b.hp], ["Grundschaden", snappedf(b.base, 0.1)], ["Rüstung", b.armor], ["Haltung", b.poise], ["Kritisch", "%s %%" % Texts.zahl(8.0 + q.mod("krit"))], ["Lauftempo", Texts.zahl(b.speed)]]
	var wy := k.end.y - 86
	if yy < wy - 6:
		draw_line(Vector2(x, wy - 8), Vector2(x + w, wy - 8), Color(TEAL, 0.3))
		for i in werte.size(): var pz := Vector2(x + (i % 2) * w * 0.52, wy + 16 + (i / 2) * 26); text(pz, werte[i][0], 15, MATT); text(pz + Vector2(118 if i % 2 else 84, 0), str(werte[i][1]) if werte[i][1] is String else Texts.zahl(werte[i][1]), 17, BONE)

func _gegenstand(it: Dictionary, x: float, y: float, w: float) -> float:
	var y0 := y
	y += absatz(Vector2(x, y), it.name, 22, Items.RAR_FARBE[int(it.rar)], w); y += absatz(Vector2(x, y), "%s, %s" % [Items.RAR[int(it.rar)], Items.SLOT_NAME[it.slot]], 15, MATT, w) + 5
	for z: String in Items.text(it): y += absatz(Vector2(x, y), z, 18, BONE, w) + 1
	if Items.spruch(it) != "": y += 4 + absatz(Vector2(x, y + 4), Items.spruch(it), 16, Color(GOLD, 0.8), w)
	return y - y0 + 4

# --- Taktik ---
func _taktik() -> void:
	var q := h()
	if wer == 0: absatz(Vector2(24, 112), "Diese Regeln gelten für %s, sobald du eine andere Figur steuerst." % q.name, 17, MATT, 900)
	else: absatz(Vector2(24, 112), "Regeln gelten von oben nach unten und gehen dem Verhalten vor. Befehle aus der Pause gehen allem vor.", 17, MATT, 1100)
	text(Vector2(24, 168), "Verhalten", 21, GOLD); var i := 0
	for v: String in Tactics.VERHALTEN:
		var r := Rect2(24 + i * 250, 182, 238, 46); _knopf("v" + v, r, v.capitalize(), func() -> void: q.verhalten = v; State.geaendert.emit(); Sfx.ui("befehl"), Callable(), Callable(), 20, TEAL if q.verhalten == v else BONE)
		if q.verhalten == v: draw_circle(r.position + Vector2(20, 23), 6, TEAL)
		i += 1
	absatz(Vector2(24, 234), Tactics.VERHALTEN[q.verhalten], 18, BONE, 900)
	text(Vector2(24, 304), "Regeln", 21, GOLD); var wk: Array = Tactics.WENN.keys(); var dk: Array = Tactics.DANN.keys()
	for n in Tactics.MAX:
		var y := 320.0 + n * 58
		if n < q.regeln.size():
			var rg: Dictionary = q.regeln[n]; var weg := func() -> void: q.regeln.remove_at(n); Sfx.ui("zurueck")
			text(Vector2(24, y + 32), "%d" % (n + 1), 20, MATT); text(Vector2(52, y + 32), "Wenn", 18, MATT); text(Vector2(560, y + 32), "dann", 18, MATT)
			var schritt := func(feldname: String, l: Array, d: int) -> void: rg[feldname] = l[posmod(l.find(rg[feldname]) + d, l.size())]; Sfx.ui("wahl")
			_knopf("w%d" % n, Rect2(112, y, 430, 48), Tactics.WENN[rg.wenn], schritt.bind("wenn", wk, 1), schritt.bind("wenn", wk, -1), weg, 19)
			var dn: String = Tactics.DANN[rg.dann]; if q.belegung.has(rg.dann): dn += ": " + Abilities.D[q.belegung[rg.dann]].name
			_knopf("d%d" % n, Rect2(616, y, 430, 48), dn, schritt.bind("dann", dk, 1), schritt.bind("dann", dk, -1), weg, 19)
		elif n == q.regeln.size(): _knopf("neu", Rect2(112, y, 430, 48), "+ Regel hinzufügen", func() -> void: q.regeln.append({"wenn": "freund_50", "dann": "core"}); fokus = "w%d" % n; Sfx.ui("befehl"), Callable(), Callable(), 19, MATT)
	text(Vector2(24, 590), "Nur auf Befehl", 21, GOLD); absatz(Vector2(180, 572), "Gewählte Fähigkeiten setzt die Figur nie von sich aus ein.", 17, MATT, 700)
	i = 0
	for s: String in ["core", "skill1", "skill2", "skill3", "ult"]:
		var an: bool = s in q.nur_befehl; var nm: String = Abilities.D[q.belegung[s]].name if q.belegung.has(s) else "leer"
		_knopf("n" + s, Rect2(24 + i * 244, 606, 236, 46), nm, func() -> void:
			if s in q.nur_befehl: q.nur_befehl.erase(s)
			else: q.nur_befehl.append(s)
			Sfx.ui("befehl"), Callable(), Callable(), 18, RED if an else BONE)
		if an: draw_line(Vector2(24 + i * 244 + 12, 606 + 34), Vector2(24 + i * 244 + 28, 606 + 12), RED, 3)
		i += 1

# --- Auftraege ---
func _auftraege() -> void:
	var ids: Array = State.quests.keys(); ids.sort_custom(func(a: String, b: String) -> bool: return int(State.erledigt(a)) < int(State.erledigt(b)))
	if ids.is_empty(): text(Vector2(24, 140), "Noch keine Aufträge.", 20, MATT)
	for i in ids.size():
		var id: String = ids[i]; var r := Rect2(24, 80 + i * 60, 400, 52); var an := feld("q" + id, r); var fertig := State.erledigt(id); if an: _q = id
		kasten(r, GOLD if an else Color(TEAL, 0.25), 2.0); kurz(r.position + Vector2(16, 33), Quests.D[id].name, 21, MATT if fertig else BONE, 290); if fertig: text(r.position + Vector2(320, 33), "erfüllt", 16, TEAL)
	var k := Rect2(450, 80, 470, size.y - 154); kasten(k)
	if _q in ids:
		var d: Dictionary = Quests.D[_q]; var y := 96.0; y += absatz(Vector2(472, y), d.name, 26, GOLD, 426) + 8; var st: int = State.quests[_q]
		for s in range(st, 0, -1): y += absatz(Vector2(472, y), d.stufen[s - 1], 20, BONE if s == st else Color(MATT, 0.7), 426) + 12
		if _q == "lichter" and st == 1: absatz(Vector2(472, y), "Angezündet: %d von 3" % [1, 2, 3].filter(func(n: int) -> bool: return State.flags.has("licht%d" % n)).size(), 19, TEAL, 426)
	var x := 944.0; kasten(Rect2(x, 80, size.x - x - 24, size.y - 154)); text(Vector2(x + 20, 112), "Gefährten", 22, GOLD); var yy := 136.0
	for u: String in State.zustimmung:
		var z: int = State.zustimmung[u]; text(Vector2(x + 20, yy + 18), State.helden[u].name if State.helden.has(u) else u.capitalize(), 20, BONE)
		text(Vector2(x + 110, yy + 17), "vertraut dir" if z >= 20 else ("mag dich" if z >= 8 else ("neutral" if z > -8 else ("misstraut dir" if z > -20 else "steht kurz davor zu gehen"))), 16, TEAL if z >= 8 else (MATT if z > -8 else RED))
		var br := size.x - x - 64; draw_rect(Rect2(x + 20, yy + 28, br, 6), Color(0.09, 0.13, 0.14)); var m := x + 20 + br * 0.5; var l := br * 0.5 * z / 50.0; draw_rect(Rect2(minf(m, m + l), yy + 28, absf(l), 6), TEAL if z >= 0 else RED); draw_line(Vector2(m, yy + 25), Vector2(m, yy + 37), MATT, 1.0); yy += 58

# --- System ---
## Lautstaerke: Bestaetigen macht lauter, X leiser, nach 10 folgt wieder 0
func _regler(bus: String, name_: String, y: float) -> void:
	var r := Rect2(40, y, 400, 44); var v: int = Game.laut[bus]
	var an := feld("v" + bus, r, func() -> void: Game.stelle_laut(bus, (v + 1) % 11); Sfx.ui("wahl"), func() -> void: Game.stelle_laut(bus, posmod(v - 1, 11)); Sfx.ui("wahl"))
	kasten(r, GOLD if an else Color(TEAL, 0.28), 2.0); text(r.position + Vector2(18, 30), name_, 21, GOLD if an else BONE)
	for i in 10: draw_rect(Rect2(r.position + Vector2(150 + i * 23, 14), Vector2(17, 16)), (GOLD if an else TEAL) if i < v else Color(MATT, 0.22))

const AKTION := {"attack": "Angriff", "core": "Kernfähigkeit", "skill1": "Fähigkeit 1", "skill2": "Fähigkeit 2", "skill3": "Fähigkeit 3", "ult": "Ultimative", "dodge": "Ausweichen, Zurück", "tactical": "Taktische Pause", "interact": "Ansprechen, Wählen", "target_next": "Ziel wechseln", "trank": "Trank", "formation": "Aufstellung", "gruppe": "Gruppenmenü", "menu": "System", "move_up": "Nach oben", "move_down": "Nach unten", "move_left": "Nach links", "move_right": "Nach rechts"}
var _belegen := false
var _warte := ""      # Aktion, die gerade eine neue Taste bekommt
var _warte_t := 0.0
func _tasten() -> void:
	var pad := Game.using_pad; text(Vector2(40, 100), "Tasten belegen: " + ("Controller" if pad else "Tastatur und Maus"), 24, GOLD)
	text(Vector2(40, 128), "Aktion wählen, dann die neue Taste drücken. Ist sie schon vergeben, tauschen beide.", 17, MATT)
	var li: Array = Game.BELEGBAR.filter(func(a: String) -> bool: return not (pad and a in Game.NUR_TASTATUR))
	for i in li.size():
		var a: String = li[i]; var r := Rect2(40 + (i / 9) * 420, 146 + (i % 9) * 52, 400, 44); var w := _warte == a
		var an := feld("b" + a, r, func() -> void: _warte = a; _warte_t = 6.0; Sfx.ui("befehl")); kasten(r, GOLD if an or w else Color(TEAL, 0.28), 2.0)
		text(r.position + Vector2(16, 30), AKTION[a], 20, GOLD if an else BONE); draw_string(schrift, r.position + Vector2(200, 30), "Taste drücken …" if w else code_name(Game.belegt(a, pad), pad), HORIZONTAL_ALIGNMENT_RIGHT, 184, 20, GOLD if w or Game.eigene.get(a, [null, null])[1 if pad else 0] != null else TEAL)
	_knopf("bz", Rect2(40, 146 + 9 * 52 + 8, 400, 44), "Zurück", func() -> void: _belegen = false; fokus = "tasten")
	_knopf("bs", Rect2(460, 146 + 9 * 52 + 8, 400, 44), "Standard wiederherstellen", func() -> void: Game.tasten_zurueck(); melde("Standard wiederhergestellt"); Sfx.ui("befehl"))
	if pad: absatz(Vector2(890, 146), "Bewegen und Zielen bleiben auf den Sticks, die Ultimative auf beiden Sticks zugleich. Rückseitentasten lassen sich in den Controller-Einstellungen von Steam zusätzlich belegen.", 17, MATT, size.x - 930)
func _input(e: InputEvent) -> void:
	if _warte == "" or not offen: return
	var c: Variant = Game.code_von(e, Game.using_pad); if c == null: return
	get_viewport().set_input_as_handled(); var a := _warte; _warte = ""; _eingabe_ab = Engine.get_process_frames() + 12
	if not Game.gueltig(a, Game.using_pad, c): Sfx.ui("nein"); return
	var t := Game.belege(a, Game.using_pad, c); Sfx.ui("befehl"); melde(AKTION[a] + (" getauscht mit " + AKTION[t] if t != "" else " neu belegt"))

func _system() -> void:
	if _belegen: _tasten(); return
	var li := [["Weiterspielen", schliesse], ["Bilder pro Sekunde: " + ("40, spart Akku" if Engine.max_fps == 40 else "60"), func() -> void: Game.einstellen(Game.grafik, 0 if Engine.max_fps == 40 else 40, Game.zeige_leistung)], ["Grafik: " + Game.GRAFIK[Game.grafik], func() -> void: Game.einstellen((Game.grafik + 1) % 3, Engine.max_fps, Game.zeige_leistung)], ["Leistungsanzeige: " + ("an" if Game.zeige_leistung else "aus"), func() -> void: Game.einstellen(Game.grafik, Engine.max_fps, not Game.zeige_leistung)], ["Schwierigkeit: " + State.GRAD[State.grad], func() -> void: State.grad = (State.grad + 1) % 3; melde("Gilt für neu erscheinende Gegner")],
		["Zum Titelbild", func() -> void: frage("Zum Titelbild? Nicht gespeicherter Fortschritt geht verloren.", func() -> void: schliesse(); Game.tactical = false; get_tree().change_scene_to_file("res://ui/title.tscn"))], ["Spiel beenden", func() -> void: frage("Spiel beenden? Nicht gespeicherter Fortschritt geht verloren.", func() -> void: get_tree().quit())]]
	for i in li.size(): _knopf("y%d" % i, Rect2(40, 84 + i * 52, 400, 44), li[i][0], li[i][1])
	_regler("Musik", "Musik", 84 + 7 * 52); _regler("Klang", "Klänge", 84 + 8 * 52); _knopf("tasten", Rect2(40, 84 + 9 * 52, 400, 44), "Tasten belegen", func() -> void: _belegen = true; fokus = "b" + Game.BELEGBAR[0]; Sfx.ui("befehl"))
	text(Vector2(500, 112), "Spielstände", 24, GOLD); text(Vector2(500, 634), {"y2": "Automatisch senkt nur bei Bedarf erst die Schärfe, dann Schatten.", "y1": "40 Bilder schonen den Akku deutlich."}.get(fokus, ""), 17, MATT); var geht: bool = not darf_speichern.is_valid() or darf_speichern.call()
	if not geht: text(Vector2(660, 112), "Im Kampf lässt sich nicht speichern.", 17, RED)
	for i in Save.PLAETZE.size():
		var p: String = Save.PLAETZE[i]; var y := 130.0 + i * 118; if not _zeilen.has(p): _zeilen[p] = Save.zeile(p)
		kasten(Rect2(500, y, size.x - 540, 106)); kurz(Vector2(520, y + 34), _zeilen[p], 19, BONE, size.x - 580)
		var leer: bool = str(_zeilen[p]).ends_with("leer")
		if p != "auto": _knopf("sp" + p, Rect2(520, y + 50, 200, 42), "Speichern", func() -> void:
			if not geht: Sfx.ui("nein"); return
			var tun := func() -> void: var ok := Game.speichere(p); _zeilen.clear(); melde("Gespeichert" if ok else "Speichern fehlgeschlagen"); Sfx.ui("befehl" if ok else "nein")
			if leer: tun.call()
			else: frage("Diesen Spielstand überschreiben?", tun))
		if not leer: _knopf("la" + p, Rect2(740, y + 50, 200, 42), "Laden", func() -> void: frage("Diesen Spielstand laden? Nicht gespeicherter Fortschritt geht verloren.", func() -> void:
			if Save.laden(p): schliesse(); Game.tactical = false; Gebiete.lade()
			else: melde("Dieser Spielstand ist nicht lesbar")))
var _zeilen := {}
