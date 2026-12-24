class_name Fx
## Gemalte Effekte. Jede Faehigkeit hat ein Wesen (Feuer, Wasser, Salz, Klang ...), daraus folgen Farben, Formen, Licht und was am Boden zurueckbleibt.
## Palette = [kalter Rand .. heisser Kern], Helligkeit, Form der Wolken (0 Flamme, 1 Rauch und Gischt), Art der Bodenwelle
const PALETTE := {
	"feuer": [["3a0f08", "a82a0c", "ee6212", "ffb03a", "fff0b4"], 1.7, 0, 1], "wasser": [["12323e", "1f5c6e", "4e97a0", "a9dad4", "f4fff9"], 1.0, 1, 2], "frost": [["2a3f66", "5f86b8", "a9cdea", "e2f3ff", "ffffff"], 1.1, 1, 2],
	"stahl": [["2c3644", "66788c", "b4c4d2", "eef4f8", "ffffff"], 1.15, 1, 0],
	"salz": [["6e6254", "a99b86", "d9cdb6", "f5eddb", "ffffff"], 1.1, 1, 0], "klang": [["5a2a0c", "a8581a", "e09038", "f8c878", "fff0cc"], 1.35, 1, 3], "licht": [["7a4310", "d98a2c", "ffbd5c", "ffe2a0", "fffaea"], 1.5, 1, 3],
	"gift": [["1c2a0c", "45631a", "86a62e", "c6dc68", "f2ffc0"], 0.95, 1, 0], "schatten": [["15111f", "2f2742", "554a70", "8a7fa6", "cfc8e2"], 0.85, 1, 0], "fluch": [["1a0f22", "43264f", "7a4c88", "b98cc4", "f0def4"], 1.1, 1, 0],
	"blut": [["1f0404", "5c0a0a", "a01a16", "d84a38", "ffb09a"], 1.0, 1, 0], "blitz": [["22305c", "4f6fd0", "93b4ff", "d8e6ff", "ffffff"], 1.8, 0, 3], "staub": [["4a3c2e", "7a6650", "a58d70", "c9b394", "e6d6bc"], 0.85, 1, 0], "netz": [["3a2a18", "6e5434", "a5875a", "cdb488", "eedfbe"], 0.9, 1, 0]}
## Wesen einer Faehigkeit aus ihren Merkmalen
static func wesen(a: Dictionary) -> String:
	var t: Array = a.get("tags", []); if "falle" in t and not "feuer" in t: return "netz"
	for q: Array in [["feuer", "feuer"], ["wasser", "wasser"], ["frost", "frost"], ["blitz", "blitz"], ["gift", "gift"], ["licht", "licht"], ["fluch", "fluch"], ["schatten", "schatten"], ["blut", "blut"], ["wucht", "klang"], ["ruf", "klang"], ["klinge", "stahl"], ["wurf", "stahl"], ["sturm", "staub"]]: if q[0] in t: return q[1]
	return "salz"
## Ohne Angabe entscheidet die Farbe
static func aus_farbe(c: Color) -> String:
	if c.s < 0.25: return "salz"
	var h := c.h; return "feuer" if h < 0.075 or h > 0.96 else ("klang" if h < 0.17 else ("gift" if h < 0.40 else ("wasser" if h < 0.62 else "fluch")))

static var _ramp := {}
static func farben(art: String) -> GradientTexture1D:
	if not _ramp.has(art): var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0]); g.colors = PackedColorArray((PALETTE[art][0] as Array).map(func(h: String) -> Color: return Color(h))); var t := GradientTexture1D.new(); t.gradient = g; t.width = 64; _ramp[art] = t
	return _ramp[art]
static func farbe(art: String, i := 2) -> Color: return Color(PALETTE[art][0][i])

# ------------------------------------------------------------------ Bausteine
static var _netz := {}
static func _teilchen(art: String, form: int) -> QuadMesh:
	var k := art + str(form); if _netz.has(k): return _netz[k]
	var q := QuadMesh.new(); q.size = Vector2(0.05, 0.22) if form == 2 else (Vector2(0.09, 0.15) if form == 3 else Vector2.ONE); var m := ShaderMaterial.new(); m.shader = preload("res://art/shaders/fx_malen.gdshader")
	m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("farben", farben(art)); m.set_shader_parameter("form", form); m.set_shader_parameter("hell", PALETTE[art][1]); m.set_shader_parameter("deckt", 0.75 if form in [0, 5] else 1.0); q.material = m; _netz[k] = q; return q
