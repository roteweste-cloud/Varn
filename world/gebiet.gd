class_name Gebiet
extends Node3D
## Gemeinsames Geruest aller Gebiete: Boden, Licht, Gruppe, Gespraeche, Gegner, Beute, Rast, Reisen.
## Ein Gebiet legt in _einrichten() seine Masse fest und fuellt _bauen(), _inhalt() und _feinde().
const P := "res://art/models/"
var id := ""
var feld := Rect2(-15, -13, 45, 43)       # sichtbarer Boden (x, z)
var grenze := Rect2(-13.2, -11, 28.4, 23.4)  # hier darf eine Figur aufgestellt werden
var tore := {"": Vector3.ZERO}            # Eingang -> Startort
var blick := 135.0
var raster := 60.0 / 56.0                # Maschenweite des Bodens, feiner fuer scharfe Kanten
var tiefste := 0.0                        # tiefer stehen Figuren und Beute nie
var stufe_f := 1.0                        # Grundstaerke der Gegner im Gebiet
var rudel_f := 1.0                        # Zuschlag fuer gewoehnliche Gegner aus Listen, damit ein Kampf lang genug zum Nachdenken dauert
var klang := "ambiente"
var bild := ""                            # gemalte Kulisse aus art/kulisse/, leer = alte 3D-Darstellung
var kulisse: Kulisse
var stille := ""                          # Meldung, wenn kein Gegner mehr lebt
var party: Party
var hud: Hud
var _nav: NavigationRegion3D
var _stat: Node3D
var _ground := FastNoiseLite.new()
var _over := false
var _lamp: OmniLight3D
var _npcs := {}
var karte: Karte
## Gespraeche, die in ein anderes Gebiet fuehren
const AUSGANG := {"treppe": "watt", "watt_zurueck": "kai", "watt_tor": "markt", "markt_zurueck": "watt", "archiv": "archiv", "archiv_zurueck": "markt", "turmtreppe": "turm", "turm_zurueck": "archiv"}

func _einrichten() -> void: pass
func _umwelt(_e: Environment, _mond: DirectionalLight3D) -> void: pass
func hoehe(x: float, z: float) -> float: return _ground.get_noise_2d(x, z) * 0.16 + _ground.get_noise_2d(x * 5.0, z * 5.0) * 0.025
func _grund(x: float, z: float) -> float: return maxf(hoehe(x, z), tiefste)
func _boden() -> Material: return pflaster()
func _bauen() -> void: pass
func _inhalt() -> void: pass
func _feinde() -> void: pass
func _ereignis(_n: String) -> void: pass
func _gefallen(_a: Actor, _nr: int) -> void: pass
func _tick(_d: float) -> void: pass

func _ready() -> void:
	Kapitel.zaeh = Kapitel.mass(State.gebiet).slice(1); _einrichten(); Materials.kulisse = bild != ""; Game.kulisse = bild != ""; if bild != "": kulisse = Kulisse.new("res://art/kulisse/" + bild)
	_ground.seed = 33; _ground.frequency = 0.07; seed(hash(id))
	_environment()
	_nav = NavigationRegion3D.new(); add_child(_nav); _nav.bake_finished.connect(func() -> void: _frei = Vector3.INF)   # neue Wege, neuer Anhalt
	_stat = Node3D.new(); _nav.add_child(_stat)
	if kulisse: add_child(kulisse); _aus_plan()
	else: _terrain()
	_bauen()
	var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.agent_radius = 0.5; nm.agent_height = 1.75; nm.agent_max_climb = 0.25; nm.cell_size = 0.25; nm.cell_height = 0.25
	_nav.navigation_mesh = nm
	_party(); _staerke_alt = _staerke(); _inhalt(); if id in ["markt", "archiv", "turm"]: add_child(Lehre.neu(hud, Lehre.warum(party)))
	_nav.bake_navigation_mesh(false); _feinde()
	karte = Karte.new(self); add_child(karte); hud.karte = karte
	var amb := AudioStreamPlayer.new(); var st: AudioStreamWAV = load("res://audio/%s.wav" % klang)
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate)
	amb.stream = st; amb.volume_db = -17.0; amb.bus = "Klang"; amb.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(amb); amb.play()
	Musik.spiele("flucht" if id == "flut" else str(Gebiete.D[id].get("musik", id)))
	Game.party_wiped.connect(_alle_gefallen)
	Game.vor_speichern = func() -> void: _merke(); karte.sichere()
	State.beitritt.connect(_kommt); State.abschied.connect(_geht); State.ereignis.connect(_melde_ereignis); hud.dialog.gesagt.connect(_gesagt); hud.dialog.regie.connect(_regie)
	Game.message.emit(Gebiete.D[id].name, Hud.GOLD)
	Game.bild_geaendert.connect(_schlank); _schlank()
	_warm_up()
	if State.platz.has("tor"): _ankunft.call_deferred()
	var a := OS.get_cmdline_user_args()
	if "--bilder" in a: add_child((load("res://tools/bilder.gd") as GDScript).new())
	if "--ansicht" in a: add_child((load("res://tools/ansicht.gd") as GDScript).new())
	if "--karten" in a: add_child((load("res://tools/karten.gd") as GDScript).new())
	if "--bot" in a: add_child((load("res://tools/%s.gd" % ("entdecker" if "--entdecker" in a else "eichen" if "--eichen" in a else ("geschichte" if "--ziele" in a else "bot"))) as GDScript).new())

## Sparstufe der Grafik ein- oder ausschalten
var _env: Environment
var _nebel: Array[MeshInstance3D] = []
func _schlank() -> void:
	var s: bool = Game.ist_schlank(); _env.ssao_enabled = not s
	for i in _nebel.size(): _nebel[i].visible = not s or i == 0
	for l: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		if l.shadow_enabled and s: l.shadow_enabled = false; l.set_meta("schatten", true)
		elif not s and l.has_meta("schatten"): l.shadow_enabled = true; l.remove_meta("schatten")

func _ankunft() -> void: Game.speichere("auto")
func _exit_tree() -> void: Game.vor_speichern = Callable(); Game.talking = false; if kulisse: Game.kulisse = false; Materials.kulisse = false

