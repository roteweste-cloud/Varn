class_name Menu
extends Ui
## Gruppenmenue mit sieben Reitern. L1/R1 Reiter, L2/R2 Figur.
const REITER := ["Baum", "Fähigkeiten", "Ausrüstung", "Taktik", "Aufträge", "Karte", "System"]
const BILD := ["r_baum", "r_skills", "r_beutel", "r_taktik", "r_auftraege", "r_karte", "r_system"]
const KARTE := 5
const SYSTEM := 6
const PLATZ := {"attack": "Grundangriff", "core": "Kernfähigkeit", "skill1": "Fähigkeit 1", "skill2": "Fähigkeit 2", "skill3": "Fähigkeit 3", "ult": "Ultimative"}
var reiter := 0
var wer := 0
var offen := false
var am_lager := false
var darf_speichern := Callable()
var baum: TreeView
var karte: Karte
var _k := Kartenansicht.new()
var _kz := 0.0             # Vergroesserung der Gebietskarte, 0 = ganzes Gebiet
var _km := Vector2.ZERO
var _news := Neuigkeiten.new()
var ausbau := AusbauView.new()
var _blatt := Pergament.new()
var _slot := "attack"
var _roll := 0
var _frage := ""
var _frage_tun := Callable()
var _q := ""
var _nachricht := ""
var _nachricht_t := 0.0

func _ready() -> void:
	super(); visible = false; baum = TreeView.new(); add_child(baum); baum.visible = false; _k.namen = true; _k.visible = false; add_child(_k); _blatt.visible = false; add_child(_blatt); _news.im_spiel = true; add_child(_news); _figur = Figurbild.new(); add_child(_figur); add_child(ausbau); baum.ausbauen.connect(_baue_aus)
func _baue_aus(s: String) -> void:
	if not Kapitel.wert("ausbau"): Sfx.ui("nein"); return
	ausbau.oeffne(h(), s, am_lager)

func oeffne(r: int, lager := false, figur := -1) -> void:
	_kz = 0.0; reiter = r; am_lager = lager; offen = true; visible = true; Game.menu_open = true; fokus = ""; _frage = ""; wer = clampi(wer if figur < 0 else figur, 0, State.gruppe.size() - 1); Sfx.ui("pause")
	_eingabe_ab = Engine.get_process_frames() + 1
func schliesse() -> void:
	for q: Hero in State.helden.values(): if q.umbau == 2 and q.attr_frei == 0: q.umbau = 0
	offen = false; visible = false; Game.menu_open = false; am_lager = false; _belegen = false; _warte = ""; Sfx.ui("zurueck"); _zu = Engine.get_process_frames()
var _eingabe_ab := 0
var _zu := 0
func h() -> Hero: return State.helden[State.gruppe[clampi(wer, 0, State.gruppe.size() - 1)]]
func melde(s: String) -> void: _nachricht = s; _nachricht_t = 2.5

func _process(delta: float) -> void:
	if not offen or _news.offen: return
	_spalte()
	if ausbau.offen: baum.visible = false; _nachricht_t = 0.0; return
	_nachricht_t -= delta
	baum.visible = reiter == 0 and _frage == ""; baum.position = Vector2(0, 106); baum.size = size - Vector2(0, 156); baum.am_lager = am_lager; baum.zeige(h())
	_k.visible = reiter == KARTE and _frage == "" and karte != null; if _k.visible: _stelle_karte(delta)
	_blatt.visible = reiter == 4 and _frage == ""
	if _warte != "": _warte_t -= delta; _warte = "" if _warte_t <= 0.0 else _warte; queue_redraw(); return
	if Engine.get_process_frames() < _eingabe_ab: queue_redraw(); return
	if reiter != SYSTEM: _belegen = false
	if reiter != 2: _platz = ""
	else:
		_drehe_figur(delta); if _platz != "" and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): fokus = "s" + _platz; _platz = ""; Sfx.ui("zurueck"); queue_redraw(); return
	if _belegen and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): _belegen = false; fokus = "tasten"; Sfx.ui("zurueck"); queue_redraw(); return
	if _frage != "":
		if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): _frage = ""; fokus = ""
		else: bediene(delta)
		queue_redraw(); return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu") or Input.is_action_just_pressed("gruppe") or (reiter == KARTE and Input.is_action_just_pressed("karte")): schliesse(); return
	for q: Array in [["tab_l", -1], ["tab_r", 1]]: if Input.is_action_just_pressed(q[0]): reiter = posmod(reiter + int(q[1]), REITER.size()); fokus = ""; _roll = 0; Sfx.ui("wahl")
	for q: Array in [["fig_l", -1], ["fig_r", 1]]: if Input.is_action_just_pressed(q[0]) and reiter < 4: wer = posmod(wer + int(q[1]), State.gruppe.size()); _platz = ""; Sfx.ui("wahl")
	if not Game.using_pad and Input.is_action_just_pressed("m_klick"):
		var m := get_local_mouse_position()
		for i in REITER.size(): if _reiter_r(i).has_point(m): reiter = i; fokus = ""
		if reiter < 4: for i in State.gruppe.size(): if _figur_r(i).has_point(m): wer = i
	if reiter == 0: baum.bediene_baum(delta); baum.queue_redraw()
	else: bediene(delta)
	queue_redraw()

func _reiter_r(i: int) -> Rect2: return Rect2(58 + i * 149, 6, 147, 46)
func _figur_r(i: int) -> Rect2: return Rect2(70 + i * 158, 59, 150, 44)

