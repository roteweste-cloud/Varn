class_name Hud
extends Ui
## Gesamte Kampfoberflaeche in einer Zeichenflaeche: Gruppe, Faehigkeiten, Ziel, Pause, Schadenszahlen.
var party: Party
var _nums: Array[Dictionary] = []
var _msgs: Array[Dictionary] = []
var _font: Font
var _shown := {}
var banner := ""
var fade := 0.0
var menu: Menu
var dialog: DialogBox
var _leer := {}
var hint := ""
var rat := ""              # nach einer Niederlage: was noch ungenutzt herumliegt
var handel: Handel
var titel := ""            # Gebietsname auf dunklem Bild
var untertitel := ""
var karte: Karte
var _lehre_h := 0.0
var _worte: Array[Rect2] = []   # schon beschriftete Stellen ueber den Gegnern
var _mini := Kartenansicht.new()
var schlaege := -1          # Glockenschlaege der Nacht auf der Titelkarte, -1 = ohne
var gemaelde := ""         # Bild hinter dem Gebietsnamen
var lehre := ""            # Einfuehrung: Tasten stehen als {aktion} im Text

func _ready() -> void:
	super(); _font = schrift; _mini.rund = 110.0; _mini.visible = false; _mini.show_behind_parent = true; add_child(_mini)
	menu = Menu.new(); dialog = DialogBox.new(); handel = Handel.new()
	(func() -> void: for u: Ui in [dialog, handel, menu]: get_parent().add_child(u)).call_deferred()
	Game.leer.connect(func(x: String) -> void: _leer[x] = 0.5)
	Game.damage_shown.connect(func(p: Vector3, n: int, k: String) -> void:
		var wort := k.get_slice("+", 1) if "+" in k else ""; var stark := wort == "anfällig"; k = k.get_slice("+", 0)
		if wort != "" and _nums.any(func(q: Dictionary) -> bool: return q.w == wort and q.t < 0.5 and (q.p as Vector3).distance_to(p) < 2.5): wort = " "   # Farbe ja, Wort nicht doppelt
		# Gleiche Texthinweise dicht beieinander nur einmal zeigen.
		if n == 0 and _nums.any(func(q: Dictionary) -> bool: return q.k == k and q.t < 0.6 and (q.p as Vector3).distance_to(p) < 4.0): return
		_nums.append({"p": p + Vector3(randf_range(-0.3, 0.3), 0, 0), "n": n, "k": k, "t": 0.0, "w": wort, "f": 0 if wort == "" else (1 if wort == "anfällig" or (wort == " " and stark) else -1)}))
	Game.message.connect(func(t: String, c: Color) -> void: _melde(t, c))

func glyph(a: String) -> String: return taste(a)

func _process(delta: float) -> void:
	var d := delta if not get_tree().paused else 0.0
	for n in _nums: n.t += d
	_nums = _nums.filter(func(n: Dictionary) -> bool: return n.t < 0.95)
	# Hoechstens vier Meldungen zugleich, weitere warten und laufen dann schneller durch.
	for m: Dictionary in _msgs.slice(0, 4): m.a -= delta * (1.0 if _msgs.size() <= 4 else 2.2)
	_msgs = _msgs.filter(func(m: Dictionary) -> bool: return m.a > 0.0)
	for k: String in _leer: _leer[k] = maxf(_leer[k] - delta, 0.0)
	if not Game.menu_open and not Game.talking and banner == "" and Engine.get_process_frames() > menu._zu:
		if Input.is_action_just_pressed("menu"): menu.oeffne(Menu.SYSTEM)
		elif Input.is_action_just_pressed("karte"): menu.oeffne(Menu.KARTE)
		elif Input.is_action_just_pressed("gruppe"): menu.oeffne(mini(menu.reiter, Menu.KARTE), menu.am_lager, party.active)
	if Input.is_action_just_pressed("stats"): Game.zeige_leistung = not Game.zeige_leistung
	size = get_viewport_rect().size
	menu.karte = karte; _mini.visible = karte != null and not Game.menu_open and not Game.talking and banner == "" and fade < 1.0 and party != null and not party.members.is_empty()
	if _mini.visible: var l := party.leader().global_position; _mini.mitte = Vector2(l.x, l.z); _mini.je_meter = lerpf(_mini.je_meter, Game.minikarte, 1.0 - exp(-12.0 * delta)); _mini.zeige(karte, Rect2(size.x - 262, 12, 250, 250))
	queue_redraw()

