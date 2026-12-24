class_name Bauten
## Wahrzeichen und Einrichtung der Kampagnenorte. bau() liest einen Eintrag [Name, x, z, Drehung, Groesse, Zusatz] aus dem Plan.
## "p:Barrel" stellt ein fertiges Modell aus art/models/props auf, "v:..." eines aus village.
static func bau(g: Ort, q: Array) -> void:
	var n: String = q[0]; var yaw := float(q[3]) if q.size() > 3 else 0.0; var s := float(q[4]) if q.size() > 4 else 1.0; var x: Dictionary = q[5] if q.size() > 5 else {}
	var at := Vector3(q[1], g.hoehe(q[1], q[2]) + float(x.get("hoch", 0.0)), q[2])
	if n.begins_with("p:") or n.begins_with("v:"):
		g.put(("props/" if n[0] == "p" else "village/") + n.substr(2), at, yaw, s, x.get("neig", Vector3.ZERO), x.get("fest", s > 0.55 and not n.substr(2).left(4) in ["Rope", "Book", "Cand", "Scro", "Coin", "Bann", "Prop", "Bott", "Mug", "Pouc", "Tabl", "Chai"] or n in ["p:Table_Large", "v:Prop_Wagon"]), {"wetness": 0.25, "salt": 0.08, "tint": x.get("ton", Color(0.95, 0.92, 0.88))}); return
	var f := "_" + n; var k := Bauten.new(); if not k.has_method(f): push_error("Bauwerk unbekannt: " + n); return
	k.g = g; k.at = at; k.yaw = yaw; k.s = s; k.x = x; k.n = Node3D.new(); g._stat.add_child(k.n); k.n.position = at; k.n.rotation_degrees.y = yaw; k.n.scale = Vector3.ONE * s; k.call(f)

var g: Ort
var at: Vector3
var yaw: float
var s: float
var x: Dictionary
var n: Node3D
func _teil(me: Mesh, m: Material, p := Vector3.ZERO, dreh := Vector3.ZERO, gr := Vector3.ONE) -> MeshInstance3D: var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.position = p; mi.rotation_degrees = dreh; mi.scale = gr; n.add_child(mi); return mi
func _klotz(p: Vector3, gr: Vector3, m: Material, dreh := Vector3.ZERO) -> MeshInstance3D: var b := BoxMesh.new(); b.size = gr; return _teil(b, m, p, dreh)
func _saeul(p: Vector3, r0: float, r1: float, h: float, m: Material, dreh := Vector3.ZERO, seg := 14) -> MeshInstance3D: var c := CylinderMesh.new(); c.top_radius = r1; c.bottom_radius = r0; c.height = h; c.radial_segments = seg; c.rings = 1; return _teil(c, m, p, dreh)
func _kugel(p: Vector3, r: float, m: Material, gr := Vector3.ONE) -> MeshInstance3D: var c := SphereMesh.new(); c.radius = r; c.height = r * 2.0; c.radial_segments = 20; c.rings = 10; return _teil(c, m, p, Vector3.ZERO, gr)
func _fest(p: Vector3, gr: Vector3) -> void: g._solid(at + (p * s).rotated(Vector3.UP, deg_to_rad(yaw)), gr * s, deg_to_rad(yaw))
func _w(p: Vector3) -> Vector3: return at + (p * s).rotated(Vector3.UP, deg_to_rad(yaw))
func _ton(sonst: Color) -> Color: return x.get("ton", sonst)
func _holz(c := Color(0.42, 0.33, 0.25)) -> Material: return g.stoff(Gebiet.HOLZ, c, 0.8)
func _stein(c := Color(0.62, 0.60, 0.56)) -> Material: return g.stoff(Gebiet.STEIN, _ton(c), 0.4)
func _glueh(c: Color, k := 2.0) -> Material: return g.leucht(c, k)
func _licht(p: Vector3, kraft := 2.6, weit := 8.0, c: Variant = null) -> void: g._omni(_w(p), c if c != null else (x.licht if x.has("licht") else g.t.lampe), kraft, weit * maxf(s, 0.7), false)