func _draw() -> void:
	hots.clear(); grund(0.10)
	taste_(Vector2(14, 15), taste("tab_l")); taste_(Vector2(58 + REITER.size() * 149 + 6, 15), taste("tab_r"))
	for i in REITER.size():
		var r := _reiter_r(i); var an := i == reiter; Stil.drei(self, "reiter_an" if an else "reiter", r, 62.0); var b := titelschrift.get_string_size(REITER[i], 0, -1, 14).x; var x := r.position.x + (r.size.x - b - 27) * 0.5
		symbol(BILD[i], Vector2(x + 11, r.position.y + 25), 27, Color.WHITE if an else Color(0.92, 0.92, 0.92)); draw_string(titelschrift, Vector2(x + 27, r.position.y + 30), REITER[i], 0, -1, 14, Color(1.0, 0.90, 0.66) if an else Color(0.80, 0.77, 0.68))
	ranke(51.0)
	symbol("gold", Vector2(size.x - 24, 26), 32); rechts(Vector2(size.x - 44, 32), str(State.gold), 20, GOLD)
	if reiter < 4:
		taste_(Vector2(20, 66), taste("fig_l"), 26 if Game.using_pad else 21); taste_(Vector2(70 + State.gruppe.size() * 158 + 6, 66), taste("fig_r"), 26 if Game.using_pad else 21)
		for i in State.gruppe.size():
			var r := _figur_r(i); var q: Hero = State.helden[State.gruppe[i]]; Stil.drei(self, "reihe_an" if i == wer else "reihe", r, 146.0)
			Stil.gesicht(self, Stil.figur(q), Rect2(r.position + Vector2(5, 5), Vector2(34, 34)), 0.74, Color.WHITE if i == wer else Color(0.65, 0.65, 0.65)); draw_rect(Rect2(r.position + Vector2(5, 5), Vector2(34, 34)), Color(0.50, 0.42, 0.31), false, 1.5)
			kurz(r.position + Vector2(46, 28), q.name, 18, Color(1.0, 0.90, 0.66) if i == wer else MATT, 78); if q.punkte_frei() + q.attr_frei > 0: symbol("punkt", r.position + Vector2(136, 22), 20)
	match reiter:
		1: _faehigkeiten()
		2: _ausruestung()
		3: _taktik()
		4: _auftraege()
		KARTE: _karte()
		SYSTEM: _system()
	draw_rect(Rect2(0, size.y - 48, size.x, 48), Color(0, 0, 0, 0.35)); ranke(size.y - 50.0)
	var hin: Array = [[["interact", "Ausbauen" if reiter == 0 and baum.ausbaubar() != "" else "Lernen"], ["m_x", "Belegen"], ["m_y", "Vergessen" + ("" if am_lager else " (5 Gold)")], ["RS" if Game.using_pad else "Rad", "Zoom"]], [["interact", "Wählen"]] + ([["m_x", "Ausbauen"]] if Kapitel.wert("ausbau") else []), _beutelhinweise(), [["interact", "Weiter"], ["m_x", "Zurück"], ["m_y", "Regel löschen"]], [["RS" if Game.using_pad else "Rad", "Blättern"]] if _blatt.blaettert() else [], [["LS" if Game.using_pad else "WASD", "Verschieben"], ["RS" if Game.using_pad else "Rad", "Zoom"]], [["interact", "Wählen"]]][reiter]
	if fokus in ["vMusik", "vKlang"]: hin = [["interact", "Lauter"], ["m_x", "Leiser"]]
	hinweise(Vector2(24, size.y - 18), hin + [["dodge" if Game.using_pad else "menu", "Schließen"]])
	if _nachricht_t > 0.0: rechts(Vector2(size.x - 24, size.y - 18), _nachricht, 19, GOLD)
	if _frage != "":
		hots.clear(); draw_rect(Rect2(-saum, 0, size.x + saum * 2.0, size.y), Color(0, 0, 0, 0.66)); var k := Rect2(size.x * 0.5 - 330, size.y * 0.32, 660, 240); tafel(k)
		draw_multiline_string(schrift, k.position + Vector2(56, 82), _frage, HORIZONTAL_ALIGNMENT_CENTER, 548, Stil.px(21), 2, BONE)
		for i in 2: var r := Rect2(k.position + Vector2(70 + i * 270, 150), Vector2(250, 48)); knopf("f%d" % i, r, ["Abbrechen", "Ja"][i], (func() -> void: _frage = ""; fokus = "") if i == 0 else (func() -> void: _frage = ""; fokus = ""; _frage_tun.call()))

# --- Karte ---
func _kartenfeld() -> Rect2: return Rect2(36, 74, size.x - 372, size.y - 148)
func _stelle_karte(delta: float) -> void:
	var r := _kartenfeld(); var f := karte.g.feld; var passt := minf(r.size.x, r.size.y) / ((f.size.x + f.size.y) * 0.70711) * 1.04; var voll := _kz <= 0.0; if voll: _kz = clampf(passt, 4.6, 14.0); _km = f.get_center() if passt > 4.6 else Vector2(karte.g.party.leader().global_position.x, karte.g.party.leader().global_position.z)
	var z := Input.get_axis("aim_down", "aim_up"); if absf(z) > 0.2: _kz = clampf(_kz * exp(z * delta * 1.6), minf(passt, 4.0), 22.0)
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.16) + Input.get_vector("ui_l", "ui_r", "ui_o", "ui_u"); _km = (_km + Kartenansicht.welt(v) * delta * 520.0 / _kz).clamp(f.position, f.end)
	_k.je_meter = _kz; _k.mitte = _km; _k.zeige(karte, r)
const ZEICHEN := [["ausgang", "Ausgang"], ["person", "Person"], ["haendler", "Händler"], ["lager", "Lager"], ["punkt", "Fundstelle"], ["beute", "Beute"], ["gegner", "Gegner"]]
func _karte() -> void:
	if karte == null: return
	var x := size.x - 306.0; var k := Rect2(x, 74, 282, size.y - 148); kasten(k)
	var y := k.position.y + 16; y += absatz(Vector2(x + 20, y), Gebiete.D[karte.g.id].name, 25, GOLD, 242, titelschrift); y += absatz(Vector2(x + 20, y + 2), Gebiete.D[karte.g.id].unter, 17, MATT, 242, kursiv) + 14; trenner(Vector2(x + 16, y), 250); y += 26
	for q: Array in [["", "Du"], ["", "Gruppe"]] + ZEICHEN:
		if q[0] != "": symbol(Kartenansicht.symbolname(q[0]), Vector2(x + 36, y), 28)
		elif q[1] == "Du": draw_colored_polygon(PackedVector2Array([Vector2(x + 36, y - 12), Vector2(x + 45, y + 9), Vector2(x + 36, y + 4), Vector2(x + 27, y + 9)]), Color(1.0, 0.84, 0.46))
		else: draw_circle(Vector2(x + 36, y), 7, TEAL, true, -1.0, true)
		text(Vector2(x + 62, y + 6), q[1], 19, BONE); y += 36

func frage(s: String, tun: Callable) -> void: _frage = s; _frage_tun = tun; fokus = "f0"

