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
var handel: Handel
var lizenz: Lizenz
var titel := ""            # Gebietsname auf dunklem Bild
var untertitel := ""
var lehre := ""            # Einfuehrung: Tasten stehen als {aktion} im Text

func _ready() -> void:
	super(); _font = schrift
	menu = Menu.new(); dialog = DialogBox.new(); handel = Handel.new(); lizenz = Lizenz.new()
	(func() -> void: for u: Ui in [dialog, handel, lizenz, menu]: get_parent().add_child(u)).call_deferred()
	Game.leer.connect(func(x: String) -> void: _leer[x] = 0.5)
	Game.damage_shown.connect(func(p: Vector3, n: int, k: String) -> void:
		# Gleiche Texthinweise dicht beieinander nur einmal zeigen.
		if n == 0 and _nums.any(func(q: Dictionary) -> bool: return q.k == k and q.t < 0.6 and (q.p as Vector3).distance_to(p) < 4.0): return
		_nums.append({"p": p + Vector3(randf_range(-0.3, 0.3), 0, 0), "n": n, "k": k, "t": 0.0}))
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
		if Input.is_action_just_pressed("menu"): menu.oeffne(5)
		elif Input.is_action_just_pressed("gruppe"): menu.oeffne(mini(menu.reiter, 4), menu.am_lager, party.active)
	if Input.is_action_just_pressed("stats"): Game.zeige_leistung = not Game.zeige_leistung
	size = get_viewport_rect().size
	queue_redraw()

func _text(p: Vector2, s: String, size_px: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string_outline(_font, p, s, align, w, size_px, 5, Color(0.01, 0.02, 0.03, 0.9 * c.a))
	draw_string(_font, p, s, align, w, size_px, c)

func _bar(r: Rect2, v: float, c: Color, ghost := -1.0) -> void:
	draw_rect(r.grow(2), INK)
	if ghost > v: draw_rect(Rect2(r.position, Vector2(r.size.x * ghost, r.size.y)), Color(0.95, 0.88, 0.7, 0.75))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), c)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y * 0.35)), Color(1, 1, 1, 0.13))

func _draw() -> void:
	if party == null or party.cam == null: return
	if Game.menu_open: return
	_paint()
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.016, 0.02, fade))
		text(Vector2(0, size.y * 0.48), titel, 52, Color(GOLD, fade), size.x); text(Vector2(0, size.y * 0.48 + 40), untertitel, 22, Color(BONE, fade * 0.85), size.x)