# --- Haeuser ---
## Haus aus einer Riesenschale
func _schale() -> void:
	var c := _ton([Color(0.80, 0.66, 0.52), Color(0.72, 0.56, 0.47), Color(0.66, 0.64, 0.56), Color(0.78, 0.71, 0.60)][absi(int(at.x * 3.0 + at.z)) % 4]); _teil(Netze.kuppel(2.4, 2.5, [9, 7, 11][absi(int(at.x)) % 3], 0.09), g.stoff("ph_rock_wall_10", c, 0.35), Vector3(0, -0.15, 0), Vector3(6, 0, -5))
	_teil(Netze.dreh([Vector2(0.86, 0), Vector2(0.98, 0.1), Vector2(0.92, 0.22), Vector2(0.72, 0.16)], 20), _stein(Color(0.86, 0.78, 0.66)), Vector3(0, 0.95, 2.22), Vector3(80, 0, 0), Vector3(1, 1, 1.25)); _teil(Netze.kuppel(0.80, 1.35, 1, 0.0), _glueh(Color(0.06, 0.035, 0.02), 1.0), Vector3(0, -0.1, 1.95))
	for q: Array in [[-1.55, 1.25, 1.35], [1.5, 1.35, 1.4]]: _kugel(Vector3(q[0], q[1], q[2]), 0.20, _glueh(Color(1.0, 0.62, 0.28), 1.7), Vector3(1, 1, 0.6))
	_licht(Vector3(0, 1.5, 3.1), 2.2, 6.5); _fest(Vector3(0, 1.2, -0.1), Vector3(4.2, 3.0, 4.0))
## Schmales Haus der Terrassen: gestapelte Trommeln, oben eine Sichel
func _turmhaus() -> void:
	var m := _stein(Color(0.46, 0.50, 0.66)); var h := 0.0; var r := 1.5
	for i in int(x.get("stock", 3)):
		_saeul(Vector3(0, h + 1.2, 0), r, r * 0.9, 2.4, m, Vector3.ZERO, 10); _saeul(Vector3(0, h + 2.45, 0), r * 1.12, r * 1.06, 0.18, _stein(Color(0.70, 0.74, 0.90)), Vector3.ZERO, 10)
		for k in 5: var a := k * 0.62 - 0.55; if (k + i) % 3: _klotz(Vector3(sin(a) * r * 0.95, h + 1.35, cos(a) * r * 0.95), Vector3(0.26, 0.95, 0.16), _glueh(Color(0.60, 0.72, 1.0), 1.5), Vector3(0, rad_to_deg(a), 0))
		h += 2.5; r *= 0.80
	_teil(Netze.dreh([Vector2(r * 1.1, 0), Vector2(r * 0.7, 0.8), Vector2(0.12, 2.0), Vector2(0.0, 2.6)], 10), _stein(Color(0.30, 0.33, 0.52)), Vector3(0, h, 0)); _klotz(Vector3(0, 0.95, 1.46), Vector3(0.8, 1.9, 0.12), _glueh(Color(0.03, 0.03, 0.06), 1.0)); _licht(Vector3(0, 1.6, 2.4), 2.0, 7.0); _fest(Vector3(0, 2.0, 0), Vector3(2.6, 4.0, 2.6))
