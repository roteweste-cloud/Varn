class_name Ort
extends Gebiet
## Ein Gebiet der Kampagne, ganz aus Kampagne.PLAN gebaut: Form, Aussehen, Leute, Dinge, Gegner, Ausgaenge.
## Plan: thema, mehr (Thema ueberschreiben), kreise [x, z, r, hoehe], wege [x, z, x2, z2, breite, h1, h2], felder [x, z, breite, tiefe, hoehe], loecher [x, z, r],
##   tore {name: Vector2}, bau [siehe Bauten], leute [wer, look, x, z, drehung, gespraech, text, ruhe, wenn], dinge [x, z, text, gespraech, wenn, zeichen, weite],
##   feinde [{liste: [[art, x, z]], wenn, danach, sicht, falle: [x, z, r], vor}], zonen [x, z, r, gespraech, wenn], lager [x, z], ausgaenge [x, z, text, ziel ("gebiet:tor" oder "karte"), wenn],
##   funde [x, z, text, gegenstand|"gold n"|"teil werk n", wenn], anfang (Gespraech beim ersten Betreten), musik, lampen [x, z], stille
var o: Dictionary
var t: Dictionary
var glocken: Array = []
var _zahl := Vector2i.ONE
var _tiefen := PackedFloat32Array()     # Abstand zum Rand, innen negativ
var _hoehen := PackedFloat32Array()
var _wegs := PackedFloat32Array()
var _z := RandomNumberGenerator.new()

func _einrichten() -> void:
	id = State.gebiet; o = Kampagne.PLAN[id]; t = Themen.hole(o.thema, o.get("mehr", {})); _z.seed = hash(id)
	var lo := Vector2.INF; var hi := -Vector2.INF
	for q: Array in _formen(): lo = lo.min(q[0]); hi = hi.max(q[1])
	grenze = Rect2(lo, hi - lo); feld = grenze.grow(10.0); raster = 0.7; stille = o.get("stille", "")
	tore = {"": Vector3.ZERO}; for n: String in o.tore: tore[n] = Vector3(o.tore[n].x, 0.0, o.tore[n].y)
	if not o.tore.has(""): tore[""] = tore[o.tore.keys()[0]]
	blick = float(o.get("blick", 135.0)); stufe_f = Kapitel.gegner(State.held().stufe()) * float(o.get("kraft", 1.0)) * float(Kapitel.mass(id)[0]); klang = o.get("klang", t.klang)
	_rechne(); for n: String in tore: tore[n].y = hoehe(tore[n].x, tore[n].z) + 0.3

## Allein oder zu zweit faengt kaum jemand Treffer ab, deshalb sind die Gegner dort etwas schwaecher.
## Der erste freie Ort trifft auf eine Gruppe, deren Baeume noch duenn sind, der zweite schon weniger
func _staerke() -> float: return super() * float([0.72, 0.72, 0.75, 0.95, 1.0, 1.0, 1.0][clampi(State.gruppe.size(), 0, 6)]) * float({"m1": 0.85, "m2": 0.93}.get(State.kapitel, 1.0))

func _formen() -> Array:
	var a := []
	for q: Array in o.get("kreise", []): a.append([Vector2(q[0] - q[2], q[1] - q[2]), Vector2(q[0] + q[2], q[1] + q[2])])
	for q: Array in o.get("felder", []): a.append([Vector2(q[0] - q[2] * 0.5, q[1] - q[3] * 0.5), Vector2(q[0] + q[2] * 0.5, q[1] + q[3] * 0.5)])
	for q: Array in o.get("wege", []): var b: float = q[4] * 0.5; a.append([Vector2(minf(q[0], q[2]) - b, minf(q[1], q[3]) - b), Vector2(maxf(q[0], q[2]) + b, maxf(q[1], q[3]) + b)])
	return a

