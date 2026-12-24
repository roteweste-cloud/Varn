class_name Kulisse
extends Node3D
## Zeigt das vorab gerechnete Bild eines Orts. Kacheln rund um die Kamera werden im Hintergrund geladen und wieder abgelegt.
## Entsteht in tools/kulisse/ (rechne.py, finish.py, packe.py).
const S := 0.766044443
const C := 0.642787610
const Q := 0.707106781
const RECHTS := Vector3(Q, 0, -Q)
const HOCH := Vector3(-S * Q, C, -S * Q)
const VOR := Vector3(-C * Q, -S, -C * Q)
var ort: Dictionary
var pfad := ""
var kamera: Camera3D
var _da := {}          # Kachel -> MeshInstance3D
var _laeuft := {}      # Kachel -> true
var _fertig: Array = []
var _mutex := Mutex.new()
var _gibt := {}
const PLANE := 1       # so viele Kacheln ueber den Bildrand hinaus

static func hat(ort_: String) -> bool: return FileAccess.file_exists("res://art/kulisse/%s/ort.json" % ort_)
static func auf_schirm(p: Vector3) -> Vector2: return Vector2(p.dot(RECHTS), p.dot(HOCH))

func _init(pfad_: String) -> void:
	pfad = pfad_; ort = JSON.parse_string(FileAccess.get_file_as_string(pfad + "/ort.json"))
	for q: Array in ort.kacheln: _gibt[Vector2i(int(q[1]), int(q[0]))] = true
	RenderingServer.global_shader_parameter_set("kul_schalter", Vector3.ONE)
	var im := Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes(pfad + "/grund.kul")); _karte = ImageTexture.create_from_image(im); var g: Array = ort.grund
	RenderingServer.global_shader_parameter_set("kul_grund", _karte); RenderingServer.global_shader_parameter_set("kul_feld", Vector4(g[0], g[1], g[2] / g[3], g[2] / g[4]))

var _karte: ImageTexture
var licht_an := Vector3.ONE   # Hauptlicht, Laternen, Schaltlicht (Kailaterne)
var _zeit := 0.0
var _lampen: Array = []
## Nur die drei Laternen nahe der Bildmitte leuchten wirklich, jede weitere kostet auf jedem Bildpunkt. Am Rand blenden sie weich aus, ihr Schein am Boden steckt ohnehin im Bild
func _naechste() -> void:
	if kamera == null: return
	var m := kamera.global_position; m += VOR * (m.y / S); var l := []; for q: Array in _lampen: l.append([m.distance_to((q[0] as Node3D).position), q])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var grenze := minf(9.0, l[3][0]) if l.size() > 3 else 9.0
	for i in l.size(): var o: OmniLight3D = l[i][1][0]; var k := clampf((grenze - float(l[i][0])) / 1.5, 0.0, 1.0); o.visible = i < 3 and k > 0.01; o.light_energy = l[i][1][1] * k
const SCHICHT := 16           # eigene Schicht, damit Lampen fuer Figuren das Bild nicht doppelt beleuchten
## Sonne und Farbkurve genau wie im Bild. Reinhard, weil der Shader der Kulisse sie zuruecrechnet
func umwelt(e: Environment, s: DirectionalLight3D) -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	var l: Dictionary = ort.plan.licht; var weg := Vector3(l.weg[0], l.weg[1], l.weg[2]); var f: Array = l.farbe; var k: float = l.kraft * ort.belichtung / PI
	e.background_color = Color.BLACK; e.ambient_light_energy = 0.0; e.tonemap_mode = Environment.TONE_MAPPER_REINHARDT; e.tonemap_white = ort.weiss; e.tonemap_exposure = 1.0; e.ssao_enabled = false; e.fog_enabled = false; e.adjustment_enabled = false
	e.glow_intensity = 0.35; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.6
	s.basis = Basis.looking_at(weg, Vector3.UP); s.light_color = Color(f[0], f[1], f[2]).linear_to_srgb(); s.light_energy = k; s.directional_shadow_max_distance = 62.0; s.shadow_blur = 1.0; s.shadow_normal_bias = 1.0; s.shadow_bias = 0.05
	RenderingServer.global_shader_parameter_set("kul_sonne", k * -weg.y * (f[0] * 0.2126 + f[1] * 0.7152 + f[2] * 0.0722))
	# Laternen beleuchten nur die Figuren, im Bild stecken sie schon
	for q: Array in ort.plan.lampen: if q[4] == "flacker":
		var o := OmniLight3D.new(); o.position = Vector3(q[0], q[1], q[2]); o.light_color = Color(1.0, 0.62, 0.30); o.light_energy = clampf(float(q[3]) / 40.0, 0.4, 2.2); o.omni_range = 5.5; o.light_cull_mask = 0xFFFFF & ~SCHICHT; o.visible = false; add_child(o); _lampen.append([o, o.light_energy])

