class_name Ui
extends Control
## Gemeinsame Grundlage aller Fenster: Zeichnen, Beschriftung der Tasten, Auswahl mit Stick, Kreuz und Maus.
const GOLD := Color(0.93, 0.74, 0.42)
const STAHL := Color(0.66, 0.78, 0.90)       # Ueberschriften
const BONE := Color(0.90, 0.89, 0.82)
const MATT := Color(0.62, 0.68, 0.66)
const INK := Color(0.03, 0.055, 0.065, 0.92)
const TEAL := Color(0.36, 0.78, 0.74)
const RED := Color(0.86, 0.36, 0.28)
const PAD := {"attack": "X", "core": "Y", "skill1": "R1", "skill2": "R2", "skill3": "L2", "ult": "L3+R3", "dodge": "B", "tactical": "L1", "interact": "A", "target_next": "R3", "formation": "◀", "zoom": "L3", "trank": "▶", "menu": "☰", "gruppe": "⧉", "tab_l": "L1", "tab_r": "R1", "fig_l": "L2", "fig_r": "R2", "m_x": "X", "m_y": "Y"}
const KEYS := {"attack": "LMT", "core": "RMT", "skill1": "1", "skill2": "2", "skill3": "3", "ult": "4", "dodge": "Umsch", "tactical": "Leer", "interact": "F", "target_next": "Tab", "formation": "G", "zoom": "Z", "trank": "Q", "menu": "Esc", "gruppe": "C", "tab_l": "Q", "tab_r": "E", "fig_l": "Bild↑", "fig_r": "Bild↓", "m_x": "X", "m_y": "V"}
var fokus := ""
var hots: Array[Dictionary] = []
var _bereit := 0.0
var _maus := Vector2.ZERO
var schrift: Font

var titelschrift: Font
var kursiv: Font

func _init() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; texture_repeat = TEXTURE_REPEAT_ENABLED
	schrift = Stil.schrift(); titelschrift = Stil.schrift("titel"); kursiv = Stil.schrift("kursiv"); _mauszeiger()
static var _zeiger := ""
func _mauszeiger() -> void:
	var n := "zeiger_gross" if get_window().size.y > 1250 else "zeiger"
	if n == _zeiger or DisplayServer.get_name() == "headless": return
	_zeiger = n; Input.set_custom_mouse_cursor(Stil.bild(n), Input.CURSOR_ARROW, Vector2(4, 3) if n == "zeiger_gross" else Vector2(2, 1))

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

func breite(s: String, gr: int, f: Font = null) -> float: return (f if f else schrift).get_string_size(s, 0, -1, Stil.px(gr)).x
func text(p: Vector2, s: String, gr: int, c := BONE, mitte := 0.0, f: Font = null) -> void:
	draw_string(f if f else schrift, p, s, HORIZONTAL_ALIGNMENT_CENTER if mitte > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, mitte if mitte > 0.0 else -1.0, Stil.px(gr), c)
## Rechtsbuendig, p ist das rechte Ende
func rechts(p: Vector2, s: String, gr: int, c := BONE, f: Font = null) -> void: text(p - Vector2(breite(s, gr, f), 0), s, gr, c, 0.0, f)
## Ueberschrift in Versalschrift mit dunkler Kante
func titel_(p: Vector2, s: String, gr: int, c := STAHL, mitte := 0.0) -> void:
	var a := HORIZONTAL_ALIGNMENT_CENTER if mitte > 0.0 else HORIZONTAL_ALIGNMENT_LEFT; var w := mitte if mitte > 0.0 else -1.0
	draw_string_outline(titelschrift, p + Vector2(0, 1.5), s, a, w, gr, maxi(gr / 7, 3), Color(0.01, 0.015, 0.02, 0.85 * c.a)); draw_string(titelschrift, p, s, a, w, gr, c)
func kurz(p: Vector2, s: String, gr: int, c: Color, w: float) -> void:
	if breite(s, gr) > w:
		while s.length() > 1 and breite(s + "…", gr) > w: s = s.left(-1)
		s = s.strip_edges() + "…"
	text(p, s, gr, c)