func _paint() -> void:
	var sz := size
	if Game.talking: _messages(sz); return
	if Game.tactical: _tactics(sz)
	_beute(); _enemies(); _numbers(); _portraits(sz); _skills(sz); _messages(sz); _hinweis(sz); _ziele(sz); _lehre(sz)
	if Game.zeige_leistung:
		_text(Vector2(sz.x - 330, 34), "%d Bilder/s   %.1f ms   %d Zeichenaufrufe" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)], 16, BONE)
	if banner != "":
		draw_rect(Rect2(0, sz.y * 0.36, sz.x, 130), Color(0.02, 0.04, 0.05, 0.82))
		draw_rect(Rect2(0, sz.y * 0.36, sz.x, 2), GOLD); draw_rect(Rect2(0, sz.y * 0.36 + 128, sz.x, 2), GOLD)
		_text(Vector2(0, sz.y * 0.36 + 60), banner, 40, GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_text(Vector2(0, sz.y * 0.36 + 100), hint, 22, BONE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)

func _portraits(sz: Vector2) -> void:
	var n := party.members.size(); var hz := 66.0 if n <= 4 else 58.0; var y := sz.y - 30.0 - n * hz
	for i in n:
		var m := party.members[i]; var on := i == party.active
		var r := Rect2(24, y + i * hz, 250 if on else 226, hz - 8)
		draw_rect(r, INK); draw_rect(Rect2(r.position, Vector2(5, r.size.y)), GOLD if on else Color(0.3, 0.42, 0.42))
		if on: draw_rect(r, Color(GOLD, 0.55), false, 1.5)
		_text(r.position + Vector2(18, 22), m.d.name, 20 if hz > 60 else 18, BONE if not m.is_dead() else Color(0.6, 0.35, 0.3))
		if not Game.using_pad: _text(r.position + Vector2(r.size.x - 42, 22), "F%d" % (i + 1), 16, Color(BONE, 0.6))
		elif on and n > 1: _text(r.position + Vector2(r.size.x - 44, 22), "▲▼", 15, Color(BONE, 0.6))
		var sx := r.position.x + r.size.x - 58.0
		for z: String in m.zust: draw_circle(Vector2(sx, r.position.y + 16), 5, Texts.STATUS_FARBE[z]); sx -= 14.0
		var v := m.hp / m.max_hp; _shown[m] = maxf(v, lerpf(_shown.get(m, v), v, 0.06)); var by := r.size.y - (27.0 if hz > 60 else 21.0)
		var br := Rect2(r.position + Vector2(18, by), Vector2(r.size.x - 34, 10 if hz > 60 else 8)); _bar(br, v, Color(0.72, 0.24, 0.19) if v > 0.3 else Color(0.95, 0.35, 0.2), _shown[m])
		if m.absorb > 0.0: draw_rect(Rect2(br.position + Vector2(0, -2), Vector2(br.size.x * minf(m.absorb / m.max_hp, 1.0), 4)), Color(0.92, 0.95, 1.0, 0.9))
		_bar(Rect2(r.position + Vector2(18, by + (15 if hz > 60 else 12)), Vector2(r.size.x - 34, 5)), m.power / 100.0, TEAL)
		for q in m.queue.items.size(): draw_circle(r.position + Vector2(r.size.x + 14 + q * 16, 29), 5, GOLD)
		if m.guard > 0.0: draw_rect(r.grow(2), Color(1.0, 0.5, 0.25, 0.7), false, 2.0)

func _taste(p: Vector2, g: String) -> void:
	var w := maxf(28.0, _font.get_string_size(g, 0, -1, 16).x + 12); var q := Rect2(p.x - w * 0.5, p.y, w, 24)
	draw_rect(q, Color(0.08, 0.12, 0.13)); draw_rect(q, Color(BONE, 0.5), false, 1.0); _text(Vector2(q.position.x, q.position.y + 18), g, 16, BONE, HORIZONTAL_ALIGNMENT_CENTER, w)

func _skills(sz: Vector2) -> void:
	var l := party.leader(); var x := maxf(sz.x * 0.5 - 266.0, 330.0); var y := sz.y - 98.0; var i := 0
	for s: String in ["attack", "core", "skill1", "skill2", "skill3", "ult", "dodge", "trank"]:
		var r := Rect2(x + i * 74 + (10 if i > 5 else 0), y, 64, 64); i += 1
		var a := l.ability(s) if not s in ["dodge", "trank"] else {}; var cd := l.cd_left(s); var total := maxf(a.get("cd", 1.0), 0.1); var ok := not a.is_empty() and l.ready_for(s)
		draw_rect(r, Color(INK, 0.86) if not a.is_empty() or s in ["dodge", "trank"] else Color(INK, 0.5))
		if s == "dodge": ok = l.dodges >= 1.0
		if s == "trank": ok = State.traenke > 0
		var c := (GOLD if s in ["core", "ult"] else TEAL) if ok else Color(0.35, 0.42, 0.42)
		if s == "trank": draw_circle(r.position + Vector2(32, 38), 13, Color(0.85, 0.3, 0.24) if ok else c); draw_rect(Rect2(r.position + Vector2(27, 14), Vector2(10, 14)), c); _text(r.position + Vector2(42, 56), str(State.traenke), 20, BONE)
		elif s == "dodge" or not a.is_empty(): Icons.zeichne(self, r.get_center() + Vector2(0, -3), a, c, 0.95)
		if cd > 0.0 and s != "attack":
			draw_rect(Rect2(r.position, Vector2(64, 64.0 * minf(cd / total, 1.0))), Color(0, 0, 0, 0.62)); _text(r.position + Vector2(0, 42), "%d" % ceili(cd), 26, BONE, HORIZONTAL_ALIGNMENT_CENTER, 64)
		if s == "dodge": var mx := int(l.rollen_max()); for k in mx: draw_circle(r.position + Vector2(32 + (k - (mx - 1) * 0.5) * 13, 56), 4, TEAL if l.dodges >= k + 1 else Color(0.2, 0.28, 0.28))
		draw_rect(r, RED if _leer.get(s, 0.0) > 0.0 else Color(c, 0.85 if not a.is_empty() or s in ["dodge", "trank"] else 0.25), false, 3.0 if s == "ult" and ok else 2.0)
		if not a.is_empty() or s in ["dodge", "trank"]: _taste(Vector2(r.get_center().x, r.end.y - 5), glyph(s))

## Benutzen-Hinweis und Erinnerung an freie Punkte
func _hinweis(sz: Vector2) -> void:
	if party.nah and is_instance_valid(party.nah) and not party.cam.is_position_behind(party.nah.global_position):
		var p := party.cam.unproject_position(party.nah.global_position + Vector3.UP * 2.1); var w := _font.get_string_size(party.nah.text, 0, -1, 20).x + 56
		draw_rect(Rect2(p.x - w * 0.5, p.y - 20, w, 34), INK); draw_rect(Rect2(p.x - w * 0.5, p.y - 20, w, 34), Color(GOLD, 0.7), false, 1.5); _taste(p + Vector2(-w * 0.5 + 22, -15), glyph("interact")); _text(p + Vector2(-w * 0.5 + 44, 4), party.nah.text, 20, BONE)
	if party.in_fight() or Game.tactical: return
	var l := party.leader().hero; var frei := l.punkte_frei()
	if frei + l.attr_frei > 0:
		var t := "%d Baumpunkte frei" % frei if frei > 0 else "%d Attributpunkte frei" % l.attr_frei; if frei == 1: t = "1 Baumpunkt frei"
		_text(Vector2(sz.x - 330, sz.y - 40), t, 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 270); _taste(Vector2(sz.x - 36, sz.y - 58), glyph("gruppe"))

## Laufende Auftraege oben rechts, der wichtigste zuerst. Im Kampf bleibt das Bild frei.
func _ziele(sz: Vector2) -> void:
	if party.in_fight() or Game.tactical or Game.zeige_leistung: return
	var y := 34.0; var n := 0
	for id: String in Quests.D:
		var st := int(State.quests.get(id, 0)); if st < 1 or st > Quests.D[id].kurz.size() or n >= 3: continue
		n += 1; _text(Vector2(sz.x - 424, y), Quests.D[id].name, 18, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 400); _text(Vector2(sz.x - 624, y + 21), Quests.D[id].kurz[st - 1], 17, BONE, HORIZONTAL_ALIGNMENT_RIGHT, 600); y += 50.0

## Einfuehrung in Kaesten oben links, Tasten je nach Eingabegeraet
func _lehre(_sz: Vector2) -> void:
	if lehre == "": return
	var s := lehre; for a: String in Ui.PAD: s = s.replace("{" + a + "}", "[" + glyph(a) + "]")
	var h := _font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 372, 20).y; var r := Rect2(24, 24, 404, h + 26)
	draw_rect(r, INK); draw_rect(Rect2(r.position, Vector2(4, r.size.y)), GOLD); draw_multiline_string(_font, r.position + Vector2(18, 32), s, HORIZONTAL_ALIGNMENT_LEFT, 372, 20, -1, BONE)