# --- Faehigkeiten ---
func _faehigkeiten() -> void:
	var q := h(); var zeig := ""; var hoch := (size.y - 186.0) / 6.0
	for i in Hero.SLOTS.size():
		var s: String = Hero.SLOTS[i]; var r := Rect2(24, 114 + i * hoch, 340, hoch - 9); var an := feld("p" + s, r, func() -> void: _slot = s; fokus = "l0"; _roll = 0, func() -> void: _baue_aus(q.belegung.get(s, "")))
		if an: _slot = s
		reihe(r, an, s == _slot); var id: String = q.belegung.get(s, ""); var m := Rect2(r.position + Vector2(12, r.size.y * 0.5 - 35), Vector2(70, 70)); platz(m, 2 if s == "ult" else -1)
		if id != "": Icons.zeichne(self, m.get_center(), Abilities.D[id], Color.WHITE, 1.22); _ausbaumarke(q, id, m); zeig = id if an else zeig
		elif Kapitel.platz_offen(s) and Stil.kachel(self, "leer", m.get_center(), 57, Color(0.8, 0.8, 0.8)): pass
		elif not Stil.kachel(self, "gesperrt", m.get_center(), 57, Color(0.8, 0.8, 0.8)): symbol("schloss", m.get_center(), 34, Color(0.5, 0.5, 0.5, 0.6))
		kurz(r.position + Vector2(96, r.size.y * 0.5 - 4), Abilities.D[id].name if id != "" else ("frei" if Kapitel.platz_offen(s) else "noch verschlossen"), 21, (Color(1.0, 0.90, 0.66) if an else BONE) if id != "" else MATT, 230); var b := taste_(r.position + Vector2(96, r.size.y * 0.5 + 6), taste(s), 23); text(r.position + Vector2(104 + b, r.size.y * 0.5 + 23), PLATZ[s], 16, MATT)
	var liste: Array = q.bekannt().filter(func(x: String) -> bool: return q.passt(_slot, x))
	titel_(Vector2(392, 138), PLATZ[_slot], 20); trenner(Vector2(384, 152), 410)
	if not Kapitel.platz_offen(_slot): absatz(Vector2(392, 166), "Dieser Platz öffnet sich erst, wenn eure Geschichte weitergeht.", 18, MATT, 400)
	elif liste.is_empty(): absatz(Vector2(392, 166), "Noch nichts Passendes gelernt. Fähigkeiten liegen im Baum als große Quadrate, ultimative am Ende eines Pfads.", 18, MATT, 400)
	for i in liste.size():
		var id: String = liste[i]; var r := Rect2(384, 168 + i * 66, 410, 60); var slot := _slot; var da: bool = q.belegung.get(_slot, "") == id
		var an := feld("l%d" % i, r, func() -> void: q.belege(slot, id); Sfx.ui("befehl"); State.geaendert.emit(); fokus = "p" + slot, _baue_aus.bind(id))
		reihe(r, an, da); Icons.zeichne(self, r.position + Vector2(38, 30), Abilities.D[id], Color.WHITE, 0.98); _ausbaumarke(q, id, Rect2(r.position + Vector2(13, 5), Vector2(50, 50))); kurz(r.position + Vector2(74, 37), Abilities.D[id].name, 20, Color(1.0, 0.90, 0.66) if an or da else BONE, 280); if da: symbol("haken", r.position + Vector2(384, 30), 28)
		if an: zeig = id
	var k := Rect2(814, 114, size.x - 838, size.y - 180); kasten(k)
	if zeig != "":
		var a := q.wirksam(zeig); var w := k.size.x - 48; var x := k.position.x + 24; var u := Rect2(x + w * 0.5 - 62, k.position.y + 26, 124, 124); platz(u, 2 if a.has("ult") else -1); Icons.zeichne(self, u.get_center(), a, Color.WHITE, 2.15); var y := u.end.y + 40
		titel_(Vector2(x, y), a.name, 24 if titelschrift.get_string_size(a.name, 0, -1, 24).x < w else 19, GOLD, w); trenner(Vector2(x, y + 16), w); y += 30; y += absatz(Vector2(x, y), a.desc, 20, BONE, w) + 10
		for z: String in Texts.faehigkeit(a, q.blatt().base): y += absatz(Vector2(x, y), z, 18, TEAL, w) + 3
		if Ausbau.hat(zeig) and Kapitel.wert("ausbau"):
			var n := q.ausbau_punkte(zeig); var hz := 96.0; if y + 20.0 < k.end.y - hz: y = k.end.y - hz
			trenner(Vector2(x, y), w); text(Vector2(x, y + 32), "Ausbau: %s" % ("noch keine Punkte" if n == 0 else "%d Punkte" % n), 18, GOLD if n > 0 else MATT); var b := taste_(Vector2(x, y + 44), taste("m_x"), 25); text(Vector2(x + b + 10, y + 62), "Ausbauen", 18, BONE)

## Am Bild einer Faehigkeit: investierte Punkte rechts unten, die aktive Umwandlung links oben
func _ausbaumarke(q: Hero, id: String, r: Rect2) -> void:
	var n := q.ausbau_punkte(id); if n == 0: return
	var c := r.end - Vector2(5, 7); draw_circle(c, 12.5, Color(0.03, 0.025, 0.02), true, -1.0, true); draw_circle(c, 12.5, GOLD, false, 1.8, true); draw_string(Stil.schrift("fett"), c + Vector2(-14, 6), str(n), HORIZONTAL_ALIGNMENT_CENTER, 28, 16, GOLD)
	var u := Ausbau.umwandlung(id, q.ausbau_von(id)); if u.is_empty(): return
	c = r.position + Vector2(7, 9); draw_circle(c, 14.0, Color(0.10, 0.07, 0.04), true, -1.0, true); if Stil._da("kachel/" + u.id): Stil.kachel_form(self, u.id, c, 13.0, 24, 0.0)
	else: symbol(u.zeichen, c, 20)
	draw_circle(c, 14.0, GOLD, false, 2.0, true)

# --- Ausruestung ---
const ORT := {"haupthand": 0, "helm": 1, "amulett": 2, "ruestung": 3, "handschuhe": 4, "ring1": 5, "nebenhand": 6, "umhang": 7, "relikt": 8, "guertel": 9, "stiefel": 10, "ring2": 11}
## Filter des Beutels: Name, Symbol, Arten. Leer = alles, "passt" = traegt diese Figur
const FILTER := [["Beutel", "m_beute", []], ["Waffen", "p_waffe", ["waffe", "nebenhand"]], ["Rüstung", "p_ruestung", ["helm", "ruestung", "umhang", "handschuhe", "guertel", "stiefel"]], ["Schmuck", "p_ring", ["amulett", "ring", "relikt"]], ["Tragbar", "haken", ["passt"]]]
const SPALTEN := 5
var _filter := 0
var _platz := ""           # angewaehlter Platz: der Beutel zeigt nur, was dort hinpasst
var _figur: Figurbild
var _mx := 0.0
func _figurfeld() -> Rect2: return Rect2(24, 112, 310, 346)
func _beutelliste() -> Array:
	var q := h(); var art: Array = FILTER[_filter][2]; return range(State.beutel.size()).filter(func(i: int) -> bool:
		var it: Dictionary = State.beutel[i]; if _platz != "": return _platz in Items.plaetze(it, q)
		return art.is_empty() or it.slot in art or (art[0] == "passt" and Items.passt(it, q)))