## Stadthaus aus dem Baukasten von Varn. b, t = Module zu zwei Metern, stock = Geschosse
func _haus() -> void:
	n.queue_free(); var b := int(x.get("b", 3)); var ti := int(x.get("t", 3)); var st := int(x.get("stock", 2)); var kopf := deg_to_rad(yaw); var o := {"salt": 0.10, "wetness": 0.35, "tint": _ton(Color(0.95, 0.90, 0.85))}; var heil: bool = x.get("heil", true)
	var unten := ["Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Wide_Round", "Wall_UnevenBrick_Window_Thin_Round"]; var oben := ["Wall_Plaster_WoodGrid", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Straight", "Wall_Plaster_Window_Thin_Round"]; var z := RandomNumberGenerator.new(); z.seed = int(at.x * 71.0 + at.z * 13.0)
	for e in st: for seite: Array in [[b, ti, 0.0], [ti, b, 90.0]]:   # vorn (+z) und rechts (+x), mehr sieht die Kamera nicht
		for i in int(seite[0]):
			var p := Vector3(-int(seite[0]) + 1.0 + i * 2.0, e * 3.0, float(seite[1])).rotated(Vector3.UP, deg_to_rad(float(seite[2])) + kopf); var tuer: bool = e == 0 and seite[2] == 0.0 and i == int(x.get("tuer", b / 2)); var w: String = "Wall_UnevenBrick_Door_Round" if tuer else ((unten if e == 0 else oben)[z.randi() % (3 if e == 0 else 4)])
			g.put("village/" + w, at + p, yaw + float(seite[2]), 1.0, Vector3.ZERO, false, o); var rein := Vector3(0, 0, -0.5).rotated(Vector3.UP, deg_to_rad(float(seite[2])) + kopf)
			if tuer: g.quader(at + p + rein * 0.9 + Vector3.UP * 1.2, Vector3(1.6, 2.4, 0.1), _holz(Color(0.34, 0.24, 0.18)), yaw)
			elif "Window" in w: g.quader(at + p + rein + Vector3.UP * 1.7, Vector3(1.7, 1.5, 0.05), g._fenster(heil and z.randf() < float(x.get("licht_an", 0.5))), yaw + float(seite[2]))
	g._solid(at + Vector3(0, 2.0, 0), Vector3(b * 2.0, 6.0, ti * 2.0), kopf); var kern := g.quader(at + Vector3(0, st * 1.5, 0), Vector3(b * 2.0 - 1.15, st * 3.0, ti * 2.0 - 1.15), g.stoff(Gebiet.STEIN, Color(0.30, 0.28, 0.27)), yaw); kern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var gr := Vector2i(clampi(mini(b, ti) * 2, 4, 8), clampi(maxi(b, ti) * 2, 4, 14)); var gibt := {4: [4, 6, 8], 6: [4, 6, 8, 10, 12, 14], 8: [8, 10, 12, 14]}; var lang := 4; for l: int in gibt[gr.x]: if l <= gr.y: lang = l
	g.put("village/Roof_RoundTiles_%dx%d" % [gr.x, lang], at + Vector3.UP * (st * 3.0), yaw + (90.0 if b > ti else 0.0), 1.0, Vector3.ZERO, false, {"salt": 0.08, "tint": x.get("dach", [Color(0.78, 0.60, 0.54), Color(0.62, 0.62, 0.66), Color(0.70, 0.56, 0.48)][z.randi() % 3])})
	if x.get("laterne", true): g.wandlaterne(at + Vector3(1.5, 2.0, ti + 0.15).rotated(Vector3.UP, kopf), yaw, false, 0.8)
## Zelt und Marktstand mit Tuch in Farbe
func _zelt() -> void:
	var c := _ton([Color(0.62, 0.22, 0.16), Color(0.20, 0.40, 0.42), Color(0.70, 0.52, 0.22), Color(0.36, 0.28, 0.46)][absi(int(at.x * 2.0 + at.z * 5.0)) % 4]); var m := g.stoffbahn(c)
	for q: Vector2 in [Vector2(-1.5, -1.2), Vector2(1.5, -1.2), Vector2(-1.5, 1.2), Vector2(1.5, 1.2)]: _saeul(Vector3(q.x, 1.1, q.y), 0.06, 0.05, 2.3 + (0.5 if q.y < 0 else 0.0), _holz())
	_teil(Netze.tuch(Vector3(-1.7, 2.6, -1.4), Vector3(1.7, 2.6, -1.4), Vector3(1.8, 2.05, 1.5), Vector3(-1.8, 2.05, 1.5), 0.24), m); _klotz(Vector3(0, 0.85, 0.7), Vector3(2.8, 0.09, 0.8), _holz()); _klotz(Vector3(0, 0.42, 0.72), Vector3(2.7, 0.82, 0.06), _holz(Color(0.34, 0.26, 0.2))); _fest(Vector3(0, 0.6, 0.7), Vector3(2.9, 1.2, 0.9)); _licht(Vector3(0, 1.7, 0.5), 1.6, 5.0)
## Hoher Mast mit Segel
func _mast() -> void:
	_saeul(Vector3(0, 4.2, 0), 0.20, 0.10, 8.6, _holz()); _saeul(Vector3(0, 6.6, 0), 0.08, 0.08, 4.6, _holz(), Vector3(0, 0, 90)); _saeul(Vector3(0, 2.2, 0), 0.08, 0.08, 4.8, _holz(), Vector3(0, 0, 90))
	_teil(Netze.tuch(Vector3(-2.2, 6.5, 0), Vector3(2.2, 6.5, 0), Vector3(2.35, 2.3, 0.7), Vector3(-2.35, 2.3, 0.7), -0.35), g.stoffbahn(_ton(Color(0.78, 0.70, 0.56)))); _fest(Vector3(0, 1.5, 0), Vector3(0.5, 3.0, 0.5))
	for a: float in [-1.0, 1.0]: _saeul(Vector3(a * 1.1, 3.9, 0.6), 0.018, 0.018, 8.0, _holz(Color(0.6, 0.5, 0.36)), Vector3(9, 0, a * 16))
## Schlot am Meeresgrund, qualmt und glueht
func _schlot() -> void:
	_teil(Netze.dreh([Vector2(1.3, -0.4), Vector2(0.9, 0.7), Vector2(0.62, 2.0), Vector2(0.5, 3.1), Vector2(0.56, 3.5), Vector2(0.40, 3.4), Vector2(0.3, 2.8)], 11), g.stoff("ph_rock_wall_10", _ton(Color(0.24, 0.24, 0.27)), 0.5)); _kugel(Vector3(0, 3.1, 0), 0.34, _glueh(x.get("licht", Color(1.0, 0.45, 0.18)), 2.4)); _licht(Vector3(0, 3.8, 0), 2.4, 8.0, x.get("licht", Color(1.0, 0.5, 0.25))); g.dampf(_w(Vector3(0, 3.5, 0)), x.get("rauch", Color(0.10, 0.12, 0.14))); _fest(Vector3(0, 1.2, 0), Vector3(1.6, 3.0, 1.6))
## Haengende Taucherglocke
func _tauchglocke() -> void:
	_teil(Netze.dreh([Vector2(1.7, 0.0), Vector2(1.72, 0.16), Vector2(1.5, 0.3), Vector2(1.35, 1.6), Vector2(0.95, 2.5), Vector2(0.25, 2.85), Vector2(0.0, 2.9)], 28), Materials.make("MI_Trim_Metal", {"wetness": 0.6, "tint": _ton(Color(0.62, 0.46, 0.30))}))
	for i in 3: _kugel(Vector3(sin(i * 0.8 - 0.8) * 1.36, 1.35, cos(i * 0.8 - 0.8) * 1.36), 0.24, _glueh(Color(1.0, 0.74, 0.40), 1.6), Vector3(1, 1, 0.6))
	_saeul(Vector3(0, 7.0, 0), 0.07, 0.07, 8.4, Materials.make("MI_Trim_Metal", {})); _licht(Vector3(0, 1.4, 2.4), 2.8, 8.0, Color(1.0, 0.76, 0.46)); _fest(Vector3(0, 1.4, 0), Vector3(2.8, 2.8, 2.8))

# --- Steine, Tore, Zeichen ---
func _saeule() -> void:
	_saeul(Vector3(0, 0.15, 0), 0.62, 0.56, 0.3, _stein()); _saeul(Vector3(0, 1.8 if not x.has("bruch") else 0.9, 0), 0.42, 0.38, 3.2 if not x.has("bruch") else 1.4, _stein()); if not x.has("bruch"): _klotz(Vector3(0, 3.5, 0), Vector3(1.1, 0.28, 1.1), _stein())
	_fest(Vector3(0, 1.5, 0), Vector3(0.95, 3.0, 0.95))
func _bogen() -> void:
	var br := float(x.get("breit", 3.4)); var m := _stein(); for a: float in [-1.0, 1.0]: _klotz(Vector3(a * br * 0.5, 1.5, 0), Vector3(0.75, 3.2, 0.85), m); _fest(Vector3(a * br * 0.5, 1.5, 0), Vector3(0.8, 3.4, 0.9))
	for i in 9: var w := PI * i / 8.0; _klotz(Vector3(cos(w) * br * 0.5, 3.1 + sin(w) * br * 0.30, 0), Vector3(0.62, 0.62, 0.86), m, Vector3(0, 0, rad_to_deg(w)))
func _rippen() -> void:
	  # Gang aus Rippenboegen
	var m := g.stoff("ph_rock_wall_10", _ton(Color(0.86, 0.78, 0.64)), 0.5); for i in int(x.get("zahl", 4)): for a: float in [-1.0, 1.0]: _teil(Netze.mesh("rippe"), m, Vector3(a * -2.3, 0, i * 2.2), Vector3(0, 0.0 if a > 0 else 180.0, 0), Vector3.ONE * 2.1); _fest(Vector3(a * -2.3, 1.0, i * 2.2), Vector3(0.5, 2.0, 0.5))
func _stele() -> void: _klotz(Vector3(0, 1.1, 0), Vector3(1.1, 2.3, 0.32), _stein(), Vector3(-3, 0, 1.5)); _klotz(Vector3(0, 0.08, 0), Vector3(1.6, 0.2, 0.8), _stein()); _fest(Vector3(0, 1, 0), Vector3(1.2, 2.0, 0.6)); if x.has("licht"): _klotz(Vector3(0, 1.3, 0.17), Vector3(0.7, 1.3, 0.02), _glueh(x.licht, 1.2)); _licht(Vector3(0, 1.4, 1.0), 1.6, 5.0, x.licht)
func _altar() -> void: _klotz(Vector3(0, 0.45, 0), Vector3(1.9, 0.9, 0.9), _stein()); _klotz(Vector3(0, 0.96, 0), Vector3(2.2, 0.14, 1.15), _stein(Color(0.78, 0.76, 0.70))); _fest(Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.15)); _licht(Vector3(0, 1.8, 0.5), 1.8, 5.0)
func _steinkreis() -> void: for i in 8: var a := TAU * i / 8.0; _teil(Netze.mesh("fels"), _stein(), Vector3(cos(a) * 2.4, 0, sin(a) * 2.4), Vector3(0, i * 47, 0), Vector3(0.8, 1.5 + 0.4 * sin(i * 2.1), 0.7)); _fest(Vector3(cos(a) * 2.4, 0.5, sin(a) * 2.4), Vector3(0.8, 1.0, 0.7))
func _fels() -> void: _teil(Netze.mesh("fels"), g.stoff("ph_rock_wall_10", _ton(g.t.fels[1]), 0.35), Vector3.ZERO, Vector3.ZERO, Vector3(2.0, 2.2, 1.8)); _fest(Vector3(0, 0.6, 0), Vector3(2.0, 1.8, 1.8))
func _kristall() -> void: g._crystals(at, int(x.get("zahl", 14)), s); n.queue_free()
func _brunnen() -> void: _teil(Netze.dreh([Vector2(1.4, 0), Vector2(1.45, 0.75), Vector2(1.2, 0.8), Vector2(1.15, 0.2), Vector2(0.0, 0.2)], 20), _stein()); _teil(Netze.dreh([Vector2(1.18, 0.52), Vector2(0.0, 0.52)], 20), _glueh(Color(0.10, 0.28, 0.30), 0.8)); _saeul(Vector3(0, 0.9, 0), 0.2, 0.14, 1.6, _stein()); _kugel(Vector3(0, 1.8, 0), 0.24, _stein()); _fest(Vector3(0, 0.6, 0), Vector3(2.5, 1.4, 2.5))
func _statue() -> void:
	_klotz(Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 1.4), _stein()); var f := CharacterBuilder.build(x.get("look", "pell")); f.position.y = 0.7; f.scale = Vector3.ONE * 1.5; n.add_child(f); for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false): mi.material_override = g.stoff(Gebiet.STEIN, _ton(Color(0.66, 0.66, 0.62)), 0.6)
	(f.get_node("Anim") as AnimationPlayer).play(x.get("haltung", "Idle")); (f.get_node("Anim") as AnimationPlayer).advance(0.4); (f.get_node("Anim") as AnimationPlayer).pause(); _fest(Vector3(0, 1.2, 0), Vector3(1.4, 2.6, 1.4))