## Mausrad: ueber der Minimap ihr Massstab, sonst der Abstand der Kamera
func _unhandled_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or Game.menu_open or Game.talking or party == null: return
	var d: int = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(e.button_index, 0); if d == 0: return
	if _mini.visible and (make_input_local(e) as InputEventMouseButton).position.distance_to(_mini.position + _mini.size * 0.5) < 126.0: Game.stelle_minikarte(Game.minikarte * pow(1.14, d))
	else: Game.stelle_kamera(Game.kamera * pow(1.07, -d))
	get_viewport().set_input_as_handled()

func _text(p: Vector2, s: String, size_px: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, f: Font = null) -> void:
	var g := Stil.px(size_px); var t := f if f else _font
	draw_string_outline(t, p, s, align, w, g, 6, Color(0.01, 0.015, 0.02, 0.92 * c.a)); draw_string(t, p, s, align, w, g, c)

func _draw() -> void:
	if party == null or party.cam == null: return
	if Game.menu_open: return
	_paint()
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.016, 0.02, fade)); var b := "gemaelde/" + gemaelde if gemaelde != "" else Gebiete.gemaelde(State.gebiet)
		if Stil.gibt(b): Stil.fuellend(self, b, Rect2(Vector2.ZERO, size), Color(0.80, 0.80, 0.80, fade), 0.6)
		var h := size.y * 0.66; draw_polygon(PackedVector2Array([Vector2(0, h - 170), Vector2(size.x, h - 170), Vector2(size.x, h - 20), Vector2(0, h - 20)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.78 * fade), Color(0, 0, 0, 0.78 * fade)])); draw_rect(Rect2(0, h - 20, size.x, size.y - h + 20), Color(0, 0, 0, 0.78 * fade))
		titel_(Vector2(0, h + 40), titel, 58, Color(GOLD, fade), size.x); trenner(Vector2(size.x * 0.5 - 240, h + 66), 480, fade); text(Vector2(0, h + 104), untertitel, 23, Color(BONE, fade * 0.9), size.x, kursiv); bildrahmen(fade)
		if schlaege >= 0: _schlagreihe(Vector2(size.x * 0.5, h - 42))

## Sechs Schlaege hat die Nacht. Der siebte Platz ist da, aber kaum zu sehen
func _schlagreihe(m: Vector2) -> void:
	for i in 7:
		var c := m + Vector2((i - 3) * 38.0, 0); var g := 9.0 if i == schlaege - 1 else 6.5; var r := PackedVector2Array([c + Vector2(0, -g), c + Vector2(g * 0.72, 0), c + Vector2(0, g), c + Vector2(-g * 0.72, 0)])
		if i < schlaege: draw_colored_polygon(r, Color(GOLD, fade))
		r.append(r[0]); draw_polyline(r, Color(BONE if i < 6 else STAHL, fade * (0.55 if i < 6 else 0.16)), 1.4, true)
func _boss() -> bool: return party.leader().foes().any(func(e: Actor) -> bool: return e.alert and e.d.get("boss", false))
func _paint() -> void:
	var sz := size
	if Game.talking: _messages(sz); return
	if Game.tactical: _tactics(sz)
	_beute(); _enemies(); if not Game.tactical: _numbers()
	_portraits(sz); _skills(sz); _messages(sz); _hinweis(sz); _murmel(sz); _ziele(sz)
	var ziel: Actor = (party.hover if party.hover else party.focus) if Game.tactical else null; var boss := _boss(); var blatt := ziel != null and ziel.d.has("eigen")
	if not (boss and blatt): _lehre(sz, boss)
	if blatt: _gegnerblatt(ziel, 122.0 if boss else 18.0 + (_lehre_h + 14.0 if lehre != "" else 0.0))
	if Game.zeige_leistung:
		var bs := maxf(Engine.get_frames_per_second(), 1.0); _text(Vector2(112, sz.y - 36), "%d Bilder/s  %.1f ms" % [bs, 1000.0 / bs], 15, BONE); _text(Vector2(112, sz.y - 15), "%d Zeichenaufrufe" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), 15, BONE)
	if banner != "":
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.0, 0.0, 0.45)); var r := Rect2(sz.x * 0.5 - 380, sz.y * 0.34, 760, 226); tafel(r); symbol("gefallen", Vector2(sz.x * 0.5, r.position.y + 14), 84)
		titel_(r.position + Vector2(0, 104), banner, 38, GOLD, r.size.x); trenner(r.position + Vector2(140, 128), 480); text(r.position + Vector2(0, 162), hint, 21, BONE, r.size.x); text(r.position + Vector2(0, 194), rat, 18, TEAL, r.size.x)