## Absatz mit Umbruch, gibt die Hoehe zurueck
func absatz(p: Vector2, s: String, gr: int, c: Color, w: float, f: Font = null) -> float:
	var g := Stil.px(gr); var t := f if f else schrift; s = umbruch(s, g, w, t)
	draw_multiline_string(t, p + Vector2(0, g * 0.92), s, HORIZONTAL_ALIGNMENT_LEFT, -1, g, -1, c); return t.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, g).y + 3.0
func absatzhoehe(s: String, gr: int, w: float, f: Font = null) -> float:
	var g := Stil.px(gr); var t := f if f else schrift; return t.get_multiline_string_size(umbruch(s, g, w, t), HORIZONTAL_ALIGNMENT_LEFT, -1, g).y + 3.0
## Zeilen selbst umbrechen: Zahl und Einheit bleiben zusammen, keine Leerzeichen am Zeilenende. Godot trennt auch an geschuetzten Leerzeichen.
static var _einheit := RegEx.create_from_string("(\\d) (s|%|m|I+V?|V)(?![a-zäöüß])")
static var _umbruch := {}
static func umbruch(s: String, g: int, w: float, t: Font) -> String:
	var k := [s, g, w, t.get_instance_id()].hash(); if _umbruch.has(k): return _umbruch[k]
	if _umbruch.size() > 3000: _umbruch.clear()
	var o := PackedStringArray()
	for abs: String in _einheit.sub(s, "$1\u00a0$2", true).replace("Stufe ", "Stufe\u00a0").split("\n"):
		var z := ""
		for wort: String in abs.split(" "):
			var neu := wort if z == "" else z + " " + wort
			if z != "" and t.get_string_size(neu, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x > w: o.append(z); z = wort
			else: z = neu
		o.append(z)
	_umbruch[k] = "\n".join(o); return _umbruch[k]

# --- Baukasten ---
func symbol(n: String, c: Vector2, gr: float, f := Color.WHITE) -> void: Stil.symbol(self, n, c, gr, f)
## Breite Bildschirme: Der Inhalt rueckt nach innen, in den Rand kommen Saeulen aus Wurzelwerk. Bei 1280 Breite bleibt alles beim Alten
var saum := 0.0
func _spalte() -> void:
	var v := get_viewport_rect().size; saum = clampf((v.x - 1290.0) * 0.5, 0.0, 80.0); if saum < 24.0: saum = 0.0
	position = Vector2(saum, 0); size = Vector2(v.x - saum * 2.0, v.y)
## Hintergrund eines ganzen Fensters
func grund(dunkel := 0.0) -> void:
	Stil.flaeche(self, "schiefer", Rect2(Vector2.ZERO, size)); if dunkel > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, dunkel))
	if saum > 0.0: for x: float in [-saum, size.x]: draw_texture_rect_region(Stil.bild("saeule"), Rect2(x, 0, saum, size.y), Rect2(0, 0, 160, size.y * 160.0 / saum))
	for q: Array in [[Rect2(0, 0, size.x, 150), true], [Rect2(0, size.y - 150, size.x, 150), false]]:
		var r: Rect2 = q[0]; var a := Color(0, 0, 0, 0.55); var b := Color(0, 0, 0, 0); var o := a if q[1] else b; var u := b if q[1] else a
		draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([o, o, u, u]))
## Grosse Tafel mit Tau, Bronze und Windrosen
func tafel(r: Rect2, stoff := "dunkel") -> void: Stil.flaeche(self, stoff, r.grow(-7)); Stil.neun(self, "tafel", r, 34.0, Color.WHITE, false, 0.5, true)
func tafelrand(r: Rect2) -> void: Stil.neun(self, "tafel", r.grow(5), 34.0, Color.WHITE, false, 0.5, true)
## Rahmen aus Wurzelwerk um den ganzen Bildschirm
func bildrahmen(a := 1.0) -> void: Stil.neun(self, "tafel", Rect2(Vector2.ZERO, size), 34.0, Color(1, 1, 1, a), false, 0.5, true)
## Waagerechte Ranke ueber die ganze Fensterbreite, y = Mitte
func ranke(y: float) -> void:
	draw_texture_rect_region(Stil.bild("ranke"), Rect2(0, y - 7, size.x, 14), Rect2(0, 0, size.x * 40.0 / 14.0, 40))
	if saum > 0.0: for x: float in [0.0, size.x]: juwel(Vector2(x, y), 34.0)