# --- Form ---
## Abstand zum Rand und Hoehe an einem Punkt, aus allen Teilen verschmolzen
func _miss(p: Vector2) -> Vector3:
	var d := INF; var weg := 0.0; var su := 0.0; var h := 0.0
	for q: Array in o.get("kreise", []): var e := p.distance_to(Vector2(q[0], q[1])) - float(q[2]); d = minf(d, e); var w := exp(-1.7 * maxf(e, -4.0)); su += w; h += w * (float(q[3]) if q.size() > 3 else 0.0)
	for q: Array in o.get("felder", []):
		var v := (p - Vector2(q[0], q[1])).abs() - Vector2(q[2], q[3]) * 0.5; var e := Vector2(maxf(v.x, 0.0), maxf(v.y, 0.0)).length() + minf(maxf(v.x, v.y), 0.0); d = minf(d, e); var w := exp(-1.7 * maxf(e, -4.0)); su += w; h += w * (float(q[4]) if q.size() > 4 else 0.0)
	for q: Array in o.get("wege", []):
		var a := Vector2(q[0], q[1]); var b := Vector2(q[2], q[3]); var u := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0); var e := p.distance_to(a.lerp(b, u)) - float(q[4]) * 0.5
		d = minf(d, e); weg = maxf(weg, smoothstep(0.4, -0.9, e)); var w := exp(-1.7 * maxf(e, -4.0)); su += w; h += w * lerpf(float(q[5]) if q.size() > 5 else 0.0, float(q[6]) if q.size() > 6 else 0.0, u)
	for q: Array in o.get("loecher", []): d = maxf(d, float(q[2]) - p.distance_to(Vector2(q[0], q[1])))
	if not t.has("steil"): d += _ground.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.9
	return Vector3(d, h / maxf(su, 0.000001), weg)

func _rechne() -> void:
	_ground.seed = hash(id) % 9999; _ground.frequency = 0.07; _zahl = Vector2i(ceili(feld.size.x / raster) + 1, ceili(feld.size.y / raster) + 1); var n := _zahl.x * _zahl.y; _tiefen.resize(n); _hoehen.resize(n); _wegs.resize(n)
	for i in _zahl.x: for j in _zahl.y: var m := _miss(feld.position + Vector2(i, j) * raster); var k := i * _zahl.y + j; _tiefen[k] = m.x; _hoehen[k] = m.y; _wegs[k] = m.z
	var klippe: float = t.klippe if not t.has("wand") else 0.0; var roh := _hoehen.duplicate(); var glatt: bool = t.has("steil") or t.boden[0] == Themen.HOLZ
	for i in _zahl.x: for j in _zahl.y:
		var k := i * _zahl.y + j; var d := _tiefen[k]; var p := feld.position + Vector2(i, j) * raster; var h := roh[k]
		if not glatt: h += _ground.get_noise_2d(p.x, p.y) * 0.22 + _ground.get_noise_2d(p.x * 5.0, p.y * 5.0) * 0.03
		if d > 0.0:
			var hin := hinten(i, j); var auf := klippe * smoothstep(0.25, 1.9, d) * (0.75 + 0.5 * absf(_ground.get_noise_2d(p.x * 2.2 + 40.0, p.y * 2.2))) + d * 0.12 * signf(klippe); var ab := (3.2 if t.wasser < -5.0 else 2.4) * smoothstep(0.1, 1.6 if not t.has("steil") else 0.7, d) + (d * 0.9 if t.wasser < -5.0 else 0.0)
			h += auf * hin - ab * (1.0 - hin)
		_hoehen[k] = h
## 1 = der Rand liegt vom Betrachter aus hinten und darf aufragen, 0 = vorn, dort faellt er ab
func hinten(i: int, j: int) -> float:
	var a := _tiefen[mini(i + 1, _zahl.x - 1) * _zahl.y + j] - _tiefen[maxi(i - 1, 0) * _zahl.y + j]; var b := _tiefen[i * _zahl.y + mini(j + 1, _zahl.y - 1)] - _tiefen[i * _zahl.y + maxi(j - 1, 0)]; return smoothstep(0.0, 0.45, -(a + b) / maxf(Vector2(a, b).length(), 0.001) * 0.7071)
func _netz(a: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - feld.position.x) / raster, 0.0, _zahl.x - 1.001); var v := clampf((z - feld.position.y) / raster, 0.0, _zahl.y - 1.001); var i := int(u); var j := int(v); u -= i; v -= j; var k := i * _zahl.y + j
	return lerpf(lerpf(a[k], a[k + _zahl.y], u), lerpf(a[k + 1], a[k + _zahl.y + 1], u), v)
