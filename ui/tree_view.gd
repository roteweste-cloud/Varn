class_name TreeView
extends Ui
signal ausbauen(faehigkeit: String)
## Der grosse Baum: freier Zeiger mit Einrasten, Zoom, Wegvorschau, Erklaerung, Kategorien zum Hervorheben.
const MIN := 0.22
var h: Hero
var lesen := false                    # nur ansehen: ganzer Baum ohne Nebel, ohne Punkte und Kosten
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
## Hervorgehobene Kategorie, leer = alle gleich hell
var filter := ""
var _feld: Control                    # Der Baum selbst, liegt hinter der Tafel und wird an seinem Rand abgeschnitten
var _kat := {}                        # id -> Kategorie, dazu die Zeichenfolgen fuer kleine Knoten
var _kat_fuer := ""
var _nach_form: Array = []            # kleine Knoten als [id, Ort, Kategorie, Mass]
var _nach_bild: Array = []            # dieselben als [id, Ort, Symbol, Mass]
var _rest: Array = []
var _linien := {}                     # fertige Linienzuege, gelten bis sich Baum, Weg oder Hervorhebung aendern
var _linien_fuer: Array = []
var _stand: Array = []                # Ausschnitt des letzten Bildes

func _ready() -> void:
	super(); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
	_feld = Control.new(); _feld.clip_contents = true; _feld.show_behind_parent = true; _feld.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_feld); _feld.draw.connect(_zeichne_baum)
func zeige(held: Hero) -> void:
	if h == held: return
	h = held; zeiger = Vector2(0, -160); mitte = Vector2.ZERO; _weg_fuer = ""
	if not h.tree().nodes.has(ziel): ziel = SkillTree.MITTE

## Was das Kapitel noch nicht hergibt, liegt im Nebel: dort endet Bild, Zeiger und Auswahl
func _tief(id: String) -> bool: return not lesen and int(h.tree().nodes[id].tiefe) > int(Kapitel.wert("tiefe"))
func neblig() -> bool: return not lesen and int(Kapitel.wert("tiefe")) < 29
func aussen() -> float: return 800.0 if neblig() else SkillTree.RADIUS
func _min() -> float: return 0.36 if neblig() else MIN

func bild() -> Rect2: return Rect2(0, 0, size.x - 372, size.y)
func auf(p: Vector2) -> Vector2: return (p - mitte) * zoom + bild().get_center()
func zurueck(p: Vector2) -> Vector2: return (p - bild().get_center()) / zoom + mitte

func bediene_baum(delta: float) -> void:
	_puls += delta
	var t := h.tree(); var v := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.16)
	var z := Input.get_axis("aim_down", "aim_up"); if absf(z) > 0.2: _zoome(exp(z * delta * 1.6))
	if v.length() > 0.05: zeiger += v * delta * 620.0 / maxf(zoom, 0.45)
	elif not Game.using_pad:
		if bild().has_point(get_local_mouse_position()) and not _legende_r().has_point(get_local_mouse_position()): zeiger = zurueck(get_local_mouse_position())
	elif ziel != "": zeiger = zeiger.lerp(t.nodes[ziel].pos, 1.0 - exp(-14.0 * delta))
	for r: Array in [["ui_l", Vector2.LEFT], ["ui_r", Vector2.RIGHT], ["ui_o", Vector2.UP], ["ui_u", Vector2.DOWN]]:
		if Input.is_action_just_pressed(r[0]):
			var n := _in_richtung(r[1]); if n != "": zeiger = t.nodes[n].pos; Sfx.ui("wahl")
	zeiger = zeiger.limit_length(aussen() + 60.0)
	var best := INF; var alt := ziel
	for id: String in t.nodes:
		if _tief(id): continue
		var e: float = zeiger.distance_to(t.nodes[id].pos) - (10.0 if t.nodes[id].art in ["skill", "regel", "gross", "synergie"] else 0.0)
		if e < best: best = e; ziel = id
	if not Game.using_pad and best * zoom > 34.0 and v.length() < 0.05: ziel = alt
	# Bild folgt dem Zeiger, sobald er sich dem Rand naehert; mit der Maus ziehen.
	if _zieht: pass
	elif Game.using_pad or v.length() > 0.05: mitte = mitte.lerp(zeiger * 0.94 * smoothstep(_min(), _min() * 2.0, zoom), 1.0 - exp(-6.0 * delta))
	if _weg_fuer != ziel + str(h.baum.hash()): _weg_fuer = ziel + str(h.baum.hash()); _weg = t.weg(h.baum, ziel)
	if Input.is_action_just_pressed("interact"): nimm()
	elif Input.is_action_just_pressed("m_y"): vergiss()
	elif Input.is_action_just_pressed("m_x"): ausruesten()
	elif Input.is_action_just_pressed("target_next"): hebe_hervor(_naechste())

