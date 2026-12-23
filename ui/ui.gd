class_name Ui
extends Control
## Gemeinsame Grundlage aller Fenster: Zeichnen, Beschriftung der Tasten, Auswahl mit Stick, Kreuz und Maus.
const GOLD := Color(0.93, 0.74, 0.42)
const BONE := Color(0.90, 0.89, 0.82)
const MATT := Color(0.62, 0.68, 0.66)
const INK := Color(0.03, 0.055, 0.065, 0.92)
const TEAL := Color(0.36, 0.78, 0.74)
const RED := Color(0.86, 0.36, 0.28)
const PAD := {"attack": "X", "core": "Y", "skill1": "R1", "skill2": "R2", "skill3": "L2", "ult": "L3+R3", "dodge": "B", "tactical": "L1", "interact": "A", "target_next": "R3", "formation": "◀", "trank": "▶", "menu": "☰", "gruppe": "⧉", "tab_l": "L1", "tab_r": "R1", "fig_l": "L2", "fig_r": "R2", "m_x": "X", "m_y": "Y"}
const KEYS := {"attack": "LMT", "core": "RMT", "skill1": "1", "skill2": "2", "skill3": "3", "ult": "4", "dodge": "Umsch", "tactical": "Leer", "interact": "F", "target_next": "Tab", "formation": "G", "trank": "Q", "menu": "Esc", "gruppe": "C", "tab_l": "Q", "tab_r": "E", "fig_l": "Bild↑", "fig_r": "Bild↓", "m_x": "X", "m_y": "V"}
var fokus := ""
var hots: Array[Dictionary] = []
var _bereit := 0.0
var _maus := Vector2.ZERO
var schrift: Font

func _init() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; schrift = get_theme_default_font()

static func taste(a: String) -> String:
	if not Game.eigene.has(a) or Game.eigene[a][1 if Game.using_pad else 0] == null: return PAD[a] if Game.using_pad else KEYS[a]
	return code_name(Game.belegt(a, Game.using_pad), Game.using_pad)
const PAD_NAME := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "⧉", 5: "Steam", 6: "☰", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: "▲", 12: "▼", 13: "◀", 14: "▶", 16: "L4", 17: "R4", 18: "L5", 19: "R5", "LT": "L2", "RT": "R2"}
const TASTEN_NAME := {KEY_SHIFT: "Umsch", KEY_SPACE: "Leer", KEY_TAB: "Tab", KEY_ESCAPE: "Esc", KEY_CTRL: "Strg", KEY_ALT: "Alt", KEY_ENTER: "Eingabe", KEY_BACKSPACE: "Rück", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", "M1": "LMT", "M2": "RMT", "M3": "Maus 3", "M4": "Maus 4", "M5": "Maus 5"}
static func code_name(c: Variant, pad: bool) -> String:
	if c == null: return "–"
	if pad: return PAD_NAME.get(c, "Knopf %s" % c)
	if TASTEN_NAME.has(c): return TASTEN_NAME[c]
	var k := DisplayServer.keyboard_get_keycode_from_physical(int(c) as Key) if DisplayServer.get_name() != "headless" else int(c); return OS.get_keycode_string(k if k != 0 else int(c) as Key)

func text(p: Vector2, s: String, gr: int, c := BONE, mitte := 0.0) -> void:
	draw_string(schrift, p, s, HORIZONTAL_ALIGNMENT_CENTER if mitte > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, mitte if mitte > 0.0 else -1.0, gr, c)
func kurz(p: Vector2, s: String, gr: int, c: Color, w: float) -> void:
	if schrift.get_string_size(s, 0, -1, gr).x > w:
		while s.length() > 1 and schrift.get_string_size(s + "…", 0, -1, gr).x > w: s = s.left(-1)
		s += "…"
	draw_string(schrift, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, gr, c)
## Absatz mit Umbruch, gibt die Hoehe zurueck
func absatz(p: Vector2, s: String, gr: int, c: Color, w: float) -> float:
	draw_multiline_string(schrift, p + Vector2(0, gr), s, HORIZONTAL_ALIGNMENT_LEFT, w, gr, -1, c)
	return schrift.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, gr).y + 5.0