func _ordne() -> void:
	var folge := Items.SLOT_NAME.keys(); State.beutel.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.slot != b.slot: return folge.find(a.slot) < folge.find(b.slot)
		if int(a.rar) != int(b.rar): return int(a.rar) > int(b.rar)
		return int(a.tier) > int(b.tier) if int(a.tier) != int(b.tier) else str(a.name) < str(b.name)); Sfx.ui("befehl"); melde("Beutel geordnet")
func _drehe_figur(delta: float) -> void:
	var m := get_local_mouse_position(); if Input.is_action_pressed("m_klick") and _figurfeld().grow_individual(-64, 0, -64, 0).has_point(m): _figur.dreh += (m.x - _mx) * 0.6
	_mx = m.x; _figur.dreh += Input.get_axis("aim_left", "aim_right") * delta * 170.0
func _ausruestung() -> void:
	var q := h(); var b := q.blatt(); var unten := size.y - 62.0; var t := _figurfeld(); var zeig := {}; var alt := {}; var wo := ""; kasten(t)
	Stil.fuellend(self, "gemaelde/" + State.gebiet, t.grow(-6), Color(0.36, 0.36, 0.40), 0.7); var fg := Vector2(186, 334); draw_texture_rect(_figur.zeige(b.look, q.tracht(), b.idle, fg), Rect2(Vector2(t.get_center().x - fg.x * 0.5, t.position.y + 6), fg), false); Stil.leiste(self, t)
	for s: String in Items.PLAETZE:
		var it: Dictionary = q.ausr.get(s, {}); var r := Rect2(t.position + Vector2(12 if ORT[s] < 6 else 250, 13 + int(ORT[s]) % 6 * 54), Vector2(48, 48)); var an := feld("s" + s, r, _waehle_platz.bind(s), func() -> void: if State.ablegen(h(), s): Sfx.ui("zurueck"))
		if _platz == s: schein(r, TEAL)
		var zwei: bool = s == "nebenhand" and int(q.ausr.get("haupthand", {}).get("haende", 0)) == 2
		if not it.is_empty(): ding(r, it, an)
		elif zwei: platz(r, -1, an); draw_texture_rect(Stil.bild(Stil.ding(q.ausr.haupthand)), r.grow(-6), false, Color(0.45, 0.45, 0.5, 0.5))
		else: platz(r, -1, an); draw_texture_rect(Stil.bild(Stil.platzsymbol(s)), r.grow(-9), false, Color(0.55, 0.55, 0.55, 0.35))
		if an: wo = s; zeig = it if not it.is_empty() else {"leer": s}
	# Attribute links, Kampfwerte rechts daneben
	var stil := q.kampfstil(); var y := t.end.y + 24; text(Vector2(28, y), ("%s: %s" % [Items.PLATZ_NAME[wo], "beide Hände an der Waffe" if zeig.has("leer") and wo == "nebenhand" and stil == "zweihand" else "frei"]) if zeig.has("leer") else (Items.PLATZ_NAME[wo] if wo != "" else "Kampfstil: " + str(Items.STIL[stil][0])), 17, GOLD); y += 10; var hz := minf((unten - y) / 6.0, 33.0); var i := 0
	for k: String in SkillTree.ATTR:
		var r := Rect2(24, y + i * hz, 168, hz - 3); var an := feld("a" + k, r, func() -> void:
			if q.attr_frei > 0: q.attr[k] += 1; q.attr_frei -= 1; q.geaendert(); State.geaendert.emit(); Sfx.ui("befehl")
			else: Sfx.ui("nein"), func() -> void:
			if q.nimm_wert(k): State.geaendert.emit(); Sfx.ui("zurueck")
			else: Sfx.ui("nein"))
		var m := r.get_center().y; reihe(r, an); symbol(k, Vector2(41, m), 24); kurz(Vector2(56, m + 6), Texts.ATTR[k], 16, Color(1.0, 0.90, 0.66) if an or q.attr_frei > 0 else BONE, 110); rechts(Vector2(184, m + 6), str(q.attribut(k)), 18, TEAL, Stil.schrift("fett")); if an: zeig = {"attr": k}
		i += 1
	text(Vector2(30, y + 5 * hz + hz * 0.62), ("%d Punkte frei" % q.attr_frei) if q.umbau == 0 or q.attr_frei > 0 else taste("m_x") + ": neu verteilen", 16, GOLD if q.attr_frei > 0 or q.umbau > 0 else MATT); i = 0
	for z: Array in [["Leben", Texts.zahl(b.hp), "leben"], ["Schaden", "%d–%d" % [roundi(b.base_min), roundi(b.base_max)], "schaden"], ["Rüstung", Texts.zahl(b.armor), "ruestung"], ["Haltung", Texts.zahl(b.poise), "haltung_p"], ["Kritisch", Texts.zahl(8.0 + q.mod("krit")) + " %", "krit"], ["Tempo", Texts.zahl(b.speed), "tempo"]]:
		var m := y + i * hz + hz * 0.5; symbol(z[2], Vector2(208, m), 22); text(Vector2(222, m + 6), z[0], 16, MATT); rechts(Vector2(334, m + 6), z[1], 17, BONE); i += 1
	# Beutel mit Filter
	var bx := 348.0; var liste := _beutelliste(); var n := liste.size(); titel_(Vector2(bx, 131), FILTER[_filter][0] if _platz == "" else Items.PLATZ_NAME[_platz], 18 if _platz == "" else 14, STAHL if _platz == "" else TEAL)
	for f in FILTER.size():
		var r := Rect2(bx + 316 - (FILTER.size() - f) * 37, 110, 34, 30); if feld("f%d" % f, r, _stelle_filter.bind(f)): schein(r)
		draw_rect(r, Color(0, 0, 0, 0.35)); draw_rect(r, GOLD if f == _filter and _platz == "" else Color(0.42, 0.36, 0.28), false, 1.5); symbol(FILTER[f][1], r.get_center(), 25, Color.WHITE if f == _filter and _platz == "" else Color(0.72, 0.72, 0.72))
	var oben := 148.0; var schritt := 63.0; var bw := 58.0; var zeilen := int((unten - 22.0 - oben) / schritt); var fi := int(fokus.substr(1)) if fokus.begins_with("i") else -1
	if fi >= n: fokus = "i%d" % (n - 1) if n > 0 else ("s" + _platz if _platz != "" else "f0"); fi = n - 1
	if fi >= 0: _roll = clampi(_roll, fi / SPALTEN - zeilen + 1, fi / SPALTEN)
	_roll = clampi(_roll, 0, maxi(0, ceili(n / float(SPALTEN)) - zeilen))
	for j in zeilen * SPALTEN: if j + _roll * SPALTEN >= n: platz(Rect2(bx + (j % SPALTEN) * schritt, oben + (j / SPALTEN) * schritt, bw, bw), -1, false, Color(0.55, 0.55, 0.58))
	for j in n:
		var ze := j / SPALTEN - _roll; if ze < -1 or ze > zeilen: continue
		var nr: int = liste[j]; var it: Dictionary = State.beutel[nr]; var r := Rect2(bx + (j % SPALTEN) * schritt, oben + ze * schritt, bw, bw)
		var an := feld("i%d" % j, r, _lege_an.bind(nr), func() -> void: State.zerlegen(nr); Sfx.ui("zurueck"), _ordne)
		if ze < 0 or ze >= zeilen: continue
		ding(r, it, an, not Items.passt(it, q)); stufenzeichen(r, it)
		if an: zeig = it; wo = _platz if _platz != "" else Items.platz_fuer(it, q); alt = q.ausr.get(wo, {})
	if n == 0: absatz(Vector2(bx + 8, oben + 12), "Nichts Passendes im Beutel." if State.beutel.size() > 0 else "Leer. Gegner lassen Beute fallen, die mit einer Lichtsäule markiert ist.", 18, MATT, 300)
	text(Vector2(bx, unten - 3), "%d von %d Plätzen belegt" % [State.beutel.size(), State.BEUTEL_MAX], 16, MATT); if n > zeilen * SPALTEN: rechts(Vector2(bx + 310, unten - 3), "Zeile %d–%d von %d" % [_roll + 1, _roll + zeilen, ceili(n / float(SPALTEN))], 16, MATT)
	# Rechts: Karten und Vergleich
	var k := Rect2(678, 112, size.x - 702, unten - 116); var x := k.position.x + 22; var w := k.size.x - 44; var yy := k.position.y + 18
	if zeig.has("attr"): wertkarte(k, zeig.attr, q.attribut(zeig.attr))
	elif zeig.has("leer") or zeig.is_empty() or fokus.begins_with("s"):
		var hk := 0.0
		if zeig.has("name"): var kr := Rect2(k.position, Vector2(k.size.x, 0)); kr.size.y = dingkarte(kr, zeig, Items.PLATZ_NAME[wo], false) + 6; dingkarte(kr, zeig, Items.PLATZ_NAME[wo]); hk = kr.size.y + 8
		k = Rect2(k.position + Vector2(0, hk), k.size - Vector2(0, hk)); kasten(k); yy = k.position.y + 18
		if wo != "":
			var da := State.beutel.filter(func(it: Dictionary) -> bool: return wo in Items.plaetze(it, q)).size(); titel_(Vector2(x, yy + 16), Items.PLATZ_NAME[wo], 18); yy += 32
			yy += absatz(Vector2(x, yy), ("Ein Stück im Beutel passt hier hin." if da == 1 else "%d Stücke im Beutel passen hier hin." % da) if da > 0 else "Im Beutel ist nichts, was hier hinpasst.", 18, BONE if da > 0 else MATT, w) + 12
		titel_(Vector2(x, yy + 16), Items.STIL[stil][0], 18); yy += 32
		for z: String in Texts.mods(Items.STIL[stil][1]): yy += absatz(Vector2(x, yy), z, 18, TEAL, w)
	else:
		if not Items.passt(zeig, q):
			var kr := Rect2(k.position, Vector2(k.size.x, 0)); kr.size.y = dingkarte(kr, zeig, "Im Beutel", false) + 6; dingkarte(kr, zeig, "Im Beutel"); var wer_ := State.mitglieder().filter(func(z: Hero) -> bool: return Items.passt(zeig, z)).map(func(z: Hero) -> String: return z.name)
			absatz(Vector2(x, kr.end.y + 16), "%s kann das nicht tragen. " % q.name + ("Es passt zu: " + ", ".join(wer_) if not wer_.is_empty() else "Auch sonst niemand in der Gruppe."), 18, WERTFARBE.buerde, w)
		else:
			var dazu := ""
			if int(zeig.haende) == 2 and q.ausr.has("nebenhand"): dazu = "Braucht beide Hände: %s wandert in den Beutel." % q.ausr.nebenhand.name
			elif wo == "nebenhand" and int(q.ausr.get("haupthand", {}).get("haende", 0)) == 2: dazu = "%s braucht beide Hände und wandert in den Beutel." % q.ausr.haupthand.name
			gegenueber(k, zeig, alt, q, "Im Beutel", "Angelegt: " + Items.PLATZ_NAME[wo], dazu)