func hoehe(x: float, z: float) -> float: return _netz(_hoehen, x, z)
func rand(x: float, z: float) -> float: return _netz(_tiefen, x, z)

func _boden() -> Material:
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/ort_boden.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise())
	for q: Array in [["boden", t.boden[0]], ["weg", t.weg[0]], ["fels", t.fels[0]]]: m.set_shader_parameter(q[0] + "_tex", load("res://art/textures/%s_diffuse.jpg" % q[1])); m.set_shader_parameter(q[0] + "_nrm", load("res://art/textures/%s_nor_gl.jpg" % q[1]))
	for q: Array in [["boden_a", t.boden[1]], ["boden_b", t.boden[2]], ["weg_f", t.weg[1]], ["fels_f", t.fels[1]], ["nass", t.nass], ["muster", t.muster], ["tiefe", t.wasser if t.wasser > -5.0 else -1.2]]: m.set_shader_parameter(q[0], q[1])
	if t.has("ader"): m.set_shader_parameter("ader_f", t.ader[0]); m.set_shader_parameter("ader", t.ader[1])
	return m

func _terrain() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var fest := PackedVector3Array(); var pkt := PackedVector3Array()
	for i in _zahl.x: for j in _zahl.y:
		var k := i * _zahl.y + j; var v := Vector3(feld.position.x + i * raster, _hoehen[k], feld.position.y + j * raster); pkt.append(v); st.set_color(Color(_wegs[k], clampf(_tiefen[k] / 4.0, 0.0, 1.0), _z.randf())); st.set_uv(Vector2(v.x, v.z)); st.add_vertex(v)
	for i in _zahl.x - 1: for j in _zahl.y - 1:
		var a := i * _zahl.y + j; var di := [a, a + _zahl.y, a + 1, a + 1, a + _zahl.y, a + _zahl.y + 1]
		if minf(minf(_tiefen[a], _tiefen[a + 1]), minf(_tiefen[a + _zahl.y], _tiefen[a + _zahl.y + 1])) > 9.0: continue
		for k: int in di: st.add_index(k)
		if minf(minf(_tiefen[a], _tiefen[a + 1]), minf(_tiefen[a + _zahl.y], _tiefen[a + _zahl.y + 1])) < 0.9: for k: int in di: fest.append(pkt[k])
	st.generate_normals(); st.generate_tangents(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _boden(); _stat.add_child(mi)
	_koerper(fest); _umzaeunung()
func _koerper(f: PackedVector3Array) -> void: var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); c.shape = s; b.add_child(c); _stat.add_child(b)

## Unsichtbare Wand entlang der Randlinie. In Raeumen steht hinten eine gemauerte Wand, vorn eine Schwelle
func _umzaeunung() -> void:
	var f := PackedVector3Array(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var wand_: float = t.get("wand", 0.0); const LINIE := 0.3; var hat := false
	for i in _zahl.x - 1: for j in _zahl.y - 1:
		var e := [i * _zahl.y + j, (i + 1) * _zahl.y + j, (i + 1) * _zahl.y + j + 1, i * _zahl.y + j + 1]; var ort_ := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]; var s := []
		for k in 4:
			var a: float = _tiefen[e[k]] - LINIE; var b: float = _tiefen[e[(k + 1) % 4]] - LINIE; if (a < 0.0) == (b < 0.0): continue
			s.append(feld.position + (ort_[k] as Vector2).lerp(ort_[(k + 1) % 4], a / (a - b)) * raster)
		for k in range(0, s.size() - 1, 2):
			var p: Vector2 = s[k]; var q: Vector2 = s[k + 1]; var h: float = _hoehen[e[0]] if _tiefen[e[0]] < 0.3 else _hoehen[e[2]]; var ho := maxf(h, roh_hoehe(p)); _vier(f, p, q, ho - 4.0, ho + 7.0)
			if wand_ > 0.0:
				hat = true; var hin := hinten(i, j); var top := lerpf(0.35, wand_, smoothstep(0.35, 0.75, hin)); var g := PackedVector3Array(); _vier(g, p, q, ho - 0.6, ho + top); var au := (Vector2(q.y - p.y, p.x - q.x)).normalized() * 0.4; if rand(p.x + au.x, p.y + au.y) < rand(p.x - au.x, p.y - au.y): au = -au
				_vier(g, p + au, q + au, ho - 0.6, ho + top); for v: Vector3 in [Vector3(p.x, ho + top, p.y), Vector3(q.x, ho + top, q.y), Vector3(q.x + au.x, ho + top, q.y + au.y), Vector3(p.x, ho + top, p.y), Vector3(q.x + au.x, ho + top, q.y + au.y), Vector3(p.x + au.x, ho + top, p.y + au.y)]: g.append(v)
				for v in g: st.add_vertex(v)
	_koerper(f)
	if hat: st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = stoff(t.fels[0], t.fels[1].lightened(0.25), 0.4); _stat.add_child(mi)