## Wolke aus gemalten Teilchen. o: n, leben, gr, v (m/s), auf (Schwerkraft), breit (Grad), richtung, punkte + weg (Startpunkte mit Richtungen), dicht (Deckkraft), dauer (0 = ein Stoss)
static func wolke(p: Node, at: Vector3, art: String, form: int, o := {}) -> CPUParticles3D:
	var g := CPUParticles3D.new(); g.mesh = _teilchen(art, form); g.amount = maxi(int(o.get("n", 12)), 1); var dauer: float = o.get("dauer", 0.0); g.lifetime = o.get("leben", 0.6); g.one_shot = dauer <= 0.0; g.explosiveness = 0.92 if dauer <= 0.0 else 0.0; g.lifetime_randomness = 0.35
	g.direction = o.get("richtung", Vector3.UP); g.spread = o.get("breit", 60.0); var v: float = o.get("v", 1.5); g.initial_velocity_min = v * 0.45; g.initial_velocity_max = v; g.gravity = Vector3(0, o.get("auf", 0.0), 0); g.damping_min = o.get("bremst", 0.0); g.damping_max = g.damping_min
	var gr: float = o.get("gr", 0.5); g.scale_amount_min = gr * 0.65; g.scale_amount_max = gr * 1.25; g.particle_flag_align_y = form in [2, 3]; g.color = Color(o.get("ton", Color.WHITE), o.get("dicht", 1.0)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.local_coords = false
	if o.has("punkte"): g.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS if o.has("weg") else CPUParticles3D.EMISSION_SHAPE_POINTS; g.emission_points = o.punkte; if o.has("weg"): g.emission_normals = o.weg; g.direction = Vector3.BACK
	var cu := Curve.new(); for q: Array in ([[0.0, 0.55], [0.35, 1.0], [1.0, 0.75]] if form in [0, 5] else ([[0.0, 0.4], [1.0, 1.25]] if form == 1 else [[0.0, 1.0], [0.6, 0.9], [1.0, 0.2]])): cu.add_point(Vector2(q[0], q[1]))
	g.scale_amount_curve = cu; p.add_child(g); g.global_position = at; g.emitting = true
	if dauer <= 0.0: g.finished.connect(g.queue_free)
	else: var tw := g.create_tween(); tw.tween_interval(maxf(dauer - g.lifetime * 0.5, 0.05)); tw.tween_property(g, "emitting", false, 0.0); tw.tween_interval(g.lifetime + 0.1); tw.tween_callback(g.queue_free)
	return g
## Punkte auf einem Kreis mit Richtung nach aussen, hoch = Anteil nach oben
static func _kranz(r: float, n: int, hoch := 0.15) -> Dictionary:
	var a := PackedVector3Array(); var b := PackedVector3Array(); for i in n: var w := TAU * (i + randf() * 0.8) / n; var v := Vector3(sin(w), 0, cos(w)); a.append(v * r * randf_range(0.8, 1.1)); b.append((v + Vector3.UP * hoch).normalized())
	return {"punkte": a, "weg": b}
static func _scheibe(r: float, n: int) -> PackedVector3Array:
	var a := PackedVector3Array(); for i in n: var w := randf() * TAU; var q := sqrt(randf()) * r; a.append(Vector3(sin(w) * q, 0, cos(w) * q))
	return a

static var _lichter := 0
## Aufleuchten, das auch die Kulisse trifft. Hoechstens vier zugleich
static func licht(p: Node, at: Vector3, art: String, kraft := 2.0, weite := 6.0, zeit := 0.45) -> void:
	if _lichter >= 4: return
	var l := OmniLight3D.new(); l.light_color = farbe(art, 2).lerp(farbe(art, 3), 0.4); l.light_energy = kraft; l.omni_range = weite; l.omni_attenuation = 1.2; l.shadow_enabled = false; p.add_child(l); l.global_position = at; _lichter += 1; l.tree_exited.connect(func() -> void: _lichter -= 1)
	var tw := l.create_tween(); if zeit > 1.0: l.light_energy = 0.0; tw.tween_property(l, "light_energy", kraft, 0.25); tw.tween_interval(zeit - 0.6)
	tw.tween_property(l, "light_energy", 0.0, minf(zeit, 0.4)).set_ease(Tween.EASE_IN); tw.tween_callback(l.queue_free)

static func _flat(parent: Node, at: Vector3, r: float, mode: int, art: String, time: float, wert := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * r * 2.0; mi.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("res://art/shaders/fx_flat.gdshader")
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("farben", farben(art)); m.set_shader_parameter("hell", PALETTE[art][1]); m.set_shader_parameter("stil", PALETTE[art][3]); m.set_shader_parameter("gross", r); for k: String in wert: m.set_shader_parameter(k, wert[k])
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.rotation.y = 0.0 if mode == 1 else randf() * TAU; parent.add_child(mi); mi.global_position = at + Vector3.UP * (0.07 if mode != 5 else 0.05)
	var tw := mi.create_tween(); tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, time); tw.tween_callback(mi.queue_free); return mi
## Was am Boden bleibt: Russ mit Glutnestern, Naesse, Flecken
static func rest(p: Node, at: Vector3, r: float, art: String, zeit := 3.5) -> void:
	if not art in ["feuer", "wasser", "blut", "gift", "frost"]: return
	_flat(p, at, r, 5, art, zeit, {"color": {"feuer": Color(0.045, 0.03, 0.025), "wasser": Color(0.10, 0.11, 0.12), "blut": Color(0.16, 0.02, 0.02), "gift": Color(0.12, 0.16, 0.04), "frost": Color(0.72, 0.82, 0.92)}[art], "strength": {"feuer": 0.72, "wasser": 0.42, "blut": 0.7}.get(art, 0.5), "hell": 1.0})

# ------------------------------------------------------------------ Wirkungen
## Welle nach aussen
static func ring(p: Node, at: Vector3, r: float, c: Color, art := "") -> void:
	if art == "": art = aus_farbe(c)
	if art == "netz": art = "staub"
	_flat(p, at, r, 0, art, clampf(0.40 + r * 0.035, 0.45, 0.85)); var n := clampi(int(r * 6.0), 8, 34); var k := _kranz(r * 0.32, n, 0.10); k.merge({"n": n, "v": r * 1.5, "bremst": r * 1.6, "breit": 9.0})
	match art:
		"feuer":
			k.merge({"gr": 0.42 + r * 0.10, "leben": 0.55, "auf": 1.6}); wolke(p, at + Vector3.UP * 0.35, art, 0, k); wolke(p, at + Vector3.UP * 0.4, art, 0, {"n": 5 + int(r * 2.0), "gr": 0.6 + r * 0.14, "v": 1.6 + r * 0.3, "leben": 0.6, "breit": 45.0}); wolke(p, at + Vector3.UP * 0.5, art, 2, {"n": 14, "v": 3.0 + r, "leben": 0.8, "auf": -5.0, "gr": 0.8}); wolke(p, at + Vector3.UP * 0.8, "staub", 1, {"n": 6, "gr": 0.7 + r * 0.15, "v": 0.9, "leben": 1.2, "auf": 0.7, "dicht": 0.35, "ton": Color(0.45, 0.42, 0.42)}); licht(p, at + Vector3.UP * 1.2, art, 2.6, 3.0 + r * 1.4, 0.5)
		"wasser", "frost":
			k.weg = PackedVector3Array(Array(k.weg).map(func(v: Vector3) -> Vector3: return (v + Vector3.UP * randf_range(0.5, 1.3)).normalized())); k.merge({"gr": 1.0, "leben": 0.6, "auf": -9.0}); k.v = 2.6 + r * 0.7; k.bremst = 0.0; wolke(p, at + Vector3.UP * 0.1, art, 2 if art == "wasser" else 3, k); var g := _kranz(r * 0.4, n, 0.12); g.merge({"n": n, "v": r * 1.3, "bremst": r * 1.4, "gr": 0.5 + r * 0.09, "leben": 0.65, "breit": 14.0, "dicht": 0.5}); wolke(p, at + Vector3.UP * 0.25, art, 1, g)
		"klang", "licht":
			wolke(p, at + Vector3.UP * 0.25, art, 2, {"n": n / 2, "v": 2.0 + r * 0.4, "leben": 0.7, "auf": -2.0 if art == "klang" else 1.0, "gr": 0.7, "breit": 70.0}); licht(p, at + Vector3.UP * 1.0, art, 1.5, 2.5 + r * 1.1, 0.45)
			if art == "klang": k.merge({"gr": 0.34 + r * 0.05, "leben": 0.7, "dicht": 0.5}); wolke(p, at + Vector3.UP * 0.12, "staub", 1, k)
		_: k.merge({"gr": 0.42 + r * 0.08, "leben": 0.75, "dicht": 0.6 if art in ["staub", "salz", "stahl"] else 0.8, "auf": 0.3}); wolke(p, at + Vector3.UP * 0.2, "staub" if art in ["salz", "stahl"] else art, 1, k); if art in ["fluch", "blitz"]: licht(p, at + Vector3.UP, art, 1.6, 2.5 + r, 0.4)
	if r > 1.5: rest(p, at, r * 0.72, art)

## Kreis am Boden: ruhig gezeichnet, als Warnung fuellt er sich bis zum Schlag. Ein Wesen laesst darin etwas brennen, quellen oder strudeln
static func zone(p: Node, at: Vector3, r: float, c: Color, time: float, warn: bool, art := "") -> Node3D:
	if art == "netz": wolke(p, at + Vector3.UP * 0.1, "staub", 1, {"n": 8, "gr": 0.5, "v": 1.4, "leben": 0.6, "dicht": 0.45, "punkte": _scheibe(r * 0.8, 10)}); return _flat(p, at, r, 7, art, maxf(time, 1.6))
	if art == "" or warn: return _flat(p, at, r, 4 if warn else 2, "klang", time, {"color": c.lerp(Color(0.80, 0.16, 0.07), 0.55) if warn else c.lerp(Color(0.95, 0.90, 0.78), 0.35), "hell": 1.0})
	var z := _flat(p, at, r, 6 if art == "wasser" else 2, art, time, {"color": farbe(art, 2 if art in ["licht", "klang", "gift"] else 3), "hell": 1.0, "strength": 0.85}); if time < 0.9: return z
	var fl := r * r
	match art:
		"feuer": wolke(z, at + Vector3.UP * 0.10, art, 5, {"dauer": time, "n": clampi(int(fl * 3.4), 14, 90), "gr": 0.78, "v": 0.35, "auf": 0.3, "leben": 0.85, "breit": 14.0, "punkte": _scheibe(r * 0.92, 60)}); wolke(z, at + Vector3.UP * 0.2, art, 2, {"dauer": time, "n": 10, "gr": 0.5, "v": 1.8, "auf": 0.6, "leben": 1.2, "breit": 25.0, "punkte": _scheibe(r * 0.9, 24)}); rest(p, at, r * 1.02, art, time + 3.0); licht(p, at + Vector3.UP * 1.0, art, 1.3, 2.0 + r * 1.5, time)
		"wasser": wolke(z, at + Vector3.UP * 0.12, art, 1, {"dauer": time, "n": clampi(int(fl * 0.8), 6, 26), "gr": 0.45, "v": 0.5, "leben": 0.8, "dicht": 0.5, "punkte": _scheibe(r * 0.95, 40)}); rest(p, at, r * 1.05, art, time + 3.0)
		"salz", "stahl": wolke(z, at + Vector3.UP * 4.5, art, 2, {"dauer": time, "n": clampi(int(fl * 1.1), 8, 40), "gr": 2.2, "v": 15.0, "richtung": Vector3(0.15, -1, 0.1), "breit": 2.0, "leben": 0.33, "punkte": _scheibe(r * 0.95, 60)}); wolke(z, at + Vector3.UP * 0.1, "staub", 1, {"dauer": time, "n": 14, "gr": 0.4, "v": 0.7, "leben": 0.5, "dicht": 0.5, "punkte": _scheibe(r * 0.9, 40)})
		"licht", "klang", "blitz": wolke(z, at + Vector3.UP * 0.1, art, 2, {"dauer": time, "n": clampi(int(fl * 0.9), 8, 34), "gr": 0.8, "v": 1.2, "leben": 1.5, "breit": 8.0, "punkte": _scheibe(r * 0.92, 50)}); licht(p, at + Vector3.UP * 1.3, art, 2.0, 2.0 + r * 1.4, time)
		_: wolke(z, at + Vector3.UP * 0.25, art, 1, {"dauer": time, "n": clampi(int(fl * 1.3), 10, 40), "gr": 1.9, "v": 0.45, "auf": 0.2, "leben": 1.8, "dicht": 0.62, "punkte": _scheibe(r * 0.88, 50)}); rest(p, at, r, art, time + 2.0)
	return z

static func _bahn(p: Node, a: Vector3, b: Vector3, w: float, mode: int, art: String, time: float, wert := {}) -> void:
	var v := b - a; var l := v.length(); if l < 0.1: return
	var mi := _flat(p, (a + b) * 0.5, 1.0, mode, art, time, wert); (mi.mesh as PlaneMesh).size = Vector2(w * 2.0, l); mi.global_position = (a + b) * 0.5; var z := -v / l; var x := Vector3.UP.cross(z); x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT; mi.basis = Basis(x, z.cross(x), z); (mi.material_override as ShaderMaterial).set_shader_parameter("mass", Vector2(l, w * 2.0))
## Warnstreifen vor einem Linienangriff
static func streifen(p: Node, at: Vector3, yaw: float, l: float, breit: float, c: Color, time: float) -> void: var o := at + Vector3.UP * 0.08; _bahn(p, o, o + Vector3(sin(yaw), 0, cos(yaw)) * l, breit, 8, "klang", time, {"color": c.lerp(Color(0.80, 0.16, 0.07), 0.55), "hell": 1.0})

## Der Schwung einer Klinge als Pinselzug
static func slash(p: Node, a: Actor, r: float, arc: float, side: int, c: Color, art := "stahl") -> void:
	if arc < 1.25: _stich(p, a, r, art); return
	var s := _flat(p, a.global_position, r, 1, art, 0.32, {"arc": minf(arc, 6.2), "strength": 1.0 if a.team == 0 else 0.7, "color": Color.WHITE.lerp(c, 0.18), "hell": minf(PALETTE[art][1], 1.3)})
	s.global_position = a.global_position + Vector3.UP * 1.0 + a.forward() * 0.15; s.rotation = Vector3(0.16, a.facing, 0.20 * side); s.scale.x = side
	if art in ["salz", "klang", "stahl"]: return
	var n := 12; var k := {"punkte": PackedVector3Array(), "weg": PackedVector3Array()}; for i in n: var v := a.forward().rotated(Vector3.UP, (float(i) / (n - 1) - 0.5) * minf(arc, 6.2)); k.punkte.append(v * r * 0.8); k.weg.append(v)
	k.merge({"n": n, "gr": 0.42, "v": 1.0, "leben": 0.45, "dicht": 0.75}); wolke(p, a.global_position + Vector3.UP * 0.95, art, PALETTE[art][2], k)

## Stoss nach vorn: ein schmaler Strich in Richtung der Spitze
static func _stich(p: Node, a: Actor, r: float, art: String) -> void:
	var von := a.global_position + Vector3.UP * 1.05 + a.forward() * 0.7; _bahn(p, von, a.global_position + Vector3.UP * 0.95 + a.forward() * r, 0.20, 9, art, 0.26, {"hell": minf(PALETTE[art][1], 1.3)})
	if PALETTE[art][2] == 0 or not art in ["salz", "klang", "stahl"]: wolke(p, a.global_position + Vector3.UP + a.forward() * r * 0.7, art, PALETTE[art][2], {"n": 8, "gr": 0.4, "v": 2.2, "leben": 0.4, "breit": 30.0, "richtung": a.forward(), "dicht": 0.75})
## Treffer: Splitter und ein Stoss Staub in der Farbe der Wirkung
static func burst(p: Node, at: Vector3, c: Color, n: int, dir := Vector3.UP) -> void:
	var t := Color.WHITE.lerp(c, 0.55); var d := (dir + Vector3.UP * 0.35).normalized(); wolke(p, at, "salz", 2, {"n": n, "gr": 0.62, "v": 4.2, "leben": 0.34, "auf": -7.0, "breit": 50.0, "richtung": d, "ton": t})
	if n >= 6: wolke(p, at, "salz", 1, {"n": 3 + n / 8, "gr": 0.34, "v": 1.2, "leben": 0.32, "breit": 80.0, "richtung": d, "dicht": 0.5, "ton": t})
static func dust(p: Node, at: Vector3) -> void: wolke(p, at + Vector3.UP * 0.12, "staub", 1, {"n": 7, "gr": 0.42, "v": 1.1, "leben": 0.6, "breit": 80.0, "dicht": 0.5})

static func _glow(c: Color, k := 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(c.r * k, c.g * k, c.b * k, 1.0); return m

static var _kugel: ShaderMaterial
## Ruhige Lichtkugel: Stabspitzen, Kerzen, Laternen
static func orb(c: Color, r: float) -> Node3D:
	if _kugel == null: _kugel = ShaderMaterial.new(); _kugel.shader = preload("res://art/shaders/fx_malen.gdshader"); _kugel.set_shader_parameter("form", 4)
	var n := Node3D.new(); var mi := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := r * 3.4
	for q: Array in [[-1, 1], [1, 1], [1, -1], [-1, 1], [1, -1], [-1, -1]]: st.set_color(c); st.set_uv(Vector2(q[0] * 0.5 + 0.5, 0.5 - q[1] * 0.5)); st.add_vertex(Vector3(q[0] * h, q[1] * h, 0))
	mi.mesh = st.commit(); mi.material_override = _kugel; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = h; n.add_child(mi); return n
## Fliegendes Geschoss: heller Kern, dahinter ein gemalter Schweif, Licht auf dem Boden
static func geschoss(art: String, r: float) -> Node3D:
	var n := orb(farbe(art, 2).lerp(farbe(art, 3), 0.35), r * 0.8); var form: int = PALETTE[art][2]; var g := CPUParticles3D.new(); g.mesh = _teilchen(art, form); g.amount = 26; g.lifetime = 0.34; g.local_coords = false; g.direction = Vector3.UP; g.spread = 180.0; g.initial_velocity_min = 0.1; g.initial_velocity_max = 0.7; g.gravity = Vector3(0, 0.8 if form == 0 else 0.0, 0); g.scale_amount_min = r * 2.6; g.scale_amount_max = r * 4.4; g.color = Color(1, 1, 1, 1.0 if form == 0 else 0.7); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cu := Curve.new(); cu.add_point(Vector2(0, 1.0)); cu.add_point(Vector2(1, 0.35)); g.scale_amount_curve = cu; n.add_child(g)
	if _lichter < 4 and PALETTE[art][1] > 1.05: var l := OmniLight3D.new(); l.light_color = farbe(art, 2); l.light_energy = 1.2; l.omni_range = 4.0; l.shadow_enabled = false; n.add_child(l); _lichter += 1; l.tree_exited.connect(func() -> void: _lichter -= 1)
	return n

## Bahn von a nach b
static func beam(p: Node, a: Vector3, b: Vector3, w: float, c: Color, time := 0.42, art := "") -> void:
	if art == "": art = aus_farbe(c)
	var l := a.distance_to(b); if l < 0.2: return
	var v := (b - a) / l; var k := {"punkte": PackedVector3Array(), "weg": PackedVector3Array()}; var n := clampi(int(l * 3.0), 6, 30); for i in n: k.punkte.append(v * l * (i + randf()) / n); k.weg.append((v + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.4), randf_range(-0.3, 0.3))).normalized())
	k.merge({"n": n, "gr": 0.45 + w * 0.35, "v": 3.0, "bremst": 5.0, "leben": 0.55, "breit": 10.0, "dicht": 0.9 if art == "feuer" else 0.6}); wolke(p, a, art, PALETTE[art][2], k); if w < 0.4: return
	_bahn(p, a, b, w * 1.25, 3, art, time); var s := k.duplicate(); s.gr = 0.9; s.v = 6.0; s.n = n / 2; s.erase("dicht"); s["auf"] = -3.0; wolke(p, a, art, 2, s)
	for i in 2: licht(p, a + v * l * (0.3 + 0.4 * i), art, 1.8, 5.0, time)
	if art in ["feuer", "wasser"]: for i in maxi(int(l / 2.4), 1): rest(p, Vector3(a.x, a.y - 0.8, a.z) + v * (1.2 + i * 2.4), w * 1.5 + 0.5, art)