func juwel(c: Vector2, gr: float, n := "feuer") -> void: draw_texture_rect(Stil.bild("juwel_" + n), Rect2(c - Vector2(gr, gr) * 0.5, Vector2(gr, gr)), false)
## Kleine Tafel: dunkle Mulde im geschnitzten Rahmen
func kasten(r: Rect2, rand_ := Color(TEAL, 0.3), _dick := 1.5) -> void:
	Stil.flaeche(self, "dunkel", r.grow(-2)); Stil.leiste(self, r, Color(1.08, 1.02, 0.92) if rand_ == GOLD else Color(0.84, 0.84, 0.84))
## Seite aus hellem Pergament fuer lange Texte, liegt auf dunklem Leder im Wurzelrahmen
func seite(r: Rect2) -> void:
	if Stil._da("seite"): 
		kasten(r, GOLD); var t := Stil.bild("seite"); var q := r.grow(-9)
		if q.size.x > q.size.y: draw_set_transform_matrix(Transform2D(Vector2(0, 1), Vector2(1, 0), q.position)); draw_texture_rect(t, Rect2(Vector2.ZERO, Vector2(q.size.y, q.size.x)), false); draw_set_transform(Vector2.ZERO)   # breite Seite: Bild liegt quer
		else: draw_texture_rect(t, q, false)
		return
	Stil.flaeche(self, "pergament", r.grow(-22)); Stil.neun(self, "buchrand", r, 40.0)
const TINTE := Color(0.17, 0.11, 0.07)
const TINTE_MATT := Color(0.38, 0.28, 0.19)
const TINTE_ROT := Color(0.48, 0.13, 0.08)
func schein(r: Rect2, c := Color(1.0, 0.76, 0.36), st := 1.0) -> void: Stil.neun(self, "schein", r.grow(12.5), 24.0, Color(c, st * (0.72 + 0.20 * sin(Time.get_ticks_msec() * 0.005))), false)
## Listenzeile aus Leder
func reihe(r: Rect2, an: bool, wahl := false) -> void:
	if an: schein(r)
	Stil.drei(self, "reihe_an" if an else ("reihe_wahl" if wahl else "reihe"), r, 146.0)
func stein(r: Rect2, an: bool) -> void:
	if an: schein(r.grow(-2))
	Stil.drei(self, "knopf_an" if an else "knopf", r, 148.0)
## Knopf mit Aufschrift. Gibt zurueck, ob er gewaehlt ist
func knopf(id: String, r: Rect2, s: String, tun: Callable, x := Callable(), y := Callable(), gr := 20, c := BONE) -> bool:
	var an := feld(id, r, tun, x, y); stein(r, an); while gr > 14 and breite(s, gr) > r.size.x - r.size.y * 1.1: gr -= 1
	text(r.position + Vector2(0, r.size.y * 0.5 + Stil.px(gr) * 0.31), s, gr, Color(1.0, 0.90, 0.66) if an else c, r.size.x); return an
## Gerahmter Balken, r ist die Fuellung ohne Rahmen
func balken(r: Rect2, v: float, c: Color, geist := -1.0) -> void:
	draw_rect(r, Color(0.02, 0.016, 0.014, 0.9)); var t := Stil.bild("fuellung")
	if geist > v: draw_texture_rect(t, Rect2(r.position, Vector2(r.size.x * minf(geist, 1.0), r.size.y)), false, Color(1.0, 0.92, 0.72, 0.75))
	if v > 0.0: draw_texture_rect(t, Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), false, Color(c.r * 1.45, c.g * 1.45, c.b * 1.45, c.a))
	Stil.drei(self, "balken", r.grow(r.size.y * 0.78), 34.0)
func trenner(p: Vector2, w: float, a := 0.9) -> void:    # Edelstein in der Mitte bleibt, die Arme dehnen sich
	var t := Stil.bild("trenner"); var g := t.get_size(); var h := 24.0; var m := 176.0; var b := m * h / g.y; var s := (g.x - m) * 0.5; var l := (w - b) * 0.5
	for q: Array in [[0.0, l, 0.0, s], [l, b, s, m], [l + b, l, s + m, s]]: draw_texture_rect_region(t, Rect2(p.x + q[0], p.y - h * 0.5, q[1], h), Rect2(q[2], 0, q[3], g.y), Color(1, 1, 1, a))