func roh_hoehe(p: Vector2) -> float: return _miss(p).y
static func _vier(f: PackedVector3Array, p: Vector2, q: Vector2, u: float, ob: float) -> void: f.append_array([Vector3(p.x, u, p.y), Vector3(q.x, u, q.y), Vector3(q.x, ob, q.y), Vector3(p.x, u, p.y), Vector3(q.x, ob, q.y), Vector3(p.x, ob, p.y)])

func _umwelt(e: Environment, sonne: DirectionalLight3D) -> void:
	e.background_color = t.himmel; e.ambient_light_color = t.umgebung[0]; e.ambient_light_energy = t.umgebung[1]; sonne.light_color = t.sonne[0]; sonne.light_energy = t.sonne[1]; sonne.rotation_degrees = t.sonne[2]
	e.fog_light_color = t.dunst[0]; e.fog_density = t.dunst[1]; e.fog_height_density = 0.06 if t.wasser > -5.0 else 0.02; if t.has("wand"): e.fog_height_density = 0.0

# --- Ausstattung ---
var _farben := {}
func farbe(c: Color, rauh := 0.85) -> StandardMaterial3D:
	var k := "%s%s" % [c, rauh]; if not _farben.has(k): var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rauh; _farben[k] = m
	return _farben[k]
func leucht(c: Color, k := 2.0) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * k, c.g * k, c.b * k); return m
func stoffbahn(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.95; m.backlight_enabled = true; m.backlight = c * 0.35; m.albedo_texture = Materials.noise(); m.uv1_scale = Vector3(0.6, 0.6, 1); m.albedo_color = c * 1.5; return m
func dampf(p: Vector3, c: Color) -> void:
	var q := CPUParticles3D.new(); q.amount = 14; q.lifetime = 4.0; q.preprocess = 4.0; q.direction = Vector3.UP; q.spread = 12.0; q.gravity = Vector3(0.1, 0.5, 0); q.initial_velocity_min = 0.6; q.initial_velocity_max = 1.1; q.scale_amount_min = 0.7; q.scale_amount_max = 1.6; var me := SphereMesh.new(); me.radius = 0.35; me.height = 0.7; me.radial_segments = 8; me.rings = 4; var m := StandardMaterial3D.new(); m.albedo_color = Color(c, 0.30); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; me.material = m; q.mesh = me; q.position = p; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q)

func _bauen() -> void:
	if t.wasser > -5.0: wasser(t.wasser, t.get("wasser_f", Color(0.10, 0.27, 0.28)), t.get("wasser_t", Color(0.012, 0.045, 0.06)))
	if not t.has("wand"): nebel(2, 0.16, maxf(feld.size.x, feld.size.y))
	_bewuchs(); for q: Array in o.get("bau", []): if q.size() < 7 or Dialog.gilt(q[6]): Bauten.bau(self, q)
	for q: Array in o.get("lampen", []): Bauten.bau(self, ["lampe", q[0], q[1]])
	if t.has("wand"): for q: Array in o.get("kreise", []) + o.get("felder", []): _omni(Vector3(q[0], hoehe(q[0], q[1]) + 2.6, q[1]), t.lampe, 1.5, 9.0, false)

