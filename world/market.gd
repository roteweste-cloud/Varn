extends Node3D
## Ertrunkener Markt: Begegnungen, Gefaehrten, Auftraege, Lager und Uebungsglocke. Alle Fortschritte stehen in State.flags.
const P := "res://art/models/"
var party: Party
var hud: Hud
var _nav: NavigationRegion3D
var _stat: Node3D
var _t0 := 0
var _ground := FastNoiseLite.new()
var _over := false
var _lamp: OmniLight3D
var _wave := false

func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	_ground.seed = 33; _ground.frequency = 0.07
	seed(1033)
	_environment()
	_nav = NavigationRegion3D.new(); add_child(_nav)
	_stat = Node3D.new(); _nav.add_child(_stat)
	_terrain(); _buildings(); _dressing(); _lights()
	var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.agent_radius = 0.5; nm.agent_height = 1.75; nm.agent_max_climb = 0.25; nm.cell_size = 0.25; nm.cell_height = 0.25
	_nav.navigation_mesh = nm; _nav.bake_navigation_mesh(false)
	_party(); _dinge(); _foes()
	var amb := AudioStreamPlayer.new(); var st: AudioStreamWAV = load("res://audio/ambiente.wav")
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate)
	amb.stream = st; amb.volume_db = -14.0; amb.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(amb); amb.play()
	Game.party_wiped.connect(func() -> void: _end("Die Flut nimmt euch", "Letzten Stand laden: "))
	Game.vor_speichern = _merke
	State.beitritt.connect(_kommt); State.ereignis.connect(_ereignis)
	Game.message.emit("Ertrunkener Markt", Hud.GOLD)
	_warm_up()
	if State.zeit < 1.0: State.quest("markt", 1)
	if "--bilder" in OS.get_cmdline_user_args(): add_child((load("res://tools/bilder.gd") as GDScript).new())
	if "--bot" in OS.get_cmdline_user_args(): add_child((load("res://tools/bot.gd") as GDScript).new())

## Jeden Effekt einmal hinter der Aufblende zeichnen, damit im Kampf nichts nachladen muss.
func _warm_up() -> void:
	hud.fade = 1.0
	var at := party.leader().global_position + Vector3(1.5, 0, -1.5)
	for i in 3: await get_tree().process_frame
	Fx.ring(self, at, 1.0, Color.WHITE); Fx.zone(self, at, 1.0, Color.WHITE, 0.3, true); Fx.slash(self, party.leader(), 1.5, 2.0, 1, Color.WHITE); Fx.burst(self, at + Vector3.UP, Color.WHITE, 4)
	var h := CharacterBuilder.harpoon(); var t := Trail3D.new(); t.material_mode = 1; t.mesh_alignment = 1; h.add_child(t); add_child(h); h.global_position = at + Vector3.UP
	for i in 24: h.position.x += 0.05; await get_tree().process_frame
	h.queue_free(); create_tween().tween_property(hud, "fade", 0.0, 0.8)

func _environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.012, 0.03, 0.038)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.24, 0.42, 0.48); e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25
	e.ssao_enabled = true; e.ssao_radius = 0.9; e.ssao_intensity = 2.2
	e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.0
	e.fog_enabled = true; e.fog_light_color = Color(0.06, 0.15, 0.17); e.fog_density = 0.010; e.fog_height = 0.6; e.fog_height_density = 0.10
	e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = 1.06
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-52, -28, 0); moon.light_color = Color(0.56, 0.76, 0.88); moon.light_energy = 0.85
	moon.shadow_enabled = true; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; moon.directional_shadow_max_distance = 34.0; moon.shadow_blur = 1.4
	add_child(moon)

func height(x: float, z: float) -> float:
	var h := _ground.get_noise_2d(x, z) * 0.16 + _ground.get_noise_2d(x * 5.0, z * 5.0) * 0.025
	var pool := Vector2(x - 11.0, (z - 7.0) * 1.15).length()   # abgesackte Ecke mit Restwasser
	return h - smoothstep(6.5, 2.5, pool) * 1.3