## Alles laden, was die Kamera beim ersten Bild sieht. Danach laedt _process nach
func _leben() -> void:
	var p: Dictionary = ort.plan; var f: Array = ort.feld
	for q: Array in p.get("rauch", []):
		if auf_schirm(Vector3(q[0], q[1], q[2])).y > float(f[3]) + 1.0: continue
		var g := GPUParticles3D.new(); g.amount = 22; g.lifetime = 7.0; g.preprocess = 7.0; g.position = Vector3(q[0], q[1], q[2]); var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.25, 1, -0.15); pm.spread = 9.0; pm.initial_velocity_min = 0.5; pm.initial_velocity_max = 0.8; pm.gravity = Vector3(0.10, 0.02, -0.07); pm.scale_min = 0.7; pm.scale_max = 1.3; pm.angle_min = 0.0; pm.angle_max = 360.0; pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.35; pm.turbulence_noise_scale = 3.0
		var k := Curve.new(); k.add_point(Vector2(0, 0.25)); k.add_point(Vector2(1, 1.0)); var kt := CurveTexture.new(); kt.curve = k; pm.scale_curve = kt; var v := Gradient.new(); v.offsets = PackedFloat32Array([0.0, 0.15, 1.0]); v.colors = PackedColorArray([Color(0.62, 0.52, 0.48, 0.0), Color(0.60, 0.51, 0.48, 0.20), Color(0.72, 0.60, 0.54, 0.0)]); var vt := GradientTexture1D.new(); vt.gradient = v; pm.color_ramp = vt; g.process_material = pm
		var qm := QuadMesh.new(); qm.size = Vector2(1.7, 1.7); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.vertex_color_use_as_albedo = true; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.billboard_keep_scale = true; var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.5, 0.0); var gg := Gradient.new(); gg.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); gt.gradient = gg; sm.albedo_texture = gt; qm.material = sm; g.draw_pass_1 = qm; g.visibility_aabb = AABB(Vector3(-5, -1, -6), Vector3(10, 10, 10)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
func fuelle() -> void:
	_leben()
	for k: Vector2i in _noetig(0): _da[k] = _zeige(k, _lies(k))

func _noetig(plus: int) -> Array:
	if kamera == null: return []
	var gr := get_viewport().get_visible_rect().size; var hoch := kamera.size * 0.5; var breit := hoch * gr.x / maxf(gr.y, 1.0); var m := auf_schirm(kamera.global_position); var je: float = ort.stueck / ort.ppm; var f: Array = ort.feld
	var a := Vector2i(floori((m.x - breit - f[0]) / je) - plus, floori((f[3] - m.y - hoch) / je) - plus); var b := Vector2i(floori((m.x + breit - f[0]) / je) + plus, floori((f[3] - m.y + hoch) / je) + plus); var li := []
	for x in range(a.x, b.x + 1): for y in range(a.y, b.y + 1): if _gibt.has(Vector2i(x, y)): li.append(Vector2i(x, y))
	return li

func _process(d: float) -> void:
	_zeit += d; var fl := 0.94 + 0.06 * sin(_zeit * 7.3) * sin(_zeit * 3.1 + 1.0) + 0.03 * sin(_zeit * 17.0); RenderingServer.global_shader_parameter_set("kul_schalter", licht_an * Vector3(1, fl, fl))
	_naechste(); var soll := _noetig(PLANE)
	for k: Vector2i in soll:
		if _da.has(k) or _laeuft.has(k) or _laeuft.size() >= 3: continue
		_laeuft[k] = WorkerThreadPool.add_task(func() -> void: var t := _lies(k); _mutex.lock(); _fertig.append([k, t]); _mutex.unlock())
	_mutex.lock(); var neu: Array = _fertig.pop_front() if not _fertig.is_empty() else []; _mutex.unlock()   # hoechstens eine je Bild
	if not neu.is_empty(): WorkerThreadPool.wait_for_task_completion(_laeuft[neu[0]]); _laeuft.erase(neu[0]); if not _da.has(neu[0]): _da[neu[0]] = _zeige(neu[0], neu[1])
	if _da.size() > soll.size() + 8:
		var weit := _noetig(PLANE + 1); for k: Vector2i in _da.keys(): if not k in weit: (_da[k] as Node).queue_free(); _da.erase(k)
func _exit_tree() -> void: for k: Vector2i in _laeuft: WorkerThreadPool.wait_for_task_completion(_laeuft[k])

func _lies(k: Vector2i) -> Array:
	var f := FileAccess.open("%s/%d_%d.kul" % [pfad, k.y, k.x], FileAccess.READ); var n := []; for i in 5: n.append(f.get_32())
	var t := []; for i in 5:
		var im := Image.new(); im.load_webp_from_buffer(f.get_buffer(n[i])); if i < 4: im.generate_mipmaps()
		t.append(ImageTexture.create_from_image(im))
	return t

func _zeige(k: Vector2i, t: Array) -> MeshInstance3D:
	var je: float = ort.stueck / ort.ppm; var f: Array = ort.feld; var x: float = f[0] + k.x * je; var y: float = f[3] - k.y * je; var ganz: float = ort.stueck + 2.0 * ort.rand
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/kulisse.gdshader"); var i := 0
	for n: String in ["farbe", "licht", "normale", "albedo", "hoehe"]: m.set_shader_parameter(n, t[i]); i += 1
	m.set_shader_parameter("feld", Vector4(x, y, je, je)); m.set_shader_parameter("innen", Vector2(ort.rand / ganz, ort.stueck / ganz)); m.set_shader_parameter("weiss", ort.weiss)
	if ort.plan.has("wasser"): m.set_shader_parameter("wasser", float(ort.plan.wasser)); m.set_shader_parameter("noise_tex", Materials.noise())
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(je, je); mi.mesh = q; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 200.0; mi.layers = SCHICHT
	mi.transform = Transform3D(Basis(RECHTS, HOCH, -VOR), RECHTS * (x + je * 0.5) + HOCH * (y - je * 0.5)); add_child(mi); return mi