## Glocke im Joch
func _glocke() -> void:
	var m := _holz(Color(0.36, 0.28, 0.22)) if not x.has("stein") else _stein(); for a: float in [-1.0, 1.0]: _klotz(Vector3(a * 1.5, 1.9, 0), Vector3(0.34, 3.9, 0.42), m); _fest(Vector3(a * 1.5, 1.5, 0), Vector3(0.5, 3.0, 0.6))
	_klotz(Vector3(0, 3.9, 0), Vector3(3.8, 0.36, 0.46), m); _fest(Vector3(0, 1.4, 0), Vector3(1.6, 2.4, 1.2)); g.glocken.append(g.glocke(_w(Vector3(0, 3.6, 0)), 2.3 * s, _ton(Color(0.85, 0.66, 0.42)))); _licht(Vector3(0, 1.4, 2.4), 2.6, 8.0)

# --- Einrichtung ---
func _tisch() -> void:
	_klotz(Vector3(0, 0.78, 0), Vector3(1.9, 0.09, 0.95), _holz()); for q: Vector2 in [Vector2(-0.8, -0.36), Vector2(0.8, -0.36), Vector2(-0.8, 0.36), Vector2(0.8, 0.36)]: _klotz(Vector3(q.x, 0.38, q.y), Vector3(0.09, 0.76, 0.09), _holz())
	_fest(Vector3(0, 0.45, 0), Vector3(1.9, 0.9, 0.95)); if x.has("kerze"): _saeul(Vector3(0.4, 0.92, 0), 0.05, 0.05, 0.2, _glueh(Color(0.9, 0.85, 0.7), 0.7)); _licht(Vector3(0.4, 1.3, 0), 1.5, 5.0)