## Randbewuchs und Streugut nach Thema, je Art ein Zeichenaufruf
func _bewuchs() -> void:
	var frei_ := []; for n: String in o.tore: frei_.append(o.tore[n])
	for q: Array in o.get("bau", []) + o.get("ausgaenge", []).map(func(a: Array) -> Array: return ["", a[0], a[1]]) + o.get("leute", []).map(func(a: Array) -> Array: return ["", a[2], a[3]]) + o.get("dinge", []).map(func(a: Array) -> Array: return ["", a[0], a[1]]): frei_.append(Vector2(q[1], q[2]))
	for q: Array in t.rand + t.streu:
		var innen: bool = q in t.streu; var li := []; var tint: Color = q[6]
		for i in range(1, _zahl.x - 1): for j in range(1, _zahl.y - 1):
			var k := i * _zahl.y + j; var d := _tiefen[k]; if d > 3.0 or (d < -0.9 if not innen else d > -0.8): continue
			if not innen and (d < float(q[2]) or d > float(q[3])): continue
			if _z.randf() > float(q[1]) * (1.0 if not innen else 1.0 - _wegs[k]) * float(o.get("dichte", 1.0)): continue
			var hin := hinten(i, j); if q[7] and hin < 0.4: continue
			var p := feld.position + (Vector2(i, j) + Vector2(_z.randf(), _z.randf()) - Vector2(0.5, 0.5)) * raster; if frei_.any(func(v: Vector2) -> bool: return v.distance_to(p) < (1.9 if not innen else 1.0)): continue
			var g := _z.randf_range(q[4], q[5]) * (1.0 if innen or hin > 0.4 else 0.62); var y := hoehe(p.x, p.y) - 0.04; if t.wasser > -5.0 and y < t.wasser - 0.6 and q[0] != "pfosten": continue
			li.append(Transform3D(Basis(Vector3.UP, _z.randf() * TAU).rotated(Vector3(1, 0, _z.randf_range(-1, 1)).normalized(), _z.randf_range(-0.2, 0.2) if q[0] != "pfosten" else 0.0).scaled(Vector3.ONE * g), Vector3(p.x, y, p.y)))
		if not li.is_empty(): _saat(q[0], li, tint)
func _saat(n: String, li: Array, c: Color) -> void:
	match n:
		"tonne": menge("props/Barrel", li, {"tint": c, "salt": 0.1}); return
		"tau": menge("props/Rope_1", li, {"tint": c, "salt": 0.1}); return
		"lichtblume": _viele("stiel", li, farbe(Color(0.18, 0.30, 0.34))); _viele("glimm", li, leucht(c, 1.9)); _lichter(li, c); return
		"leuchtpilz": _viele("stiel", li, farbe(Color(0.5, 0.55, 0.5))); _viele("hut", li, leucht(c, 1.3)); _lichter(li, c); return
	_viele(n, li, _kristallstoff() if n == "kristall" else (stoff(Themen.FELS, c * 1.25, 0.5) if n in ["fels", "kiesel", "rippe"] else farbe(c)))
func _lichter(li: Array, c: Color) -> void: for i in range(0, li.size(), maxi(li.size() / 7, 1)): _omni((li[i] as Transform3D).origin + Vector3.UP * 0.7, c, 0.9, 3.6, false)
func _kristallstoff() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/salt_crystal.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); return m
func _viele(n: String, li: Array, m: Material) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Netze.mesh(n); mm.instance_count = li.size(); for i in li.size(): mm.set_instance_transform(i, li[i])
	var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = m; if n in ["halm", "kiesel", "glimm", "stiel"]: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stat.add_child(x)

# --- Leben ---
var _leute := {}
func _inhalt() -> void:
	if o.has("lager") and (o.lager.size() < 3 or Dialog.gilt(o.lager[2])): lager(_p(o.lager[0], o.lager[1]))
	for q: Array in o.get("dinge", []):
		var bed: String = q[4] if q.size() > 4 else ""; var i := Interact.neu(_p(q[0], q[1]), q[2], _rede.bind(q[3], null), Dialog.gilt.bind(bed) if bed != "" else Callable(), q[6] if q.size() > 6 else 0.4); i.zeichen = q[5] if q.size() > 5 else "punkt"; add_child(i)
	for q: Array in o.get("ausgaenge", []): _ausgang(q)
	for q: Array in o.get("funde", []): _fund(q)
	_frisch(); State.quest_neu.connect(func(_q: String) -> void: _alt = true); State.geaendert.connect(func() -> void: _alt = true)
	if o.has("anfang") and not State.flags.has("da_" + id) and Dialog.gilt(o.get("anfang_wenn", "")): _anfang.call_deferred()
	_nachholen.call_deferred()
	State.flags["kennt_" + id] = 1; State.flags["war_" + id] = 1; if Gebiete.D[id].has("hafen"): State.anker = id
