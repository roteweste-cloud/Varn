class_name Karte
extends Node
## Karte eines Gebiets: einmal von oben aufgenommen und als Tuschezeichnung abgelegt, dazu das Raster des Erkundeten (1 m je Feld).
const SCHICHT := 1 << 10          # Figuren, Nebel und Funken, die auf der Karte fehlen sollen
const SICHT := 10.5
const RECHTS := Vector2(0.70711, -0.70711)   # Richtungen auf dem Bildschirm, in Weltkoordinaten x, z
const UNTEN := Vector2(0.70711, 0.70711)
var g: Gebiet
var bild: Texture2D
var nebel: ImageTexture
var _feld := Vector2i.ONE
var _zellen := PackedByteArray()
var _fertig: SubViewport
var _wieder := -1.0
var _takt := 0.0
var _laeuft := false

func _init(gebiet: Gebiet) -> void: g = gebiet; name = "Karte"; process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	_feld = Vector2i(ceili(g.feld.size.x), ceili(g.feld.size.y)); _zellen = lies(State.erkundet.get(g.id, ""), _feld.x * _feld.y)
	nebel = ImageTexture.create_from_image(_als_bild())
	g._nav.bake_finished.connect(func() -> void: _wieder = 3.0)

# --- Erkundet ---
## Ein Bit je Feld, als Text im Spielstand
static func lies(s: String, n: int) -> PackedByteArray:
	var o := PackedByteArray(); o.resize(n); var b := Marshalls.base64_to_raw(s) if s != "" else PackedByteArray()
	if b.size() == (n + 7) / 8: for i in n: if b[i >> 3] & (1 << (i & 7)): o[i] = 255
	return o
static func schreib(z: PackedByteArray) -> String:
	var b := PackedByteArray(); b.resize((z.size() + 7) / 8); for i in z.size(): if z[i] > 0: b[i >> 3] |= 1 << (i & 7)
	return Marshalls.raw_to_base64(b)
func sichere() -> void: State.erkundet[g.id] = schreib(_zellen)
func _als_bild() -> Image: return Image.create_from_data(_feld.x, _feld.y, false, Image.FORMAT_L8, _zellen)
func decke_auf(p: Vector3, r := SICHT) -> void:
	var m := Vector2(p.x, p.z) - g.feld.position; var neu := false
	for j in range(maxi(int(m.y - r), 0), mini(int(m.y + r) + 1, _feld.y)): for i in range(maxi(int(m.x - r), 0), mini(int(m.x + r) + 1, _feld.x)):
		var k := j * _feld.x + i; if _zellen[k] == 0 and Vector2(i + 0.5, j + 0.5).distance_squared_to(m) < r * r: _zellen[k] = 255; neu = true
	if neu: nebel.update(_als_bild())
func bekannt(p: Vector3) -> bool:
	var i := Vector2i(Vector2(p.x, p.z) - g.feld.position); return i.x >= 0 and i.y >= 0 and i.x < _feld.x and i.y < _feld.y and _zellen[i.y * _feld.x + i.x] > 0

func _process(delta: float) -> void:
	_takt -= delta
	if _takt <= 0.0 and g.party and not g.party.members.is_empty(): _takt = 0.2; decke_auf(g.party.leader().global_position)
	# Neu aufnehmen kostet einen Moment, deshalb nie mitten im Kampf
	if _wieder > 0.0:
		_wieder -= delta
		if _wieder <= 0.0 and g.party.in_fight(): _wieder = 1.0
		elif _wieder <= 0.0: backe()