## Jeden Effekt einmal hinter der Aufblende zeichnen, damit im Kampf nichts nachladen muss.
func _warm_up() -> void:
	Journal.ankunft(id); hud.fade = 1.0; hud.titel = Gebiete.D[id].name; hud.untertitel = Gebiete.D[id].unter; hud.schlaege = int(Gebiete.D[id].schlag); var neu := _schlaegt(hud.schlaege)
	var at := party.leader().global_position + Vector3(1.5, 0, -1.5)
	karte.backe()
	for i in 3: await get_tree().process_frame
	Fx.aufwaermen(self, at, party.leader())
	var h := CharacterBuilder.harpoon(); var t := Trail3D.new(); t.material_mode = 1; t.mesh_alignment = 1; h.add_child(t); add_child(h); h.global_position = at + Vector3.UP
	for i in 24: h.position.x += 0.05; await get_tree().process_frame
	h.queue_free(); if neu: await get_tree().create_timer(1.9).timeout
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(hud, "fade", 0.0, 0.8)   # auch wenn das Spiel beim Laden den Fokus verliert

## Jeder Schlag der Nacht faellt genau einmal
func _schlaegt(n: int) -> bool:
	if n < 1 or State.flags.has("schlag%d" % n): return false
	State.flags["schlag%d" % n] = 1; Sfx.play("glocke_gross", party.leader().global_position); return true
## Titelkarte mitten im Gebiet, fuer einen Schlag ohne Ortswechsel
func schlagkarte(n: int, titel: String, unter: String, bild := "nebel") -> void:
	if State.flags.has("schlag%d" % n): return
	await _ruhe(); Game.talking = true; hud.titel = titel; hud.untertitel = unter; hud.gemaelde = bild; hud.schlaege = n
	await create_tween().tween_property(hud, "fade", 1.0, 0.5).finished
	_schlaegt(n); await get_tree().create_timer(2.6).timeout; await create_tween().tween_property(hud, "fade", 0.0, 0.8).finished
	Game.talking = false; hud.gemaelde = ""

# --- Reisen ---
func reise(ziel: String, tor: String) -> void:
	if _over: return
	_over = true; Game.tactical = false; Game.talking = true; State.weg = ""   # ein Ziel aus einem Gespraech gilt nur bis zur naechsten Reise
	for m in party.members: if m.is_dead(): m.revive(0.3)
	_merke(); karte.sichere(); State.gebiet = ziel; State.platz = {"tor": tor}; Sfx.ui("befehl")
	hud.titel = Gebiete.D[ziel].name; hud.untertitel = Gebiete.D[ziel].unter; hud.schlaege = int(Gebiete.D[ziel].schlag)
	await create_tween().tween_property(hud, "fade", 1.0, 0.5).finished
	for i in 3: await get_tree().process_frame
	Game.menu_open = false; Gebiete.lade()

# --- Boden, Licht und Bauteile ---
## Feste Koerper aus dem Bauplan der Kulisse: Mitte, Groesse, Drehung, Neigung
func _aus_plan() -> void:
	for q: Array in kulisse.ort.plan.get("fest", []): _solid(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), deg_to_rad(q[6])).rotation.x = deg_to_rad(q[7])
func platz(n: String) -> Vector3: var q: Array = kulisse.ort.plan.orte[n]; return Vector3(q[0], q[1], q[2])
func _environment() -> void:
	var e := Environment.new(); _env = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.012, 0.03, 0.038)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.24, 0.42, 0.48); e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25
	e.ssao_enabled = true; e.ssao_radius = 0.9; e.ssao_intensity = 2.2
	e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.0
	e.fog_enabled = true; e.fog_light_color = Color(0.06, 0.15, 0.17); e.fog_density = 0.010; e.fog_height = 0.6; e.fog_height_density = 0.10
	e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = 1.06
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-52, -28, 0); moon.light_color = Color(0.56, 0.76, 0.88); moon.light_energy = 0.85
	moon.shadow_enabled = true; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; moon.directional_shadow_max_distance = 34.0 * _fern(); moon.shadow_blur = 1.4
	if kulisse: kulisse.umwelt(e, moon)
	_mond = moon; Game.kamera_geaendert.connect(_weite); _umwelt(e, moon); var w := WorldEnvironment.new(); w.environment = e; add_child(w); add_child(moon)

var _mond: DirectionalLight3D
## Steht die Kamera weiter weg, reichen auch Mondschatten und Lampen weiter
static func _fern() -> float: return maxf(Game.kamera * 1.1 / Game.NAH, 1.0)
func _weite() -> void:
	if kulisse: return
	_mond.directional_shadow_max_distance = 34.0 * _fern()
	for o: OmniLight3D in get_tree().get_nodes_in_group("lampen"): o.distance_fade_begin = 26.0 * _fern(); o.distance_fade_shadow = 24.0 * _fern()

func pflaster(schlick := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/varn_ground.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("schlick", schlick)
	for q: Array in [["stone_tex", "diffuse"], ["stone_nrm", "nor_gl"], ["stone_arm", "arm"]]: m.set_shader_parameter(q[0], load("res://art/textures/ph_cobblestone_floor_08_%s.jpg" % q[1]))
	return m

func _terrain() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var s := raster; var nx := ceili(feld.size.x / s); var nz := ceili(feld.size.y / s)
	for i in nx + 1: for j in nz + 1:
		var x := feld.position.x + i * s; var z := feld.position.y + j * s
		st.set_uv(Vector2(x, z) * 0.33); st.add_vertex(Vector3(x, hoehe(x, z), z))
	for i in nx: for j in nz:
		var a := i * (nz + 1) + j
		for k: int in [a, a + nz + 1, a + 1, a + 1, a + nz + 1, a + nz + 2]: st.add_index(k)
	st.generate_normals(); st.generate_tangents()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _boden(); _stat.add_child(mi)
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = mi.mesh.create_trimesh_shape(); b.add_child(c); _stat.add_child(b)

func wasser(y: float, flach := Color(0.10, 0.27, 0.28), tief := Color(0.012, 0.045, 0.06)) -> MeshInstance3D:
	var wa := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = feld.size + Vector2(30, 30); wa.mesh = pm; wa.position = Vector3(feld.get_center().x, y, feld.get_center().y)
	var wm := ShaderMaterial.new(); wm.shader = load("res://art/shaders/ebb_water.gdshader"); wm.set_shader_parameter("noise_tex", Materials.noise()); wm.set_shader_parameter("shallow", flach); wm.set_shader_parameter("deep", tief)
	wa.material_override = wm; wa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(wa); return wa

func nebel(n: int, dichte: float, gr := 46.0) -> void:
	for i in n:
		var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(gr, gr); f.mesh = pm; f.position = Vector3(feld.get_center().x + i * 3.0 - 3.0, 0.35 + i * 0.4, feld.get_center().y + i * 2.0 - 2.0)
		var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/fog_sheet.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("density", dichte * (1.0 - i * 0.2))
		f.material_override = m; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f); _nebel.append(f)