func _p(x: float, z: float) -> Vector3: return Vector3(x, hoehe(x, z), z)
func _anfang() -> void:
	while hud.fade > 0.05: await get_tree().process_frame
	State.flags["da_" + id] = 1; await _rede(o.anfang, null)

func _ausgang(q: Array) -> void:
	var ziel: String = q[3]; var bed: String = q[4] if q.size() > 4 else ""; var i := Interact.neu(_p(q[0], q[1]), q[2], func() -> void: _hinaus(ziel), Dialog.gilt.bind(bed) if bed != "" else Callable(), 0.9); i.zeichen = "ausgang"; if ziel != "karte": i.ziel = ziel.get_slice(":", 0)
	add_child(i); var c: Color = Color(1.0, 0.82, 0.5) if ziel == "karte" else Color(0.7, 0.9, 1.0)
	var li := MeshInstance3D.new(); var me := TorusMesh.new(); me.inner_radius = 0.85; me.outer_radius = 0.92; me.rings = 28; me.ring_segments = 5; li.mesh = me; li.material_override = leucht(c, 0.9); li.position = _p(q[0], q[1]) + Vector3.UP * 0.05; li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; li.layers = 1 << 10 | 1; add_child(li)
	li.create_tween().set_loops().tween_property(li, "scale", Vector3(1.12, 1, 1.12), 1.4).set_trans(Tween.TRANS_SINE); if bed != "": li.visible = Dialog.gilt(bed); _bedingt.append([li, bed])
var _bedingt := []
func _hinaus(ziel: String) -> void:
	if Game.talking or _over: return
	if ziel == "karte": Reisekarte.oeffne(self)
	elif ziel == "land": reise(State.anker, "schiff")
	elif ziel == "weiter": var w := State.reiseziel; State.reiseziel = ""; reise(w.get_slice(":", 0), w.get_slice(":", 1))
	else: State.stunden += 1; reise(ziel.get_slice(":", 0), ziel.get_slice(":", 1) if ":" in ziel else "")

func _fund(q: Array) -> void:
	var fl := "f_%s_%d_%d" % [id, int(q[0]), int(q[1])]; if State.flags.has(fl): return
	var kiste := put("props/Chest_Wood", _p(q[0], q[1]), _z.randf() * 360.0, 0.9, Vector3.ZERO, true, {"wetness": 0.3, "salt": 0.1}) if not (q.size() > 5 and q[5] == "nackt") else null; var bed: String = q[4] if q.size() > 4 else ""
	var i := Interact.neu(_p(q[0], q[1]), q[2], Callable(), func() -> bool: return not State.flags.has(fl) and (bed == "" or Dialog.gilt(bed)), 0.5); i.tun = func() -> void:
		State.flags[fl] = 1; var w: PackedStringArray = str(q[3]).split(" "); Sfx.play("bruch" if kiste else "ton", i.global_position); if kiste: Fx.dust(self, i.global_position)
		match w[0]:
			"gold": State.gold += int(w[1]); Game.message.emit("%s Gold" % w[1], Hud.GOLD)
			"trank": State.traenke += int(w[1]); Game.message.emit("Ein Trank" if w[1] == "1" else "%s Tränke" % w[1], Hud.TEAL)
			"teil": State.gib_teil(w[1], int(w[2]))
			_: State.gib_stueck(w[0])
		_sichern()
	add_child(i)