func _terrain() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 56; var s := 60.0 / n
	for i in n + 1: for j in n + 1:
		var x := -30.0 + i * s; var z := -30.0 + j * s
		st.set_uv(Vector2(x, z) * 0.33); st.set_smooth_group(0); st.add_vertex(Vector3(x, height(x, z), z))
	for i in n: for j in n:
		if -30.0 + i * s < -15.0 or -30.0 + j * s < -13.0: continue
		var a := i * (n + 1) + j
		for k: int in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]: st.add_index(k)
	st.generate_normals(); st.generate_tangents()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/varn_ground.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise())
	for q: Array in [["stone_tex", "diffuse"], ["stone_nrm", "nor_gl"], ["stone_arm", "arm"]]: m.set_shader_parameter(q[0], load("res://art/textures/ph_cobblestone_floor_08_%s.jpg" % q[1]))
	mi.material_override = m; _stat.add_child(mi)
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = mi.mesh.create_trimesh_shape(); b.add_child(c); _stat.add_child(b)
	var wa := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); wa.mesh = pm; wa.position.y = -0.16
	var wm := ShaderMaterial.new(); wm.shader = load("res://art/shaders/ebb_water.gdshader"); wm.set_shader_parameter("noise_tex", Materials.noise())
	wa.material_override = wm; wa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(wa)
	# unsichtbare Grenzen
	for q: Array in [[Vector3(0, 2, -12.4), Vector3(44, 6, 1)], [Vector3(-14.4, 2, 0), Vector3(1, 6, 44)], [Vector3(0, 2, 13.5), Vector3(44, 6, 1)], [Vector3(16.5, 2, 0), Vector3(1, 6, 44)], [Vector3(11.5, 1, 7.4), Vector3(7, 4, 6)]]: _solid(q[0], q[1])