func _langtisch() -> void: _klotz(Vector3(0, 0.80, 0), Vector3(float(x.get("lang", 6.0)), 0.12, 1.5), _holz()); _klotz(Vector3(0, 0.4, 0), Vector3(float(x.get("lang", 6.0)) * 0.8, 0.8, 0.5), _holz(Color(0.30, 0.22, 0.17))); _fest(Vector3(0, 0.5, 0), Vector3(float(x.get("lang", 6.0)), 1.0, 1.5)); _licht(Vector3(0, 2.0, 0), 2.6, 8.0)
func _regal() -> void:
	_klotz(Vector3(0, 1.15, -0.2), Vector3(2.0, 2.3, 0.06), _holz(Color(0.30, 0.22, 0.17))); for a: float in [-1.0, 1.0]: _klotz(Vector3(a, 1.15, 0), Vector3(0.08, 2.3, 0.45), _holz())
	var z := RandomNumberGenerator.new(); z.seed = int(at.x * 11.0 + at.z * 7.0); for e in 4:
		_klotz(Vector3(0, 0.12 + e * 0.6, 0), Vector3(2.0, 0.06, 0.45), _holz()); var px := -0.9
		while px < 0.85:
			var b := z.randf_range(0.06, 0.14); var h := z.randf_range(0.28, 0.46); if z.randf() < 0.85: _klotz(Vector3(px, 0.15 + e * 0.6 + h * 0.5, 0.02), Vector3(b * 0.9, h, 0.3), g.farbe([Color(0.42, 0.16, 0.12), Color(0.16, 0.26, 0.24), Color(0.46, 0.36, 0.20), Color(0.18, 0.18, 0.30), Color(0.52, 0.46, 0.36)][z.randi() % 5]))
			px += b + 0.01
	_fest(Vector3(0, 1.0, 0), Vector3(2.1, 2.2, 0.55))