## Leute und Gegner richten sich nach Bedingungen. Geprueft wird nach jedem Gespraech und jedem Auftrag
var _alt := false
func _frisch() -> void:
	_alt = false; var i := -1
	for q: Array in o.get("leute", []):
		i += 1; var k := "%s#%d" % [q[0], i]; var da: bool = (q.size() < 9 or Dialog.gilt(q[8])) and not Dialog.EIGEN.get(q[0], q[0]) in State.gruppe
		if not da and _leute.has(k): _leute.erase(k); npc_weg(q[0])
	i = -1
	for q: Array in o.get("leute", []):   # erst gehen alle, dann kommen die Neuen: dieselbe Figur kann an zwei Stellen stehen
		i += 1; var k := "%s#%d" % [q[0], i]; var da: bool = (q.size() < 9 or Dialog.gilt(q[8])) and not Dialog.EIGEN.get(q[0], q[0]) in State.gruppe
		if da and not _leute.has(k):
			_leute[k] = 1; npc_weg(q[0]); _npc(q[0], q[1], _p(q[2], q[3]), q[4], q[5], q[6], q[7] if q.size() > 7 and q[7] != "" else "Idle")
			if q[5] == "": _npcs[q[0]][1].queue_free(); _npcs[q[0]][1] = Node3D.new()
	for q: Array in _bedingt: q[0].visible = Dialog.gilt(q[1])
	var g := -1
	for f: Dictionary in o.get("feinde", []):
		g += 1; if _los.has(g) or State.flags.has("%s_g%d" % [id, g]) or not Dialog.gilt(f.get("wenn", "")): continue
		_los[g] = 1; if f.has("falle"): falle(g * 20, _p(f.falle[0], f.falle[1]), f.falle[2], f.liste)
		else: gruppe(g * 20, f.liste, float(f.get("sicht", 8.0)))
		if f.has("sofort"): for e: Actor in get_tree().get_nodes_in_group("team1"): e.alert = true
var _los := {}
func _gefallen(_a: Actor, nr: int) -> void:
	if nr < 0: return
	var g := nr / 20; var f: Dictionary = o.feinde[g]; for i in f.liste.size(): if not State.flags.has(_tot(g * 20 + i)): return
	State.flags["%s_g%d" % [id, g]] = 1; _alt = true
	if f.has("danach"): _spaeter(f.danach)
## Ein Boss gibt auf: Der Kampf zaehlt als gewonnen, seine Leute verschwinden, das Gespraech danach entscheidet
func ergibt_sich(a: Actor) -> void:
	for e: Actor in get_tree().get_nodes_in_group("team1"):
		if e == a or e.is_dead() or not e.alert: continue
		e.leide(e.max_hp * 9.0, a, "zustand")
	await get_tree().create_timer(0.9).timeout
	if is_instance_valid(a) and not a.is_dead(): a.invuln = 0.0; a.boden = 0.0; a.set_meta("friedlich", true); a.died.connect(func(_x: Actor) -> void: a.visible = false); Fx.dust(self, a.global_position); a.leide(a.max_hp * 9.0, party.leader(), "zustand")
## Die Posten: Die erste Niederlage je Kapitel hat schon jemand bezahlt. Er schreibt es auf
func _gnade() -> bool:
	var fl := "posten_" + State.kapitel; if State.flags.has(fl) or Kapitel.wert("klein"): return false
	State.flags[fl] = 1; State.flags["posten"] = int(State.flags.get("posten", 0)) + 1; _auferstehen(); return true
func _auferstehen() -> void:
	Game.talking = true; await create_tween().tween_property(hud, "fade", 1.0, 0.8).finished
	var tor: Vector2 = o.tore[""]; var i := 0
	for e: Actor in get_tree().get_nodes_in_group("team1"): if not e.is_dead(): e.alert = false; e.hp = e.max_hp; if e.brain is Meister: e.brain.neu_anfangen()
	for m in party.members: m.revive(1.0); m.hp = m.max_hp; var q := _boden_nahe(Vector3(tor.x + (i % 3 - 1) * 1.2, 0, tor.y + (i / 3) * 1.2)); m.global_position = Vector3(q.x, hoehe(q.x, q.z) + 0.2, q.z); i += 1
	Game.talking = false; await create_tween().tween_property(hud, "fade", 0.0, 0.8).finished; _rede("posten", null)
func _spaeter(d: String) -> void:
	var q := id + "|" + d; State.offen.append(q); await get_tree().create_timer(1.3).timeout
	while party.in_fight() or Game.talking: await get_tree().process_frame
	State.offen.erase(q); _rede(d, null)
