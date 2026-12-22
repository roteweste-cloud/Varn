class_name TreeView
extends Ui
## Der grosse Baum: freier Zeiger mit Einrasten, Zoom, Wegvorschau, Erklaerung.
const MIN := 0.24
var h: Hero
var am_lager := false
var kosten := 5
var zeiger := Vector2(0, -160)
var zoom := 0.95
var mitte := Vector2.ZERO
var ziel := SkillTree.MITTE
var _weg: Array = []
var _weg_fuer := ""
var _zieht := false
var _puls := 0.0
var _hex := {}

func _ready() -> void: super(); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
func zeige(held: Hero) -> void:
	if h == held: return
	h = held; zeiger = Vector2(0, -160); mitte = Vector2.ZERO; _weg_fuer = ""

func bild() -> Rect2: return Rect2(0, 0, size.x - 372, size.y)
func auf(p: Vector2) -> Vector2: return (p - mitte) * zoom + bild().get_center()
func zurueck(p: Vector2) -> Vector2: return (p - bild().get_center()) / zoom + mitte

func bediene_baum(delta: float) -> void:
	_puls += delta
	var t := h.tree(); var v := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.16)
	var z := Input.get_axis("aim_down", "aim_up"); if absf(z) > 0.2: zoom = clampf(zoom * exp(z * delta * 1.6), MIN, 1.7)
	if v.length() > 0.05: zeiger += v * delta * 620.0 / maxf(zoom, 0.45)
	elif not Game.using_pad:
		if bild().has_point(get_local_mouse_position()): zeiger = zurueck(get_local_mouse_position())
	elif ziel != "": zeiger = zeiger.lerp(t.nodes[ziel].pos, 1.0 - exp(-14.0 * delta))
	for r: Array in [["ui_l", Vector2.LEFT], ["ui_r", Vector2.RIGHT], ["ui_o", Vector2.UP], ["ui_u", Vector2.DOWN]]:
		if Input.is_action_just_pressed(r[0]):
			var n := _in_richtung(r[1]); if n != "": zeiger = t.nodes[n].pos; Sfx.ui("wahl")
	zeiger = zeiger.limit_length(1200.0)
	var best := INF; var alt := ziel
	for id: String in t.nodes:
		var e: float = zeiger.distance_to(t.nodes[id].pos) - (10.0 if t.nodes[id].art in ["skill", "regel", "gross", "synergie"] else 0.0)
		if e < best: best = e; ziel = id
	if not Game.using_pad and best * zoom > 34.0 and v.length() < 0.05: ziel = alt
	# Bild folgt dem Zeiger, sobald er sich dem Rand naehert; mit der Maus ziehen.
	if _zieht: pass
	elif Game.using_pad or v.length() > 0.05: mitte = mitte.lerp(zeiger * 0.94 * smoothstep(MIN, MIN * 2.0, zoom), 1.0 - exp(-6.0 * delta))
	if _weg_fuer != ziel + str(h.baum.size()): _weg_fuer = ziel + str(h.baum.size()); _weg = t.weg(h.baum, ziel)
	if Input.is_action_just_pressed("interact"): nimm()
	elif Input.is_action_just_pressed("m_y"): vergiss()
	elif Input.is_action_just_pressed("m_x"): ausruesten()

func _in_richtung(d: Vector2) -> String:
	var t := h.tree(); var p: Vector2 = t.nodes[ziel].pos; var b := ""; var bs := INF
	for id: String in t.nodes:
		var q: Vector2 = t.nodes[id].pos - p; var l := q.length()
		if l < 1.0 or l > 260.0 or q.normalized().dot(d) < 0.55: continue
		var s := l * (2.2 - q.normalized().dot(d)); if s < bs: bs = s; b = id
	return b

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: zoom = minf(zoom * 1.1, 1.7)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom = maxf(zoom / 1.1, MIN)
		elif e.button_index == MOUSE_BUTTON_RIGHT or e.button_index == MOUSE_BUTTON_MIDDLE: _zieht = e.pressed
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed and bild().has_point(get_local_mouse_position()):
			if auf(h.tree().nodes[ziel].pos).distance_to(get_local_mouse_position()) < 38.0: nimm()
	elif e is InputEventMouseMotion and _zieht: mitte -= e.relative / zoom