func _solid(at: Vector3, sz: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = sz; c.shape = s
	b.add_child(c); b.position = at; b.rotation.y = yaw; _stat.add_child(b); return b

## Unsichtbare Wand von Punkt zu Punkt, z. B. entlang eines Priels
func wand(p: Vector2, q: Vector2, dick := 0.6) -> void:
	var d := q - p; _solid(Vector3((p.x + q.x) * 0.5, 1.5, (p.y + q.y) * 0.5), Vector3(d.length() + dick, 6, dick), -d.angle())

var _scenes := {}
func put(path: String, at: Vector3, yaw := 0.0, sc := 1.0, tilt := Vector3.ZERO, solid := true, opts := {}) -> Node3D:
	if not _scenes.has(path): _scenes[path] = load(P + path + ".gltf")
	var n: Node3D = (_scenes[path] as PackedScene).instantiate()
	var o := {"wetness": 0.6, "salt": 0.45, "tint": Color(0.78, 0.84, 0.84)}; o.merge(opts, true)
	Materials.apply(n, o); _stat.add_child(n)
	n.position = at; n.rotation_degrees = Vector3(tilt.x, yaw, tilt.z); n.scale = Vector3.ONE * sc
	if solid:
		var box := AABB(); var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			box = mi.get_aabb() if first else box.merge(mi.get_aabb()); first = false
		_solid(n.transform * box.get_center(), box.size * sc * Vector3(0.92, 1, 0.92), n.rotation.y)
	return n

var _stoffe := {}
## Selbst gebaute Teile: Holz oder Mauerwerk, Muster haftet an der Welt.
func stoff(art: String, ton := Color.WHITE, mass := 0.45) -> StandardMaterial3D:
	var k := art + str(ton) + str(mass); if _stoffe.has(k): return _stoffe[k]
	var m := StandardMaterial3D.new(); m.uv1_triplanar = true; m.uv1_world_triplanar = art != "ph_wood_planks_grey"; m.uv1_scale = Vector3.ONE * mass; m.albedo_color = Color(ton.r * 2.1, ton.g * 2.1, ton.b * 2.1) if art == HOLZ else ton
	m.albedo_texture = load("res://art/textures/%s_diffuse.jpg" % art); m.normal_enabled = true; m.normal_texture = load("res://art/textures/%s_nor_gl.jpg" % art); m.roughness = 0.55; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stoffe[k] = m; return m
const HOLZ := "ph_wood_planks_grey"
const STEIN := "ph_castle_wall_slates"

## Rumpf oder Wrackteil. yaw dreht den Bug, neig legt es auf die Seite.
func schiff(at: Vector3, yaw: float, l: float, b: float, h: float, bruch := 0.0, neig := Vector3.ZERO, von := 0.0, bis := 1.0, ton := Color(0.46, 0.44, 0.40), keim := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = Schiff.rumpf(l, b, h, bruch, von, bis, keim); mi.position = at; mi.rotation_degrees = Vector3(neig.x, yaw, neig.z); mi.material_override = stoff(HOLZ, ton, 0.55); _stat.add_child(mi); return mi

## Bohlenweg aus einzelnen Brettern in einem Zeichenaufruf, begehbar. r = Rechteck (x, z)
func bohlen(r: Rect2, y: float, quer := true, luecken := 0.04) -> void:
	var lang := r.size.x if quer else r.size.y; var breit := r.size.y if quer else r.size.x; var n := int(lang / 0.42); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	var bm := BoxMesh.new(); bm.size = Vector3(0.37, 0.09, breit); mm.mesh = bm; mm.instance_count = n
	for i in n:
		var t := (i + 0.5) * 0.42; var weg := randf() < luecken; var c := r.get_center(); var p := Vector3(r.position.x + t, y - 0.05, c.y + randf_range(-0.09, 0.09)) if quer else Vector3(c.x + randf_range(-0.09, 0.09), y - 0.05, r.position.y + t)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, (0.0 if quer else PI * 0.5) + randf_range(-0.03, 0.03)).scaled(Vector3.ONE * (0.01 if weg else 1.0)), p + Vector3.UP * randf_range(-0.025, 0.02))); var g := randf_range(0.7, 1.0); mm.set_instance_color(i, Color(g, g, g))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var m := stoff(HOLZ, Color(0.44, 0.41, 0.36), 0.7).duplicate() as StandardMaterial3D; m.vertex_color_use_as_albedo = true; mi.material_override = m; add_child(mi)
	_solid(Vector3(r.get_center().x, y - 0.15, r.get_center().y), Vector3(r.size.x, 0.3, r.size.y))

## Bruchsteinmauer von Punkt zu Punkt mit unregelmaessiger Krone
func mauer(p: Vector2, q: Vector2, h: float, dick := 0.8, y0 := -0.4) -> void:
	var d := q - p; var l := d.length(); var yaw := -rad_to_deg(d.angle()); var c := (p + q) * 0.5; var m := stoff(STEIN, Color(0.50, 0.55, 0.55)); quader(Vector3(c.x, (h + y0) * 0.5, c.y), Vector3(l, h - y0, dick), m, yaw); _solid(Vector3(c.x, 2.0, c.y), Vector3(l, 6.0, dick), deg_to_rad(yaw))
	var n := int(l / 1.3); for i in n: if randf() < 0.6: var t := p.lerp(q, (i + 0.5) / n); quader(Vector3(t.x, h + 0.12, t.y), Vector3(randf_range(0.6, 1.2), randf_range(0.25, 0.6), dick * 0.96), m, yaw)

## Schraege oder ebene Platte von Punkt zu Punkt, begehbar: Rampen, Stege, Treppenlaeufe
func rampe(a: Vector3, b: Vector3, breit: float, m: Material, dick := 0.3) -> StaticBody3D:
	var v := b - a; var x := v.normalized(); var z := x.cross(Vector3.UP).normalized(); var y := z.cross(x).normalized()
	var t := Transform3D(Basis(x, y, z), (a + b) * 0.5 - y * dick * 0.5); var s := Vector3(v.length() + 0.1, dick, breit)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s; mi.mesh = bm; mi.material_override = m; _stat.add_child(mi); mi.transform = t
	var k := StaticBody3D.new(); var c := CollisionShape3D.new(); var f := BoxShape3D.new(); f.size = s; c.shape = f; k.add_child(c); _stat.add_child(k); k.transform = t; return k

