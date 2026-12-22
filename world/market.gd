extends Node3D
## Qualitaetsprobe: eine Ecke des Ertrunkenen Markts. Drei Begegnungen, danach frei begehbar.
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
	_party(); _foes()
	var amb := AudioStreamPlayer.new(); var st: AudioStreamWAV = load("res://audio/ambiente.wav")
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate)
	amb.stream = st; amb.volume_db = -14.0; amb.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(amb); amb.play()
	Game.party_wiped.connect(func() -> void: _end("Die Flut nimmt euch", "Neu beginnen: "))
	Game.message.emit("Ertrunkener Markt", Hud.GOLD)
	_warm_up()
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

func _party() -> void:
	party = Party.new(); add_child(party)
	var spots := [Vector3(-9.0, 0.3, 8.6), Vector3(-10.4, 0.3, 9.4), Vector3(-9.6, 0.3, 10.4)]
	var i := 0
	for u: String in ["held", "hedda", "sefka"]:
		var a := Actor.create(u); a.add_to_group("team0"); a.position = spots[i]; a.facing = deg_to_rad(135.0); i += 1
		add_child(a); party.add(a)
	var cam := Camera3D.new(); cam.fov = 38.0; cam.near = 0.5; cam.far = 80.0; add_child(cam); cam.make_current()
	party.start(cam)
	var layer := CanvasLayer.new(); layer.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(layer)
	_lamp = _omni(Vector3.ZERO, Color(1.0, 0.80, 0.58), 2.3, 8.0, false); _lamp.light_specular = 0.15
	hud = Hud.new(); hud.party = party; layer.add_child(hud)

func _foes() -> void:
	for g: Array in [
		["ertrunkener", Vector3(-3.4, 0.3, 3.4)], ["ertrunkener", Vector3(-1.6, 0.3, 4.8)], ["ertrunkener", Vector3(-3.0, 0.3, 6.6)],
		["salzling", Vector3(-8.6, 0.3, -4.4)], ["salzling", Vector3(-6.4, 0.3, -5.8)], ["salzling", Vector3(-9.8, 0.3, -6.0)], ["ertrunkener", Vector3(-7.4, 0.3, -3.0)],
		["schlickfresser", Vector3(6.4, 0.3, -3.2)], ["salzling", Vector3(8.2, 0.3, -5.0)], ["salzling", Vector3(4.6, 0.3, -5.4)]]:
		_spawn(g[0], g[1], false)

func _spawn(u: String, at: Vector3, rise: bool) -> void:
	var a := Actor.create(u); a.add_to_group("team1"); a.position = at; a.facing = randf() * TAU; a.spawn_rise = rise
	add_child(a); a.brain = EnemyBrain.new().setup(a); a.add_child(a.brain)
	a.died.connect(func(_x: Actor) -> void:
		if get_tree().get_nodes_in_group("team1").all(func(e: Actor) -> bool: return e.is_dead()): Game.area_cleared.emit(); _end("Der Markt schweigt", "Noch einmal spielen: "))

func _end(title: String, h: String) -> void:
	if _over: return
	_over = true
	await get_tree().create_timer(1.8).timeout
	Sfx.play("glocke", party.leader().global_position)
	hud.banner = title; hud.hint = h + hud.glyph("interact")

func _process(_d: float) -> void:
	if party: _lamp.position = party.leader().global_position + Vector3(0.9, 2.3, 0.9)
	if not _wave:
		for e: Actor in get_tree().get_nodes_in_group("team1"):
			if e.d.get("boss", false) and e.hp < e.max_hp * 0.55:
				_wave = true; Game.message.emit("Aus dem Wasser steigen Ertrunkene!", Color(0.5, 0.9, 0.85)); Sfx.play("glocke", e.global_position)
				for q: Vector3 in [Vector3(5.6, 0.2, 5.4), Vector3(6.6, 0.2, 2.2), Vector3(9.4, 0.2, 1.8), Vector3(3.6, 0.2, 5.0)]: _spawn("ertrunkener", q, true)
				break
	if hud and hud.banner != "" and Input.is_action_just_pressed("interact"): get_tree().reload_current_scene()