func nimm() -> void:
	if ziel in h.baum: Sfx.ui("nein"); return
	if h.nimm(ziel): Sfx.ui("befehl"); State.geaendert.emit()
	else: Sfx.ui("nein")
func vergiss() -> void:
	if not h.tree().darf_vergessen(h.baum, ziel) or (not am_lager and State.gold < kosten): Sfx.ui("nein"); return
	if not am_lager: State.gold -= kosten
	h.vergiss(ziel); Sfx.ui("zurueck"); State.geaendert.emit()
func ausruesten() -> void:
	var s: String = h.tree().nodes[ziel].skill
	if s == "" or not ziel in h.baum: Sfx.ui("nein"); return
	var p: Array = Hero.SLOTS.filter(func(k: String) -> bool: return h.passt(k, s)); var i := -1
	for k in p.size(): if h.belegung.get(p[k], "") == s: i = k
	h.belege(p[(i + 1) % p.size()], s); Sfx.ui("befehl"); State.geaendert.emit()

func _draw() -> void:
	if h == null: return
	var t := h.tree(); var b := bild(); draw_rect(b, Color(0.016, 0.034, 0.042))
	var von := auf(Vector2.ZERO)
	for i in t.pfade.size():
		var w := TAU * i / t.pfade.size() - PI * 0.5; var f: Color = t.pfade[i].farbe
		var hb := minf(PI / t.pfade.size(), 0.62); var pts := PackedVector2Array([von]); var cs := PackedColorArray([Color(f, 0.10)])
		for k in 9: pts.append(auf(Vector2.from_angle(w - hb + hb * 2.0 * k / 8.0) * 1130.0)); cs.append(Color(f, 0.012))
		draw_polygon(pts, cs)
	for r: float in [458.0, 780.0]: draw_arc(von, r * zoom, 0, TAU, 96, Color(TEAL, 0.05), 1.5)
	var auf_weg := {}; for id: String in _weg: auf_weg[id] = true
	var reicht := _weg.size() <= h.punkte_frei()
	var gez := {}
	for a: String in t.nodes:
		for c: String in t.links[a]:
			if gez.has(c): continue
			var hat: bool = a in h.baum and c in h.baum; var plan: bool = (auf_weg.has(a) and (auf_weg.has(c) or c in h.baum)) or (auf_weg.has(c) and a in h.baum)
			var f := t.farbe(a if t.nodes[a].pfad >= 0 else c)
			draw_line(auf(t.nodes[a].pos), auf(t.nodes[c].pos), f if hat else ((GOLD if reicht else RED) if plan else Color(f, 0.24)), (4.0 if hat else (3.0 if plan else 1.6)) * maxf(zoom, 0.5), true)
		gez[a] = true
	for id: String in t.nodes: _knoten(t, id, auf_weg.has(id), reicht)
	# Namen erst nach allen Knoten, sonst verdecken Nachbarn den Text
	if zoom > 0.6:
		for id: String in t.nodes:
			var k: Dictionary = t.nodes[id]; if k.skill == "" or not b.has_point(auf(k.pos)): continue
			var gg := 28.0 * (1.5 if Abilities.D[k.skill].has("ult") else 1.0) * zoom; var gr := int(clampf(17 * zoom, 14, 20)); var nm: String = Abilities.D[k.skill].name
			_umriss(auf(k.pos) + Vector2(-140, -gg - 7), nm, gr, BONE if id in h.baum else Color(0.76, 0.80, 0.78), 280)
	for i in t.pfade.size():
		var w := TAU * i / t.pfade.size() - PI * 0.5; var p := auf(Vector2.from_angle(w) * 1112.0) + Vector2(cos(w) * 74.0, sin(w) * 30.0 + (4.0 if sin(w) > -0.2 else -12.0)); var gr := int(clampf(30.0 * zoom, 15, 30))
		var hw := schrift.get_string_size(t.pfade[i].text, 0, -1, int(gr * 0.62)).x * 0.5 + 10.0; if b.has_point(p): p.x = clampf(p.x, hw, b.size.x - hw)
		_umriss(p - Vector2(200, 0), t.pfade[i].name, gr, t.pfade[i].farbe, 400)
		if zoom > 0.42: _umriss(p + Vector2(-200, gr * 0.9), t.pfade[i].text, int(gr * 0.62), MATT, 400)
	var zp := auf(t.nodes[ziel].pos); draw_arc(zp, (_gr(t.nodes[ziel].art) + 7.0) * zoom + 3.0 + sin(_puls * 5.0) * 1.5, 0, TAU, 32, BONE, 2.5)
	draw_rect(Rect2(b.size.x, 0, size.x - b.size.x, size.y), Color(0.028, 0.05, 0.058)); draw_line(Vector2(b.size.x, 0), Vector2(b.size.x, size.y), Color(TEAL, 0.4), 1.5)
	_erklaerung(t, Rect2(b.size.x + 20, 16, 334, size.y))