func _solid(at: Vector3, sz: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = sz; c.shape = s
	b.add_child(c); b.position = at; b.rotation.y = yaw; _stat.add_child(b)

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

func _buildings() -> void:
	var v := "village/"
	var walls := ["Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Wide_Round", "Wall_UnevenBrick_Door_Round", "Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Thin_Round", "Wall_UnevenBrick_Straight", "Wall_UnevenBrick_Window_Wide_Round"]
	var upper := ["Wall_Plaster_WoodGrid", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Straight", "", "Wall_Plaster_WoodGrid", "", ""]
	# Hinterseite (-Z): Haeuserzeile, oben weggebrochen
	for i in 13:
		var x := -12.0 + i * 2.0
		if i == 6: continue                                   # Gasse
		put(v + walls[i % 7], Vector3(x, 0, -11.6), 0.0, 1.0, Vector3.ZERO, false)
		if upper[(i * 3) % 7] != "" and i != 5 and i != 7: put(v + upper[(i * 3) % 7], Vector3(x, 3.0, -11.6), 0.0, 1.0, Vector3.ZERO, false)
	# linke Seite (-X)
	for i in 11:
		var z := -10.0 + i * 2.0
		if i == 7: continue
		put(v + walls[(i * 2 + 1) % 7], Vector3(-13.6, 0, z), 90.0, 1.0, Vector3.ZERO, false)
		if upper[(i * 2) % 7] != "" and i < 6: put(v + upper[(i * 2) % 7], Vector3(-13.6, 3.0, z), 90.0, 1.0, Vector3.ZERO, false)
	for q: Array in [[-13.4, -11.4], [-1.0, -11.5], [1.0, -11.5], [13.0, -11.5]]:
		put(v + "Corner_Exterior_Brick", Vector3(q[0], 0, q[1]), 0, 1.0, Vector3.ZERO, false); put(v + "Corner_Exterior_Brick", Vector3(q[0], 3.0, q[1]), 0, 1.0, Vector3.ZERO, false)
	# Haeuser haben Tiefe: dunkle Baukoerper und Daecher hinter den Fassaden
	var dark := Materials.make("MI_UnevenBrick", {"tint": Color(0.10, 0.13, 0.14), "wetness": 0.3})
	for q: Array in [[Vector3(-7.4, 1.5, -15.0), Vector3(12.0, 3.0, 6.0)], [Vector3(7.4, 1.5, -15.0), Vector3(12.0, 3.0, 6.0)], [Vector3(-17.0, 1.5, -4.2), Vector3(6.0, 3.0, 15.5)], [Vector3(-17.0, 1.5, 9.5), Vector3(6.0, 3.0, 8.0)]]:
		var bm := BoxMesh.new(); bm.size = q[1]; var bx := MeshInstance3D.new(); bx.mesh = bm; bx.position = q[0]; bx.material_override = dark; add_child(bx)
	for q: Array in [["6x8", -10.0, 5.6, -15.4, 0], ["4x6", -4.2, 3.0, -14.9, 90], ["6x8", 5.4, 3.2, -15.2, 90], ["4x4", 11.2, 5.6, -14.6, 0], ["6x10", -17.2, 5.6, -6.2, 0], ["4x6", -16.6, 3.0, 1.0, 0], ["6x6", -17.2, 3.1, 10.0, 0]]:
		put(v + "Roof_RoundTiles_" + str(q[0]), Vector3(q[1], q[2], q[3]), q[4], 1.0, Vector3(randf_range(-2, 2), 0, randf_range(-3, 3)), false, {"salt": 0.3, "tint": Color(0.52, 0.60, 0.62)})
	# Truemmer im Vordergrund bleiben niedrig, damit die Sicht frei ist
	for i in 26:
		var a := randf() * TAU; var r := randf_range(0.4, 2.2); var c: Vector2 = [Vector2(7.5, -9.0), Vector2(-11.5, 6.5), Vector2(4.5, 11.0)][i % 3]
		put(v + "Prop_Brick%d" % (1 + i % 4), Vector3(c.x + cos(a) * r, randf_range(-0.02, 0.1), c.y + sin(a) * r), randf() * 360, randf_range(1.2, 2.4), Vector3(randf() * 40, 0, randf() * 40), false)
	for q: Array in [[-12.9, -4.0, 90], [-12.9, 2.0, 90], [-6.0, -11.2, 0], [8.0, -11.2, 0]]: put(v + "Prop_Vine%d" % [1, 2, 4, 5][randi() % 4], Vector3(q[0], 2.6, q[1]), q[2], 1.2, Vector3.ZERO, false, {"tint": Color(0.35, 0.6, 0.5)})

func _dressing() -> void:
	var p := "props/"
	put(p + "Stall_Empty", Vector3(-8.2, 0, -8.6), 8); put(p + "Stall_Empty", Vector3(-4.6, 0.02, -9.0), -6, 1.0, Vector3(0, 0, 5))
	put(p + "Stall_Cart_Empty", Vector3(-10.6, 0, 1.0), 74); put(p + "Stall_Empty", Vector3(6.6, -0.05, -7.6), -28, 1.0, Vector3(4, 0, -9))
	put("village/Prop_Wagon", Vector3(3.2, 0.05, 8.2), 118, 1.0, Vector3(0, 0, 7))
	for q: Array in [[-11.4, -9.6], [-10.7, -10.2], [-11.8, -8.7], [9.8, -9.2], [10.5, -8.6], [-12.2, 4.4], [2.0, 10.4]]: put(p + "Barrel", Vector3(q[0], 0, q[1]), randf() * 360, randf_range(0.95, 1.1))
	put(p + "Barrel", Vector3(-6.4, 0.3, 4.6), 40, 1.0, Vector3(90, 0, 0), false); _solid(Vector3(-6.4, 0.4, 4.9), Vector3(0.9, 0.8, 0.9))
	for q: Array in [[-6.5, -9.9, 10], [-12.4, -2.0, 30], [5.0, -9.8, -12], [11.6, -6.4, 24], [-11.9, 8.4, 50]]: put(p + "Crate_Wooden", Vector3(q[0], 0, q[1]), q[2])
	put(p + "Crate_Wooden", Vector3(-6.3, 0.75, -9.8), 32, 0.8, Vector3.ZERO, false)
	for q: Array in [[-9.0, -8.0], [-3.6, -8.2], [5.6, -7.0], [-9.8, 1.9], [4.4, 7.4]]: put(p + ["Vase_2", "Vase_4", "Bucket_Wooden_1", "Pot_1", "Vase_Rubble_Medium"][randi() % 5], Vector3(q[0], 0.02, q[1]), randf() * 360, 1.1, Vector3.ZERO, false)
	put(p + "Rope_1", Vector3(-2.2, 0.03, 5.8), 20, 1.3, Vector3.ZERO, false); put(p + "Chain_Coil", Vector3(7.6, 0.02, -2.4), 0, 1.3, Vector3.ZERO, false)
	put(p + "Banner_1", Vector3(-3.0, 3.5, -11.3), -90, 1.25, Vector3.ZERO, false, {"tint": Color(0.16, 0.34, 0.36)}); put(p + "Banner_2", Vector3(-13.2, 3.5, -1.0), 0, 1.25, Vector3.ZERO, false, {"tint": Color(0.42, 0.24, 0.13)})
	# Salzkristalle: Wahrzeichen von Tiefvarn
	for c: Array in [[Vector3(0.4, 0, 0.2), 22, 1.25], [Vector3(8.2, -0.1, 3.6), 14, 0.9], [Vector3(-12.4, 0, 7.4), 13, 0.9], [Vector3(12.6, 0, -4.0), 16, 1.0], [Vector3(-4.0, 0, 11.4), 12, 0.8]]:
		_crystals(c[0], c[1], c[2])
	for i in 3:
		var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(46, 46); f.mesh = pm; f.position = Vector3(i * 3.0 - 3.0, 0.35 + i * 0.4, i * 2.0 - 2.0)
		var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/fog_sheet.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("density", 0.30 - i * 0.06)
		f.material_override = m; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)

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
	if sh: o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; o.shadow_blur = 1.5
	add_child(o); return o

func _lights() -> void:
	for q: Array in [[Vector3(-7.0, 1.6, -11.45), 0.0, true], [Vector3(-13.4, 1.6, 3.0), 90.0, true], [Vector3(7.0, 1.6, -11.45), 0.0, true]]:
		put("props/Lantern_Wall", q[0], q[1], 1.0, Vector3.ZERO, false, {"wetness": 0.3, "salt": 0.1})
		var out := Vector3(0, 0, 1.15).rotated(Vector3.UP, deg_to_rad(q[1]))
		var l := _omni((q[0] as Vector3) + out + Vector3.UP * 0.55, Color(1.0, 0.66, 0.32), 4.2, 9.5, q[2])
		var bulb := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.07; sp.height = 0.16; bulb.mesh = sp
		var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(3.2, 1.9, 0.8); bulb.material_override = bm; bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulb.position = l.position; add_child(bulb)
		var tw := l.create_tween().set_loops(); for k in 5: tw.tween_property(l, "light_energy", randf_range(3.5, 4.6), randf_range(0.12, 0.4))

func _exit_tree() -> void: Game.vor_speichern = Callable(); Game.talking = false

func _party() -> void:
	party = Party.new(); add_child(party)
	var mitte := Vector3(State.platz.get("x", -9.0), 0.3, State.platz.get("z", 8.6)); var i := 0
	for u: String in State.gruppe: _stelle(u, mitte + (Rules.formation(0, i - 1).rotated(Vector3.UP, deg_to_rad(135.0)) if i > 0 else Vector3.ZERO)); i += 1
	var cam := Camera3D.new(); cam.fov = 38.0; cam.near = 0.5; cam.far = 80.0; add_child(cam); cam.make_current()
	party.start(cam)
	var layer := CanvasLayer.new(); layer.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(layer)
	_lamp = _omni(Vector3.ZERO, Color(1.0, 0.80, 0.58), 2.3, 8.0, false); _lamp.light_specular = 0.15
	hud = Hud.new(); hud.party = party; layer.add_child(hud)

## Neue Figuren landen immer auf begehbarem Boden.
func _stelle(u: String, at: Vector3) -> void:
	var a := Actor.aus_held(State.helden[u]); a.add_to_group("team0"); a.facing = deg_to_rad(135.0)
	# Kurz nach einem Szenenwechsel ist die Wegkarte leer und liefert den Nullpunkt: dann gilt der gewuenschte Ort.
	var q := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, at) if NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map) > 0 else at
	if q.distance_to(at) > 3.0: q = at
	a.position = Vector3(clampf(q.x, -13.2, 15.2), 0.4, clampf(q.z, -11.0, 12.4)); add_child(a); a.hp = maxf(a.max_hp * State.helden[u].hp_anteil, 1.0); party.add(a)