func _bett() -> void: _klotz(Vector3(0, 0.3, 0), Vector3(1.2, 0.35, 2.2), _holz()); _klotz(Vector3(0, 0.55, 0.15), Vector3(1.1, 0.22, 1.8), g.farbe(_ton(Color(0.34, 0.22, 0.18)))); _klotz(Vector3(0, 0.62, -0.8), Vector3(0.9, 0.2, 0.42), g.farbe(Color(0.72, 0.68, 0.58))); _klotz(Vector3(0, 0.6, -1.1), Vector3(1.25, 1.1, 0.1), _holz()); _fest(Vector3(0, 0.4, 0), Vector3(1.2, 0.9, 2.2))
func _fass() -> void: g.put("props/Barrel", at, yaw, s); n.queue_free()
func _boot() -> void: g.schiff(at + Vector3(0, float(x.get("tief", -0.25)), 0), yaw, 4.6 * s, 1.7 * s, 0.8 * s, float(x.get("bruch", 0.0)), x.get("neig", Vector3(0, 0, 4)), 0.0, 1.0, _ton(Color(0.52, 0.42, 0.34)), int(at.x * 10.0) % 90 + 100); n.queue_free(); if x.get("fest", true): g._solid(at, Vector3(1.6, 1.6, 4.4) * s, deg_to_rad(yaw))
func _wrack() -> void: g.schiff(at + Vector3(0, -0.6, 0), yaw, 15.0 * s, 4.6 * s, 3.0 * s, float(x.get("bruch", 0.55)), x.get("neig", Vector3(0, 0, 16)), float(x.get("von", 0.0)), float(x.get("bis", 1.0)), _ton(Color(0.44, 0.40, 0.35)), int(at.z * 10.0) % 90 + 200); n.queue_free(); if x.get("fest", true): g._solid(at + Vector3.UP, Vector3(3.6, 4.0, 13.0) * s, deg_to_rad(yaw))
func _lampe() -> void:
	var c: Color = x.licht if x.has("licht") else g.t.lampe; _saeul(Vector3(0, 1.3, 0), 0.07, 0.05, 2.6, _holz() if g.t.lampe.r > 0.9 else _stein(Color(0.4, 0.44, 0.6))); _kugel(Vector3(0, 2.72, 0), 0.19, _glueh(c, 2.4)); _licht(Vector3(0, 2.6, 0.2), 3.0, 8.5, c); _fest(Vector3(0, 1.2, 0), Vector3(0.3, 2.4, 0.3))