static func bolt(p: Node, a: Vector3, b: Vector3, c: Color, art := "blitz") -> void:
	var von := a; var n := maxi(int(a.distance_to(b) / 0.34), 3)
	for i in range(1, n + 1):
		var zu := a.lerp(b, float(i) / n) + (Vector3(randf_range(-0.17, 0.17), randf_range(-0.17, 0.17), randf_range(-0.17, 0.17)) if i < n else Vector3.ZERO)
		beam_kurz(p, von, zu, farbe(art, 3)); if i < n and randf() < 0.28: var ast := zu + Vector3(randf_range(-0.35, 0.35), randf_range(-0.35, 0.1), randf_range(-0.35, 0.35)); beam_kurz(p, zu, ast, farbe(art, 2), 0.014); beam_kurz(p, ast, ast + Vector3(randf_range(-0.25, 0.25), -0.18, randf_range(-0.25, 0.25)), farbe(art, 2), 0.009)
		von = zu
	burst(p, b, farbe(art, 3), 8); licht(p, b, art, 1.8, 4.5, 0.25)

static func beam_kurz(p: Node, a: Vector3, b: Vector3, c: Color, dick := 0.028) -> void:
	var l := a.distance_to(b); if l < 0.05: return
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(dick, dick, l * 1.04); mi.mesh = bm; var m := _glow(c, 2.6); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); mi.global_position = (a + b) * 0.5
	if absf((b - a).normalized().y) < 0.99: mi.look_at(b)
	var tw := mi.create_tween(); tw.tween_property(m, "albedo_color:a", 0.0, 0.2); tw.tween_callback(mi.queue_free)

