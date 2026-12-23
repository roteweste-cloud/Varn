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
	if not h.tree().nodes.has(ziel): ziel = SkillTree.MITTE   # Gefaehrten haben weniger Pfade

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
	var t := h.tree(); var b := bild(); draw_texture_rect_region(Stil.bild("dunkel"), b, Rect2((mitte * zoom - b.size * 0.5) * 1.4, b.size * 1.4), Color(0.62, 0.66, 0.70))
	var von := auf(Vector2.ZERO)
	if Stil._da("gemaelde/seekarte"): var sk := Stil.bild("gemaelde/seekarte"); var sg := Vector2(sk.get_size()) * (3000.0 / sk.get_height()) * zoom; draw_texture_rect(sk, Rect2(von - sg * 0.5, sg), false, Color(1, 1, 1, clampf(0.95 - (zoom - 0.3) * 0.95, 0.30, 0.95)))
	for i in t.pfade.size():
		var w := TAU * i / t.pfade.size() - PI * 0.5; var f: Color = t.pfade[i].farbe
		var hb := minf(PI / t.pfade.size(), 0.62); var pts := PackedVector2Array([von]); var cs := PackedColorArray([Color(f, 0.16)])
		for k in 9: pts.append(auf(Vector2.from_angle(w - hb + hb * 2.0 * k / 8.0) * 1130.0)); cs.append(Color(f, 0.015))
		draw_polygon(pts, cs)
	# Seekarte: Strahlen der Windrose, Entfernungsringe mit Teilstrichen
	var tusche := Color(0.78, 0.64, 0.40, 0.10)
	for i in 32: var v := Vector2.from_angle(TAU * i / 32.0); draw_line(auf(v * 60.0), auf(v * 1180.0), Color(tusche, 0.13 if i % 4 == 0 else 0.055), 1.0, true)
	for r: float in [458.0, 780.0, 1180.0]: draw_arc(von, r * zoom, 0, TAU, 128, Color(tusche, 0.22), 1.5, true); draw_arc(von, (r + 9.0) * zoom, 0, TAU, 128, Color(tusche, 0.12), 1.0, true)
	for i in 72: var v := Vector2.from_angle(TAU * i / 72.0); draw_line(auf(v * 1180.0), auf(v * (1200.0 if i % 6 == 0 else 1189.0)), Color(tusche, 0.3), 1.5, true)
	var auf_weg := {}; for id: String in _weg: auf_weg[id] = true
	var reicht := _weg.size() <= h.punkte_frei()
	var gez := {}; var z := maxf(zoom, 0.5)
	for a: String in t.nodes:
		for c: String in t.links[a]:
			if gez.has(c): continue
			var hat: bool = a in h.baum and c in h.baum; var plan: bool = (auf_weg.has(a) and (auf_weg.has(c) or c in h.baum)) or (auf_weg.has(c) and a in h.baum)
			var f := t.farbe(a if t.nodes[a].pfad >= 0 else c); var p := auf(t.nodes[a].pos); var q := auf(t.nodes[c].pos)
			if not b.grow(40.0).intersects(Rect2(p, Vector2.ZERO).expand(q)): continue
			draw_line(p, q, Color(0.01, 0.012, 0.015, 0.75), (8.0 if hat or plan else 5.0) * z, true)
			if hat: draw_line(p, q, f.darkened(0.25), 4.6 * z, true); draw_line(p, q, f.lightened(0.45), 1.5 * z, true)
			elif plan: draw_line(p, q, GOLD if reicht else RED, 3.2 * z, true)
			else: draw_line(p, q, Color(0.46, 0.38, 0.26).lerp(f, 0.35) * Color(1, 1, 1, 0.75), 1.8 * z, true)
		gez[a] = true
	for id: String in t.nodes: _knoten(t, id, auf_weg.has(id), reicht)
	# Namen erst nach allen Knoten, sonst verdecken Nachbarn den Text
	if zoom > 0.6:
		for id: String in t.nodes:
			var k: Dictionary = t.nodes[id]; if k.skill == "" or not b.has_point(auf(k.pos)): continue
			var gg := 33.0 * (1.35 if Abilities.D[k.skill].has("ult") else 1.0) * zoom; var gr := int(clampf(19 * zoom, 17, 22)); var nm: String = Abilities.D[k.skill].name
			_umriss(auf(k.pos) + Vector2(-140, -gg - 6), nm, gr, Color(1.0, 0.90, 0.66) if id in h.baum else Color(0.80, 0.80, 0.74), 280)
	for i in t.pfade.size():
		var w := TAU * i / t.pfade.size() - PI * 0.5; var p := auf(Vector2.from_angle(w) * 1112.0) + Vector2(cos(w) * 74.0, sin(w) * 30.0 + (4.0 if sin(w) > -0.2 else -12.0)); var gr := int(clampf(31.0 * zoom, 18, 31)); var kl := maxi(int(gr * 0.66), 17)
		var hw := schrift.get_string_size(t.pfade[i].text, 0, -1, kl).x * 0.5 + 10.0; if b.has_point(p): p.x = clampf(p.x, hw, b.size.x - hw); p.y = clampf(p.y, 38.0, b.size.y - 22.0)
		_umriss(p - Vector2(200, 0), t.pfade[i].name, gr, t.pfade[i].farbe.lightened(0.15), 400, titelschrift)
		if zoom > 0.42: _umriss(p + Vector2(-200, gr * 0.9), t.pfade[i].text, kl, BONE, 400, kursiv)
	var zp := auf(t.nodes[ziel].pos); draw_arc(zp, (_gr(t.nodes[ziel].art) + 7.0) * zoom + 3.0 + sin(_puls * 5.0) * 1.5, 0, TAU, 32, BONE, 2.5)
	Stil.leiste(self, Rect2(-6, 0, b.size.x + 6, size.y), Color(0.85, 0.85, 0.85)); Stil.flaeche(self, "schiefer", Rect2(b.size.x + 2, 0, size.x - b.size.x, size.y)); kasten(Rect2(b.size.x + 4, 2, size.x - b.size.x - 12, size.y - 6))
	_erklaerung(t, Rect2(b.size.x + 24, 16, 324, size.y))