func _feuer() -> void:
	for i in 7: var a := TAU * i / 7.0; _teil(Netze.mesh("kiesel"), _stein(), Vector3(cos(a) * 0.55, -0.05, sin(a) * 0.55), Vector3(0, i * 60, 0), Vector3.ONE * 0.4)
	for i in 3: _saeul(Vector3(0, 0.12, 0), 0.07, 0.06, 0.9, _holz(Color(0.2, 0.14, 0.1)), Vector3(82, i * 60, 0))
	_kugel(Vector3(0, 0.3, 0), 0.2, _glueh(Color(1.0, 0.45, 0.14), 2.6), Vector3(1, 1.6, 1)); _licht(Vector3(0, 0.9, 0), 3.2, 8.5, Color(1.0, 0.58, 0.28))
func _baum() -> void:
	var m := _holz(_ton(Color(0.34, 0.28, 0.23))); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var z := RandomNumberGenerator.new(); z.seed = int(at.x * 31.0 + at.z); Netze._ast(st, Vector3.ZERO, Vector3(0.1, 1, 0.05).normalized(), 1.8, 0.24, 4, z); st.generate_normals(); _teil(st.commit(), m); _fest(Vector3(0, 1, 0), Vector3(0.5, 2.0, 0.5))
	if x.has("laub"): for i in 6: _teil(Netze.mesh("busch"), g.farbe(x.laub), Vector3(z.randf_range(-1.1, 1.1), z.randf_range(2.4, 3.8), z.randf_range(-1.1, 1.1)), Vector3(0, i * 60, 0), Vector3.ONE * z.randf_range(1.2, 1.9))