func _umriss(p: Vector2, s: String, gr: int, c: Color, w: float) -> void:
	draw_string_outline(schrift, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, gr, 6, Color(0.01, 0.02, 0.03, 0.9)); draw_string(schrift, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, gr, c)

static func _gr(art: String) -> float: return {"klein": 10.0, "mittel": 14.0, "gross": 20.0, "regel": 24.0, "skill": 28.0, "synergie": 24.0, "start": 34.0, "attribut": 16.0}[art]

func _knoten(t: SkillTree, id: String, plan: bool, reicht: bool) -> void:
	var k: Dictionary = t.nodes[id]; var p := auf(k.pos); var g := _gr(k.art) * zoom
	if not bild().grow(g).has_point(p): return
	var hat: bool = id in h.baum; var f := t.farbe(id); var rand := f if hat else ((GOLD if reicht else RED) if plan else Color(f, 0.55)); var innen := Color(f.r * 0.55, f.g * 0.55, f.b * 0.55) if hat else Color(0.035, 0.06, 0.07)
	match k.art:
		"klein": draw_circle(p, g, f if hat else innen); draw_arc(p, g, 0, TAU, 14, rand, 1.6)
		"mittel", "attribut", "start":
			draw_circle(p, g, innen); draw_arc(p, g, 0, TAU, 24, rand, 2.5); draw_circle(p, g * 0.42, rand)
		"gross": _eck(p, g, 6, 0.0, innen, rand); draw_circle(p, g * 0.35, rand)
		"regel": _eck(p, g, 4, 0.0, innen, rand); _eck(p, g * 0.62, 4, 0.0, innen, rand)
		"synergie":
			var x: Color = t.pfade[k.paar[0]].farbe; var y: Color = t.pfade[k.paar[1]].farbe; var an := 1.0 if hat else 0.6
			draw_circle(p, g, innen); draw_arc(p, g, PI * 0.5, PI * 1.5, 18, Color(x, an), 4.0 * maxf(zoom, 0.5)); draw_arc(p, g, -PI * 0.5, PI * 0.5, 18, Color(y, an), 4.0 * maxf(zoom, 0.5)); draw_circle(p + Vector2(-g * 0.28, 0), g * 0.36, Color(x, an * 0.8)); draw_circle(p + Vector2(g * 0.28, 0), g * 0.36, Color(y, an * 0.8))
		"skill":
			var ab: Dictionary = Abilities.D[k.skill]; var u: bool = ab.has("ult"); var gg := g * (1.3 if u else 1.0)
			if u: _eck(p, gg * 1.16, 8, PI / 8, innen, rand)
			var r := Rect2(p - Vector2(gg, gg), Vector2(gg, gg) * 2.0)
			if not u: draw_rect(r, innen); draw_rect(r, rand, false, 3.0 if hat else 2.0)
			Icons.zeichne(self, p, ab, BONE if hat else Color(BONE, 0.55), zoom * (1.2 if u else 1.0))

func _eck(p: Vector2, r: float, n: int, dreh: float, c: Color, rand: Color) -> void:
	var q := PackedVector2Array(); for i in n: q.append(p + Vector2.from_angle(TAU * i / n + dreh) * r)
	draw_colored_polygon(q, c); q.append(q[0]); draw_polyline(q, rand, 2.5)