func _merke() -> void:
	var p := party.leader().global_position; State.platz = {"x": p.x, "z": p.z}
	for m in party.members: m.hero.hp_anteil = clampf(m.hp / m.max_hp, 0.2, 1.0)

var _npcs := {}
const LATERNEN := [Vector3(-5.6, 0, -0.8), Vector3(3.6, 0, 4.4), Vector3(10.6, 0, -1.2)]
const LAGER := Vector3(-8.2, 0, 11.4)
func _dinge() -> void:
	if not "iven" in State.gruppe: _npc("iven", "iven", Vector3(-5.6, 0, 10.2), 200, "iven", "Mit dem Mönch sprechen", "Idle")
	if not "dorrin" in State.gruppe: _npc("dorrin", "dorrin", Vector3(0.0, 0, -10.6), 10, "dorrin", "Den Fremden ansprechen", "Idle_FoldArms")
	if not State.flags.has("grete_gerettet") or State.flags.has("grete_verraten"): _npc("grete", "bergerin", Vector3(14.2, 0, -8.6), 250, "grete", "Mit der Bergerin sprechen", "Crouch_Idle")
	# Lager
	_feuer(LAGER); add_child(Interact.neu(LAGER, "Rasten", _rasten, Callable(), 0.8))
	for q: Array in [[Vector3(-1.3, 0, 0.3), 30.0], [Vector3(1.0, 0, 0.9), 120.0]]: put("props/Bench", LAGER + q[0], q[1], 0.9, Vector3.ZERO, false)
	# Totenlaternen
	for i in 3:
		put("props/CandleStick_Stand", LATERNEN[i], 0, 1.25, Vector3.ZERO, false); var f := "licht%d" % (i + 1)
		if State.flags.has(f): _flamme(LATERNEN[i])
		else: add_child(Interact.neu(LATERNEN[i], "Laterne anzünden", _anzuenden.bind(i), func() -> bool: return State.quests.get("lichter", 0) >= 1 and not State.flags.has(f)))
	# Zollkiste
	var k := put("props/Chest_Wood", Vector3(5.4, 0, -10.4), 0, 1.15, Vector3.ZERO, true, {"tint": Color(0.7, 0.62, 0.5)}); k.name = "Kiste"
	add_child(Interact.neu(Vector3(5.4, 0, -9.6), "Versiegelte Kiste", _rede.bind("kiste", null), func() -> bool: return not State.erledigt("zollkiste")))
	# Uebungsglocke: beliebig viele, staerker werdende Wellen
	_glocke(Vector3(1.4, 0, 11.6)); add_child(Interact.neu(Vector3(1.4, 0, 11.0), "Glocke läuten: Gegnerwelle", _laeuten, func() -> bool: return State.erledigt("markt")))