func _waehle_platz(s: String) -> void:
	_platz = "" if _platz == s else s; _roll = 0; Sfx.ui("wahl"); if _platz != "" and not _beutelliste().is_empty(): fokus = "i0"
func _stelle_filter(f: int) -> void: _filter = f; _platz = ""; _roll = 0; Sfx.ui("wahl")
func _lege_an(nr: int) -> void:
	var gut := State.anlegen(h(), nr, _platz); Sfx.ui("befehl" if gut else "nein"); if gut and _platz != "": fokus = "s" + _platz; _platz = ""

# --- Taktik ---
func _taktik() -> void:
	var q := h()
	if wer == 0: absatz(Vector2(24, 112), "Diese Regeln gelten für %s, sobald du eine andere Figur steuerst." % q.name, 17, MATT, 900)
	else: absatz(Vector2(24, 112), "Regeln gelten von oben nach unten und gehen dem Verhalten vor. Befehle aus der Pause gehen allem vor.", 17, MATT, 1100)
	titel_(Vector2(24, 170), "Verhalten", 19); var i := 0
	for v: String in Tactics.VERHALTEN:
		var r := Rect2(24 + i * 250, 182, 238, 46); knopf("v" + v, r, v.capitalize(), func() -> void: q.verhalten = v; State.geaendert.emit(); Sfx.ui("befehl"), Callable(), Callable(), 20, TEAL if q.verhalten == v else BONE)
		if q.verhalten == v: symbol("haken", r.position + Vector2(30, 23), 24)
		i += 1
	absatz(Vector2(24, 234), Tactics.VERHALTEN[q.verhalten], 18, BONE, 900)
	titel_(Vector2(24, 304), "Regeln", 19); var wk: Array = Tactics.WENN.keys(); var dk: Array = Tactics.DANN.keys()
	for n in Tactics.MAX:
		var y := 320.0 + n * 58
		if n < q.regeln.size():
			var rg: Dictionary = q.regeln[n]; var weg := func() -> void: q.regeln.remove_at(n); Sfx.ui("zurueck")
			text(Vector2(24, y + 32), "%d" % (n + 1), 20, MATT); text(Vector2(52, y + 32), "Wenn", 18, MATT); text(Vector2(560, y + 32), "dann", 18, MATT)
			var schritt := func(feldname: String, l: Array, d: int) -> void: rg[feldname] = l[posmod(l.find(rg[feldname]) + d, l.size())]; Sfx.ui("wahl")
			knopf("w%d" % n, Rect2(112, y, 430, 48), Tactics.WENN[rg.wenn], schritt.bind("wenn", wk, 1), schritt.bind("wenn", wk, -1), weg, 19)
			var dn: String = Tactics.DANN[rg.dann]; if q.belegung.has(rg.dann): dn += ": " + Abilities.D[q.belegung[rg.dann]].name
			knopf("d%d" % n, Rect2(616, y, 430, 48), dn, schritt.bind("dann", dk, 1), schritt.bind("dann", dk, -1), weg, 19)
		elif n == q.regeln.size(): knopf("neu", Rect2(112, y, 430, 48), "+ Regel hinzufügen", func() -> void: q.regeln.append({"wenn": "freund_50", "dann": "core"}); fokus = "w%d" % n; Sfx.ui("befehl"), Callable(), Callable(), 19, MATT)
	titel_(Vector2(24, 591), "Nur auf Befehl", 19); absatz(Vector2(232, 572), "Gewählte Fähigkeiten setzt die Figur nie von sich aus ein.", 17, MATT, 700)
	i = 0
	for s: String in ["core", "skill1", "skill2", "skill3", "ult"]:
		var an: bool = s in q.nur_befehl; var nm: String = Abilities.D[q.belegung[s]].name if q.belegung.has(s) else "leer"
		knopf("n" + s, Rect2(24 + i * 244, 606, 236, 46), nm, func() -> void:
			if s in q.nur_befehl: q.nur_befehl.erase(s)
			else: q.nur_befehl.append(s)
			Sfx.ui("befehl"), Callable(), Callable(), 18, RED if an else BONE)
		if an: symbol("schloss", Vector2(24 + i * 244 + 30, 629), 22)
		i += 1