func kasten(r: Rect2, rand := Color(TEAL, 0.3), dick := 1.5) -> void: draw_rect(r, INK); draw_rect(r, rand, false, dick)
func balken(r: Rect2, v: float, c: Color) -> void: draw_rect(r, Color(0.09, 0.13, 0.14)); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), c)
## Tastenhinweise als Zeile
func hinweise(p: Vector2, liste: Array) -> void:
	for q: Array in liste:
		var t := taste(q[0]) if PAD.has(q[0]) else str(q[0]); var w := maxf(28.0, schrift.get_string_size(t, 0, -1, 17).x + 14)
		draw_rect(Rect2(p + Vector2(0, -19), Vector2(w, 26)), Color(0.10, 0.15, 0.16)); draw_rect(Rect2(p + Vector2(0, -19), Vector2(w, 26)), Color(BONE, 0.45), false, 1.0)
		text(p, t, 17, BONE, w); text(p + Vector2(w + 8, 0), q[1], 18, MATT); p.x += w + 8 + schrift.get_string_size(q[1], 0, -1, 18).x + 26

## Auswaehlbares Feld. Gibt zurueck, ob es gerade gewaehlt ist.
func feld(id: String, r: Rect2, tun := Callable(), x := Callable(), y := Callable()) -> bool:
	hots.append({"id": id, "r": r, "tun": tun, "x": x, "y": y}); return fokus == id

## Lautstaerke: Bestaetigen macht lauter, X leiser, nach 10 folgt wieder 0
func regler(bus: String, name_: String, r: Rect2) -> void:
	var v: int = Game.laut[bus]
	var an := feld("v" + bus, r, func() -> void: Game.stelle_laut(bus, (v + 1) % 11); Sfx.ui("wahl"), func() -> void: Game.stelle_laut(bus, posmod(v - 1, 11)); Sfx.ui("wahl"))
	kasten(r, GOLD if an else Color(TEAL, 0.28), 2.0); text(r.position + Vector2(18, r.size.y * 0.5 + 8), name_, 21, GOLD if an else BONE)
	for i in 10: draw_rect(Rect2(r.position + Vector2(r.size.x - 250 + i * 23, r.size.y * 0.5 - 8), Vector2(17, 16)), (GOLD if an else TEAL) if i < v else Color(MATT, 0.22))

func _gueltig() -> Dictionary:
	for h in hots: if h.id == fokus: return h
	return {}

func bediene(delta: float) -> void:
	_bereit = maxf(_bereit - delta, 0.0)
	if hots.is_empty(): return
	var h := _gueltig()
	if h.is_empty(): fokus = hots[0].id; h = hots[0]
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.45) + Input.get_vector("ui_l", "ui_r", "ui_o", "ui_u")
	if v.length() < 0.4: _bereit = 0.0
	elif _bereit <= 0.0:
		_bereit = 0.17 if _lang else 0.32; _lang = true
		var d := Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y)); var n := nachbar(h, d)
		if n != "": fokus = n; Sfx.ui("wahl")
	if v.length() < 0.4: _lang = false
	var klick := false
	if not Game.using_pad:
		var m := get_local_mouse_position()
		for q in hots:
			if (q.r as Rect2).has_point(m):
				if m.distance_to(_maus) > 0.5: fokus = q.id
				klick = Input.is_action_just_pressed("m_klick")
				if klick: fokus = q.id; h = q
		_maus = m
	h = _gueltig()
	if h.is_empty(): return
	if (klick or Input.is_action_just_pressed("interact")) and h.tun.is_valid(): h.tun.call()
	elif Input.is_action_just_pressed("m_x") and h.x.is_valid(): h.x.call()
	elif Input.is_action_just_pressed("m_y") and h.y.is_valid(): h.y.call()
var _lang := false

func nachbar(h: Dictionary, d: Vector2) -> String:
	var best := ""; var bs := INF; var r: Rect2 = h.r
	for q in hots:
		if q.id == h.id: continue
		var z: Rect2 = q.r; var laengs := 0.0; var quer := 0.0
		if d.x != 0.0:
			laengs = z.position.x - r.end.x if d.x > 0 else r.position.x - z.end.x; quer = maxf(maxf(z.position.y - r.end.y, r.position.y - z.end.y), 0.0) * 4.0 + absf(z.get_center().y - r.get_center().y) * 0.3
		else: laengs = z.position.y - r.end.y if d.y > 0 else r.position.y - z.end.y; quer = maxf(maxf(z.position.x - r.end.x, r.position.x - z.end.x), 0.0) * 4.0 + absf(z.position.x - r.position.x) * 0.3
		if laengs < -4.0: continue
		if laengs + quer < bs: bs = laengs + quer; best = q.id
	return best