func _npc(id: String, look: String, at: Vector3, yaw: float, d: String, t: String, ruhe: String) -> void:
	var n := Npc.neu(look, at, yaw, ruhe); add_child(n); var i := Interact.neu(at, t, _rede.bind(d, n)); add_child(i); _npcs[id] = [n, i]

func _rede(d: String, n: Npc) -> void:
	party.redet_mit = n; if n: n.rede(true, party.leader())
	var l := party.leader(); if n: var q := n.global_position - l.global_position; l.facing = atan2(q.x, q.z)
	hud.dialog.starte(d); await hud.dialog.zu_ende
	if n and is_instance_valid(n): n.rede(false)
	party.redet_mit = null; _sichern()

## Gefaehrte schliesst sich an: Standfigur verschwindet, Kampffigur steht an derselben Stelle.
func _kommt(u: String) -> void:
	var at := party.leader().global_position + Vector3(1.2, 0, 1.2)
	if _npcs.has(u): at = _npcs[u][0].global_position; for q: Node in _npcs[u]: q.queue_free()
	_npcs.erase(u); _stelle(u, at); _nachziehen(); Game.message.emit("%s schließt sich der Gruppe an" % State.helden[u].name, Hud.GOLD); Sfx.ui("befehl")

func _ereignis(n: String) -> void:
	if n == "iven_lichter": await get_tree().process_frame; _rede("iven_lichter", null)