func _in_richtung(d: Vector2) -> String:
	var t := h.tree(); var p: Vector2 = t.nodes[ziel].pos; var b := ""; var bs := INF
	for id: String in t.nodes:
		var q: Vector2 = t.nodes[id].pos - p; var l := q.length()
		if _tief(id) or l < 1.0 or l > 260.0 or q.normalized().dot(d) < 0.55: continue
		var s := l * (2.2 - q.normalized().dot(d)); if s < bs: bs = s; b = id
	return b

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: _zoome(1.1, get_local_mouse_position())
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: _zoome(1.0 / 1.1, get_local_mouse_position())
		elif e.button_index == MOUSE_BUTTON_RIGHT or e.button_index == MOUSE_BUTTON_MIDDLE: _zieht = e.pressed
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _legende_r().has_point(get_local_mouse_position()):
			var i := floori((get_local_mouse_position().y - _legende_r().position.y - 34.0) / 23.0); if i >= 0 and i < KAT.size(): hebe_hervor("" if filter == KAT.keys()[i] else KAT.keys()[i])
			elif i < 0: hebe_hervor(_naechste())
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed and bild().has_point(get_local_mouse_position()):
			if auf(h.tree().nodes[ziel].pos).distance_to(get_local_mouse_position()) < 38.0: nimm()
	elif e is InputEventMouseMotion and _zieht: mitte -= e.relative / zoom

## Haelt den Punkt unter der Maus fest. Weit herausgezoomt rueckt der Baum in die Mitte
func _zoome(f: float, um := Vector2.INF) -> void:
	var p := bild().get_center() if um == Vector2.INF or not bild().has_point(um) else um; var vor := zurueck(p); zoom = clampf(zoom * f, _min(), 1.7)
	mitte = (mitte + vor - zurueck(p)).limit_length(aussen() * smoothstep(_min(), _min() * 2.4, zoom))

const KAT := {"angriff": ["Angriff", Color(0.96, 0.46, 0.33)], "schutz": ["Schutz", Color(0.46, 0.70, 0.98)], "attribut": ["Attribute", Color(0.98, 0.80, 0.42)], "kraft": ["Atem, Abklingzeit", Color(0.36, 0.88, 0.76)], "zustand": ["Zustände", Color(0.78, 0.54, 0.96)], "skill": ["Fähigkeiten", Color(0.96, 0.92, 0.80)]}
func hebe_hervor(k: String) -> void: filter = k; Sfx.ui("wahl")
func _naechste() -> String: var l: Array = [""] + KAT.keys(); return l[(l.find(filter) + 1) % l.size()]
func _legende_r() -> Rect2: return Rect2(12, size.y - 12.0 - 42.0 - KAT.size() * 23.0, 204, 42.0 + KAT.size() * 23.0)
## Kategorie eines Knotens: sein erster Vorteil, sonst was sein Ausloeser bewirkt
static func kategorie(k: Dictionary) -> String:
	if k.skill != "" or k.art == "start": return "skill"
	for m: String in k.mods: if float(k.mods[m]) > 0.0: return Stil.kategorie(m)
	for t: Dictionary in k.extra.get("bei", []): return "zustand" if t.has("status") else "schutz" if t.has("schild") or t.has("heil") else "kraft" if t.has("kraft") or t.has("cd") else "angriff"
	return "angriff"
func _ordne(t: SkillTree) -> void:
	if _kat_fuer == t.klasse + Kapitel.jetzt: return
	_kat_fuer = t.klasse + Kapitel.jetzt; _kat = {}; _nach_form = []; _nach_bild = []; _rest = []; var rang := {}
	for id: String in t.nodes:
		var k: Dictionary = t.nodes[id]; _kat[id] = kategorie(k); if _tief(id): continue
		if k.art in ["klein", "mittel"]: _nach_form.append([id, k.pos, _kat[id], float(MASS[k.art][0])]); _nach_bild.append([id, k.pos, Stil.knoten(k), float(MASS[k.art][1])])
		else: _rest.append(id); rang[id] = ["attribut", "gross", "synergie", "regel", "start", "skill"].find(k.art)
	# Gleiche Bilder hintereinander, dann fasst die Grafikkarte sie zusammen
	_nach_form.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2]); _nach_bild.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2]); _rest.sort_custom(func(a: String, b: String) -> bool: return rang[a] < rang[b])