# --- Aufnahme ---
## Zusammenhaengende Wegflaechen, auf denen jemand steht oder etwas liegt. Daecher und Schlick hinter Mauern bleiben draussen.
func _wege(nm: NavigationMesh) -> Array:
	var v := nm.get_vertices(); var chef := PackedInt32Array(range(v.size())); var wurzel := func(i: int) -> int:
		while chef[i] != i: chef[i] = chef[chef[i]]; i = chef[i]
		return i
	for i in nm.get_polygon_count(): var p := nm.get_polygon(i); for k in range(1, p.size()): chef[wurzel.call(p[k])] = wurzel.call(p[0])
	var orte: Array[Vector3] = [g.party.leader().global_position]; for n: Node3D in g.get_tree().get_nodes_in_group("benutzbar") + g.get_tree().get_nodes_in_group("team1"): orte.append(n.global_position)
	var gut := {}
	for o in orte:
		var best := 4.0; var w := -1
		for i in v.size(): var d := Vector2(v[i].x - o.x, v[i].z - o.z).length() + absf(v[i].y - o.y) * 0.7; if d < best: best = d; w = i
		if w >= 0: gut[wurzel.call(w)] = true
		else: for i in nm.get_polygon_count(): var p := nm.get_polygon(i); var q := PackedVector2Array(); for k in p: q.append(Vector2(v[k].x, v[k].z)); if absf(v[p[0]].y - o.y) < 1.5 and Geometry2D.is_point_in_polygon(Vector2(o.x, o.z), q): gut[wurzel.call(p[0])] = true
	return range(nm.get_polygon_count()).filter(func(i: int) -> bool: return gut.has(wurzel.call(nm.get_polygon(i)[0])))
func _verstecke(n: Node) -> void: for v: VisualInstance3D in ([n] if n is VisualInstance3D else []) + n.find_children("*", "VisualInstance3D", true, false): if not v is Light3D: v.layers = SCHICHT
func backe() -> void:
	if DisplayServer.get_name() == "headless" or _laeuft: return
	_laeuft = true; var t := get_tree()
	for a: Node in t.get_nodes_in_group("team0") + t.get_nodes_in_group("team1") + t.get_nodes_in_group("beute") + g._nebel + g.find_children("*", "Npc", true, false) + g.find_children("*", "GPUParticles3D", true, false): _verstecke(a)
	var je := minf(16.0, 2000.0 / maxf(g.feld.size.x, g.feld.size.y)); var gr := Vector2i(g.feld.size * je); var mi := g.feld.get_center()
	var foto := SubViewport.new(); foto.size = gr; foto.world_3d = g.get_world_3d(); foto.render_target_update_mode = SubViewport.UPDATE_ONCE; foto.msaa_3d = Viewport.MSAA_2X; add_child(foto)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = g.feld.size.y; c.position = Vector3(mi.x, 40.0, mi.y); c.rotation_degrees.x = -90.0; c.near = 1.0; c.far = 60.0; c.cull_mask = 0xFFFFF & ~SCHICHT
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.05, 0.06); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.95, 0.95, 0.88); e.ambient_light_energy = 1.15; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; c.environment = e; foto.add_child(c); c.make_current()
	var maske := SubViewport.new(); maske.size = gr; maske.disable_3d = true; maske.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(maske); var mz := Control.new(); mz.size = gr; maske.add_child(mz); var nm := g._nav.navigation_mesh; var ur := g.feld.position
	mz.draw.connect(func() -> void:
		mz.draw_rect(Rect2(Vector2.ZERO, gr), Color.BLACK); var v := nm.get_vertices()
		for i: int in _wege(nm):
			var q := PackedVector2Array(); for k in nm.get_polygon(i): q.append((Vector2(v[k].x, v[k].z) - ur) * je)
			for k in range(2, q.size()): mz.draw_primitive(PackedVector2Array([q[0], q[k - 1], q[k]]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]), PackedVector2Array()))
	await t.process_frame; await t.process_frame; await t.process_frame
	if not is_inside_tree(): return
	var f := SubViewport.new(); f.size = gr; f.disable_3d = true; f.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(f)
	var b := ColorRect.new(); b.size = gr; var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/karte_tusche.gdshader"); m.set_shader_parameter("foto", foto.get_texture()); m.set_shader_parameter("weg", maske.get_texture()); m.set_shader_parameter("punkt", Vector2.ONE / Vector2(gr)); m.set_shader_parameter("je_meter", je); b.material = m; f.add_child(b)
	await t.process_frame; await t.process_frame; await t.process_frame
	if not is_inside_tree(): return
	bild = f.get_texture(); if _fertig: _fertig.queue_free()
	_fertig = f; foto.queue_free(); maske.queue_free(); _laeuft = false