func _anzuenden(i: int) -> void:
	State.flags["licht%d" % (i + 1)] = 1; _flamme(LATERNEN[i]); Sfx.play("glocke", LATERNEN[i]); State.gib_xp(10)
	if range(1, 4).all(func(k: int) -> bool: return State.flags.has("licht%d" % k)): State.quest("lichter", 2)
	_sichern()

func _flamme(at: Vector3) -> void:
	var o := Fx.orb(Color(1.0, 0.72, 0.36), 0.07); o.position = at + Vector3.UP * 1.95; add_child(o); _omni(at + Vector3.UP * 2.0, Color(1.0, 0.72, 0.4), 2.2, 6.0, false)

func _feuer(at: Vector3) -> void:
	for i in 6: put("props/Candle_%d" % (1 + i % 2), at + Vector3(cos(i * 1.05) * 0.75, 0, sin(i * 1.05) * 0.75), i * 40, 1.6, Vector3.ZERO, false, {"tint": Color(0.95, 0.9, 0.8), "wetness": 0.2, "salt": 0.1})
	put("props/Cauldron", at, 20, 0.8, Vector3.ZERO, false, {"wetness": 0.3, "salt": 0.2})
	for i in 6: var o := Fx.orb(Color(1.0, 0.68, 0.3), 0.03); o.position = at + Vector3(cos(i * 1.05) * 0.75, 0.42, sin(i * 1.05) * 0.75); add_child(o)
	var l := _omni(at + Vector3.UP * 0.9, Color(1.0, 0.68, 0.36), 2.8, 6.5, false); var tw := l.create_tween().set_loops(); for k in 4: tw.tween_property(l, "light_energy", randf_range(2.3, 3.1), randf_range(0.15, 0.4))