const HOCH := 104.0
## Portraets links: Schaden faerbt das Bild von oben rot, darunter Leben und Kraft
## Was aus der Welt ins Bild gezeichnet wird, laesst die Minimap frei
func _unter_karte(p: Vector2) -> bool: return _mini.visible and p.distance_to(Vector2(size.x - 137, 137)) < 140.0
func _portraits(sz: Vector2) -> void:
	var n := party.members.size(); var y := sz.y - 16.0 - n * HOCH; var sp := Rect2(-12, y - 20, 106, sz.y - y + 34); Stil.flaeche(self, "schiefer", sp.grow(-2)); Stil.leiste(self, sp)   # Steinsaeule hinter den Portraets
	for i in n:
		var m := party.members[i]; var on := i == party.active; var r := Rect2(20 if on else 16, y + i * HOCH, 62, 78); var v := m.hp / m.max_hp; _shown[m] = maxf(v, lerpf(_shown.get(m, v), v, 0.06))
		if m.guard > 0.0: schein(r, Color(1.0, 0.45, 0.2))
		portraet(r, Stil.figur(m.hero) if m.hero else str(m.d.look), on, 1.0 - v, m.is_dead())
		if m.is_dead(): symbol("gefallen", r.get_center(), 46)
		if m.absorb > 0.0: draw_rect(r.grow(-1), Color(0.80, 0.92, 1.0, 0.22)); symbol("st_schild", r.position + Vector2(8, 66), 24)
		balken(Rect2(r.position + Vector2(2, 83), Vector2(58, 5)), v, Color(0.70, 0.17, 0.13) if v > 0.3 else Color(1.0, 0.36, 0.18), _shown[m]); balken(Rect2(r.position + Vector2(2, 93), Vector2(58, 3.4)), m.power / 100.0, Color(0.22, 0.66, 0.64))
		var x := 106.0
		if on and not Game.tactical: _text(Vector2(x, r.position.y + 17), m.d.name, 19, Color(1.0, 0.88, 0.62))
		if not Game.using_pad: _text(Vector2(x, r.position.y + (37 if on else 17)), "F%d" % (i + 1), 15, Color(BONE, 0.65))
		elif on and n > 1: taste_(Vector2(x, r.position.y + 24), "▲▼", 20)
		var sx := x + 9.0
		for z: String in m.zust: symbol("st_" + z, Vector2(sx, r.position.y + 58), 22); sx += 21.0
		for z: Array in [["hitze", "s_feuer"], ["flut", "s_wasser"], ["ebbe", "abkling"]]:   # was die eigene Klasse gerade tut
			if m.buffs.has(z[0]): symbol(z[1], Vector2(sx, r.position.y + 58), 22); sx += 13.0; if z[0] == "hitze": _text(Vector2(sx, r.position.y + 64), str(roundi(float(m.buffs.hitze.mods.schaden) / 5.0)), 16, Color(1.0, 0.55, 0.3) if float(m.buffs.hitze.mods.schaden) >= 30.0 else BONE); sx += 14.0
		for q in m.queue.items.size(): symbol("punkt", Vector2(x + 8 + q * 18, r.position.y + 78), 18)

func _taste(p: Vector2, g: String) -> void:
	var w := maxf(24.0, Stil.schrift("fett").get_string_size(g, 0, -1, 14).x + 13.0) if not (Game.using_pad and (PADFARBE.has(g) or g in ["◀", "▶"])) else 24.0; taste_(Vector2(p.x - w * 0.5, p.y), g, 24)