## Auf einer gelernten Faehigkeit (und in der Mitte auf dem Grundangriff) oeffnet dieselbe Taste ihren Ausbau
func ausbaubar() -> String:
	if h == null or not ziel in h.baum or not Kapitel.wert("ausbau"): return ""
	return str(h.belegung.attack) if ziel == SkillTree.MITTE else str(h.tree().nodes[ziel].skill)
func nimm() -> void:
	if lesen: return
	if ausbaubar() != "": ausbauen.emit(ausbaubar()); return
	if ziel in h.baum: Sfx.ui("nein"); return
	if h.nimm(ziel): Sfx.ui("befehl"); State.geaendert.emit()
	else: Sfx.ui("nein")
func vergiss() -> void:
	if lesen: return
	if not h.tree().darf_vergessen(h.baum, ziel) or (not am_lager and State.gold < kosten): Sfx.ui("nein"); return
	if not am_lager: State.gold -= kosten
	h.vergiss(ziel); Sfx.ui("zurueck"); State.geaendert.emit()
func ausruesten() -> void:
	if lesen: return
	var s: String = h.tree().nodes[ziel].skill
	if s == "" or not ziel in h.baum: Sfx.ui("nein"); return
	var p: Array = Hero.SLOTS.filter(func(k: String) -> bool: return h.passt(k, s)); var i := -1
	for k in p.size(): if h.belegung.get(p[k], "") == s: i = k
	h.belege(p[(i + 1) % p.size()], s); Sfx.ui("befehl"); State.geaendert.emit()

func _draw() -> void:
	if h == null: return
	var b := bild(); _feld.position = b.position; _feld.size = b.size
	# Der Baum wird nur neu gezeichnet, wenn sich am Bild etwas aendert
	var neu := [h, mitte, zoom, filter, ziel, h.baum.hash(), h.belegung.attack, h.punkte_frei(), b.size]; if neu != _stand: _stand = neu; _feld.queue_redraw()
	var zk: Dictionary = h.tree().nodes[ziel]; var zp := auf(zk.pos); var zr := float(MASS[_form(zk)][0]) * 0.56 * _boost(zk.art) * zoom + 3.0 + sin(_puls * 5.0) * 1.5; if b.grow(-zr).has_point(zp): draw_arc(zp, zr, 0, TAU, 40, BONE, 2.5, true)
	_legende()
	Stil.leiste(self, Rect2(-6, 0, b.size.x + 6, size.y), Color(0.85, 0.85, 0.85)); Stil.flaeche(self, "schiefer", Rect2(b.size.x + 2, 0, size.x - b.size.x, size.y)); kasten(Rect2(b.size.x + 4, 2, size.x - b.size.x - 12, size.y - 6))
	_erklaerung(h.tree(), Rect2(b.size.x + 24, 16, 324, size.y))

## Form und Farbe der Kategorien. Klick auf eine Zeile oder die Taste hebt sie hervor.
func _legende() -> void:
	var r := _legende_r(); draw_rect(r, Color(0.02, 0.025, 0.03, 0.80)); draw_rect(r, Color(0.50, 0.42, 0.31, 0.7), false, 1.5)
	var w := taste_(r.position + Vector2(9, 7), taste("target_next"), 21); text(r.position + Vector2(17 + w, 24), "Hervorheben", 16, MATT)
	for i in KAT.size():
		var k: String = KAT.keys()[i]; var c := r.position + Vector2(22, 47 + i * 23); var an := filter == k; var hell := Color.WHITE if filter == "" or an else Color(0.45, 0.45, 0.48)
		if an: draw_rect(Rect2(r.position.x + 3, c.y - 11, r.size.x - 6, 22), Color(KAT[k][1], 0.20))
		if k in ["attribut", "skill"]: draw_texture_rect(Stil.bild("k_" + k + "_an"), Rect2(c - Vector2(9, 9), Vector2(18, 18)), false, hell)
		else: draw_texture_rect(Stil.bild("form_" + k + "_an"), Rect2(c - Vector2(10, 10), Vector2(20, 20)), false, KAT[k][1] * hell)
		text(c + Vector2(17, 6), KAT[k][0], 17, (Color(1.0, 0.92, 0.72) if an else BONE) * hell)