## Viele gleiche Modelle in wenigen Zeichenaufrufen. orte = Transform3D-Liste
func menge(path: String, orte: Array, opts := {}) -> void:
	if orte.is_empty(): return
	if not _scenes.has(path): _scenes[path] = load(P + path + ".gltf")
	var n: Node3D = (_scenes[path] as PackedScene).instantiate(); var o := {"wetness": 0.6, "salt": 0.45, "tint": Color(0.78, 0.84, 0.84)}; o.merge(opts, true); Materials.apply(n, o)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var eigen := Transform3D.IDENTITY; var q: Node = mi
		while q != n and q is Node3D: eigen = (q as Node3D).transform * eigen; q = q.get_parent()
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var me := mi.mesh.duplicate() as Mesh; mm.mesh = me; mm.instance_count = orte.size()
		for s in me.get_surface_count(): me.surface_set_material(s, mi.get_surface_override_material(s))
		for i in orte.size(): mm.set_instance_transform(i, (orte[i] as Transform3D) * eigen)
		var x := MultiMeshInstance3D.new(); x.multimesh = mm; _stat.add_child(x)
	n.free()
static func ort(p: Vector3, yaw := 0.0, sc := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), p)

## Glocke aus Rechnung, dreht sich um die Aufhaengung. at = Aufhaengung
func glocke(at: Vector3, sc := 1.0, ton := Color(0.85, 0.66, 0.42)) -> Node3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [Vector2(0.0, 0.95), Vector2(0.20, 0.92), Vector2(0.28, 0.80), Vector2(0.31, 0.50), Vector2(0.38, 0.22), Vector2(0.52, 0.0), Vector2(0.44, 0.0), Vector2(0.28, 0.45)]; var n := 20 if sc < 2.0 else 40
	for i in n: for j in pr.size() - 1:
		var pk := func(k: int, m: int) -> Vector3: return Vector3(cos(TAU * k / n) * pr[m].x, pr[m].y - 1.0, sin(TAU * k / n) * pr[m].x) * sc
		for q: Array in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]: st.set_uv(Vector2(float(q[0]) / n * 3.0, float(q[1]) * 0.3)); st.add_vertex(pk.call(q[0], q[1]))
	st.index(); st.generate_normals(); st.generate_tangents(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = Materials.make("MI_Trim_Metal", {"wetness": 0.7, "salt": 0.5, "tint": ton}); var o := Node3D.new(); o.position = at; o.add_child(mi); add_child(o); return o

func quader(at: Vector3, sz: Vector3, m: Material, yaw := 0.0, fest := false, neig := Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new(); bm.size = sz; var mi := MeshInstance3D.new(); mi.mesh = bm; mi.position = at; mi.rotation_degrees = Vector3(neig.x, yaw, neig.z); mi.material_override = m; _stat.add_child(mi)
	if fest: _solid(at, sz, deg_to_rad(yaw))
	return mi

## Haeuserzeile. yaw 0 = laeuft nach +x und schaut nach +z, yaw 90 = laeuft nach +z und schaut nach +x.
func fassade(at: Vector3, yaw: float, n: int, luecken: Array = [], heil := false, tuer := -1) -> void:
	var v := "village/"; var walls := ["Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Wide_Round", "Wall_UnevenBrick_Door_Round", "Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Thin_Round", "Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Wide_Round"]
	var upper := ["Wall_Plaster_WoodGrid", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Straight", "", "Wall_Plaster_WoodGrid", "", ""]
	if heil: upper = ["Wall_Plaster_WoodGrid", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Straight", "Wall_Plaster_Window_Thin_Round", "Wall_Plaster_WoodGrid", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Straight"]
	var entlang := Vector3.RIGHT if yaw == 0.0 else Vector3.BACK; var raus := Vector3.BACK if yaw == 0.0 else Vector3.RIGHT
	var o := {"salt": 0.12, "wetness": 0.4, "tint": Color(0.92, 0.88, 0.84)} if heil else {}
	for i in n:
		if i in luecken: continue
		var p := at + entlang * (i * 2.0); var w: String = walls[(i * (1 if yaw == 0.0 else 2) + (0 if yaw == 0.0 else 1)) % 7]; var u: String = upper[(i * 3) % 7]
		if i == tuer: w = "Wall_UnevenBrick_Door_Round"
		put(v + w, p, yaw, 1.0, Vector3.ZERO, false, o)
		if u != "": put(v + u, p + Vector3.UP * 3.0, yaw, 1.0, Vector3.ZERO, false, o)
		if "Door" in w: quader(p - raus * 0.45 + Vector3.UP * 1.2, Vector3(1.6, 2.4, 0.1), stoff(HOLZ, Color(0.34, 0.24, 0.18), 0.8), yaw)
		for q: Array in [[w, 1.7], [u, 4.7]]: if "Window" in q[0]:
			var an := heil and randf() < 0.72; quader(p - raus * 0.5 + Vector3.UP * float(q[1]), Vector3(1.7, 1.5, 0.05), _fenster(an), yaw)
	if luecken.is_empty(): _solid(at + entlang * (n - 1.0) + Vector3.UP * 2.0, Vector3(n * 2.0, 6, 0.5) if yaw == 0.0 else Vector3(0.5, 6, n * 2.0))

func _fenster(an: bool) -> StandardMaterial3D:
	var k := "fenster%s" % an; if _stoffe.has(k): return _stoffe[k]
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.75, 0.98, 0.42) if an else Color(0.02, 0.035, 0.04); _stoffe[k] = m; return m

func dach(art: String, at: Vector3, yaw := 0.0, heil := false) -> void:
	put("village/Roof_RoundTiles_" + art, at, yaw, 1.0, Vector3.ZERO if heil else Vector3(randf_range(-2, 2), 0, randf_range(-3, 3)), false, {"salt": 0.1 if heil else 0.3, "tint": Color(0.72, 0.60, 0.56) if heil else Color(0.52, 0.60, 0.62)})

## Haeuser haben Tiefe: gemauerter Baukoerper hinter der Fassade, seit die Kamera weiter heraus kann auch von der Seite zu sehen
func baukoerper(at: Vector3, sz: Vector3) -> void:
	var mi := quader(at, sz, stoff(STEIN, Color(0.40, 0.44, 0.45))); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func truemmer(mitten: Array, n: int) -> void:
	for i in n:
		var a := randf() * TAU; var r := randf_range(0.4, 2.2); var c: Vector2 = mitten[i % mitten.size()]
		put("village/Prop_Brick%d" % (1 + i % 4), Vector3(c.x + cos(a) * r, randf_range(-0.02, 0.1), c.y + sin(a) * r), randf() * 360, randf_range(1.2, 2.4), Vector3(randf() * 40, 0, randf() * 40), false)

func _crystals(at: Vector3, n: int, sc: float) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/salt_crystal.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise())
	for i in n:
		var h := (randf_range(0.25, 0.95) if i > 2 else randf_range(0.9, 1.35)) * sc; var r := 0.05 + h * randf_range(0.06, 0.10)
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
		for k in 6:
			var a := k * TAU / 6; var b := (k + 1) * TAU / 6
			var p0 := Vector3(cos(a) * r, -0.8, sin(a) * r); var p1 := Vector3(cos(b) * r, -0.8, sin(b) * r); var q0 := Vector3(p0.x * 1.12, h * 0.74, p0.z * 1.12); var q1 := Vector3(p1.x * 1.12, h * 0.74, p1.z * 1.12); var tip := Vector3(r * 0.3, h, 0)
			for v: Vector3 in [p0, q0, p1, p1, q0, q1, q0, tip, q1]: st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; var an := randf() * TAU; var d := 0.0 if i == 0 else randf_range(0.18, 0.62) * sc
		mi.position = at + Vector3(cos(an) * d, 0, sin(an) * d); mi.rotation = Vector3(sin(an) * d * 0.8, 0, -cos(an) * d * 0.8); _stat.add_child(mi)
	_solid(at + Vector3.UP * 0.6, Vector3(1.0, 1.6, 1.0) * sc)
	_omni(at + Vector3.UP * 0.7, Color(0.30, 0.88, 0.82), 1.0 * sc, 4.2, false)

func _omni(at: Vector3, c: Color, e: float, r: float, sh: bool) -> OmniLight3D:
	var o := OmniLight3D.new(); o.position = at; o.light_color = c; o.light_energy = e; o.omni_range = r; o.shadow_enabled = sh; o.omni_attenuation = 1.3
	o.distance_fade_enabled = true; o.distance_fade_begin = 26.0 * _fern(); o.distance_fade_length = 6.0; o.distance_fade_shadow = 24.0 * _fern(); o.add_to_group("lampen")
	if sh: o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; o.shadow_blur = 1.5
	add_child(o); return o

func birne(at: Vector3, c := Color(3.2, 1.9, 0.8), r := 0.07) -> MeshInstance3D:
	var b := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = r; sp.height = r * 2.2; sp.radial_segments = 10; sp.rings = 5; b.mesh = sp
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = c; b.material_override = bm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.position = at; add_child(b); return b

func wandlaterne(at: Vector3, yaw: float, schatten := true, staerke := 1.0) -> void:
	put("props/Lantern_Wall", at, yaw, 1.0, Vector3.ZERO, false, {"wetness": 0.3, "salt": 0.1})
	var out := Vector3(0, 0, 1.15).rotated(Vector3.UP, deg_to_rad(yaw)); var l := _omni(at + out + Vector3.UP * 0.55, Color(1.0, 0.66, 0.32), 4.2 * staerke, 9.5, schatten); birne(l.position)
	var tw := l.create_tween().set_loops(); for k in 5: tw.tween_property(l, "light_energy", randf_range(3.5, 4.6) * staerke, randf_range(0.12, 0.4))

## Laternenpfahl mit Ausleger
func pfahl(at: Vector3, yaw: float, schatten := false, licht := true) -> void:
	var h := stoff(HOLZ, Color(0.42, 0.34, 0.28), 0.9); quader(at + Vector3.UP * 1.45, Vector3(0.13, 2.9, 0.13), h, yaw); _solid(at + Vector3.UP * 1.4, Vector3(0.3, 2.8, 0.3))
	var v := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw)); quader(at + Vector3.UP * 2.75 + v * 0.35, Vector3(0.09, 0.09, 0.85), h, yaw)
	put("props/Lantern_Wall", at + Vector3.UP * 1.75 + v * -0.42, yaw, 0.9, Vector3.ZERO, false, {"wetness": 0.3, "salt": 0.1})
	var p := at + Vector3.UP * 2.25 + v * 0.62; if not licht: return
	birne(p); _omni(p, Color(1.0, 0.66, 0.32), 3.4, 8.0, schatten)