# --- Auftraege ---
const JOURNAL := "~journal"
func _auftraege() -> void:
	var ids := Quests.geordnet(); var x := size.x - 330.0; if _q != JOURNAL and not _q in ids: _q = ids[0] if not ids.is_empty() else JOURNAL
	var gruppen := [["Diese Nacht", ids.filter(func(q: String) -> bool: return not State.erledigt(q) and q in Quests.HAUPT)], ["Versprochen", ids.filter(func(q: String) -> bool: return not State.erledigt(q) and not q in Quests.HAUPT)], ["Vorbei", ids.filter(func(q: String) -> bool: return State.erledigt(q))]].filter(func(g: Array) -> bool: return not g[1].is_empty())
	var hz := minf(50.0, (size.y - 206.0 - gruppen.size() * 34.0) / maxf(ids.size(), 1.0)); var y := 74.0
	var zeile := func(y0: float, id: String, name_: String, bild: String, farbe: Color, h_: float) -> void:
		var r := Rect2(24, y0, 356, h_ - 5); if feld("q" + id, r): _q = id
		var an := fokus == "q" + id; reihe(r, an, id == _q); symbol(bild, r.position + Vector2(28, r.size.y * 0.5), minf(28.0, r.size.y)); kurz(r.position + Vector2(52, r.size.y * 0.5 + 7), name_, 19, Color(1.0, 0.90, 0.66) if an else farbe, 290)
	zeile.call(y, JOURNAL, "Journal", "r_auftraege", BONE, 54.0); y += 64.0
	for g: Array in gruppen:
		titel_(Vector2(30, y + 20), g[0], 16, STAHL if g[0] != "Vorbei" else MATT); y += 30.0
		for id: String in g[1]: var f := State.erledigt(id); zeile.call(y, id, Quests.D[id].name, ("s_schatten" if Quests.ausgang(id) == "gebrochen" else "haken") if f else ("m_auftrag" if id in Quests.HAUPT else "m_person"), MATT if f else BONE, hz); y += hz
		y += 4.0
	var k := Rect2(384, 56, x - 392, size.y - 104); seite(k); _blatt.zeige(Rect2(k.position + Vector2(50, 40), k.size - Vector2(88, 78)), _q + str(State.journal.size() if _q == JOURNAL else 0), _journalseite() if _q == JOURNAL else _auftragsseite(_q), _q == JOURNAL)
	kasten(Rect2(x, 74, 306, size.y - 140)); titel_(Vector2(x + 22, 108), "Gefährten", 20); trenner(Vector2(x + 16, 122), 274); var yy := 140.0
	for u: String in State.zustimmung:
		var z: int = State.zustimmung[u]; var da: bool = State.helden.has(u); portraet(Rect2(x + 22, yy, 54, 68), Stil.figur(State.helden[u]) if da else u, false, 0.0, not u in State.gruppe); text(Vector2(x + 92, yy + 19), State.helden[u].name if da else u.capitalize(), 20, BONE)
		text(Vector2(x + 92, yy + 41), "vertraut dir" if z >= 20 else ("mag dich" if z >= 8 else ("neutral" if z > -8 else ("misstraut dir" if z > -20 else "geht bald"))), 17, TEAL if z >= 8 else (MATT if z > -8 else RED), 0.0, kursiv)
		var br := 188.0; var m := x + 92 + br * 0.5; var l := br * 0.5 * z / 50.0; balken(Rect2(x + 92, yy + 54, br, 6), 0.0, TEAL); draw_texture_rect(Stil.bild("fuellung"), Rect2(minf(m, m + l), yy + 54, absf(l), 6), false, Color(0.45, 1.1, 1.0) if z >= 0 else Color(1.25, 0.4, 0.3)); draw_line(Vector2(m, yy + 51), Vector2(m, yy + 63), GOLD, 1.5); yy += 90

func _auftragsseite(id: String) -> Array:
	var d: Dictionary = Quests.D[id]; var st: int = State.quests[id]; var fertig := State.erledigt(id); if d.has("von"): return _versprechen(id, d, st, fertig)
	var b: Array = [[d.name, 24, TINTE_ROT, titelschrift, 0], ["Diese Nacht" + (", vorbei" if fertig else ""), 17, TINTE_MATT, kursiv, 22, 0, "", true]]
	if not fertig: b.append([d.kurz[st - 1], 20, TINTE_ROT, Stil.schrift("fett"), 10, 30, "m_auftrag"])
	b.append([d.stufen[st - 1], 20, TINTE, schrift, 24]); if st > 1: b.append(["Bisher", 17, TINTE_MATT, titelschrift, 6])
	for s in range(st - 1, 0, -1): b.append([d.stufen[s - 1], 18, TINTE_MATT, schrift, 12])
	return b