func _glocke(at: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [Vector2(0.0, 0.95), Vector2(0.20, 0.92), Vector2(0.28, 0.80), Vector2(0.31, 0.50), Vector2(0.38, 0.22), Vector2(0.52, 0.0), Vector2(0.44, 0.0), Vector2(0.28, 0.45)]; var n := 20
	for i in n: for j in pr.size() - 1:
		var pk := func(k: int, m: int) -> Vector3: return Vector3(cos(TAU * k / n) * pr[m].x, pr[m].y, sin(TAU * k / n) * pr[m].x)
		for q: Array in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]: st.set_uv(Vector2(float(q[0]) / n * 3.0, float(q[1]) * 0.3)); st.add_vertex(pk.call(q[0], q[1]))
	st.index(); st.generate_normals(); st.generate_tangents(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.position = at + Vector3.UP * 0.95; mi.material_override = Materials.make("MI_Trim_Metal", {"wetness": 0.7, "salt": 0.5, "tint": Color(0.85, 0.66, 0.42)}); add_child(mi)
	for q: Array in [[Vector3(-0.8, 1.1, 0), Vector3(0.14, 2.2, 0.14)], [Vector3(0.8, 1.1, 0), Vector3(0.14, 2.2, 0.14)], [Vector3(0, 2.1, 0), Vector3(1.9, 0.16, 0.18)]]:
		var bm := BoxMesh.new(); bm.size = q[1]; var b := MeshInstance3D.new(); b.mesh = bm; b.position = at + q[0]; b.material_override = Materials.make("MI_WoodTrim", {"wetness": 0.6, "salt": 0.5}); add_child(b)
	_solid(at + Vector3.UP, Vector3(1.8, 2.0, 0.7))

## Rast: heilt, fuellt Traenke, erlaubt kostenloses Umlernen, speichert.
func _rasten() -> void:
	for m in party.members:
		if m.is_dead(): m.revive(1.0)
		m.hp = m.max_hp; m.power = maxf(m.power, 50.0); m.zust.clear(); for k: String in m.cds: m.cds[k] = 0.0
	State.traenke = maxi(State.traenke, 3); _sichern(); Game.message.emit("Ausgeruht. Umlernen kostet hier nichts.", Hud.TEAL)
	await _rede("lager", null)
	if not Game.talking: hud.menu.oeffne(0, true, party.active)

func _sichern() -> void:
	if not party.in_fight() and not _over: Game.speichere("auto")

func _laeuten() -> void:
	var w := int(State.flags.get("welle", 0)) + 1; State.flags["welle"] = w; Sfx.play("glocke", party.leader().global_position); Game.message.emit("Welle %d" % w, Hud.GOLD)
	var li := []; for i in mini(3 + w, 9): li.append("ertrunkener" if i % 3 == 0 else ("salzling" if i % 3 == 1 or w < 3 else "ertrunkener"))
	if w % 3 == 0: li.append("schlickfresser")
	for i in li.size():
		var a := TAU * i / li.size(); var p := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, Vector3(0.5 + cos(a) * 5.5, 0, 3.0 + sin(a) * 4.5)); _spawn(li[i], Vector3(p.x, 0.3, p.z), true, -1, 1.0 + 0.22 * w)

func _foes() -> void:
	_staerke_alt = _staerke()
	var i := 0
	for g: Array in [
		["ertrunkener", Vector3(-2.2, 0.3, 3.0)], ["ertrunkener", Vector3(-0.4, 0.3, 4.2)], ["ertrunkener", Vector3(-1.6, 0.3, 5.2)],
		["salzling", Vector3(-8.6, 0.3, -4.4)], ["salzling", Vector3(-6.4, 0.3, -5.8)], ["salzling", Vector3(-9.8, 0.3, -6.0)], ["ertrunkener", Vector3(-7.4, 0.3, -3.0)],
		["schlickfresser", Vector3(6.4, 0.3, -3.2)], ["salzling", Vector3(8.2, 0.3, -5.0)], ["salzling", Vector3(4.6, 0.3, -5.4)]]:
		if not State.flags.has("tot%d" % i): _spawn(g[0], g[1], false, i)
		i += 1

## Groessere Gruppen treffen auf zaehere Gegner. Gilt auch fuer Gegner, die beim Beitritt schon dastehen.
func _staerke() -> float: return float(State.GRAD_F[State.grad]) * (1.0 + 0.55 * maxi(State.gruppe.size() - 3, 0))
var _staerke_alt := 1.0
func _nachziehen() -> void:
	var q := _staerke() / _staerke_alt; _staerke_alt = _staerke()
	for e: Actor in get_tree().get_nodes_in_group("team1"): if not e.is_dead(): e.setze_staerke(e.staerke_f * q)