func _zeichne_baum() -> void:
	if h == null: return
	var ci := _feld; var t := h.tree(); var b := bild(); _ordne(t); ci.draw_texture_rect_region(Stil.bild("dunkel"), b, Rect2((mitte * zoom - b.size * 0.5) * 1.4, b.size * 1.4), Color(0.62, 0.66, 0.70))
	var von := auf(Vector2.ZERO); var n := t.pfade.size(); var rand := SkillTree.RADIUS
	if Stil._da("gemaelde/seekarte"): var sk := Stil.bild("gemaelde/seekarte"); var sg := Vector2(sk.get_size()) * (3500.0 / sk.get_height()) * zoom; ci.draw_texture_rect(sk, Rect2(von - sg * 0.5, sg), false, Color(1, 1, 1, clampf(0.80 - (zoom - 0.3) * 0.95, 0.26, 0.80)))
	for i in n:
		var w := t.winkel(i); var f: Color = t.pfade[i].farbe; var hb := PI / n; var pts := PackedVector2Array([von]); var cs := PackedColorArray([Color(f, 0.20)])
		for k in 9: pts.append(auf(Vector2.from_angle(w - hb + hb * 2.0 * k / 8.0) * rand * 1.06)); cs.append(Color(f, 0.03))
		ci.draw_polygon(pts, cs)
	# Seekarte: Strahlen der Windrose, Entfernungsringe
	var tusche := Color(0.78, 0.64, 0.40, 0.10)
	for i in 24: var v := Vector2.from_angle(TAU * i / 24.0); ci.draw_line(auf(v * 60.0), auf(v * rand * 1.06), Color(tusche, 0.13 if i % 4 == 2 else 0.05), 1.0, true)
	for r: float in [642.0, 984.0, 1358.0]: ci.draw_arc(von, r * zoom, 0, TAU, 128, Color(tusche, 0.20), 1.5, true); ci.draw_arc(von, (r + 9.0) * zoom, 0, TAU, 128, Color(tusche, 0.11), 1.0, true)
	if neblig(): zoom = maxf(zoom, _min())
	var auf_weg := {}; for id: String in _weg: auf_weg[id] = true
	var reicht := lesen or (_weg.size() <= h.punkte_frei() and h.gesperrt(ziel) == ""); var habe := {}; for id: String in h.baum: habe[id] = true
	_kanten(ci, t, habe, auf_weg, reicht); _kleine(ci, habe, auf_weg, reicht)
	for id: String in _rest: _knoten(ci, t, id, habe.has(id), auf_weg.has(id), reicht)
	if neblig(): _nebel(ci)
	# Namen erst nach allen Knoten, sonst verdecken Nachbarn den Text
	for id: String in _rest:
		var k: Dictionary = t.nodes[id]; if k.skill == "" or zoom < {"s1": 0.56, "s2": 0.33, "s3": 0.36}[id.get_slice("_", 1)] or not b.has_point(auf(k.pos)): continue
		var ult := id.ends_with("s3"); var gg := (62.0 if ult else 46.0) * _gross() * zoom; var unten: bool = ult and k.pos.y > 300.0; var gr := int(clampf((25 if ult else 21) * zoom, 17, 26)); var hell: bool = filter == "" or filter == "skill"
		_umriss(auf(k.pos) + Vector2(-140, gg + 18.0 + gr * 0.4 if unten else -gg - 7.0), Abilities.D[k.skill].name, gr, (Color(1.0, 0.90, 0.66) if habe.has(id) else Color(0.92, 0.90, 0.82)) * Color(1, 1, 1, 1.0 if hell else 0.5), 280)
	for i in n: _pfadname(t, i, b)

## Dichter werdender Ring um alles, was schon zu sehen ist
func _nebel(ci: Control) -> void:
	var von := auf(Vector2.ZERO); var ringe := [[735.0, 0.0], [815.0, 0.72], [900.0, 0.95], [2600.0, 0.97]]; var n := 72; var ton := Color(0.045, 0.060, 0.068)
	for i in ringe.size() - 1:
		for k in n:
			var o := func(q: Array, w: int) -> Vector2: var a := TAU * w / n; return von + Vector2.from_angle(a) * (float(q[0]) + (22.0 * sin(a * 7.0) + 14.0 * sin(a * 13.0 + 1.0)) * (1.0 if float(q[0]) < 1000.0 else 0.0)) * zoom
			ci.draw_polygon(PackedVector2Array([o.call(ringe[i], k), o.call(ringe[i], k + 1), o.call(ringe[i + 1], k + 1), o.call(ringe[i + 1], k)]), PackedColorArray([Color(ton, ringe[i][1]), Color(ton, ringe[i][1]), Color(ton, ringe[i + 1][1]), Color(ton, ringe[i + 1][1])]))