## Keine Aufgabe, sondern ein Gegenstand und eine Bitte in den Worten dessen, der sie ausgesprochen hat
func _versprechen(id: String, d: Dictionary, st: int, fertig: bool) -> Array:
	var wer: String = Dialog.SPRECHER[d.von].get_slice(",", 0); var wie := Quests.ausgang(id); var fett := Stil.schrift("fett")
	var b: Array = [[d.name, 24, TINTE_ROT, titelschrift, 0], [("%s versprochen" % wer) + (", " + Quests.WORT.get(wie, "eingelöst") if fertig else ""), 17, TINTE_MATT, kursiv, 26, 0, "", true]]
	b.append([d.pfand[0], 20, TINTE, fett, 0, 96, "ding/" + str(d.pfand[1])]); b.append([d.pfand[2], 18, TINTE_MATT, kursiv, 34, 96]); b.append(["„%s“" % d.worte, 21, TINTE, kursiv, 22, 18])
	if fertig: b.append([d.ausgang[wie] if wie != "" else d.stufen[st - 1], 20, TINTE_ROT if wie == "gebrochen" else TINTE, fett, 22, 30, "s_schatten" if wie == "gebrochen" else "haken"])
	else: b.append([d.kurz[st - 1], 20, TINTE_ROT, fett, 10, 30, "m_auftrag"])
	if id == "lichter" and st == 1: b.append(["Es brennen: %d von 3" % [1, 2, 3].filter(func(n: int) -> bool: return State.flags.has("licht%d" % n)).size(), 19, TINTE, schrift, 10, 30])
	for s in range(st - int(fertig), 0, -1): b.append([d.stufen[s - 1], 19 if s == st else 18, TINTE if s == st else TINTE_MATT, schrift, 12])
	return b
const EINTRAG := {"neu": "m_auftrag", "auftrag": "m_auftrag", "fertig": "haken", "kommt": "m_person", "geht": "m_person", "boss": "m_boss", "wahl": "m_person"}
func _journalseite() -> Array:
	var b: Array = [["Journal", 24, TINTE_ROT, titelschrift, 14]]; var ort := ""; var fett := Stil.schrift("fett")
	if State.journal.is_empty(): b.append(["Noch steht hier nichts.", 19, TINTE_MATT, kursiv, 0])
	for e: Dictionary in State.journal:
		if e.g != ort: ort = e.g; b.append(["", 20, TINTE, schrift, 14]); b.append([Gebiete.D[ort].name, 20, TINTE_ROT, titelschrift, 0]); b.append([Gebiete.D[ort].unter, 16, TINTE_MATT, kursiv, 20, 0, "", true])
		if e.art == "ort": continue
		var haupt: bool = e.get("q", "") in Quests.HAUPT; var farbe := TINTE_ROT if haupt else (Color(0.10, 0.30, 0.32) if e.has("q") else TINTE)
		if e.has("q"): b.append([e.name + (", erledigt" if e.art == "fertig" else ""), 17, farbe, fett, -2, 30, EINTRAG[e.art]]); b.append([e.text, 18, TINTE, schrift, 9, 30])
		elif e.art == "wahl": b.append([e.name, 17, TINTE_MATT, fett, -2, 30, "m_person"]); b.append([e.text, 18, TINTE, kursiv, -2, 30]); b.append([Journal.folgen(e), 16, TINTE_MATT, schrift, 9, 30])
		else: b.append([e.text, 18, TINTE, fett, 9, 30, EINTRAG.get(e.art, "punkt")])
	return b

# --- System ---
const AKTION := {"attack": "Angriff", "core": "Kernfähigkeit", "skill1": "Fähigkeit 1", "skill2": "Fähigkeit 2", "skill3": "Fähigkeit 3", "ult": "Ultimative", "dodge": "Ausweichen, Zurück", "tactical": "Taktische Pause", "interact": "Ansprechen, Wählen", "target_next": "Ziel wechseln", "trank": "Trank", "formation": "Aufstellung", "zoom": "Kamera näher, weiter", "gruppe": "Gruppenmenü", "karte": "Karte", "menu": "System", "move_up": "Nach oben", "move_down": "Nach unten", "move_left": "Nach links", "move_right": "Nach rechts"}
var _belegen := false
var _warte := ""      # Aktion, die gerade eine neue Taste bekommt
var _warte_t := 0.0
func _tasten() -> void:
	var pad := Game.using_pad; titel_(Vector2(40, 96), "Tasten belegen: " + ("Controller" if pad else "Tastatur und Maus"), 22)
	text(Vector2(40, 124), "Aktion wählen, dann die neue Taste drücken. Ist sie schon vergeben, tauschen beide.", 17, MATT)
	var li: Array = Game.BELEGBAR.filter(func(a: String) -> bool: return not (pad and a in Game.NUR_TASTATUR)); var sp := 10; var br := 400.0
	for i in li.size():
		var a: String = li[i]; var r := Rect2(40 + (i / sp) * (br + 20), 140 + (i % sp) * 49, br, 44); var w := _warte == a
		var an := feld("b" + a, r, func() -> void: _warte = a; _warte_t = 6.0; Sfx.ui("befehl")); reihe(r, an or w); text(r.position + Vector2(18, 29), AKTION[a], 19, Color(1.0, 0.90, 0.66) if an else BONE)
		if w: rechts(r.position + Vector2(br - 18, 29), "Taste drücken …", 19, GOLD)
		else:
			var t := code_name(Game.belegt(a, pad), pad); var tw := 28.0 if pad and (PADFARBE.has(t) or t in ["◀", "▶", "▲", "▼"]) else maxf(28.0, Stil.schrift("fett").get_string_size(t, 0, -1, 16).x + 15.4); taste_(r.position + Vector2(br - 18 - tw, 8), t, 28); if Game.eigene.get(a, [null, null])[1 if pad else 0] != null: symbol("punkt", r.position + Vector2(br - 34 - tw, 22), 18)
	knopf("bz", Rect2(40, 140 + sp * 49 + 8, br, 46), "Zurück", func() -> void: _belegen = false; fokus = "tasten")
	knopf("bs", Rect2(60 + br, 140 + sp * 49 + 8, br, 46), "Standard wiederherstellen", func() -> void: Game.tasten_zurueck(); melde("Standard wiederhergestellt"); Sfx.ui("befehl"))
	if pad: absatz(Vector2(890, 146), "Bewegen und Zielen bleiben auf den Sticks, die Ultimative auf beiden Sticks zugleich. Rückseitentasten lassen sich in den Controller-Einstellungen von Steam zusätzlich belegen.", 17, MATT, size.x - 930)