func _spawn(u: String, at: Vector3, rise: bool, nr := -1, f := 1.0) -> void:
	var a := Actor.gegner(u, f * _staerke()); a.add_to_group("team1"); a.position = at; a.facing = randf() * TAU; a.spawn_rise = rise
	if nr in [0, 1, 2]: a.sicht = 5.5   # Am Anfang bleibt Zeit fuer Iven, das Lager und den Baum.
	add_child(a); a.brain = EnemyBrain.new().setup(a); a.add_child(a.brain)
	a.died.connect(func(_x: Actor) -> void:
		if nr >= 0: State.flags["tot%d" % nr] = 1
		_beute(a, f); State.gib_xp(roundi(float(a.d.xp) * f))
		if u == "schlickfresser" and nr >= 0:
			State.quest("markt", 2); if State.quests.get("marke", 0) == 1: State.quest("marke", 2)
			else: State.flags["marke_da"] = 1
		if get_tree().get_nodes_in_group("team1").all(func(e: Actor) -> bool: return e.is_dead()):
			Game.area_cleared.emit(); if nr >= 0 or State.erledigt("markt"): Game.message.emit("Der Markt schweigt", Hud.GOLD)
		_nach_kampf())

func _nach_kampf() -> void:
	await get_tree().create_timer(1.2).timeout
	_sichern()

func _beute(a: Actor, f: float) -> void:
	var stark: bool = a.d.get("boss", false); var am := a.global_position; am.y = 0.05; var fund := 0.0
	for m in party.members: fund += m.hero.mod("fund")
	for i in (3 if stark else (1 if State.rng.randf() < 0.32 * (1.0 + fund / 100.0) else 0)):
		var w := TAU * i / 3.0 + 0.5; add_child.call_deferred(Loot.neu(am + Vector3(cos(w), 0, sin(w)) * (0.9 if stark else 0.2), party, Items.wuerfle(State.rng, State.held().stufe(), State.waffentypen(), fund, stark, State.einzelstuecke())))
	if stark or State.rng.randf() < 0.4: add_child.call_deferred(Loot.neu(am + Vector3(0.4, 0, -0.4), party, {}, roundi(State.rng.randf_range(3, 8) * f * (5.0 if stark else 1.0))))

func _end(title: String, h: String) -> void:
	if _over: return
	_over = true
	await get_tree().create_timer(1.8).timeout
	Sfx.play("glocke", party.leader().global_position)
	hud.banner = title; hud.hint = h + hud.glyph("interact")

func _process(d: float) -> void:
	if party: _lamp.position = party.leader().global_position + Vector3(0.9, 2.3, 0.9)
	if not get_tree().paused: State.zeit += d
	if State.flags.has("marke_da") and State.quests.get("marke", 0) == 1: State.quest("marke", 2)
	if not _wave:
		for e: Actor in get_tree().get_nodes_in_group("team1"):
			if e.d.get("boss", false) and e.hp < e.max_hp * 0.55 and not State.erledigt("markt"):
				_wave = true; Game.message.emit("Aus dem Wasser steigen Ertrunkene!", Color(0.5, 0.9, 0.85)); Sfx.play("glocke", e.global_position)
				for q: Vector3 in [Vector3(5.6, 0.2, 5.4), Vector3(6.6, 0.2, 2.2), Vector3(9.4, 0.2, 1.8), Vector3(3.6, 0.2, 5.0)]: _spawn("ertrunkener", q, true)
				break
	if hud and hud.banner != "" and Input.is_action_just_pressed("interact"):
		if Save.laden("auto"): get_tree().reload_current_scene()
		else: State.neues_spiel(State.held().klasse, State.grad); get_tree().reload_current_scene()