func _zaun() -> void:
	for i in int(x.get("zahl", 5)): _klotz(Vector3(i * 1.2, 0.5, 0), Vector3(0.12, 1.1, 0.12), _holz())
	var l := (int(x.get("zahl", 5)) - 1) * 1.2; for h: float in [0.45, 0.85]: _klotz(Vector3(l * 0.5, h, 0), Vector3(l, 0.09, 0.06), _holz())
	_fest(Vector3(l * 0.5, 0.6, 0), Vector3(l, 1.2, 0.3))
func _fahne() -> void: _saeul(Vector3(0, 1.9, 0), 0.06, 0.04, 3.9, _holz()); _teil(Netze.tuch(Vector3(0, 3.7, 0), Vector3(1.4, 3.6, 0.1), Vector3(1.3, 2.4, 0.15), Vector3(0, 2.5, 0), 0.10), g.stoffbahn(_ton(Color(0.20, 0.42, 0.42))))
func _treppe() -> void:
	for i in 5: _klotz(Vector3(0, 0.1 + i * 0.18, -i * 0.42), Vector3(float(x.get("breit", 2.4)), 0.2, 0.46), _stein())
	_fest(Vector3(0, 0.5, -1.2), Vector3(float(x.get("breit", 2.4)), 1.4, 1.6))
func _spiegel() -> void: _klotz(Vector3(0, 1.1, 0), Vector3(1.0, 2.1, 0.1), Materials.make("MI_Trim_Metal", {"tint": Color(0.7, 0.55, 0.35)})); _klotz(Vector3(0, 1.1, 0.06), Vector3(0.8, 1.85, 0.02), _glueh(Color(0.55, 0.72, 0.78), 0.9)); _fest(Vector3(0, 1, 0), Vector3(1.0, 2.0, 0.3))
func _wasserwand() -> void:
	  # stehendes Meer
	var m := g.leucht(Color(0.10, 0.42, 0.48), 0.8); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.55; _klotz(Vector3(0, 3.0, 0), Vector3(float(x.get("breit", 8.0)), 7.0, 0.3), m); _fest(Vector3(0, 2, 0), Vector3(float(x.get("breit", 8.0)), 4.0, 0.6))
func _seil() -> void:
	var l := float(x.get("lang", 5.0)); _saeul(Vector3(l * 0.5, 0.9, 0), 0.07, 0.07, l, _holz(Color(0.66, 0.54, 0.36)), Vector3(0, 0, 90)); for a: float in [0.0, l]: _saeul(Vector3(a, 0.5, 0), 0.14, 0.12, 1.2, _holz())
	_fest(Vector3(l * 0.5, 0.7, 0), Vector3(l, 1.2, 0.25))
func _pfeiler() -> void:
	_saeul(Vector3(0, 4.0, 0), 1.3, 1.0, 8.4, _stein(Color(0.74, 0.72, 0.66)), Vector3.ZERO, 12); for i in 4: _teil(Netze.dreh([Vector2(1.25, 0), Vector2(1.45, 0.12), Vector2(1.25, 0.24)], 12), _stein(Color(0.60, 0.56, 0.48)), Vector3(0, 0.4 + i * 1.9, 0))
	_fest(Vector3(0, 2, 0), Vector3(2.3, 4.0, 2.3)); if x.has("licht"): _kugel(Vector3(0, 1.8, 1.25), 0.3, _glueh(x.licht, 2.0)); _licht(Vector3(0, 1.8, 2.2), 2.2, 7.0, x.licht)
