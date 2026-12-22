class_name Hud
extends Control
## Gesamte Kampfoberflaeche in einer Zeichenflaeche: Gruppe, Faehigkeiten, Ziel, Pause, Schadenszahlen.
const GOLD := Color(0.93, 0.74, 0.42)
const BONE := Color(0.90, 0.89, 0.82)
const INK := Color(0.03, 0.055, 0.065, 0.86)
const TEAL := Color(0.36, 0.78, 0.74)
const RED := Color(0.78, 0.24, 0.18)
const PAD := {"attack": "X", "core": "Y", "skill1": "R1", "skill2": "R2", "dodge": "B", "tactical": "L1", "interact": "A", "target_next": "L2", "formation": "◀", "menu": "☰"}
const KEYS := {"attack": "LMT", "core": "RMT", "skill1": "1", "skill2": "2", "dodge": "Umsch", "tactical": "Leer", "interact": "F", "target_next": "Tab", "formation": "G", "menu": "Esc"}
var party: Party
var _nums: Array[Dictionary] = []
var _msgs: Array[Dictionary] = []
var _font: Font
var _shown := {}
var show_stats := false
var banner := ""
var fade := 0.0
var _sel := 0
var _axis_ready := true
const MENU := ["Weiter", "Bildrate", "Neu beginnen", "Beenden"]
var hint := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	Game.damage_shown.connect(func(p: Vector3, n: int, k: String) -> void:
		# Gleiche Texthinweise dicht beieinander nur einmal zeigen.
		if n == 0 and _nums.any(func(q: Dictionary) -> bool: return q.k == k and q.t < 0.6 and (q.p as Vector3).distance_to(p) < 4.0): return
		_nums.append({"p": p + Vector3(randf_range(-0.3, 0.3), 0, 0), "n": n, "k": k, "t": 0.0}))
	Game.message.connect(func(t: String, c: Color) -> void: _msgs.append({"t": t, "c": c, "a": 3.0}))

func glyph(a: String) -> String: return PAD[a] if Game.using_pad else KEYS[a]

func _process(delta: float) -> void:
	var d := delta if not get_tree().paused else 0.0
	for n in _nums: n.t += d
	_nums = _nums.filter(func(n: Dictionary) -> bool: return n.t < 0.95)
	for m in _msgs: m.a -= delta
	_msgs = _msgs.filter(func(m: Dictionary) -> bool: return m.a > 0.0)
	_menu_input()
	if Input.is_action_just_pressed("stats"): show_stats = not show_stats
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
	_paint()
	if fade > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.016, 0.02, fade))