func _beute() -> void:
	for l: Loot in get_tree().get_nodes_in_group("beute"):
		if l.it.is_empty() or party.cam.is_position_behind(l.global_position): continue
		var p := party.cam.unproject_position(l.global_position + Vector3.UP * 0.5); if int(l.it.rar) > 0: _text(p - Vector2(150, 0), l.it.name, 17, Items.RAR_FARBE[int(l.it.rar)], HORIZONTAL_ALIGNMENT_CENTER, 300)

func _enemies() -> void:
	var foc := party.focus if party.focus else null
	for e: Actor in party.leader().foes():
		if not e.alert or party.cam.is_position_behind(e.global_position): continue
		var p := party.cam.unproject_position(e.global_position + Vector3.UP * (2.15 if not e.d.get("boss", false) else 2.0))
		if e.d.get("boss", false):
			var w := 460.0; var r := Rect2(size.x * 0.5 - w * 0.5, 54, w, 14)
			_text(Vector2(r.position.x, 44), e.d.name, 24, BONE, HORIZONTAL_ALIGNMENT_CENTER, w)
			_shown[e] = lerpf(_shown.get(e, 1.0), e.hp / e.max_hp, 0.05); _bar(r, e.hp / e.max_hp, RED, _shown[e])
			_bar(Rect2(r.position + Vector2(0, 20), Vector2(w, 6)), e.poise / e.d.poise if not e.is_broken() else 1.0, GOLD if not e.is_broken() else Color(1, 0.95, 0.8))
		elif e.hp < e.max_hp or e == foc:
			_bar(Rect2(p - Vector2(32, 0), Vector2(64, 6)), e.hp / e.max_hp, RED); _bar(Rect2(p + Vector2(-32, 9), Vector2(64, 3)), e.poise / e.d.poise, GOLD)
			var zx := p.x - 28.0
			for z: String in e.zust.keys() + (["netz"] if e.netted > 0.0 else []):
				draw_circle(Vector2(zx, p.y - 9), 5.5, INK); draw_circle(Vector2(zx, p.y - 9), 4, Texts.STATUS_FARBE[z])
				if z == "gift" and e.zust[z].n > 1: _text(Vector2(zx + 3, p.y - 11), str(e.zust[z].n), 13, BONE)
				zx += 13.0
		if e == foc: draw_polyline([p + Vector2(-9, -20), p + Vector2(0, -9), p + Vector2(9, -20)], GOLD, 4)