func _umriss(p: Vector2, s: String, gr: int, c: Color, w: float, f: Font = null) -> void:
	var t := f if f else schrift; draw_string_outline(t, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, gr, 7, Color(0.01, 0.015, 0.02, 0.92)); draw_string(t, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, gr, c)

static func _gr(art: String) -> float: return {"klein": 11.0, "mittel": 17.0, "gross": 25.0, "regel": 30.0, "skill": 32.0, "synergie": 27.0, "start": 42.0, "attribut": 19.0}[art]
## Kantenlaenge der Medaillons und ihrer Symbole
const MASS := {"klein": [29, 0], "mittel": [44, 27], "attribut": [48, 28], "gross": [62, 34], "regel": [86, 34], "synergie": [72, 34], "skill": [76, 48], "ult": [102, 58], "start": [104, 0]}

## Innenmass, Ecken und Drehung fuer gemalte Bilder im Medaillon
const FORM := {"gross": [0.440, 6, PI / 6.0], "regel": [0.390, 4, 0.0], "synergie": [0.440, 32, 0.0], "skill": [0.620, 4, PI / 4.0], "ult": [0.405, 16, 0.0]}
## Medaillon mit Symbol. Gelernt leuchtet es, auf dem geplanten Weg traegt es einen Ring.
func _knoten(t: SkillTree, id: String, plan: bool, reicht: bool) -> void:
	var k: Dictionary = t.nodes[id]; var p := auf(k.pos); var art: String = "ult" if k.skill != "" and Abilities.D[k.skill].has("ult") else k.art; var m: Array = MASS[art]; var g: float = m[0] * zoom
	if not bild().grow(g).has_point(p): return
	var hat: bool = id in h.baum; var f := t.farbe(id); var gr := Vector2(g, g)
	if hat and art != "klein": draw_texture_rect(Stil.bild("fuellschein"), Rect2(p - gr * 1.05, gr * 2.1), false, Color(f, 0.55))
	# Erst das Bild, dann der Rahmen: sein Schatten liegt ueber dem Bild
	var n := "" if art == "klein" else (str(h.belegung.attack) if art == "start" else Stil.knoten(k, t.klasse)); var ton := Color.WHITE if hat else Color(0.80, 0.80, 0.82); var gemalt := n != "" and g > 15.0 and Stil._da("kachel/" + n)
	if not gemalt: draw_circle(p, g * (0.44 if art == "klein" else 0.38), Color(0.055, 0.042, 0.036).lerp(f, 0.0 if g > 15.0 else 0.34 if hat else 0.16), true, -1.0, true)
	elif art == "start": Stil.kachel_form(self, n, p, g * 0.375, 40, 0.0)
	else: Stil.kachel_form(self, n, p, g * float(FORM[art][0]), FORM[art][1], FORM[art][2], ton)
	var mb := Stil.bild("k_" + art + ("_an" if hat else "")); var mg := Vector2(g, g * mb.get_height() / mb.get_width()); draw_texture_rect(mb, Rect2(p - mg * 0.5, mg), false, Color.WHITE.lerp(f, 0.22) if hat else Color(0.66, 0.66, 0.66).lerp(f, 0.20))
	if plan and not hat: draw_arc(p, g * 0.55, 0, TAU, 28, GOLD if reicht else RED, 2.4, true)
	if art == "klein": draw_circle(p, g * 0.17, f.lightened(0.3) if hat else Color(f, 0.55), true, -1.0, true); return
	if art == "start":
		if not gemalt: symbol(n, p, 56.0 * zoom)
		return
	if art == "synergie" and k.has("paar"):
		for i in 2: draw_arc(p, g * 0.52, PI * (0.5 + i), PI * (1.5 + i), 18, Color(t.pfade[k.paar[i]].farbe, 1.0 if hat else 0.6), 3.0 * maxf(zoom, 0.5), true)
	if g <= 15.0 or gemalt: return
	Stil.symbol(self, n, p, m[1] * zoom, Color.WHITE if hat else Color(0.72, 0.72, 0.74, 0.85))