const ART := {"start": "Ursprung", "klein": "Kleiner Knoten", "mittel": "Pfadwissen", "gross": "Großer Knoten", "regel": "Wesenszug, ändert die Regeln", "skill": "Schaltet eine Fähigkeit frei", "synergie": "Synergie zweier Pfade", "attribut": "Attribut"}
func _erklaerung(t: SkillTree, r: Rect2) -> void:
	var y := r.position.y; var x := r.position.x; var w := r.size.x; var k: Dictionary = t.nodes[ziel]; var hat: bool = ziel in h.baum
	text(Vector2(x, y + 26), h.name, 26, GOLD); text(Vector2(x, y + 50), "%s, Stufe %d" % [t.nodes[SkillTree.MITTE].name, h.stufe()], 17, MATT)
	var frei := h.punkte_frei(); draw_string(schrift, Vector2(x, y + 28), str(frei), HORIZONTAL_ALIGNMENT_RIGHT, w, 34, TEAL if frei > 0 else MATT); draw_string(schrift, Vector2(x, y + 50), "Punkte frei", HORIZONTAL_ALIGNMENT_RIGHT, w, 16, MATT)
	balken(Rect2(x, y + 62, w, 5), h.fortschritt(), GOLD); y += 88
	y += absatz(Vector2(x, y), Texts.knotenname(k), 23, t.farbe(ziel).lightened(0.25), w)
	y += absatz(Vector2(x, y), ART[k.art] + ("" if k.pfad < 0 else "  ·  Pfad " + str(t.pfade[k.pfad].name)), 16, MATT, w) + 8
	if k.art == "start": y += absatz(Vector2(x, y), SkillTree.quelle(h.klasse).text, 19, BONE, w) + 6; y += absatz(Vector2(x, y), "Jeder Pfad ist eine Spezialisierung. Die stärkste Fähigkeit liegt ganz außen. Zwischen Nachbarpfaden warten Synergien für alle, die mischen.", 18, BONE, w)
	if k.skill != "":
		var a := h.wirksam(k.skill); y += absatz(Vector2(x, y), a.desc, 19, BONE, w) + 6
		for z: String in Texts.faehigkeit(a, h.blatt().base): y += absatz(Vector2(x, y), z, 17, TEAL, w)
		if hat:
			for s: String in h.belegung: if h.belegung[s] == k.skill: y += 6 + absatz(Vector2(x, y + 6), "Belegt: " + taste(s), 17, GOLD, w)
	elif k.name != "" or k.extra.size() > 0:
		for z: String in Texts.knoten(k): y += absatz(Vector2(x, y), z, 19, BONE, w) + 3
	if k.has("paar"):
		y += 8
		for i: int in k.paar:
			var n := t.im_pfad(h.baum, i); y += absatz(Vector2(x, y), "%s: %d von %d Punkten" % [t.pfade[i].name, mini(n, SkillTree.SYNERGIE_BRAUCHT), SkillTree.SYNERGIE_BRAUCHT], 17, TEAL if n >= SkillTree.SYNERGIE_BRAUCHT else RED, w)
	y += 10
	if not hat:
		if not _weg.is_empty(): y += absatz(Vector2(x, y), "Kostet %d %s, der ganze Weg wird mitgenommen." % [_weg.size(), "Punkt" if _weg.size() == 1 else "Punkte"], 18, GOLD if _weg.size() <= frei else RED, w)
	elif k.art != "start": y += absatz(Vector2(x, y), "Gelernt." + ("" if t.darf_vergessen(h.baum, ziel) else " Andere Knoten hängen daran."), 17, MATT, w)
	# Verteilung ueber die Pfade
	var yy := size.y - 38.0 - t.pfade.size() * 24.0
	for i in t.pfade.size():
		text(Vector2(x, yy + 14), t.pfade[i].name, 16, t.pfade[i].farbe); balken(Rect2(x + 130, yy + 5, w - 176, 7), t.im_pfad(h.baum, i) / 25.0, t.pfade[i].farbe); draw_string(schrift, Vector2(x, yy + 14), str(t.im_pfad(h.baum, i)), HORIZONTAL_ALIGNMENT_RIGHT, w, 16, MATT); yy += 24