func _skills(sz: Vector2) -> void:
	var l := party.leader(); var x := maxf(sz.x * 0.5 - 300.0, 330.0); var y := sz.y - 98.0; var i := 0
	var br := Rect2(x - 24, y - 17, 650, 98); Stil.flaeche(self, "schiefer", br.grow(-2)); Stil.leiste(self, br)
	for q: float in [br.position.x, br.end.x]: juwel(Vector2(q, br.get_center().y), 34.0, "meer")
	for s: String in ["attack", "core", "skill1", "skill2", "skill3", "ult", "dodge", "trank"]:
		var r := Rect2(x + i * 75 + (8 if i > 5 else 0), y - 3, 66, 66); i += 1; var fest := s in ["dodge", "trank"]
		var a := l.ability(s) if not fest else {}; var cd := l.cd_left(s); var total := maxf(a.get("cd", 1.0), 0.1); var ok := not a.is_empty() and l.ready_for(s)
		if s == "dodge": ok = l.dodges >= 1.0
		if s == "trank": ok = State.traenke > 0
		if s == "ult" and ok: schein(r)
		platz(r, 2 if s == "ult" and not a.is_empty() else -1); var f := Color.WHITE if ok else Color(0.60, 0.62, 0.66); var m := r.get_center()
		if s == "trank":
			if not Stil.kachel(self, "trank", m, 54, f): symbol("trank", m + Vector2(0, -2), 58, f)
			_text(r.position + Vector2(40, 56), str(State.traenke), 21, BONE)
		elif s == "dodge":
			if not Stil.kachel(self, "ausweichen", m, 54, f): symbol("tempo", m + Vector2(0, -5), 54, f)
		elif not a.is_empty(): Icons.zeichne(self, m, a, f, 1.18)
		else: Stil.kachel(self, "leer" if Kapitel.platz_offen(s) else "gesperrt", m, 54, Color(0.7, 0.7, 0.7) if Kapitel.platz_offen(s) else Color(0.42, 0.42, 0.44))
		if cd > 0.0 and s != "attack":
			var k := r.grow(-4); draw_rect(Rect2(k.position, Vector2(k.size.x, k.size.y * minf(cd / total, 1.0))), Color(0.01, 0.02, 0.03, 0.62)); _text(r.position + Vector2(0, 43), "%d" % ceili(cd), 27, BONE, HORIZONTAL_ALIGNMENT_CENTER, 66)
		if s == "dodge": var mx := int(l.rollen_max()); for k in mx: var p := r.position + Vector2(33 + (k - (mx - 1) * 0.5) * 14, 52); draw_circle(p, 5.5, Color(0.02, 0.03, 0.03), true, -1.0, true); draw_circle(p, 4, Color(0.42, 0.92, 0.84) if l.dodges >= k + 1 else Color(0.20, 0.26, 0.26), true, -1.0, true)
		if _leer.get(s, 0.0) > 0.0: schein(r, Color(1.0, 0.2, 0.12), 1.2)
		if not a.is_empty() or fest: _taste(Vector2(r.get_center().x, r.end.y - 7), glyph(s))