## Wer mitten in einer Szene beendet hat, bekommt sie nach dem Laden noch einmal. Sonst bliebe die Geschichte stehen
func _nachholen() -> void:
	var li := State.offen.filter(func(q: String) -> bool: return q.get_slice("|", 0) == id); if li.is_empty() and State.weg == "": return
	while hud.fade > 0.05: await get_tree().process_frame
	await get_tree().process_frame
	for q: String in li:
		while party.in_fight() or Game.talking: await get_tree().process_frame
		State.offen.erase(q); await _rede(q.get_slice("|", 1), null)
	while Game.menu_open or Game.talking: await get_tree().process_frame
	if li.is_empty() and not _over: _weiter()

func _hirn(u: String) -> EnemyBrain: var d: Dictionary = Abilities.UNITS[u]; return Meister.new(d.meister) if d.has("meister") else super(u)

func _rede(d: String, n: Npc) -> void:
	await super(d, n)
	if _over:   # schon auf Reisen: die Folgeszene wartet hier auf die Rueckkehr
		if State.folge != "": State.offen.append(id + "|" + State.folge); State.folge = ""
		State.weg = ""; return
	_frisch(); await _weiter()
func _weiter() -> void:
	if State.folge != "":
		var f := State.folge; State.folge = ""; await get_tree().process_frame; await _rede(f, null)
	elif State.weg != "":
		var w := State.weg; State.weg = ""
		if w == "karte": Reisekarte.oeffne(self)
		elif w in ["weiter", "land"]: _hinaus(w)
		else: reise(w.get_slice(":", 0), w.get_slice(":", 1) if ":" in w else "")

func _ereignis(n: String) -> void:
	if n.begins_with("ton_"): Sfx.play(n.substr(4), party.leader().global_position)
	elif n == "heile": for m in party.members: m.hp = m.max_hp; m.revive(1.0) if m.is_dead() else null
	elif n == "werkbank": await _ruhe(); hud.add_child(Werkbank.neu(self))
	elif n == "laeuten": _laeute()
	elif n == "ende": await _ruhe(); get_tree().change_scene_to_file("res://ui/nachspiel.tscn")

func _laeute() -> void:
	Sfx.play("glocke_gross", party.leader().global_position)
	for g: Node3D in glocken:
		var tw := g.create_tween(); for k in 5: tw.tween_property(g, "rotation:z", (0.42 if k % 2 == 0 else -0.42) * (1.0 - k * 0.18), 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_property(g, "rotation:z", 0.0, 0.5)

## In einem Kampagnenlager redet man mit denen, die dabei sind
func _rasten() -> void:
	for m in party.members:
		if m.is_dead(): m.revive(1.0)
		m.hp = m.max_hp; m.power = maxf(m.power, 50.0); m.zust.clear(); for k: String in m.cds: m.cds[k] = 0.0
	State.traenke = maxi(State.traenke, 3); State.stunden += 8; _sichern(); Game.message.emit("Ausgeruht. Umlernen kostet hier nichts.", Hud.TEAL)
	var z := Lagerfeuer.naechstes(); if z != "": await _rede(z, null)
	await _rede("@lager", null); if not _over and State.flags.has("lager_menue"): State.flags.erase("lager_menue"); hud.menu.oeffne(0, true, party.active)

var _puls := 0.0
func _tick(d: float) -> void:
	for g: Node3D in glocken: pass
	_puls -= d; if _puls > 0.0 or _over: return
	_puls = 0.25; if _alt and not Game.talking: _frisch()
	for m in party.members:   # Sicherheitsnetz: niemand steht ausserhalb der Wand
		if rand(m.global_position.x, m.global_position.z) > 0.9 and not m.is_dead(): var q := _boden_nahe(m.global_position); m.global_position = Vector3(q.x, hoehe(q.x, q.z) + 0.2, q.z); m.velocity = Vector3.ZERO
	if Game.talking or party.in_fight() or hud.fade > 0.05: return
	var p := party.leader().global_position; var i := -1
	for q: Array in o.get("zonen", []):
		i += 1; var fl := "z_%s_%d" % [id, i]; if State.flags.has(fl) or Vector2(p.x, p.z).distance_to(Vector2(q[0], q[1])) > float(q[2]) or (q.size() > 4 and not Dialog.gilt(q[4])): continue
		State.flags[fl] = 1; _rede(q[3], null); return