## Lichterkette zwischen zwei Punkten, alle Laempchen in einem Zeichenaufruf
func kette(a: Vector3, b: Vector3, n: int, durchhang := 0.7) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var sp := SphereMesh.new(); sp.radius = 0.055; sp.height = 0.14; sp.radial_segments = 8; sp.rings = 4; mm.mesh = sp; mm.instance_count = n
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in n:
		var t := float(i) / (n - 1); var p := a.lerp(b, t) + Vector3.DOWN * sin(PI * t) * durchhang; mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.1)); st.add_vertex(p)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _fenster(true); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var li := MeshInstance3D.new(); li.mesh = st.commit(); li.material_override = _fenster(false); li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(li)

# --- Gruppe ---
func _party() -> void:
	party = Party.new(); add_child(party)
	var mitte: Vector3 = Vector3(State.platz.x, 0.3, State.platz.z) if State.platz.has("x") else tore.get(State.platz.get("tor", ""), tore[""]); var i := 0
	for u: String in State.gruppe: _stelle(u, mitte + (Rules.formation(0, i - 1).rotated(Vector3.UP, deg_to_rad(blick)) if i > 0 else Vector3.ZERO)); i += 1
	var cam := Camera3D.new(); cam.fov = 38.0; cam.near = 0.5; cam.far = 80.0; add_child(cam); cam.make_current()
	if kulisse: cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 14.0; cam.far = 70.0; cam.size = Party.sicht(Game.kamera); kulisse.kamera = cam; var ohr := AudioListener3D.new(); cam.add_child(ohr); ohr.position.z = 13.0 - Party.FERN; ohr.make_current()
	party.start(cam)
	var layer := CanvasLayer.new(); layer.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(layer)
	_lamp = _omni(Vector3.ZERO, Color(1.0, 0.80, 0.58), 2.3, 8.0, false); _lamp.light_specular = 0.02
	if kulisse: _lamp.light_energy = 0.0; _lamp.visible = false; kulisse.fuelle()
	hud = Hud.new(); hud.party = party; layer.add_child(hud)

## Neue Figuren landen immer auf begehbarem Boden.
func _stelle(u: String, at: Vector3, platz := -1) -> void:
	var a := Actor.aus_held(State.helden[u]); a.add_to_group("team0"); a.facing = deg_to_rad(blick); var q := _boden_nahe(at)
	a.position = Vector3(clampf(q.x, grenze.position.x, grenze.end.x), _grund(q.x, q.z) + 0.4, clampf(q.z, grenze.position.y, grenze.end.y)); add_child(a); a.hp = maxf(a.max_hp * State.helden[u].hp_anteil, 1.0)
	if platz >= 0: party.tausche(platz, a)
	else: party.add(a)