func _beutelhinweise() -> Array:
	var dreh: Array = [["RS" if Game.using_pad else "Ziehen", "Figur drehen"]]
	if fokus.begins_with("s"): return [["interact", "Passendes zeigen"], ["m_x", "Ablegen"]] + dreh
	if fokus.begins_with("a"): return [["interact", "Punkt vergeben"]] + dreh
	return ([["interact", "Anlegen"], ["m_x", "Zu Gold machen"], ["m_y", "Ordnen"]] if fokus.begins_with("i") else [["interact", "Wählen"]]) + dreh
func _input(e: InputEvent) -> void:
	if offen and reiter == 2 and _frage == "" and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var n := _beutelliste().size(); if n > 0: fokus = "i%d" % clampi((int(fokus.substr(1)) if fokus.begins_with("i") else 0) + (SPALTEN if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -SPALTEN), 0, n - 1)
	if _warte == "" or not offen: return
	var c: Variant = Game.code_von(e, Game.using_pad); if c == null: return
	get_viewport().set_input_as_handled(); var a := _warte; _warte = ""; _eingabe_ab = Engine.get_process_frames() + 12
	if not Game.gueltig(a, Game.using_pad, c): Sfx.ui("nein"); return
	var t := Game.belege(a, Game.using_pad, c); Sfx.ui("befehl"); melde(AKTION[a] + (" getauscht mit " + AKTION[t] if t != "" else " neu belegt"))

func _stufen(name_: String, li: Array, v: float, tun: Callable) -> Array: var i := Game.stufe_von(li, v); return ["%s: %s" % [name_, li[i][0]], func() -> void: tun.call(li[(i + 1) % li.size()][1])]
func _system() -> void:
	if _belegen: _tasten(); return
	var li := [["Weiterspielen", schliesse], ["Bilder pro Sekunde: " + ("40, spart Akku" if Engine.max_fps == 40 else "60"), func() -> void: Game.einstellen(Game.grafik, 0 if Engine.max_fps == 40 else 40, Game.zeige_leistung)], ["Grafik: " + Game.GRAFIK[Game.grafik], func() -> void: Game.einstellen((Game.grafik + 1) % 3, Engine.max_fps, Game.zeige_leistung)], ["Leistungsanzeige: " + ("an" if Game.zeige_leistung else "aus"), func() -> void: Game.einstellen(Game.grafik, Engine.max_fps, not Game.zeige_leistung)], _stufen("Kamera", Game.KAMERA, Game.kamera, Game.stelle_kamera), _stufen("Minimap", Game.MINIKARTE, Game.minikarte, Game.stelle_minikarte), ["Schwierigkeit: " + State.GRAD[State.grad], func() -> void: State.grad = (State.grad + 1) % 3; melde("Gilt für neu erscheinende Gegner")],
		["Zum Titelbild", func() -> void: frage("Zum Titelbild? Nicht gespeicherter Fortschritt geht verloren.", func() -> void: schliesse(); Game.tactical = false; get_tree().change_scene_to_file("res://ui/title.tscn"))], ["Spiel beenden", func() -> void: frage("Spiel beenden? Nicht gespeicherter Fortschritt geht verloren.", func() -> void: get_tree().quit())]]
	var n := li.size(); var sch := minf((size.y - 146.0) / (n + 4 + int(Game.fenster_waehlbar())), 52.0); var ort := func(i: int) -> Rect2: return Rect2(40, 78 + i * sch, 400, sch - 6.0)
	for i in n: knopf("y%d" % i, ort.call(i), li[i][0], li[i][1])
	regler("Musik", "Musik", ort.call(n)); regler("Klang", "Klänge", ort.call(n + 1)); knopf("tasten", ort.call(n + 2), "Tasten belegen", func() -> void: _belegen = true; fokus = "b" + Game.BELEGBAR[0]; Sfx.ui("befehl"))
	if Game.fenster_waehlbar(): knopf("vollbild", ort.call(n + 3), "Vollbild: " + ("an" if Game.vollbild else "aus"), func() -> void: Game.stelle_vollbild(not Game.vollbild))
	knopf("news", ort.call(n + 3 + int(Game.fenster_waehlbar())), Neuigkeiten.aufschrift(), _news.oeffne)
	titel_(Vector2(500, 108), "Spielstände", 22); text(Vector2(500, 632), {"y2": "Automatisch senkt nur bei Bedarf erst die Schärfe, dann Schatten.", "y1": "40 Bilder schonen den Akku deutlich."}.get(fokus, ""), 17, MATT); var geht: bool = not darf_speichern.is_valid() or darf_speichern.call()
	if not geht: text(Vector2(700, 108), "Im Kampf lässt sich nicht speichern.", 17, RED)
	for i in Save.PLAETZE.size():
		var p: String = Save.PLAETZE[i]; var y := 130.0 + i * 118; if not _zeilen.has(p): _zeilen[p] = Save.zeile(p)
		var leer: bool = str(_zeilen[p]).ends_with("leer"); kasten(Rect2(500, y, size.x - 540, 110)); if not _orte.has(p): _orte[p] = "" if leer else str(Save.daten(p).get("gebiet", "markt"))
		if _orte[p] != "" and Stil.gibt("gemaelde/" + _orte[p]): Stil.fuellend(self, "gemaelde/" + _orte[p], Rect2(507, y + 7, 154, 96), Color.WHITE, 0.6)
		var tl: PackedStringArray = str(_zeilen[p]).split("  ·  "); kurz(Vector2(680, y + 33), "  ·  ".join(tl.slice(0, 2)), 20, BONE, size.x - 740); if not leer: text(Vector2(680, y + 55), "  ·  ".join(tl.slice(2)), 16, MATT)
		if leer: draw_rect(Rect2(507, y + 7, 154, 96), Color(0, 0, 0, 0.35)); symbol("r_system", Vector2(584, y + 55), 44, Color(1, 1, 1, 0.18))
		if p != "auto": knopf("sp" + p, Rect2(676, y + 62, 190, 40), "Speichern", func() -> void:
			if not geht: Sfx.ui("nein"); return
			var tun := func() -> void: var ok := Game.speichere(p); _zeilen.clear(); _orte.clear(); melde("Gespeichert" if ok else "Speichern fehlgeschlagen"); Sfx.ui("befehl" if ok else "nein")
			if leer: tun.call()
			else: frage("Diesen Spielstand überschreiben?", tun))
		if not leer: knopf("la" + p, Rect2(880, y + 62, 190, 40), "Laden", func() -> void: frage("Diesen Spielstand laden? Nicht gespeicherter Fortschritt geht verloren.", func() -> void:
			if Save.laden(p): schliesse(); Game.tactical = false; Gebiete.lade()
			else: melde("Ein Stand aus Version 2 lässt sich hier nicht fortsetzen" if Save.veraltet(Save.daten(p)) else "Dieser Spielstand ist nicht lesbar")))
var _zeilen := {}
var _orte := {}