## Benutzen-Hinweis und Erinnerung an freie Punkte
## Wortwechsel beim Gehen: eine Zeile nach der anderen unten in der Mitte. Kampf und Gespraeche schneiden sie ab
var _murmeln: Array = []
var _mt := 0.0
func murmle(z: Array) -> void: _murmeln = z.duplicate(); _mt = 0.0
func _murmel(sz: Vector2) -> void:
	if _murmeln.is_empty(): return
	if party.in_fight(): _murmeln = []; return
	var z: Array = _murmeln[0]; var dauer: float = 1.5 + 0.045 * str(z[1]).length(); if not get_tree().paused: _mt += get_process_delta_time()
	if _mt > dauer: _murmeln.pop_front(); _mt = 0.0; return
	var a := clampf(minf(_mt * 5.0, (dauer - _mt) * 5.0), 0.0, 1.0); var nm: String = State.held().name if z[0] == "held" else Dialog.SPRECHER[z[0]]; var f := Stil.schrift("fett")
	var bn := breite(nm, 21, f) + 14.0; var br := bn + breite(z[1], 21); var x := (sz.x - br) * 0.5; var y := sz.y - 176.0
	draw_polygon(PackedVector2Array([Vector2(x - 90, y - 8), Vector2(x, y - 30), Vector2(x + br, y - 30), Vector2(x + br + 90, y - 8), Vector2(x + br, y + 14), Vector2(x, y + 14)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.5 * a), Color(0, 0, 0, 0.5 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5 * a), Color(0, 0, 0, 0.5 * a)]))
	_text(Vector2(x, y), nm, 21, Color(DialogBox.FARBE.get(z[0], GOLD), a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, f); _text(Vector2(x + bn, y), z[1], 21, Color(BONE, a))

func _hinweis(sz: Vector2) -> void:
	if party.nah and is_instance_valid(party.nah) and not party.cam.is_position_behind(party.nah.global_position):
		var p := party.cam.unproject_position(party.nah.global_position + Vector3.UP * 2.1); var w := breite(party.nah.text, 20) + 116; var r := Rect2(p.x - w * 0.5, p.y - 24, w, 42)
		Stil.drei(self, "knopf", r, 148.0); _taste(r.position + Vector2(48, 9), glyph("interact")); text(r.position + Vector2(68, 28), party.nah.text, 20, BONE)
	if party.in_fight() or Game.tactical: return
	var l := party.leader().hero; var frei := l.punkte_frei()
	if frei + l.attr_frei > 0:
		var t := "%d Baumpunkte frei" % frei if frei > 0 else "%d Attributpunkte frei" % l.attr_frei; if frei == 1: t = "1 Baumpunkt frei"
		symbol("punkt", Vector2(sz.x - 84 - breite(t, 19), sz.y - 38), 30); _text(Vector2(sz.x - 66 - breite(t, 19), sz.y - 31), t, 19, GOLD); _taste(Vector2(sz.x - 36, sz.y - 50), glyph("gruppe"))

## Laufende Auftraege unter der Karte, der wichtigste zuerst. Im Kampf bleibt das Bild frei.
func _ziele(sz: Vector2) -> void:
	if party.in_fight() or Game.tactical: return
	var y := 284.0; var n := 0
	for id: String in Quests.geordnet():
		var st := int(State.quests.get(id, 0)); if st < 1 or st > Quests.D[id].kurz.size() or n >= 3: continue
		n += 1; var haupt := id in Quests.HAUPT; var kopf: String = Quests.D[id].name if haupt or not Quests.D[id].has("von") else Dialog.SPRECHER[Quests.D[id].von].get_slice(",", 0); var b := breite(kopf, 18); if haupt: symbol("m_auftrag", Vector2(sz.x - 34 - b, y - 7), 24)
		_text(Vector2(sz.x - 20 - b, y), kopf, 18, GOLD if haupt else STAHL); var g := Stil.px(16); var s: String = umbruch(Quests.D[id].kurz[st - 1], g, 320, _font); var o := Vector2(sz.x - 340, y + 21)
		draw_multiline_string_outline(_font, o, s, HORIZONTAL_ALIGNMENT_RIGHT, 320, g, -1, 6, Color(0.01, 0.015, 0.02, 0.92)); draw_multiline_string(_font, o, s, HORIZONTAL_ALIGNMENT_RIGHT, 320, g, -1, BONE); y += 32.0 + absatzhoehe(s, 16, 320)

## Einfuehrung oben links, Tasten je nach Eingabegeraet. Bei einem Boss rechts unter der Karte, in der Pause schmaler, damit die Ueberschrift frei bleibt
func _lehre(sz: Vector2, boss: bool) -> void:
	if lehre == "": return
	var s := lehre; for a: String in Ui.PAD: s = s.replace("{" + a + "}", "[" + str({"☰": "Menü", "⧉": "Ansicht"}.get(glyph(a), glyph(a))) + "]")
	var pause := Game.tactical; var w := 332.0 if pause else 384.0; var h := absatzhoehe(s, 19, w); _lehre_h = h + 38
	var r := Rect2(136.0 if pause else (sz.x - 448.0 if boss else 112.0), (122.0 if pause else 276.0) if boss else 18.0, w + 44, h + 38); kasten(r, GOLD); absatz(r.position + Vector2(24, 16), s, 19, BONE, w)

func _beute() -> void:
	for l: Loot in get_tree().get_nodes_in_group("beute"):
		if l.it.is_empty() or party.cam.is_position_behind(l.global_position): continue
		var p := party.cam.unproject_position(l.global_position + Vector3.UP * 0.5); if int(l.it.rar) > 0 and not _unter_karte(p): _text(p - Vector2(150, 0), l.it.name, 17, Items.RAR_FARBE[int(l.it.rar)], HORIZONTAL_ALIGNMENT_CENTER, 300)

func _enemies() -> void:
	var foc := party.focus if party.focus else null; var l := party.leader(); var nah := {}; _worte.clear()
	for e: Actor in l.foes(): if e.alert and (not nah.has(e.unit) or e.flach(l.global_position) < (nah[e.unit] as Actor).flach(l.global_position)): nah[e.unit] = e
	for e: Actor in l.foes():
		if not e.alert or party.cam.is_position_behind(e.global_position): continue
		var p := party.cam.unproject_position(e.global_position + Vector3.UP * (2.15 if not e.d.get("boss", false) else 2.0))
		if e.d.get("boss", false):
			var w := 460.0; var r := Rect2(size.x * 0.5 - w * 0.5, 50, w, 19); titel_(Vector2(r.position.x - 60, 34), e.d.name, 24, Color(1.0, 0.90, 0.68), w + 120)
			_shown[e] = lerpf(_shown.get(e, 1.0), e.hp / e.max_hp, 0.05); draw_rect(r, Color(0.02, 0.016, 0.014, 0.9))
			var t := Stil.bild("fuellung"); for q: Array in [[_shown[e], Color(1.0, 0.92, 0.72, 0.7)], [e.hp / e.max_hp, Color(1.12, 0.26, 0.20)]]: draw_texture_rect(t, Rect2(r.position, Vector2(w * clampf(q[0], 0, 1), 19)), false, q[1])
			Stil.drei(self, "boss", Rect2(r.position.x - 53, r.position.y - 34, w + 107, 76), 240.0)
			balken(Rect2(r.position + Vector2(40, 32), Vector2(w - 80, 5)), e.poise / e.d.poise if not e.is_broken() else 1.0, GOLD if not e.is_broken() else Color(1, 0.95, 0.8)); _eigen_reihe(e, Vector2(size.x * 0.5, 104), Texts.eigen(e.d.get("eigen", {})), true)
			continue
		if _unter_karte(p) or p.y > size.y - 20.0: continue
		var ob := p.y - 13.0
		if e.hp < e.max_hp or e == foc:
			balken(Rect2(p - Vector2(32, 0), Vector2(64, 6)), e.hp / e.max_hp, RED); balken(Rect2(p + Vector2(-28, 11), Vector2(56, 2.6)), e.poise / e.d.poise, GOLD)
			var zx := p.x - 26.0
			for z: String in e.zust.keys() + (["netz"] if e.netted > 0.0 else []):
				symbol("st_" + z, Vector2(zx, p.y - 13), 20)
				if z == "gift" and e.zust[z].n > 1: _text(Vector2(zx + 3, p.y - 8), str(e.zust[z].n), 13, BONE)
				zx += 20.0
			if zx > p.x - 25.0: ob -= 21.0
		# Das Kurzwort steht nur beim naechsten Gegner jeder Art, die Zeichen stehen bei allen. Das festgelegte Ziel zeigt alles
		var ei: Array = Texts.eigen(e.d.get("eigen", {})).filter(func(q: Array) -> bool: return e == foc or not q[0] in ["anfaellig", "widersteht"])
		if not ei.is_empty() or e.buffs.has("stuetze"): _eigen_reihe(e, Vector2(p.x, ob), ei, e == foc or (nah.get(e.unit) == e and not _worte.any(func(q: Rect2) -> bool: return q.has_point(Vector2(p.x, ob))))); _worte.append(Rect2(p.x - 130, ob - 20, 260, 40)); ob -= 22.0
		if e == foc: _pfeil(Vector2(p.x, ob))

func _pfeil(p: Vector2) -> void:
	for q: Array in [[12, 15, 10, Color(0.03, 0.03, 0.03)], [9, 13, 9, GOLD]]: draw_colored_polygon(PackedVector2Array([p + Vector2(-q[0], 6 - q[1]), p + Vector2(0, 4 if q[0] == 12 else 2), p + Vector2(q[0], 6 - q[1]), p + Vector2(0, 5 - q[2])]), q[3])

## Zeichen eines Gegners in einer Zeile, mittig um p: Eigenschaften, Staerkung durch andere, beim Boss auch die Zustaende
func _eigen_reihe(e: Actor, p: Vector2, li: Array, wort: bool) -> void:
	var gr := 24.0 if e.d.get("boss", false) else 20.0; var o := []   # [Symbole, Wort, Farbe]
	for q: Array in li:
		var c: Color = Texts.EIGEN_FARBE[q[0]]; if q[0] in ["gepanzert", "widersteht"] and e.is_broken(): c = Color(c, 0.35)   # gebrochen: gilt gerade nicht
		o.append([[Texts.EIGEN[q[0]][0]] if q[0] in ["gepanzert", "schwarm", "stuetzer"] else e.d.eigen[q[0]].map(func(t: String) -> String: return "s_" + t), Texts.EIGEN[q[0]][1] if wort else "", c])
	if e.buffs.has("stuetze"): o.append([["st_schild"], "", Color.WHITE])
	if e.d.get("boss", false): for z: String in e.zust: o.append([["st_" + z], "", Color.WHITE])
	var w := 0.0; for q: Array in o: w += q[0].size() * gr + (breite(q[1], 16) + 14.0 if q[1] != "" else 2.0)
	p.x = clampf(p.x, w * 0.5 + 8.0, size.x - w * 0.5 - 8.0) - w * 0.5
	for q: Array in o:
		if q[1] != "" and q[0][0].begins_with("s_"): _text(p + Vector2(0, 6), q[1], 16, q[2]); p.x += breite(q[1], 16) + 4.0; for s: String in q[0]: symbol(s, p + Vector2(gr * 0.5, 0), gr, Color(1, 1, 1, q[2].a)); p.x += gr
		else: for s: String in q[0]: symbol(s, p + Vector2(gr * 0.5, 0), gr, Color(1, 1, 1, q[2].a)); p.x += gr
		if q[1] != "" and not q[0][0].begins_with("s_"): _text(p + Vector2(3, 6), q[1], 16, q[2]); p.x += breite(q[1], 16) + 4.0
		p.x += 10.0 if q[1] != "" else 2.0

func _numbers() -> void:
	var tief := 0.0; for e: Actor in party.leader().foes(): if e.alert and e.d.get("boss", false): tief = 124.0   # Leiste des Bosses bleibt frei
	for n in _nums:
		if party.cam.is_position_behind(n.p): continue
		var t: float = n.t; var p := party.cam.unproject_position(n.p) + Vector2(0, -46.0 * (1.0 - pow(1.0 - t, 3.0))); p.y = maxf(p.y, tief); if _unter_karte(p): continue
		var a := clampf((0.95 - t) * 3.0, 0, 1); var s := 24; var c := BONE; var txt := str(n.n)
		match n.k:
			"krit": s = 36; c = GOLD
			"kombo": s = 40; c = Color(0.5, 1.0, 0.85)
			"gruppe": s = 20; c = Color(0.95, 0.42, 0.32)
			"heilung": s = 20; c = Color(0.55, 0.95, 0.55); txt = "+" + txt
			"zustand": s = 17; c = Color(1.0, 0.72, 0.5)
			"gold": s = 20; c = GOLD; txt = "+%d Gold" % n.n
			"gebrochen": s = 24; c = GOLD; txt = "Haltung gebrochen"
			"ausgewichen": s = 20; c = TEAL; txt = "Ausgewichen"
			"geblockt": s = 20; c = TEAL; txt = "Geblockt"
		if n.n == 0 and not n.k in ["gebrochen", "ausgewichen", "geblockt"]: continue
		if n.f != 0: s = int(s * (1.2 if n.f > 0 else 0.84)); c = Color(1.0, 0.70, 0.22) if n.f > 0 and n.k == "normal" else (c if n.f > 0 else c.lerp(Color(0.55, 0.60, 0.64), 0.75))
		if n.f != 0 and n.w != " ": _text(p + Vector2(-120, 17), n.w, 15, Color(c, a), HORIZONTAL_ALIGNMENT_CENTER, 240)
		s = int(s * (1.0 + maxf(0.0, 0.12 - t) * 4.0))
		_text(p - Vector2(200, 0), txt, s, Color(c, a), HORIZONTAL_ALIGNMENT_CENTER, 400)

## Gleiche Meldungen zaehlen hoch, statt sich zu stapeln.
func _melde(t: String, c: Color) -> void:
	for m in _msgs:
		if m.roh == t: m.n += 1; m.a = 3.0; m.t = "%s (%d×)" % [t, m.n]; return
	_msgs.append({"t": t, "roh": t, "n": 1, "c": c, "a": 3.0})

func _messages(sz: Vector2) -> void:
	var y := (188.0 if _boss() else 172.0) if Game.tactical else (144.0 if lehre == "" or Game.talking or _boss() else maxf(144.0, _lehre_h + 48.0))
	for m: Dictionary in _msgs.slice(0, 4): _text(Vector2(0, y), m.t, 24, Color(m.c, minf(m.a, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, sz.x); y += 32

func _tactics(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.07, 0.09, 0.30))
	Stil.leiste(self, Rect2(Vector2.ZERO, sz).grow(-2), Color(0.72, 1.0, 0.96)); titel_(Vector2(0, 150 if _boss() else 134), "Taktische Pause", 28, Color(0.62, 0.94, 0.88), sz.x)
	var ziele := {}
	for m in party.members:
		var from := party.cam.unproject_position(m.global_position + Vector3.UP * 0.1)
		var c := GOLD if m == party.leader() else Color(TEAL, 0.75)
		for i in m.queue.items.size():
			var q := m.queue.items[i]
			if q.has("target") and not is_instance_valid(q.target): continue
			var to := party.cam.unproject_position((q.target.global_position if q.has("target") else q.point) + Vector3.UP * 0.1)
			draw_dashed_line(from, to, c, 2.5, 9.0); draw_circle(to, 13, INK, true, -1.0, true); draw_arc(to, 13, 0, TAU, 20, c, 2.5)
			_text(to + Vector2(-13, 6), str(i + 1), 16, BONE, HORIZONTAL_ALIGNMENT_CENTER, 26)
			# Mehrere Befehle auf dasselbe Ziel: Namen untereinander
			var zk: Variant = q.target if q.has("target") else q.point; var zn: int = ziele.get(zk, 0); ziele[zk] = zn + 1
			_text(to + Vector2(18, 6 + zn * 19), "Gehen" if q.kind == "move" else m.ability(q.slot).name, 16, c)
			from = to
	var cp := party.cam.unproject_position(party.cursor + Vector3.UP * 0.05)
	draw_arc(cp, 17, 0, TAU, 24, GOLD if party.hover else BONE, 3)
	for k in 4: draw_line(cp + Vector2.from_angle(k * PI * 0.5) * 20, cp + Vector2.from_angle(k * PI * 0.5) * 29, GOLD if party.hover else BONE, 3)
	if party.freund: _text(cp + Vector2(34, -8), party.freund.d.name, 20, TEAL)
	if party.hover and not party.hover.d.get("boss", false): _text(cp + Vector2(-160, 50), "%s  %d/%d" % [party.hover.d.name, party.hover.hp, party.hover.max_hp], 20, BONE, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var l := party.leader(); var r := Rect2(sz.x - 384, sz.y - 486, 364, 368); kasten(r, GOLD); titel_(r.position + Vector2(22, 40), str(l.d.name), 21); trenner(r.position + Vector2(18, 56), 328)
	var rows := []
	for s: String in Hero.SLOTS: if not l.ability(s).is_empty(): rows.append([glyph(s), l.ability(s).name])
	rows.append([glyph("interact"), "Dorthin gehen"]); rows.append([glyph("dodge"), "Letzten Befehl löschen"]); rows.append([glyph("tactical"), "Weiter"])
	for i in rows.size():
		taste_(r.position + Vector2(22, 68 + i * 31), rows[i][0], 25); text(r.position + Vector2(100, 87 + i * 31), rows[i][1], 19, BONE)

## Taktische Pause: was den Gegner unter dem Zeiger ausmacht und was die Gruppe dagegen in der Hand hat. Links oben, unter der Einfuehrung
func _gegnerblatt(e: Actor, oben: float) -> void:
	if e == null or not is_instance_valid(e): return
	var li := Texts.eigen(e.d.get("eigen", {})); if li.is_empty(): return
	var an := []
	for q: Array in Tactics.antworten(e, party.members).slice(0, 3): an.append("%s: %s" % [q[0].d.name, q[1].name])
	var br := Tactics.brecher(party.members); var hilf := "Hilft jetzt: " + ", ".join(an) + "." if not an.is_empty() else ""
	if e.d.eigen.has("gepanzert") or e.d.eigen.has("widersteht"): if not br.is_empty(): hilf += (" " if hilf != "" else "") + "Haltung bricht am schnellsten %s mit %s." % [br[0].d.name, br[1].name]
	var w := 376.0; var iw := w - 86.0; var h := 60.0
	for q: Array in li: h += absatzhoehe(q[2], 17, iw) + 12.0
	var hh := absatzhoehe(hilf, 17, w - 48.0) if hilf != "" else 0.0; if hh > 0.0: h += hh + 16.0
	var r := Rect2(136, oben, w, h + 6.0); kasten(r, GOLD); titel_(r.position + Vector2(24, 36), e.d.name, 20, GOLD); var y := r.position.y + 54.0
	for q: Array in li:
		var sy: String = Texts.EIGEN[q[0]][0]; if sy == "s_": sy += e.d.eigen[q[0]][0]
		symbol(sy, Vector2(r.position.x + 40, y + 13), 32); y += absatz(Vector2(r.position.x + 62, y), q[2], 17, Texts.EIGEN_FARBE[q[0]].lerp(BONE, 0.6), iw) + 12.0
	if hilf != "": trenner(Vector2(r.position.x + 40, y), w - 80.0); absatz(Vector2(r.position.x + 24, y + 9), hilf, 17, TEAL, w - 48.0)