## Vertiefter Platz, rar -1 = ohne Seltenheit
func platz(r: Rect2, rar := -1, an := false, f := Color.WHITE) -> void:
	if an: schein(r)
	Stil.neun(self, "platz" if rar < 0 else "platz_%d" % rar, r, 17.0, f)
func ding(r: Rect2, it: Dictionary, an := false, matt := false) -> void:
	platz(r, int(it.rar), an, Color(0.66, 0.66, 0.66) if matt else Color.WHITE); var k := r.grow(-r.size.x * 0.10); draw_texture_rect(Stil.bild(Stil.ding(it)), k, false, Color(0.62, 0.62, 0.66, 0.85) if matt else Color.WHITE)
## Portraet im Rahmen. schaden faerbt es von oben rot
func portraet(r: Rect2, wer: String, an := false, schaden := 0.0, tot := false) -> void:
	if an: schein(r)
	Stil.gesicht(self, wer, r.grow(-1.5), 0.94 if r.size.x < 130 else 0.98, Color(0.34, 0.34, 0.38) if tot else Color.WHITE)
	if schaden > 0.0 and not tot: draw_rect(Rect2(r.position + Vector2(1.5, 1.5), Vector2(r.size.x - 3.0, (r.size.y - 3.0) * minf(schaden, 1.0))), Color(0.62, 0.04, 0.02, 0.50))
	if r.size.x < 130: Stil.neun(self, "rahmen_klein", r.grow(2.5), 13.0, Color(1.30, 1.14, 0.84) if an else Color(0.92, 0.92, 0.92))
	else: Stil.neun(self, "rahmen_gross", r.grow(11.0), 24.0, Color.WHITE, false, 0.5, true)
## Gezeichnete Taste, gibt ihre Breite zurueck. p = linke obere Ecke, h = Hoehe
const PADFARBE := {"A": Color(0.50, 0.86, 0.44), "B": Color(0.95, 0.42, 0.34), "X": Color(0.42, 0.68, 1.0), "Y": Color(0.98, 0.82, 0.34)}
func taste_(p: Vector2, t: String, h := 27.0) -> float:
	var gr := int(h * 0.60); var kreuz := t in ["◀", "▶", "▲", "▼"] or t == "▲▼"
	if Game.using_pad and (PADFARBE.has(t) or kreuz):
		draw_texture_rect(Stil.bild("kreuz" if kreuz else "knauf"), Rect2(p, Vector2(h, h)).grow(h * 0.08 if kreuz else 0.0), false, Color(1.15, 1.15, 1.15) if kreuz else Color.WHITE)
		if kreuz:
			for z: String in t: var v: Vector2 = {"◀": Vector2.LEFT, "▶": Vector2.RIGHT, "▲": Vector2.UP, "▼": Vector2.DOWN}[z]; var m := p + Vector2(h, h) * 0.5 + v * h * 0.29; var q := v.orthogonal() * h * 0.13; draw_colored_polygon(PackedVector2Array([m + v * h * 0.12, m + q - v * h * 0.05, m - q - v * h * 0.05]), GOLD)
		else: draw_string(Stil.schrift("fett"), p + Vector2(0, h * 0.70), t, HORIZONTAL_ALIGNMENT_CENTER, h, gr, PADFARBE[t])
		return h
	if t in ["☰", "⧉"]:   # Menue- und Ansichtstaste gezeichnet, nicht jede Schrift kennt die Zeichen
		Stil.neun(self, "taste", Rect2(p, Vector2(h, h)), 9.0); var m := p + Vector2(h, h) * 0.5; var e := h * 0.18
		if t == "☰": for i in 3: draw_line(m + Vector2(-e, (i - 1) * e * 0.8), m + Vector2(e, (i - 1) * e * 0.8), BONE, h * 0.07, true)
		else: draw_rect(Rect2(m - Vector2(e, e) * 1.1, Vector2(e, e) * 1.5), BONE, false, h * 0.06); draw_rect(Rect2(m - Vector2(e, e) * 0.4, Vector2(e, e) * 1.5), BONE, false, h * 0.06)
		return h
	var f := Stil.schrift("fett"); var w := maxf(h, f.get_string_size(t, 0, -1, gr).x + h * 0.55); Stil.neun(self, "taste", Rect2(p, Vector2(w, h)), 9.0); draw_string(f, p + Vector2(0, h * 0.68), t, HORIZONTAL_ALIGNMENT_CENTER, w, gr, BONE); return w