func _paint() -> void:
	var sz := size
	if Game.tactical: _tactics(sz)
	_enemies(); _numbers(); _portraits(sz); _skills(sz); _messages(sz)
	if show_stats:
		_text(Vector2(sz.x - 330, 34), "%d Bilder/s   %.1f ms   %d Zeichenaufrufe" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)], 16, BONE)
	if Game.menu_open: _menu(sz); return
	if banner != "":
		draw_rect(Rect2(0, sz.y * 0.36, sz.x, 130), Color(0.02, 0.04, 0.05, 0.82))
		draw_rect(Rect2(0, sz.y * 0.36, sz.x, 2), GOLD); draw_rect(Rect2(0, sz.y * 0.36 + 128, sz.x, 2), GOLD)
		_text(Vector2(0, sz.y * 0.36 + 60), banner, 40, GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_text(Vector2(0, sz.y * 0.36 + 100), hint, 22, BONE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)

func _menu_input() -> void:
	if Input.is_action_just_pressed("menu"): Game.menu_open = not Game.menu_open; _sel = 0; Sfx.ui("pause"); return
	if not Game.menu_open: return
	var v := Input.get_axis("move_up", "move_down") + float(Input.is_action_just_pressed("member3")) - float(Input.is_action_just_pressed("member1"))
	if absf(v) < 0.3: _axis_ready = true
	elif _axis_ready: _axis_ready = false; _sel = wrapi(_sel + (1 if v > 0.0 else -1), 0, MENU.size()); Sfx.ui("wahl")
	if not Game.using_pad:
		var m := get_viewport().get_mouse_position()
		for i in MENU.size(): if _menu_rect(i).has_point(m): _sel = i
	if Input.is_action_just_pressed("dodge") and Game.using_pad: Game.menu_open = false; return
	if not (Input.is_action_just_pressed("interact") or (not Game.using_pad and Input.is_action_just_pressed("attack"))): return
	match _sel:
		0: Game.menu_open = false
		1: Engine.max_fps = 0 if Engine.max_fps == 40 else 40; Sfx.ui("befehl")
		2: Game.menu_open = false; Game.tactical = false; get_tree().reload_current_scene()
		3: get_tree().quit()

func _menu_rect(i: int) -> Rect2: return Rect2(size.x * 0.5 - 190, size.y * 0.40 + i * 58, 380, 48)

func _menu(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.01, 0.03, 0.04, 0.78))
	_text(Vector2(0, sz.y * 0.28), "VARN", 64, GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	_text(Vector2(0, sz.y * 0.28 + 34), "Die Lange Ebbe  ·  Qualitätsprobe", 20, BONE, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	for i in MENU.size():
		var r := _menu_rect(i); draw_rect(r, INK); draw_rect(r, GOLD if i == _sel else Color(TEAL, 0.3), false, 2.0)
		var t: String = MENU[i] + ("" if i != 1 else ": 40 (Akku sparen)" if Engine.max_fps == 40 else ": 60")
		_text(r.position + Vector2(0, 33), t, 24, GOLD if i == _sel else BONE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func _portraits(sz: Vector2) -> void:
	var y := sz.y - 30.0 - party.members.size() * 66.0
	for i in party.members.size():
		var m := party.members[i]; var on := i == party.active
		var r := Rect2(24, y + i * 66, 250 if on else 226, 58)
		draw_rect(r, INK); draw_rect(Rect2(r.position, Vector2(5, r.size.y)), GOLD if on else Color(0.3, 0.42, 0.42))
		if on: draw_rect(r, Color(GOLD, 0.55), false, 1.5)
		_text(r.position + Vector2(18, 23), m.d.name, 20, BONE if not m.is_dead() else Color(0.6, 0.35, 0.3))
		var dir: String = ["▲", "▶", "▼"][i] if Game.using_pad else "F%d" % (i + 1)
		_text(r.position + Vector2(r.size.x - 42, 22), dir, 16, Color(BONE, 0.6))
		var v := m.hp / m.max_hp; _shown[m] = maxf(v, lerpf(_shown.get(m, v), v, 0.06))
		_bar(Rect2(r.position + Vector2(18, 31), Vector2(r.size.x - 34, 10)), v, Color(0.72, 0.24, 0.19) if v > 0.3 else Color(0.95, 0.35, 0.2), _shown[m])
		_bar(Rect2(r.position + Vector2(18, 46), Vector2(r.size.x - 34, 5)), m.power / 100.0, TEAL)
		for q in m.queue.items.size(): draw_circle(r.position + Vector2(r.size.x + 14 + q * 16, 29), 5, GOLD)
		if m.guard > 0.0: draw_rect(r.grow(2), Color(1.0, 0.5, 0.25, 0.7), false, 2.0)

func _skills(sz: Vector2) -> void:
	var l := party.leader(); var x := sz.x * 0.5 - 190.0; var y := sz.y - 98.0
	var i := 0
	for s: String in ["attack", "core", "skill1", "skill2", "dodge"]:
		var r := Rect2(x + i * 78, y, 66, 66); i += 1
		draw_rect(r, INK)
		var a := l.ability(s); var cd := l.cd_left(s); var total := float(a.get("cd", 1.0)); var ok := l.ready_for(s)
		if s == "dodge": ok = l.dodges >= 1.0; cd = 0.0
		var c := (GOLD if s in ["core", "skill2"] else TEAL) if ok else Color(0.35, 0.42, 0.42)
		_icon(r.get_center(), a.get("name", "Rolle"), c)
		if cd > 0.0 and s != "attack":
			draw_rect(Rect2(r.position, Vector2(66, 66.0 * cd / total)), Color(0, 0, 0, 0.62))
			_text(r.position + Vector2(0, 43), "%d" % ceili(cd), 26, BONE, HORIZONTAL_ALIGNMENT_CENTER, 66)
		if s == "dodge": for k in 2: draw_circle(r.position + Vector2(26 + k * 14, 58), 4, TEAL if l.dodges >= k + 1 else Color(0.2, 0.28, 0.28))
		draw_rect(r, Color(c, 0.85), false, 2.0)
		var g := glyph(s); var w := maxf(28.0, _font.get_string_size(g, 0, -1, 16).x + 14)
		draw_rect(Rect2(r.get_center().x - w * 0.5, r.end.y - 6, w, 24), Color(0.08, 0.12, 0.13)); draw_rect(Rect2(r.get_center().x - w * 0.5, r.end.y - 6, w, 24), Color(BONE, 0.5), false, 1.0)
		_text(Vector2(r.get_center().x - w * 0.5, r.end.y + 12), g, 16, BONE, HORIZONTAL_ALIGNMENT_CENTER, w)

## Eigene Zeichen je Faehigkeit aus einfachen Strichen.
func _icon(c: Vector2, n: String, col: Color) -> void:
	match n:
		"Hieb": draw_line(c + Vector2(-16, 14), c + Vector2(15, -17), col, 4); draw_line(c + Vector2(-15, 4), c + Vector2(-5, 14), col, 4)
		"Gezeitenschnitt": draw_arc(c + Vector2(0, 8), 20, PI * 1.05, PI * 1.95, 18, col, 5); draw_arc(c + Vector2(0, 14), 20, PI * 1.15, PI * 1.85, 18, Color(col, 0.5), 3)
		"Brandungsstoß", "Rammbock":
			for k in 3: draw_polyline([c + Vector2(-16 + k * 11, -13), c + Vector2(-5 + k * 11, 0), c + Vector2(-16 + k * 11, 13)], Color(col, 0.4 + k * 0.3), 4)
		"Glockenschlag": draw_arc(c + Vector2(0, 2), 13, PI, TAU, 16, col, 4); draw_line(c + Vector2(-18, 11), c + Vector2(18, 11), col, 4); draw_line(c + Vector2(-13, 2), c + Vector2(-16, 11), col, 4); draw_line(c + Vector2(13, 2), c + Vector2(16, 11), col, 4); draw_circle(c + Vector2(0, 17), 4, col)
		"Axthieb": draw_line(c + Vector2(-10, 18), c + Vector2(8, -16), col, 4); draw_arc(c + Vector2(4, -8), 12, -PI * 0.5, PI * 0.35, 10, col, 6)
		"Schildstoß": draw_arc(c, 17, 0, TAU, 24, col, 4); draw_circle(c, 5, col)
		"Zu mir!": draw_arc(c, 19, 0, TAU, 24, Color(col, 0.5), 2); draw_line(c + Vector2(0, -12), c + Vector2(0, 5), col, 5); draw_circle(c + Vector2(0, 13), 3.5, col)
		"Harpune", "Widerhaken":
			draw_line(c + Vector2(-17, 17), c + Vector2(15, -15), col, 4); draw_polyline([c + Vector2(3, -17), c + Vector2(17, -17), c + Vector2(17, -3)], col, 4)
			if n == "Widerhaken": draw_polyline([c + Vector2(-7, -7), c + Vector2(7, -7), c + Vector2(7, 7)], Color(col, 0.6), 3)
		"Fangnetz":
			for k in 4: draw_line(c + Vector2(-16 + k * 11, -16), c + Vector2(-16 + k * 11, 16), col, 2); draw_line(c + Vector2(-16, -16 + k * 11), c + Vector2(16, -16 + k * 11), col, 2)
		"Sogfalle": for k in 3: draw_arc(c, 6 + k * 6, k * 2.1, k * 2.1 + PI * 1.3, 16, Color(col, 1.0 - k * 0.22), 3)
		_: draw_arc(c + Vector2(0, -4), 13, -PI * 0.8, PI * 0.55, 18, col, 4); draw_polyline([c + Vector2(-2, 3), c + Vector2(4, 10), c + Vector2(11, 3)], col, 4)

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
		if e == foc: draw_polyline([p + Vector2(-9, -20), p + Vector2(0, -9), p + Vector2(9, -20)], GOLD, 4)

func _numbers() -> void:
	for n in _nums:
		if party.cam.is_position_behind(n.p): continue
		var t: float = n.t; var p := party.cam.unproject_position(n.p) + Vector2(0, -46.0 * (1.0 - pow(1.0 - t, 3.0)))
		var a := clampf((0.95 - t) * 3.0, 0, 1); var s := 24; var c := BONE; var txt := str(n.n)
		match n.k:
			"krit": s = 36; c = GOLD
			"kombo": s = 40; c = Color(0.5, 1.0, 0.85)
			"gruppe": s = 20; c = Color(0.95, 0.42, 0.32)
			"gebrochen": s = 24; c = GOLD; txt = "Haltung gebrochen"
			"ausgewichen": s = 20; c = TEAL; txt = "Ausgewichen"
		if n.n == 0 and not n.k in ["gebrochen", "ausgewichen"]: continue
		s = int(s * (1.0 + maxf(0.0, 0.12 - t) * 4.0))
		_text(p - Vector2(120, 0), txt, s, Color(c, a), HORIZONTAL_ALIGNMENT_CENTER, 240)

func _messages(sz: Vector2) -> void:
	var y := 130.0
	for m in _msgs: _text(Vector2(0, y), m.t, 24, Color(m.c, minf(m.a, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, sz.x); y += 32

func _tactics(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.07, 0.09, 0.30))
	for e in 3: draw_rect(Rect2(Vector2.ZERO, sz).grow(-e * 2.0), Color(TEAL, 0.5 - e * 0.15), false, 2.0)
	_text(Vector2(0, 100), "Taktische Pause", 30, TEAL, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	for m in party.members:
		var from := party.cam.unproject_position(m.global_position + Vector3.UP * 0.1)
		var c := GOLD if m == party.leader() else Color(TEAL, 0.75)
		for i in m.queue.items.size():
			var q := m.queue.items[i]
			if q.has("target") and not is_instance_valid(q.target): continue
			var to := party.cam.unproject_position((q.target.global_position if q.has("target") else q.point) + Vector3.UP * 0.1)
			draw_dashed_line(from, to, c, 2.5, 9.0); draw_circle(to, 13, INK); draw_arc(to, 13, 0, TAU, 20, c, 2.5)
			_text(to + Vector2(-13, 6), str(i + 1), 16, BONE, HORIZONTAL_ALIGNMENT_CENTER, 26)
			_text(to + Vector2(18, 6), "Gehen" if q.kind == "move" else m.ability(q.slot).name, 16, c)
			from = to
	var cp := party.cam.unproject_position(party.cursor + Vector3.UP * 0.05)
	draw_arc(cp, 17, 0, TAU, 24, GOLD if party.hover else BONE, 3)
	for k in 4: draw_line(cp + Vector2.from_angle(k * PI * 0.5) * 20, cp + Vector2.from_angle(k * PI * 0.5) * 29, GOLD if party.hover else BONE, 3)
	if party.hover: _text(cp + Vector2(34, -8), "%s  %d/%d" % [party.hover.d.name, party.hover.hp, party.hover.max_hp], 20, BONE)
	var l := party.leader(); var r := Rect2(sz.x - 372, sz.y - 322, 348, 292); draw_rect(r, INK); draw_rect(r, Color(TEAL, 0.5), false, 1.5)
	_text(r.position + Vector2(16, 30), "Befehle für " + str(l.d.name), 22, GOLD)
	var rows := []
	for s: String in ["attack", "core", "skill1", "skill2"]: rows.append([glyph(s), l.ability(s).name])
	rows.append([glyph("interact"), "Dorthin gehen"]); rows.append([glyph("dodge"), "Letzten Befehl löschen"]); rows.append([glyph("tactical"), "Weiter"])
	for i in rows.size():
		_text(r.position + Vector2(16, 66 + i * 32), rows[i][0], 18, TEAL); _text(r.position + Vector2(92, 66 + i * 32), rows[i][1], 19, BONE)