func _numbers() -> void:
	var tief := 0.0; for e: Actor in party.leader().foes(): if e.alert and e.d.get("boss", false): tief = 112.0   # Leiste des Bosses bleibt frei
	for n in _nums:
		if party.cam.is_position_behind(n.p): continue
		var t: float = n.t; var p := party.cam.unproject_position(n.p) + Vector2(0, -46.0 * (1.0 - pow(1.0 - t, 3.0))); p.y = maxf(p.y, tief)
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
		if n.n == 0 and not n.k in ["gebrochen", "ausgewichen"]: continue
		s = int(s * (1.0 + maxf(0.0, 0.12 - t) * 4.0))
		_text(p - Vector2(120, 0), txt, s, Color(c, a), HORIZONTAL_ALIGNMENT_CENTER, 240)

## Gleiche Meldungen zaehlen hoch, statt sich zu stapeln.
func _melde(t: String, c: Color) -> void:
	for m in _msgs:
		if m.roh == t: m.n += 1; m.a = 3.0; m.t = "%s (%d×)" % [t, m.n]; return
	_msgs.append({"t": t, "roh": t, "n": 1, "c": c, "a": 3.0})

func _messages(sz: Vector2) -> void:
	var y := 164.0 if Game.tactical else 130.0
	for m: Dictionary in _msgs.slice(0, 4): _text(Vector2(0, y), m.t, 24, Color(m.c, minf(m.a, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, sz.x); y += 32

func _tactics(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.07, 0.09, 0.30))
	for e in 3: draw_rect(Rect2(Vector2.ZERO, sz).grow(-e * 2.0), Color(TEAL, 0.5 - e * 0.15), false, 2.0)
	_text(Vector2(0, 122), "Taktische Pause", 30, TEAL, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	var ziele := {}
	for m in party.members:
		var from := party.cam.unproject_position(m.global_position + Vector3.UP * 0.1)
		var c := GOLD if m == party.leader() else Color(TEAL, 0.75)
		for i in m.queue.items.size():
			var q := m.queue.items[i]
			if q.has("target") and not is_instance_valid(q.target): continue
			var to := party.cam.unproject_position((q.target.global_position if q.has("target") else q.point) + Vector3.UP * 0.1)
			draw_dashed_line(from, to, c, 2.5, 9.0); draw_circle(to, 13, INK); draw_arc(to, 13, 0, TAU, 20, c, 2.5)
			_text(to + Vector2(-13, 6), str(i + 1), 16, BONE, HORIZONTAL_ALIGNMENT_CENTER, 26)
			# Mehrere Befehle auf dasselbe Ziel: Namen untereinander
			var zk: Variant = q.target if q.has("target") else q.point; var zn: int = ziele.get(zk, 0); ziele[zk] = zn + 1
			_text(to + Vector2(18, 6 + zn * 19), "Gehen" if q.kind == "move" else m.ability(q.slot).name, 16, c)
			from = to
	var cp := party.cam.unproject_position(party.cursor + Vector3.UP * 0.05)
	draw_arc(cp, 17, 0, TAU, 24, GOLD if party.hover else BONE, 3)
	for k in 4: draw_line(cp + Vector2.from_angle(k * PI * 0.5) * 20, cp + Vector2.from_angle(k * PI * 0.5) * 29, GOLD if party.hover else BONE, 3)
	if party.freund: _text(cp + Vector2(34, -8), party.freund.d.name, 20, TEAL)
	if party.hover: _text(cp + Vector2(34, -8), "%s  %d/%d" % [party.hover.d.name, party.hover.hp, party.hover.max_hp], 20, BONE)
	var l := party.leader(); var r := Rect2(sz.x - 372, sz.y - 442, 348, 330); draw_rect(r, INK); draw_rect(r, Color(TEAL, 0.5), false, 1.5)
	_text(r.position + Vector2(16, 30), "Befehle für " + str(l.d.name), 22, GOLD)
	var rows := []
	for s: String in Hero.SLOTS: if not l.ability(s).is_empty(): rows.append([glyph(s), l.ability(s).name])
	rows.append([glyph("interact"), "Dorthin gehen"]); rows.append([glyph("dodge"), "Letzten Befehl löschen"]); rows.append([glyph("tactical"), "Weiter"])
	for i in rows.size():
		_text(r.position + Vector2(16, 62 + i * 30), rows[i][0], 18, TEAL); _text(r.position + Vector2(92, 62 + i * 30), rows[i][1], 19, BONE)