## Tastenhinweise als Zeile
func hinweise(p: Vector2, liste: Array) -> void:
	for q: Array in liste: var w := taste_(p + Vector2(0, -20), taste(q[0]) if PAD.has(q[0]) else str(q[0])); text(p + Vector2(w + 8, 0), q[1], 18, Color(0.78, 0.78, 0.70)); p.x += w + 8 + breite(q[1], 18) + 24

## Auswaehlbares Feld. Gibt zurueck, ob es gerade gewaehlt ist.
func feld(id: String, r: Rect2, tun := Callable(), x := Callable(), y := Callable()) -> bool:
	hots.append({"id": id, "r": r, "tun": tun, "x": x, "y": y}); return fokus == id

## Lautstaerke: Bestaetigen macht lauter, X leiser, nach 10 folgt wieder 0
func regler(bus: String, name_: String, r: Rect2) -> void:
	var v: int = Game.laut[bus]
	var an := feld("v" + bus, r, func() -> void: Game.stelle_laut(bus, (v + 1) % 11); Sfx.ui("wahl"), func() -> void: Game.stelle_laut(bus, posmod(v - 1, 11)); Sfx.ui("wahl"))
	stein(r, an); text(r.position + Vector2(42, r.size.y * 0.5 + 7), name_, 20, Color(1.0, 0.90, 0.66) if an else BONE)
	for i in 10: var q := Rect2(r.position + Vector2(r.size.x - 266 + i * 22.5, r.size.y * 0.5 - 8), Vector2(18, 16)); draw_texture_rect(Stil.bild("fuellung"), q, false, (Color(1.35, 1.02, 0.55) if an else Color(0.55, 1.12, 1.05)) if i < v else Color(0.22, 0.25, 0.26, 0.8))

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

# --- Werte ---
## Was ein Wert bewirkt: je Punkt und an den Schwellen 1, 5 und 8. Was gerade gilt, leuchtet
func wertkarte(r: Rect2, k: String, v: int) -> void:
	var d: Dictionary = Werte.D[k]; var x := r.position.x + 22; var w := r.size.x - 44; var y := r.position.y + 18; kasten(r); symbol(k, Vector2(x + 26, y + 24), 54); titel_(Vector2(x + 62, y + 33), d.name, 24); rechts(Vector2(x + w, y + 34), str(v), 28, TEAL, Stil.schrift("fett")); y += 62
	y += absatz(Vector2(x, y), d.kurz, 19, BONE, w) + 6; text(Vector2(x, y + 16), "Jeder Punkt über 1", 16, GOLD); y += 24; y += absatz(Vector2(x, y), d.je_text, 18, BONE, w) + 10
	for s: int in Werte.SCHWELLEN:
		var q: Array = d.stufen[s]; var an := Werte.gilt(s, v); var c := (WERTFARBE.buerde if s == 1 else TEAL) if an else Color(MATT, 0.75)
		trenner(Vector2(x, y + 4), w, 0.5); y += 14; text(Vector2(x, y + 17), q[0], 19, c, 0.0, Stil.schrift("fett")); rechts(Vector2(x + w, y + 17), "nur bei 1" if s == 1 else "ab %d" % s, 16, c); y += 24; y += absatz(Vector2(x, y), q[1], 17, BONE if an else MATT, w) + 6
	if r.end.y - y > 40.0: absatz(Vector2(x, y + 6), "Werte öffnen auch Antworten in Gesprächen.", 16, MATT, w, kursiv)