const ART := {"start": "Ursprung", "klein": "Kleiner Knoten", "mittel": "Pfadwissen", "gross": "Großer Knoten", "regel": "Wesenszug, ändert die Regeln", "skill": "Schaltet eine Fähigkeit frei", "synergie": "Synergie zweier Pfade", "attribut": "Attribut"}
func _erklaerung(t: SkillTree, r: Rect2) -> void:
	var y := r.position.y; var x := r.position.x; var w := r.size.x; var k: Dictionary = t.nodes[ziel]; var hat: bool = ziel in h.baum
	titel_(Vector2(x, y + 26), h.name, 26); text(Vector2(x, y + 50), "%s, Stufe %d" % [t.nodes[SkillTree.MITTE].name, h.stufe()], 17, MATT)
	var frei := h.punkte_frei(); rechts(Vector2(x + w, y + 28), str(frei), 32, TEAL if frei > 0 else MATT, Stil.schrift("fett")); rechts(Vector2(x + w, y + 50), "Punkte frei", 16, MATT)
	balken(Rect2(x, y + 62, w, 5), h.fortschritt(), GOLD); y += 88
	var iw := 0.0
	if k.art != "klein" and k.art != "start": var u := Rect2(x, y, 72, 72); platz(u, 2 if k.skill != "" and Abilities.D[k.skill].has("ult") else -1); var kn := Stil.knoten(k, t.klasse); iw = 84.0; if not Stil.kachel(self, kn, u.get_center(), 59): symbol(kn, u.get_center(), 58)
	var hh := absatz(Vector2(x + iw, y - 3), Texts.knotenname(k), 22, t.farbe(ziel).lightened(0.25), w - iw)
	hh += absatz(Vector2(x + iw, y + hh - 3), ART[k.art] + ("" if k.pfad < 0 else ". Pfad " + str(t.pfade[k.pfad].name)), 16, MATT, w - iw, kursiv); y += maxf(hh, iw - 10.0) + 8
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
	if y > yy - 6.0: return
	trenner(Vector2(x, yy - 6), w)
	for i in t.pfade.size():
		text(Vector2(x, yy + 14), t.pfade[i].name, 16, t.pfade[i].farbe); balken(Rect2(x + 130, yy + 5, w - 176, 7), t.im_pfad(h.baum, i) / 25.0, t.pfade[i].farbe); rechts(Vector2(x + w, yy + 14), str(t.im_pfad(h.baum, i)), 16, BONE); yy += 24