## Weit herausgezoomt steht der Name neben dem Ende des Pfads, samt der Endfaehigkeit
func _pfadname(t: SkillTree, i: int, b: Rect2) -> void:
	var v := Vector2.from_angle(t.winkel(i)); var f: Color = t.pfade[i].farbe.lightened(0.15); var sid: String = t.nodes["a%d_s3" % i].skill
	if neblig():
		var ng := int(clampf(33.0 * zoom, 18, 30)); var np := auf(v * 905.0) + Vector2(cos(v.angle()) * 60.0, 0)
		if b.grow_individual(-130.0, -28.0, -130.0, -34.0).has_point(np): _umriss(np - Vector2(200, 0), t.pfade[i].name, ng, f, 400, titelschrift); _umriss(np + Vector2(-200, ng * 0.95), t.pfade[i].text, maxi(int(ng * 0.66), 17), BONE, 400, kursiv)
		return
	if zoom < 0.36:
		var p := auf(v * SkillTree.RADIUS); var tg := 17 if t.pfade[i].name.length() > 11 and absf(v.x) < 0.9 else 20; var g := titelschrift.get_string_size(t.pfade[i].name, 0, -1, tg).x; var nm: String = Abilities.D[sid].name; var w := maxf(g, schrift.get_string_size(nm, 0, -1, 17).x)
		if absf(v.x) > 0.9: p = Vector2(clampf(p.x, w * 0.5 + 12.0, b.size.x - w * 0.5 - 12.0), p.y); _umriss(p + Vector2(-150, -52.0), t.pfade[i].name, 20, f, 300, titelschrift); _umriss(p + Vector2(-150, -33.0), nm, 17, BONE, 300)
		else:   # nach innen, dort ist zwischen den Enden Platz. Lange Namen brechen um
			if schrift.get_string_size(nm, 0, -1, 17).x > 132.0: var m := nm.rfind(" ", int(nm.length() * 0.62)); if m > 0: nm = nm.left(m) + "\n" + nm.substr(m + 1); w = maxf(g, schrift.get_multiline_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
			p.x -= signf(v.x) * (w * 0.5 + 30.0); p.y += 10.0 if v.y < 0.0 else -4.0 - (18.0 if "\n" in nm else 0.0)
			_umriss(p + Vector2(-150, 0), t.pfade[i].name, tg, f, 300, titelschrift); for zeile in nm.count("\n") + 1: _umriss(p + Vector2(-150, 19 + zeile * 18), nm.get_slice("\n", zeile), 17, BONE, 300)
		return
	var gr := int(clampf(33.0 * zoom, 19, 33)); var kl := maxi(int(gr * 0.66), 17); var q := auf(v * (SkillTree.RADIUS + 92.0)) + Vector2(cos(v.angle()) * 60.0, 24.0 + 30.0 * zoom if v.y > 0.2 else -gr * 1.3 if v.y < -0.2 else 6.0)
	if not b.grow(200.0).has_point(q): return
	_umriss(q - Vector2(200, 0), t.pfade[i].name, gr, f, 400, titelschrift); _umriss(q + Vector2(-200, gr * 0.9), t.pfade[i].text, kl, BONE, 400, kursiv)

## Alle Linien in wenigen Zeichenaufrufen: Schatten, offene Wege je Pfadfarbe, geplanter Weg, Gelerntes. Liegen in Baummassen vor.
func _kanten(ci: Control, t: SkillTree, habe: Dictionary, auf_weg: Dictionary, reicht: bool) -> void:
	var fuer := [t, Kapitel.jetzt, h.baum.hash(), _weg_fuer, _weg.size()]
	if fuer != _linien_fuer:
		_linien_fuer = fuer; var offen := {}; var da := {}; var plan := PackedVector2Array(); var alle := PackedVector2Array(); var gez := {}
		for a: String in t.nodes:
			var p: Vector2 = t.nodes[a].pos
			for c: String in t.links[a]:
				if gez.has(c) or (_tief(a) and _tief(c)): continue
				var q: Vector2 = t.nodes[c].pos; alle.append(p); alle.append(q); var f := t.farbe(a if t.nodes[a].pfad >= 0 else c)
				if (auf_weg.has(a) and (auf_weg.has(c) or habe.has(c))) or (auf_weg.has(c) and habe.has(a)): plan.append(p); plan.append(q); continue
				var ziel_: Dictionary = da if habe.has(a) and habe.has(c) else offen; var l: PackedVector2Array = ziel_.get(f, PackedVector2Array()); l.append(p); l.append(q); ziel_[f] = l
			gez[a] = true
		_linien = {"alle": alle, "offen": offen, "da": da, "plan": plan}
	var z := maxf(zoom, 0.42) / zoom; ci.draw_set_transform(bild().get_center() - mitte * zoom, 0.0, Vector2(zoom, zoom))
	ci.draw_multiline(_linien.alle, Color(0.01, 0.012, 0.015, 0.75), 6.0 * z, true)
	for f: Color in _linien.offen: ci.draw_multiline(_linien.offen[f], Color(0.50, 0.42, 0.30).lerp(f, 0.45) * Color(1, 1, 1, 0.8 if filter == "" else 0.4), 2.0 * z, true)
	for f: Color in _linien.da: ci.draw_multiline(_linien.da[f], f.darkened(0.15), 5.4 * z, true); ci.draw_multiline(_linien.da[f], f.lightened(0.55), 1.8 * z, true)
	if not _linien.plan.is_empty(): ci.draw_multiline(_linien.plan, GOLD if reicht else RED, 3.6 * z, true)
	ci.draw_set_transform(Vector2.ZERO)

func _umriss(p: Vector2, s: String, gr: int, c: Color, w: float, f: Font = null) -> void:
	var t := f if f else schrift; _feld.draw_string_outline(t, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, gr, 7, Color(0.01, 0.015, 0.02, 0.92 * c.a)); _feld.draw_string(t, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, gr, c)

## Kantenlaenge der Medaillons und ihrer Symbole
const MASS := {"klein": [38, 23], "mittel": [54, 32], "attribut": [52, 32], "gross": [72, 40], "regel": [100, 40], "synergie": [84, 42], "skill": [100, 62], "ult": [134, 76], "start": [128, 0]}
## Innenmass, Ecken und Drehung fuer gemalte Bilder im Medaillon
const FORM := {"gross": [0.440, 6, PI / 6.0], "regel": [0.390, 4, 0.0], "synergie": [0.440, 32, 0.0], "skill": [0.620, 4, PI / 4.0], "ult": [0.405, 16, 0.0]}
const MATTER := Color(0.30, 0.30, 0.33)
static func _form(k: Dictionary) -> String: return "ult" if k.skill != "" and Abilities.D[k.skill].has("ult") else k.art
## Aus der Ferne wachsen die Medaillons etwas mit, wichtige staerker
func _gross() -> float: return clampf(0.42 / zoom, 1.0, 1.30)
func _boost(art: String) -> float: return clampf(0.40 / zoom, 1.0, 1.22) if art in ["klein", "mittel", "attribut"] else _gross()
func _ton(id: String) -> Color: return Color.WHITE if filter == "" or filter == _kat[id] else MATTER

## Kleine Passive: Form und Farbe zeigen die Kategorie, das Symbol den Wert
func _kleine(ci: Control, habe: Dictionary, plan: Dictionary, reicht: bool) -> void:
	var sicht := bild().grow(30.0 * zoom); var fern := float(MASS.klein[0]) * zoom < 15.0; var mal := _boost("klein") * zoom; var c := bild().get_center() - mitte * zoom   # aus der Ferne zaehlt nur noch die Farbflaeche
	var schein := Stil.bild("fuellschein")
	for q: Array in _nach_form:
		var p: Vector2 = q[1] * zoom + c; if not sicht.has_point(p): continue
		var ka: String = q[2]; var g: float = q[3] * mal * (1.16 if ka == "angriff" else 1.0); var gr := Vector2(g, g); var hat := habe.has(q[0]); var f: Color = KAT[ka][1]; var ton := Color.WHITE if filter == "" or filter == ka else MATTER
		if hat or filter == ka: ci.draw_texture_rect(schein, Rect2(p - gr * 0.95, gr * 1.9), false, Color(f, 0.75 if hat else 0.45))
		if not hat and plan.has(q[0]): ci.draw_circle(p, g * 0.55, GOLD if reicht else RED, false, 2.0, true)
		if ka == "attribut": ci.draw_texture_rect(Stil.bild("k_attribut_an" if hat else "k_attribut"), Rect2(p - gr * 0.5, gr), false, ton)
		else: ci.draw_texture_rect(Stil.bild("form_" + ka + ("_an" if hat or fern else "")), Rect2(p - gr * 0.5, gr), false, (f.lightened(0.55 if fern else 0.25) if hat else f.darkened(0.12) if fern else f.lerp(Color(0.46, 0.40, 0.32), 0.42)) * ton)
	if fern: return
	for q: Array in _nach_bild:
		var p: Vector2 = q[1] * zoom + c; if sicht.has_point(p): Stil.symbol(ci, q[2], p + Vector2(0, zoom), q[3] * mal, (Color.WHITE if habe.has(q[0]) else Color(0.80, 0.80, 0.82)) * _ton(q[0]))

## Medaillon mit Bild. Gelernt leuchtet es, auf dem geplanten Weg traegt es einen Ring.
func _knoten(ci: Control, t: SkillTree, id: String, hat: bool, plan: bool, reicht: bool) -> void:
	var k: Dictionary = t.nodes[id]; var p := auf(k.pos); var art := _form(k); var m: Array = MASS[art]; var g: float = m[0] * zoom * _boost(k.art)
	if not bild().grow(g).has_point(p): return
	var f := t.farbe(id) if art != "attribut" else KAT.attribut[1] as Color; var gr := Vector2(g, g); var ton := _ton(id)
	# Faehigkeiten leuchten immer etwas, damit man sie zuerst sieht
	var schein := 0.75 if hat else 0.42 if k.skill != "" else 0.0; if filter != "" and filter == _kat[id]: schein = 0.7
	if schein > 0.0: ci.draw_texture_rect(Stil.bild("fuellschein"), Rect2(p - gr * 1.05, gr * 2.1), false, Color(f, schein * (1.0 if ton == Color.WHITE else 0.3)))
	# Erst das Bild, dann der Rahmen: sein Schatten liegt ueber dem Bild
	var n := str(h.belegung.attack) if art == "start" else Stil.knoten(k, t); var hell := (Color.WHITE if hat else Color(0.90, 0.90, 0.92) if k.skill != "" else Color(0.80, 0.80, 0.82)) * ton; var gemalt := g > 13.0 and Stil._da("kachel/" + n)
	if not gemalt: ci.draw_circle(p, g * (0.42 if art == "skill" else 0.38), Color(0.055, 0.042, 0.036).lerp(f, 0.30 if hat else 0.16) * ton, true, -1.0, true)
	elif art == "start": Stil.kachel_form(ci, n, p, g * 0.375, 40, 0.0)
	else: Stil.kachel_form(ci, n, p, g * float(FORM[art][0]), FORM[art][1], FORM[art][2], hell)
	var mb := Stil.bild("k_" + art + ("_an" if hat else "")); var mg := Vector2(g, g * mb.get_height() / mb.get_width()); ci.draw_texture_rect(mb, Rect2(p - mg * 0.5, mg), false, (Color.WHITE.lerp(f, 0.22) if hat else (Color(0.98, 0.98, 0.98) if k.skill != "" else Color(0.74, 0.74, 0.74)).lerp(f, 0.24)) * ton)
	if plan and not hat: ci.draw_circle(p, g * 0.55, GOLD if reicht else RED, false, 2.6, true)
	if art == "synergie" and k.has("paar"):
		for i in 2: ci.draw_arc(p, g * 0.52, PI * (0.5 + i), PI * (1.5 + i), 18, Color(t.pfade[k.paar[i]].farbe, 1.0 if hat else 0.7) * ton, 3.0 * maxf(zoom, 0.5), true)
	if g <= 13.0 or gemalt: return
	Stil.symbol(ci, Icons.symbolname(n), p, (56.0 if art == "start" else float(m[1])) * zoom * _boost(k.art), (Color.WHITE if hat else Color(0.86, 0.86, 0.88)) * ton)

const KEHR := Color(0.95, 0.45, 0.36)   # Kehrseite der Klasse
const ART := {"start": "Ursprung", "klein": "Kleiner Knoten", "mittel": "Mittlerer Knoten", "gross": "Großer Knoten", "regel": "Wesenszug, ändert die Regeln", "skill": "Schaltet eine Fähigkeit frei", "synergie": "Synergie zweier Pfade", "attribut": "Attribut"}
func _erklaerung(t: SkillTree, r: Rect2) -> void:
	var y := r.position.y; var x := r.position.x; var w := r.size.x; var k: Dictionary = t.nodes[ziel]; var hat: bool = ziel in h.baum
	titel_(Vector2(x, y + 26), h.name, 26); text(Vector2(x, y + 50), "%s, Stufe %d" % [h.titel(), h.stufe()], 17, MATT)
	var frei := h.punkte_frei(); if not lesen: rechts(Vector2(x + w, y + 28), str(frei), 32, TEAL if frei > 0 else MATT, Stil.schrift("fett")); rechts(Vector2(x + w, y + 50), "Punkte frei", 16, MATT)
	if not lesen: balken(Rect2(x, y + 62, w, 5), h.fortschritt(), GOLD)
	y += 88
	var iw := 0.0
	if k.art != "start": var u := Rect2(x, y, 72, 72); platz(u, 2 if k.skill != "" and Abilities.D[k.skill].has("ult") else -1); var kn := Stil.knoten(k, t); iw = 84.0; if not Stil.kachel(self, kn, u.get_center(), 59): symbol(Icons.symbolname(kn), u.get_center(), 54)
	var hh := absatz(Vector2(x + iw, y - 3), h.titel() if k.art == "start" else Texts.knotenname(k), 22, (KAT[_kat[ziel]][1] if k.art in ["klein", "mittel", "attribut"] and _kat.has(ziel) else t.farbe(ziel)).lightened(0.25), w - iw)
	hh += absatz(Vector2(x + iw, y + hh - 3), ART[k.art] + (": " + str(KAT[kategorie(k)][0]) if k.art in ["klein", "gross"] else "") + ("" if k.pfad < 0 else ". Pfad " + str(t.pfade[k.pfad].name)), 16, MATT, w - iw, kursiv); y += maxf(hh, iw - 10.0) + 8
	if k.art == "start":
		y += absatz(Vector2(x, y), SkillTree.quelle(h.baum_id()).text, 19, BONE, w) + 6; var ei := h.eigenheiten()
		for i in ei.size(): text(Vector2(x, y + 16), ei[i][0], 18, KEHR if i else TEAL, 0.0, Stil.schrift("fett")); y += 20; y += absatz(Vector2(x, y), ei[i][1], 17, BONE, w) + 6
		y += absatz(Vector2(x, y), "Jeder Pfad ist eine Spezialisierung. " + ("Weiter draußen liegt Nebel. Er weicht, wenn deine Geschichte weitergeht." if neblig() else "Die stärkste Fähigkeit liegt ganz außen. Zwischen Nachbarpfaden warten Synergien für alle, die mischen."), 18, BONE, w) + 8; if Kapitel.wert("ausbau"): y += absatz(Vector2(x, y), "%s: %s ausbauen, %d Punkte investiert" % [taste("interact"), Abilities.D[h.belegung.attack].name, h.ausbau_punkte(h.belegung.attack)], 17, GOLD, w)
	if k.skill != "":
		var a := h.wirksam(k.skill); y += absatz(Vector2(x, y), a.desc, 19, BONE, w) + 6
		for z: String in Texts.faehigkeit(a, h.blatt().base): y += absatz(Vector2(x, y), z, 17, TEAL, w)
		if hat:
			for s: String in h.belegung: if h.belegung[s] == k.skill: y += 6 + absatz(Vector2(x, y + 6), "Belegt: " + taste(s), 17, GOLD, w)
			y += 8; if Kapitel.wert("ausbau"): y += absatz(Vector2(x, y), "%s: Ausbauen, %d Punkte investiert" % [taste("interact"), h.ausbau_punkte(k.skill)], 17, GOLD, w)
	elif k.name != "" or k.extra.size() > 0:
		for z: String in Texts.knoten(k): y += absatz(Vector2(x, y), z, 19, BONE, w) + 3
	if k.has("paar"):
		y += 8
		for i: int in k.paar:
			var n := t.im_pfad(h.baum, i); y += absatz(Vector2(x, y), "%s: %d von %d Punkten" % [t.pfade[i].name, mini(n, SkillTree.SYNERGIE_BRAUCHT), SkillTree.SYNERGIE_BRAUCHT], 17, TEAL if n >= SkillTree.SYNERGIE_BRAUCHT else RED, w)
	y += 10
	if lesen: return
	if not hat:
		if not _weg.is_empty(): y += absatz(Vector2(x, y), "Kostet %d %s, der ganze Weg wird mitgenommen." % [_weg.size(), "Punkt" if _weg.size() == 1 else "Punkte"], 18, GOLD if _weg.size() <= frei else RED, w)
		if h.gesperrt(ziel) == "platz": y += absatz(Vector2(x, y + 4), "Dafür ist noch kein Platz frei. Plätze für Fähigkeiten öffnen sich, wenn die Geschichte weitergeht.", 18, GOLD, w) + 4
	elif k.art != "start": y += absatz(Vector2(x, y), "Gelernt." + ("" if t.darf_vergessen(h.baum, ziel) else " Andere Knoten hängen daran."), 17, MATT, w)
	# Verteilung ueber die Pfade
	var yy := size.y - 38.0 - t.pfade.size() * 24.0
	if y > yy - 22.0: return
	trenner(Vector2(x, yy - 6), w)
	for i in t.pfade.size():
		text(Vector2(x, yy + 14), t.pfade[i].name, 16, t.pfade[i].farbe); balken(Rect2(x + 130, yy + 5, w - 176, 7), t.im_pfad(h.baum, i) / (15.0 if neblig() else 40.0), t.pfade[i].farbe); rechts(Vector2(x + w, yy + 14), str(t.im_pfad(h.baum, i)), 16, BONE); yy += 24