# --- Gegenstaende ---
const WERTFARBE := {"spanne": GOLD, "eigen": MATT, "buerde": Color(0.95, 0.45, 0.36), "wirkung": TEAL}
## Karte eines Gegenstands. mal = falsch misst nur. Gibt die noetige Hoehe zurueck
func dingkarte(r: Rect2, it: Dictionary, kopf: String, mal := true) -> float:
	var x := r.position.x + 18; var w := r.size.x - 36; var y := r.position.y + 14; var f: Color = Items.RAR_FARBE[int(it.rar)]
	var ab := func(p: Vector2, s: String, gr: int, c: Color, b: float, sch: Font) -> float: return absatz(p, s, gr, c, b, sch) if mal else absatzhoehe(s, gr, b, sch)
	if mal:
		kasten(r, GOLD if int(it.rar) == 3 else Color(TEAL, 0.3)); var q := r.grow(-5); var o := Color(f, 0.20); var u := Color(f, 0.0); draw_polygon(PackedVector2Array([q.position, q.position + Vector2(q.size.x, 0), q.position + Vector2(q.size.x, 126), q.position + Vector2(0, 126)]), PackedColorArray([o, o, u, u]))
		text(Vector2(x, y + 13), kopf, 16, MATT, 0.0, kursiv); ding(Rect2(x, y + 24, 60, 60), it)
	y += 24; var ng := 19; while ng > 15 and Array(str(it.name).split(" ")).any(func(q: String) -> bool: return breite(q, ng, Stil.schrift("engfett")) > w - 72): ng -= 1
	var h1: float = ab.call(Vector2(x + 72, y - 3), it.name, ng, f, w - 72, Stil.schrift("engfett")) - 3.0; h1 += ab.call(Vector2(x + 72, y + h1 - 2), Items.artname(it), 15, MATT, w - 72, Stil.schrift("eng")); y += maxf(h1, 60.0) + 12
	var strich := false; var eng := Stil.schrift("eng")
	for z: Dictionary in Items.zeilen(it):
		var c: Color = WERTFARBE.get(z.art, BONE); var sp: String = z.spanne; var sb := breite(sp, 15) + 10.0 if sp != "" else 0.0
		if z.art == "spanne":
			if mal: text(Vector2(x, y + 20), z.text, 22, c, 0.0, Stil.schrift("fett")); if sp != "": rechts(Vector2(x + w, y + 20), sp, 15, Color(MATT, 0.8))
			y += 29; continue
		if z.art == "eigen": y += ab.call(Vector2(x, y), z.text, 17, c, w, eng); continue
		if not strich:
			strich = true; if mal: trenner(Vector2(x, y + 9), w)
			y += 20
		if z.art != "wirkung" and sb > 0.0 and absatzhoehe(z.text, 17, w - 26 - sb, eng) > 55.0:   # langer Text bekommt die volle Breite, die Spanne haengt hinten dran
			if mal: text(Vector2(x, y + 17), Items.ROEMISCH[z.stufe], 14, Color(f, 0.75))
			y += ab.call(Vector2(x + 26, y), "%s (%s)" % [z.text, sp], 17, c, w - 26, eng)
		elif z.art != "wirkung":
			if mal: text(Vector2(x, y + 17), Items.ROEMISCH[z.stufe], 14, Color(f, 0.75)); if sp != "": rechts(Vector2(x + w, y + 17), sp, 15, Color(MATT, 0.8))
			y += ab.call(Vector2(x + 26, y), z.text, 17, c, w - 26 - sb, eng)
		else: y += ab.call(Vector2(x, y), z.text, 17, c, w, eng)
	if Items.spruch(it) != "": y += 5; y += ab.call(Vector2(x, y), "„" + Items.spruch(it) + "“", 16, Color(GOLD, 0.8), w, kursiv)
	return y - r.position.y + 12
## Roemische Stufe in der Ecke eines Gegenstands
func stufenzeichen(r: Rect2, it: Dictionary) -> void:
	var z: String = Items.ROEMISCH[int(it.tier)]; var f := Stil.schrift("fett"); var p := r.position + Vector2(8, 22); draw_string_outline(f, p, z, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0, 0, 0, 0.9)); draw_string(f, p, z, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Items.RAR_FARBE[int(it.rar)])