## Faecher nach vorn: Feuerstoss, Ruf, Fluch
static func cone(p: Node, a: Actor, r: float, arc: float, c: Color, art := "") -> void:
	if art == "": art = aus_farbe(c)
	var n := clampi(int(r * arc * 0.12), 10, 56); var k := {"punkte": PackedVector3Array(), "weg": PackedVector3Array()}; var o := a.forward() * 0.75
	for i in n: var v := a.forward().rotated(Vector3.UP, deg_to_rad(arc) * (randf() - 0.5) * 0.92); k.punkte.append(o + v * randf() * r * 0.18); k.weg.append((v + Vector3.UP * randf_range(-0.10, 0.06)).normalized())
	k.merge({"n": n, "v": r * 2.7, "bremst": r * 2.6, "leben": 0.62, "gr": 0.45 + r * 0.13, "breit": 3.0, "dicht": 1.0 if art == "feuer" else 0.7}); wolke(p, a.global_position + Vector3.UP * 0.95, art, PALETTE[art][2], k)
	var s := k.duplicate(); s.n = n / 2; s.gr = 0.9; s.v = r * 3.0; s["auf"] = -2.0; wolke(p, a.global_position + Vector3.UP * 1.0, art, 2, s); licht(p, a.global_position + a.forward() * r * 0.55 + Vector3.UP * 1.2, art, 2.4, r * 1.5, 0.5)
	if art == "feuer": rest(p, a.global_position + a.forward() * r * 0.55, r * 0.5, art)

## Jede Form einmal zeichnen, damit im Kampf nichts nachladen muss
static func aufwaermen(p: Node, at: Vector3, a: Actor) -> void:
	for f: int in [0, 1, 2, 3, 5]: wolke(p, at + Vector3.UP, "salz", f, {"n": 2})
	ring(p, at, 1.6, Color.WHITE, "feuer"); zone(p, at, 1.0, Color.WHITE, 0.3, true); slash(p, a, 1.5, 2.0, 1, Color.WHITE); beam(p, at + Vector3.UP, at + Vector3(2, 1, 0), 0.6, Color.WHITE, 0.3, "feuer"); beam_kurz(p, at, at + Vector3.ONE, Color.WHITE); p.add_child(geschoss("feuer", 0.1)); var g := p.get_child(-1) as Node3D; g.global_position = at; p.get_tree().create_timer(0.5).timeout.connect(g.queue_free)