## Kurz nach einem Szenenwechsel ist die Wegkarte leer und liefert den Nullpunkt: dann gilt der gewuenschte Ort.
func _boden_nahe(at: Vector3) -> Vector3:
	var k := get_world_3d().navigation_map; if NavigationServer3D.map_get_iteration_id(k) == 0: return at
	var q := NavigationServer3D.map_get_closest_point(k, at); return at if q.distance_to(at) > 3.0 else q

func _merke() -> void:
	var p := party.leader().global_position; State.platz = {"x": p.x, "z": p.z}
	for m in party.members: m.hero.hp_anteil = clampf(m.hp / m.max_hp, 0.2, 1.0)

## Gefaehrte schliesst sich an: Standfigur verschwindet, Kampffigur steht an derselben Stelle.
func _kommt(u: String) -> void:
	var at := party.leader().global_position + Vector3(1.2, 0, 1.2)
	if _npcs.has(u): at = _npcs[u][0].global_position; npc_weg(u)
	_stelle(u, at); _nachziehen(); Game.message.emit("%s schließt sich der Gruppe an" % State.helden[u].name, Hud.GOLD); Sfx.ui("befehl")
func _geht(u: String) -> void: party.entferne(u); _nachziehen(); Game.message.emit("%s verlässt die Gruppe" % State.helden[u].name, Color(0.95, 0.5, 0.4)); Sfx.ui("zurueck")

# --- Figuren und Gespraeche ---
func _npc(wer: String, look: String, at: Vector3, yaw: float, d: String, t: String, ruhe: String, vor := Vector3.ZERO) -> Npc:
	var n := Npc.neu(look, at, yaw, ruhe); add_child(n); var i := Interact.neu(at + vor, t, _rede.bind(d, n)); i.zeichen = "haendler" if Handel.LEUTE.has(wer) else "person"; add_child(i); _npcs[wer] = [n, i]; return n
func npc_weg(wer: String) -> void:
	if _npcs.has(wer): for q: Node in _npcs[wer]: q.queue_free()
	_npcs.erase(wer)
## Benutzbares ohne Figur: oeffnet ein Gespraech
func ding(at: Vector3, t: String, d: String, wenn := Callable(), weite := 0.0) -> void:
	var i := Interact.neu(at, t, _rede.bind(d, null), wenn, weite); add_child(i)
	if AUSGANG.has(d): i.zeichen = "ausgang"; i.ziel = AUSGANG[d]

func _rede(d: String, n: Npc) -> void:
	if Game.talking or _over: return
	party.redet_mit = n; if n: n.rede(true, party.leader())
	var l := party.leader(); if n: var q := n.global_position - l.global_position; l.facing = atan2(q.x, q.z)
	hud.dialog.starte(d); await hud.dialog.zu_ende
	if n and is_instance_valid(n): n.rede(false)
	party.redet_mit = null; _sichern()

## Wer spricht, wird angesehen, und Gefaehrten wenden sich dem zu, mit dem sie reden
func _figur(wer: String) -> Node3D:
	if wer == "held": return party.leader()
	if _npcs.has(wer) and is_instance_valid(_npcs[wer][0]): return _npcs[wer][0]
	for a in party.members: if a.unit == wer: return a
	return null
func _wende(a: Node3D, zu: Node3D, weg := false) -> void:
	if a == null or zu == null or a == zu: return
	var q := (zu.global_position - a.global_position) * (-1.0 if weg else 1.0)
	if a is Actor: a.facing = atan2(q.x, q.z)
	elif a is Npc: a.ziel = null if weg else zu; if weg: a.create_tween().tween_property(a, "rotation:y", a.rotation.y + wrapf(atan2(q.x, q.z) - a.rotation.y, -PI, PI), 0.5)
func _gesagt(wer: String) -> void:
	if wer == "erzaehler" or party == null: return
	var f := _figur(wer); if f and f != party.leader() and f.global_position.distance_to(party.leader().global_position) < 9.0: _wende(party.leader(), f); if f is Actor: _wende(f, party.leader())
func _regie(t: PackedStringArray) -> void:
	var a := _figur(t[1]); if a == null: return
	if t[0] == "blick": _wende(a, party.leader() if t[2] == "weg" else _figur(t[2]), t[2] == "weg")
	elif a is Npc: a._ap.play(t[2], 0.4)

## Wer in eine Ecke geraet, aus der kein Weg fuehrt (Stoss, Nebelschritt), steht nach drei Sekunden wieder dort, wo er zuletzt frei war
var _frei := Vector3.INF
var _rett_t := 0.0
var _gefangen := 0.0
var _abseits := Vector3.INF
func _rette(d: float) -> void:
	_rett_t -= d; if _rett_t > 0.0 or Game.talking or _over or hud.fade > 0.02: return
	_rett_t = 0.5; var l := party.leader(); if l.is_dead(): return
	var m := get_world_3d().navigation_map; var hier := NavigationServer3D.map_get_closest_point(m, l.global_position); if _frei == Vector3.INF: _frei = _ausweg(m, hier); return
	var w := NavigationServer3D.map_get_path(m, l.global_position, _frei, true); if w.is_empty(): return
	var ab := hier - l.global_position; ab.y = 0.0; var fehlt := Vector2(w[-1].x - _frei.x, w[-1].z - _frei.z).length()
	if fehlt < 0.5 and not (ab.length() > 0.2 and _versperrt(l, ab)): _frei = hier; _gefangen = 0.0; _abseits = Vector3.INF; return
	# Knapp daneben, etwa hinter Faessern: zaehlt nur, wer sich dort auf der Stelle bewegt oder im Kampf unerreichbar steht
	if fehlt < 1.8:
		if l.wish.length() < 0.1 and not party.in_fight(): return
		if _abseits == Vector3.INF: _abseits = l.global_position
		elif l.flach(_abseits) > 5.0: _frei = hier; _gefangen = 0.0; _abseits = Vector3.INF; return
	_gefangen += 0.5; if _gefangen >= 3.0: l.global_position = _frei + Vector3.UP * 0.2; l.velocity = Vector3.ZERO; l.reset_physics_interpolation(); _gefangen = 0.0; _abseits = Vector3.INF