## Name in hoechstens zwei engen Zeilen, r = Zeile
func zweizeilig(p: Vector2, s: String, gr: int, c: Color, w: float, hoch: float) -> void:
	if breite(s, gr) <= w: text(p + Vector2(0, hoch * 0.5 + 6), s, gr, c); return
	for g: int in [gr - 1, gr - 2, gr - 3]:
		var erst := ""; var worte := s.split(" "); while worte.size() > 1 and breite((erst + " " + worte[0]).strip_edges(), g) <= w: erst = (erst + " " + worte[0]).strip_edges(); worte.remove_at(0)
		var rest := " ".join(worte); if breite(rest, g) > w and g > gr - 3: continue
		text(p + Vector2(0, hoch * 0.5 - 4), erst, g, c); var f := clampf(w / maxf(breite(rest, g), 1.0), 0.78, 1.0)   # sehr lange Namen laufen etwas schmaler
		draw_set_transform(p + Vector2(0, hoch * 0.5 + 16), 0.0, Vector2(f, 1)); kurz(Vector2.ZERO, rest, g, c, w / f); draw_set_transform(Vector2.ZERO); return
## Neues und getragenes Stueck nebeneinander, darunter der Vergleich der Werte. alt leer = der Platz ist frei
func gegenueber(r: Rect2, neu: Dictionary, alt: Dictionary, h: Hero, kopf_neu: String, kopf_alt: String, fuss := "") -> void:
	var b := (r.size.x - 10.0) * 0.5; var li := Items.vergleich(neu, alt, h).filter(func(v: Dictionary) -> bool: return not v.gleich)
	var kn := Rect2(r.position, Vector2(b, 0)); var ka := Rect2(r.position + Vector2(b + 10.0, 0), Vector2(b, 0)); var zeilen := ceili(li.size() / 2.0); var hv := 50.0 + maxf(zeilen, 1.0) * 25.0 + (25.0 if fuss != "" else 0.0)
	var hk := maxf(dingkarte(kn, neu, kopf_neu, false), dingkarte(ka, alt, kopf_alt, false) if not alt.is_empty() else 0.0); hk = minf(clampf(r.size.y - hv - 8.0, hk, maxf(hk, 400.0)), r.size.y); kn.size.y = hk; ka.size.y = hk; dingkarte(kn, neu, kopf_neu)
	if not alt.is_empty(): dingkarte(ka, alt, kopf_alt)
	else: kasten(ka); text(Vector2(ka.position.x, ka.get_center().y), "Dieser Platz ist frei.", 18, MATT, b, kursiv)
	if r.size.y - hk < 62.0: return   # kein Platz mehr fuer den Vergleich
	var k := Rect2(r.position + Vector2(0, hk + 8.0), Vector2(r.size.x, r.size.y - hk - 8.0)); kasten(k); var x := k.position.x + 20; var y := k.position.y + 27; titel_(Vector2(x, y), "%s mit diesem Stück" % h.name, 16); y += 27
	if li.is_empty(): text(Vector2(x, y), "Kein Unterschied in den Werten.", 17, MATT)
	var sb := (k.size.x - 40.0 - 30.0) * 0.5; var fett := Stil.schrift("fett"); var ende := k.end.y - (32.0 if fuss != "" else 8.0); var sp := 0
	for v: Dictionary in li:   # was nicht in eine Spalte passt, bekommt die ganze Zeile
		var c := TEAL if v.besser else WERTFARBE.buerde; var ohne: bool = str(v.vorher).trim_suffix(" %") in ["0", "+0"]; var wn := breite(v.nachher, 17, fett); var wv := 0.0 if ohne else breite(v.vorher, 17) + 22.0
		var ganz := breite(v.name, 17) + wn + wv + 10.0 > sb; if ganz and sp == 1: sp = 0; y += 25.0
		if y > ende: break
		var b2 := k.size.x - 40.0 if ganz else sb; var p := Vector2(x + sp * (sb + 30.0), y); text(p, v.name, 17, BONE); rechts(p + Vector2(b2, 0), v.nachher, 17, c, fett)
		if not ohne: text(p + Vector2(b2 - wn - 14.0, -1), "›", 18, c); rechts(p + Vector2(b2 - wn - 20.0, 0), v.vorher, 17, MATT)
		sp = 0 if ganz or sp == 1 else 1; y += 25.0 if sp == 0 else 0.0
	if fuss != "": text(Vector2(x, k.end.y - 13), fuss, 16, GOLD)