## Beim Laden: Steht die Gruppe auf einem Fleck, von dem aus nichts im Umkreis erreichbar ist, gilt der naechste Ort jenseits davon als frei
func _ausweg(m: RID, hier: Vector3) -> Vector3:
	var ort := hier; var nah := INF
	for i in 16:
		var p := NavigationServer3D.map_get_closest_point(m, hier + Vector3(5.0 if i % 2 else 3.2, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)); if absf(p.y - hier.y) > 1.0 or p.distance_to(hier) < 1.5: continue
		var w := NavigationServer3D.map_get_path(m, hier, p, true); if w.is_empty(): continue
		if w[-1].distance_to(hier) > 2.8: return hier
		if w[-1].distance_to(p) > 0.5 and p.distance_to(hier) < nah: nah = p.distance_to(hier); ort = p
	return ort
func _versperrt(l: Actor, ab: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(l.global_position + Vector3.UP * 0.45, l.global_position + Vector3.UP * 0.45 + ab, 1); return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Wortwechsel beim Gehen, siehe Unterwegs
var _uw_pause := 6.0
func _unterwegs(d: float) -> void:
	_uw_pause -= d; if _uw_pause > 0.0 or Game.talking or Game.menu_open or Game.tactical or _over or hud.fade > 0.02 or party.in_fight() or hud.lehre != "": return
	_uw_pause = 0.4; var q := Unterwegs.passend(id, party.leader().global_position); if q.is_empty(): return
	if party.members.any(func(a: Actor) -> bool: return a.is_dead()): return
	State.flags["uw_" + q[0]] = 1; hud.murmle(q[5]); _uw_pause = 14.0

func _melde_ereignis(n: String) -> void:
	if n.begins_with("handel_"): await _ruhe(); hud.handel.oeffne(n.substr(7), party)
	else: _ereignis(n)
## Wartet, bis das laufende Gespraech ganz zu Ende ist.
func _ruhe() -> void:
	while Game.talking: await get_tree().process_frame
	await get_tree().process_frame

# --- Sperren und Wege ---
var _sperren := {}
## Versperrter Durchgang. Ist er schon offen (Flag), entsteht nur das offene Bild.
func sperre(n: String, bild: Node3D, at: Vector3, sz: Vector3, auf: Callable) -> void:
	if State.flags.has(n): auf.call(bild); return
	_sperren[n] = [bild, _solid(at, sz), auf]
func oeffne_sperre(n: String) -> void:
	State.flags[n] = 1; if not _sperren.has(n): return
	var s: Array = _sperren[n]; _sperren.erase(n); var b: Node3D = s[0]; (s[1] as Node).free(); Sfx.play("bruch", b.global_position); Fx.dust(self, b.global_position); (s[2] as Callable).call(b)
	_nav.bake_navigation_mesh(DisplayServer.get_name() != "headless")

# --- Lager ---
func lager(at: Vector3) -> void:
	_feuer(at); var i := Interact.neu(at, "Rasten", _rasten, Callable(), 0.8); i.zeichen = "lager"; add_child(i)
	for q: Array in [[Vector3(-1.3, 0, 0.3), 30.0], [Vector3(1.0, 0, 0.9), 120.0]]: put("props/Bench", at + q[0], q[1], 0.9, Vector3.ZERO, false)

func _flamme(at: Vector3) -> void:
	var o := Fx.orb(Color(1.0, 0.72, 0.36), 0.07); o.position = at + Vector3.UP * 1.95; add_child(o); _omni(at + Vector3.UP * 2.0, Color(1.0, 0.72, 0.4), 2.2, 6.0, false)

func _feuer(at: Vector3) -> void:
	for i in 6: put("props/Candle_%d" % (1 + i % 2), at + Vector3(cos(i * 1.05) * 0.75, 0, sin(i * 1.05) * 0.75), i * 40, 1.6, Vector3.ZERO, false, {"tint": Color(0.95, 0.9, 0.8), "wetness": 0.2, "salt": 0.1})
	put("props/Cauldron", at, 20, 0.8, Vector3.ZERO, false, {"wetness": 0.3, "salt": 0.2})
	for i in 6: var o := Fx.orb(Color(1.0, 0.68, 0.3), 0.03); o.position = at + Vector3(cos(i * 1.05) * 0.75, 0.42, sin(i * 1.05) * 0.75); add_child(o)
	var l := _omni(at + Vector3.UP * 0.9, Color(1.0, 0.68, 0.36), 2.8, 6.5, false); var tw := l.create_tween().set_loops(); for k in 4: tw.tween_property(l, "light_energy", randf_range(2.3, 3.1), randf_range(0.15, 0.4))

## Rast: heilt, fuellt Traenke, erlaubt kostenloses Umlernen, speichert. Wer die Gruppe satt hat, sagt es hier.
func _rasten() -> void:
	for m in party.members:
		if m.is_dead(): m.revive(1.0)
		m.hp = m.max_hp; m.power = maxf(m.power, 50.0); m.zust.clear(); for k: String in m.cds: m.cds[k] = 0.0
	State.traenke = maxi(State.traenke, 3); _sichern(); Game.message.emit("Ausgeruht. Umlernen kostet hier nichts.", Hud.TEAL)
	await _rede("lager", null)
	for i in 4: await get_tree().process_frame   # ein angestossenes Folgegespraech darf erst beginnen
	await _ruhe()
	if not _over: hud.menu.oeffne(0, true, party.active)

func _sichern() -> void:
	if not party.in_fight() and not _over: Game.speichere("auto")

# --- Gegner ---
## Groessere Gruppen treffen auf zaehere Gegner, kleinere auf schwaechere. Gilt auch, wenn unterwegs jemand beitritt oder geht.
const GRUPPE_F := [0.5, 0.5, 0.78, 1.0, 1.55, 2.1, 2.65]
var tief_f := 1.0                         # Zuschlag ab "Abenteuer": spaete Gebiete rechnen mit ausgebauten Gruppen, "Erzaehlung" bleibt frei davon
func _staerke() -> float: return float(State.GRAD_F[State.grad]) * float(GRUPPE_F[clampi(State.gruppe.size() - int("maren" in State.gruppe), 0, 6)]) * stufe_f * Kapitel.kampf(id)
var _staerke_alt := 1.0
func _nachziehen() -> void:
	var q := _staerke() / _staerke_alt; _staerke_alt = _staerke()
	for e: Actor in get_tree().get_nodes_in_group("team1"): if not e.is_dead(): e.setze_staerke(e.staerke_f * q)

func _tot(nr: int) -> String: return "%s_tot%d" % [id, nr]
## Feste Gegner [Art, x, z]. Besiegte kommen nicht wieder.
func gruppe(ab: int, liste: Array, sicht := 8.0) -> void:
	for i in liste.size():
		var g: Array = liste[i]; if State.flags.has(_tot(ab + i)): continue
		for a: Actor in _schar(g, liste[(i + 1) % liste.size()], false, ab + i): a.sicht = sicht

## Ein Gegner einer Liste, bei Schwarmwesen gleich zwei: das zweite steht einen Schritt zum Nachbarn hin und zaehlt nicht fuer den Spielstand.
func _schar(g: Array, nachbar: Array, rise: bool, nr: int, hart := rudel_f) -> Array:
	if Abilities.UNITS[g[0]].get("boss", false): hart = 1.0
	var at := Vector2(g[1], g[2]); var o := [_spawn(g[0], Vector3(at.x, (hoehe(at.x, at.y) + 0.2) if rise else (_grund(at.x, at.y) + 0.3), at.y), rise, nr, 1.0, hart)]
	if Abilities.UNITS[g[0]].get("eigen", {}).has("schwarm"):
		var p := at + ((Vector2(nachbar[1], nachbar[2]) - at).normalized() if nachbar != g else Vector2.RIGHT) * 0.95; o.append(_spawn(g[0], Vector3(p.x, (hoehe(p.x, p.y) + 0.2) if rise else (_grund(p.x, p.y) + 0.3), p.y), rise, -1, 1.0, hart))
	return o

var _fallen: Array = []
## Gegner, die erst aus dem Boden steigen, wenn jemand nahe kommt.
func falle(ab: int, at: Vector3, r: float, liste: Array, hart := rudel_f) -> void:
	var offen := []; for i in liste.size(): if not State.flags.has(_tot(ab + i)): offen.append([ab + i, liste[i]])
	if not offen.is_empty(): _fallen.append([at, r, offen, hart])
func _pruefe_fallen() -> void:
	if Game.talking or _over: return
	for f: Array in _fallen:
		if party.leader().flach(f[0]) > float(f[1]): continue
		_fallen.erase(f); Sfx.play("sog", f[0])
		for i in f[2].size(): var q: Array = f[2][i]; _schar(q[1], f[2][(i + 1) % f[2].size()][1], true, q[0], f[3])
		return

func _spawn(u: String, at: Vector3, rise: bool, nr := -1, f := 1.0, hart := 1.0) -> Actor:
	var a := Actor.gegner(u, f * hart * (tief_f if State.grad > 0 else 1.0) * _staerke()); a.add_to_group("team1"); a.position = at; a.facing = randf() * TAU; a.spawn_rise = rise
	add_child(a); a.brain = _hirn(u).setup(a); a.add_child(a.brain)
	a.died.connect(func(_x: Actor) -> void:
		if nr >= 0: State.flags[_tot(nr)] = 1
		_beute(a, f); Journal.sieg(u); State.gib_xp(roundi(float(a.d.xp) * (f if Kapitel.wert("klein") else 1.0))); _gefallen(a, nr)
		if _fallen.is_empty() and get_tree().get_nodes_in_group("team1").all(func(e: Actor) -> bool: return e.is_dead()):
			Game.area_cleared.emit(); if stille != "": Game.message.emit(stille, Hud.GOLD)
		_nach_kampf())
	return a
func _hirn(u: String) -> EnemyBrain: return BossBrain.new() if u == "zoellner" else (StimmeBrain.new() if u == "stimme" else EnemyBrain.new())

## Darf die Gruppe noch einmal aufstehen? Nur in der Kampagne, siehe Ort
func _gnade() -> bool: return false
func _alle_gefallen() -> void:
	if _gnade(): return
	_end("Die Flut nimmt euch", "Letzten Stand laden: "); hud.rat = Lehre.rat()
func _nach_kampf() -> void: await get_tree().create_timer(1.2).timeout; _sichern()

func _beute(a: Actor, f: float) -> void:
	var stark: bool = a.d.get("boss", false); var am := a.global_position; am.y = _grund(am.x, am.z) + 0.05; var fund := 0.0; var gf := 1.0
	var viele := 0.5 if a.d.get("eigen", {}).has("schwarm") else 1.0
	for m in party.members: fund += m.hero.mod("fund"); gf += m.hero.mod("gold") / 100.0
	if not Kapitel.wert("zufall"):
		# Der Prolog wuerfelt nicht: Bosse tragen genau ein festes Stueck, alle anderen hoechstens einen Trank
		var fest := Items.fuer_held(Items.Dinge.BOSSFUND.get(a.unit, ""), State.held())
		if stark and f <= 1.3 and fest != "" and not fest in State.einzelstuecke(): add_child.call_deferred(Loot.neu(am, party, Items.einzel(fest)))
		elif not stark and State.traenke < 5 and State.rng.randf() < float(Kapitel.wert("trank")) * viele: State.traenke += 1; Game.message.emit("Ein heiler Trank", Hud.TEAL)
	else: for i in (6 if stark else (1 if State.rng.randf() < 0.58 * (1.0 + fund / 100.0) * viele else 0)):
		var w := TAU * i / 6.0 + 0.5; add_child.call_deferred(Loot.neu(am + Vector3(cos(w), 0, sin(w)) * (1.3 if stark else 0.2), party, Items.wuerfle(State.rng, State.held().stufe(), State.waffentypen(), fund, stark, State.einzelstuecke())))
	if stark or State.rng.randf() < 0.4 * viele: add_child.call_deferred(Loot.neu(am + Vector3(0.4, 0, -0.4), party, {}, roundi(State.rng.randf_range(3, 8) * f * gf * (5.0 if stark else 1.0))))

func _end(title: String, h: String) -> void:
	if _over: return
	_over = true
	await get_tree().create_timer(1.8).timeout
	Sfx.play("glocke", party.leader().global_position)
	hud.banner = title; hud.hint = h + hud.glyph("interact")

func _process(d: float) -> void:
	if party == null or party.members.is_empty(): return
	_lamp.position = party.leader().global_position + Vector3(0.9, 2.3, 0.9)
	if not get_tree().paused:
		State.zeit += d; _pruefe_fallen(); _unterwegs(d); _rette(d)
		# Netz unter der Welt: wer durch den Boden rutscht, steht sofort wieder obenauf
		for m in party.members: if m.global_position.y < hoehe(m.global_position.x, m.global_position.z) - 6.0: m.global_position = party.leader().global_position + Vector3(0.6, 0.6, 0.4) if m != party.leader() else Vector3(m.global_position.x, hoehe(m.global_position.x, m.global_position.z) + 0.6, m.global_position.z); m.velocity = Vector3.ZERO
	_tick(d)
	if hud and hud.banner != "" and Input.is_action_just_pressed("interact"):
		if Save.laden("auto"): Gebiete.lade()
		else: get_tree().change_scene_to_file("res://ui/title.tscn")
