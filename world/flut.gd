extends Gebiet
## Die Flucht: vom Turm durch Tiefvarn und das Watt zur Ebbtreppe, die Flut im Ruecken. Kein Speichern unterwegs, bei einem Fehltritt beginnt der Lauf neu.
const ENDE := -232.0
const HINDERNIS := [[-16.0, -1], [-31.0, 1], [-46.0, -1], [-62.0, 1], [-78.0, 0], [-96.0, -1], [-112.0, 1], [-128.0, 0], [-146.0, 1], [-162.0, -1], [-180.0, 1], [-196.0, 0]]
var welle := 17.0
var _wand: Node3D
var _nass := 0.0
var _rausch := 0.0
var _fertig := false
var _lang := 0

func _einrichten() -> void:
	id = "flut"; klang = "ambiente_turm"; stufe_f = 1.4; blick = 270.0
	feld = Rect2(-252, -15, 284, 29); grenze = Rect2(-248, -5.6, 262, 11.2); tore = {"": Vector3(3.0, 0.3, 0.0)}
func _umwelt(e: Environment, m: DirectionalLight3D) -> void:
	e.background_color = Color(0.05, 0.075, 0.085); e.ambient_light_color = Color(0.30, 0.50, 0.56); e.ambient_light_energy = 0.62
	e.fog_light_color = Color(0.16, 0.24, 0.25); e.fog_density = 0.013; e.fog_height = 0.4; e.fog_height_density = 0.10
	m.rotation_degrees = Vector3(-32, -62, 0); m.light_color = Color(1.0, 0.84, 0.68); m.light_energy = 1.05   # im Osten wird es hell
func hoehe(x: float, z: float) -> float:
	var h := super(x, z) * 0.9; if absf(z) > 6.8: h -= smoothstep(6.8, 9.5, absf(z)) * 0.9
	return h if x > -214.0 else h * 0.2 + lerpf(0.0, 5.4, clampf((-214.0 - x) / 13.0, 0.0, 1.0))
func _boden() -> Material:
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/watt_ground.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("fein_tex", load("res://art/textures/ph_rock_wall_10_diffuse.jpg")); return m

func _bauen() -> void:
	wasser(-0.42, Color(0.12, 0.24, 0.24), Color(0.02, 0.05, 0.06)); nebel(1, 0.2, 70.0)
	wand(Vector2(-250, -6.4), Vector2(14, -6.4)); wand(Vector2(-250, 6.4), Vector2(14, 6.4)); _solid(Vector3(10.6, 2, 0), Vector3(1, 8, 14)); for z: float in [-6.4, 6.4]: _solid(Vector3(-232, 6, z), Vector3(40, 12, 0.6))
	var st := stoff(STEIN, Color(0.56, 0.60, 0.58)); var t := Color(0.44, 0.43, 0.39)
	# Haeuser, Mauern und Wracks am hinteren Rand
	for i in 9: var x := 6.0 - i * 9.5; if i % 3 != 2: fassade(Vector3(x - 8.0, 0, -8.6), 0.0, 4, [i % 4]); if i % 3 == 2: mauer(Vector2(x - 8.0, -8.4), Vector2(x, -8.8), 2.6 + randf())
	for i in 8: var x := -92.0 - i * 15.0; schiff(Vector3(x, -0.8, -10.0), 80 + randf_range(-16, 16), 11.0 + (i % 3) * 2.0, 4.0, 2.6, 0.5, Vector3(0, 0, 12 if i % 2 else -10), 0.0, 1.0, t, 30 + i)
	mauer(Vector2(-252, -8.0), Vector2(-210, -8.0), 7.0, 1.6); mauer(Vector2(-212, -14), Vector2(-212, -7.4), 7.0, 1.6)
	# Hindernisse: abwechselnd links, rechts oder in der Mitte, immer mit breiter Luecke
	for i in HINDERNIS.size():
		var x: float = HINDERNIS[i][0]; var s: int = HINDERNIS[i][1]; var z := s * 3.6; var br := 5.4 if s != 0 else 3.8
		match i % 4:
			0: mauer(Vector2(x, z - br * 0.5), Vector2(x + 0.4, z + br * 0.5), 1.7, 0.9); truemmer([Vector2(x + 1.6, z)], 5)
			1: schiff(Vector3(x, -0.5, z), 8, br + 1.4, 2.2, 1.3, 0.45, Vector3(0, 0, 18), 0.0, 1.0, t, 50 + i); _solid(Vector3(x, 0.8, z), Vector3(1.9, 3, br))
			2: for k in 4: put("props/" + ["Crate_Wooden", "Barrel"][k % 2], Vector3(x + randf_range(-0.5, 0.5), 0, z + (k - 1.5) * br * 0.25), randf() * 360, 1.15, Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)), false)
			3: quader(Vector3(x, 0.5, z), Vector3(0.9, 0.9, br), stoff(HOLZ, Color(0.44, 0.38, 0.32), 0.7), 6, false, Vector3(0, 0, 4)); _solid(Vector3(x, 1, z), Vector3(1.2, 3, br))
		if i % 4 == 2: _solid(Vector3(x, 1, z), Vector3(1.6, 3, br))
	for i in 13: var x := -4.0 - i * 17.0; pfahl(Vector3(x, -0.1, 5.9 if i % 2 else -5.9), 180.0 if i % 2 else 0.0, false, i % 2 == 0)
	for i in 5: _crystals(Vector3(-22.0 - i * 41.0, 0, 5.4 if i % 2 else -5.2), 9, 0.8)
	# Treibgut und Pfosten am Rand, damit der Lauf ein Ziel im Auge hat
	var p := "props/"; for i in 46:
		var x := -6.0 - i * 4.4; var s := 1.0 if i % 2 else -1.0; var art: String = ["Barrel", "Crate_Wooden", "Rope_1", "Vase_Rubble_Medium", "Bucket_Wooden_1", "Chain_Coil", "Bag"][i % 7]
		put(p + art, Vector3(x + randf_range(-1, 1), -0.08, s * randf_range(4.9, 6.1)), randf() * 360, 1.15, Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)), false)
	for i in 40: quader(Vector3(-4.0 - i * 5.2, randf_range(0.2, 0.7), randf_range(6.0, 7.4) * (1.0 if randf() < 0.6 else -1.0)), Vector3(0.18, randf_range(1.0, 2.2), 0.18), stoff(HOLZ, Color(0.36, 0.34, 0.30), 0.9), randf() * 90, false, Vector3(randf_range(-16, 16), 0, randf_range(-16, 16)))
	# Ebbtreppe
	var pl := stoff(STEIN, Color(0.66, 0.70, 0.68), 0.45); for i in 28: quader(Vector3(-213.9 - i * 0.47, 0.04 + i * 0.2, 0), Vector3(0.52, 0.3, 9.4), pl)
	for x: float in [-213.0, -229.0]: for z: float in [-5.4, 5.4]: var y := 0.0 if x > -220.0 else 5.4; quader(Vector3(x, y + 1.2, z), Vector3(0.8, 2.8, 0.8), st, 0, true); birne(Vector3(x, y + 3.0, z), Color(3.0, 1.8, 0.8), 0.18); _omni(Vector3(x, y + 3.2, z), Color(1.0, 0.70, 0.38), 3.4, 9.0, false)
	quader(Vector3(-235.6, 5.32, 0), Vector3(16.0, 0.3, 10.4), stoff(STEIN, Color(0.52, 0.55, 0.52), 0.5)); for z: float in [-3.4, 3.4]: put("props/Crate_Wooden", Vector3(-233.0, 5.45, z * 1.1), z * 20, 1.1); put("props/Barrel", Vector3(-234.4, 5.45, z * 1.25), 0, 1.1)
	_wand = _wellenbild(); _wand.position.x = welle

## Wasserwand: gewoelbter Kamm, dahinter die Flut
func _wellenbild() -> Node3D:
	var o := Node3D.new(); add_child(o); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [Vector2(-0.9, -0.5), Vector2(-0.35, 0.5), Vector2(-0.2, 1.4), Vector2(-0.7, 2.3), Vector2(-0.2, 2.75), Vector2(1.4, 2.5), Vector2(5.0, 2.0), Vector2(50.0, 1.8)]; var n := 96
	var pk := func(i: int, j: int) -> Vector3: var z := lerpf(-17, 17, float(i) / n); var w := sin(z * 0.9) * 0.28 + sin(z * 2.3 + 1.0) * 0.12 + sin(z * 6.1) * 0.05; return Vector3(pr[j].x + w * (1.0 if j < 6 else 0.0), pr[j].y * (1.0 + w * 0.35), z)
	for i in n: for j in pr.size() - 1: for q: Array in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]: st.set_uv(Vector2(q[0], q[1]) * 0.2); st.add_vertex(pk.call(q[0], q[1]))
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/welle.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(mi)
	for q: Array in [[2.4, 220, 0.10], [0.2, 160, 0.09]]:
		var g := CPUParticles3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 0.8; sm.radial_segments = 6; sm.rings = 3; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.42, 0.52, 0.50, 0.55); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.roughness = 1.0; sm.material = mt; g.mesh = sm; g.amount = q[1]; g.lifetime = 0.8; g.local_coords = false; g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; g.emission_box_extents = Vector3(0.3, 0.2, 12); g.position = Vector3(-0.5, q[0], 0); g.direction = Vector3(-1, 0.7, 0); g.spread = 35; g.initial_velocity_min = 2.0; g.initial_velocity_max = 6.0; g.gravity = Vector3(0, -9, 0); g.scale_amount_min = q[2] * 0.4; g.scale_amount_max = q[2]; o.add_child(g)
	return o

func _ready() -> void:
	super(); CompanionBrain.flucht = true
func _exit_tree() -> void: super(); CompanionBrain.flucht = false
func _inhalt() -> void:
	_wartende(); State.quest("glocke", 4); add_child(Lehre.neu(hud, [["flut", "Lauf nach links oben, zur Treppe! Alles andere ist jetzt egal. {dodge} bringt dich schneller vom Fleck.", func() -> bool: return hud.fade < 0.05, func() -> bool: return party.leader().global_position.x < -26.0]]))
func _feinde() -> void:
	gruppe(0, [["ertrunkener", -38.0, 3.6], ["wattling", -70.0, -3.8], ["wattling", -72.0, -4.4], ["ertrunkener", -104.0, 4.0], ["wattling", -137.0, -3.6], ["wattling", -139.0, 3.8], ["ertrunkener", -171.0, 3.6]], 4.0)
func _sichern() -> void: pass
func _nach_kampf() -> void: pass
func _merke() -> void: State.platz = {"tor": ""}; for m in party.members: m.hero.hp_anteil = 1.0

func _tick(d: float) -> void:
	if hud.fade > 0.3 or get_tree().paused or Game.talking or _fertig or _over: return
	if not State.flags.has("flut_begonnen"): State.flags["flut_begonnen"] = 1; _rede("flut_start", null); return
	var l := party.leader(); var ab := welle - l.global_position.x
	# Die Flut bleibt dran, laesst aber immer eine Chance
	welle -= d * (7.2 if ab > 17.0 else (4.95 if ab > 8.0 else (4.3 if ab > 4.0 else 3.4))) * float([0.86, 1.0, 1.06][State.grad]); _wand.position.x = welle; _wand.position.y = maxf(hoehe(welle, 0.0) - 1.2, -0.1) if welle < -212.0 else sin(State.zeit * 2.0) * 0.12
	Game.shake = maxf(Game.shake, clampf((13.0 - ab) / 30.0, 0.0, 0.3)); _rausch -= d; if _rausch <= 0.0: _rausch = 2.6; Sfx.play("flut", Vector3(minf(welle, l.global_position.x + 14.0), 1, 0))
	for e: Actor in get_tree().get_nodes_in_group("team1"): if not e.is_dead() and e.global_position.x > welle - 0.6: e.leide(e.max_hp * 9.0, l, "zustand")
	for m in party.members:
		if m == l or m.is_dead(): continue
		if m.global_position.x > minf(welle - 1.0, l.global_position.x + 9.0): m.global_position = l.global_position + Vector3(2.0, 0.3, randf_range(-1.2, 1.2)); m.velocity = Vector3.ZERO
	_nass -= d
	if l.global_position.x > welle - 0.8 and _nass <= 0.0: _nass = 0.5; l.invuln = 0.0; l.leide(l.max_hp * 0.16, null, "zustand"); l._push += Vector3(-9, 0, 0); Sfx.play("rolle", l.global_position); Game.message.emit("Das Wasser greift nach dir!", Color(0.4, 0.8, 1.0))
	var weg := int(-l.global_position.x / 58.0); if weg > _lang and weg < 4: _lang = weg; Sfx.play("glocke", l.global_position); Game.message.emit(["", "Hinter dir fällt der Markt zurück ins Meer", "Das Watt. Vorn brennt die Kailaterne" if State.flags.has("kailicht") else "Das Watt. Vorn ist es dunkel, aber du kennst den Weg", "Die Treppe! Noch fünfzig Schritte"][weg], Hud.GOLD)
	if l.global_position.x < -227.5: _fertig = true; welle = maxf(welle, -219.0); _oben()

func _oben() -> void:
	for m in party.members: if m.is_dead(): m.revive(0.5)
	for e: Actor in get_tree().get_nodes_in_group("team1"): e.queue_free()
	await get_tree().create_timer(0.8).timeout
	Game.talking = true; hud.titel = ""; hud.untertitel = ""; hud.schlaege = -1; hud.gemaelde = "nebel"; await create_tween().tween_property(hud, "fade", 1.0, 0.6).finished
	for k in party.members.size(): var m := party.members[k]; m.global_position = Vector3(-231.4 + 1.1 * int(k > 0), 5.75, 0.0 if k == 0 else (1.5 if k == 1 else -1.5)); m.velocity = Vector3.ZERO; m.wish = Vector3.ZERO; m.facing = -PI * 0.5; m.reset_physics_interpolation()
	await get_tree().create_timer(0.5).timeout; await create_tween().tween_property(hud, "fade", 0.0, 1.2).finished; hud.gemaelde = ""; Game.talking = false
	_rede("flut_ende", null); party.redet_mit = _npcs.pell[0]
## Wer oben wartet. Sie stehen mit dem Ruecken zum Morgen
func _wartende() -> void:
	var f := State.flags; put("props/Table_Large", Vector3(-234.4, 5.47, -0.4), 90, 1.0, Vector3.ZERO, true)
	var li := [["pell", -235.7, -0.4, "Idle"], ["hedda", -233.3, 2.2, "Idle_FoldArms"], ["harm", -233.7, -2.3, "Idle_FoldArms"], ["nele", -235.0, 3.1, "Idle"]]
	if f.has("jonte_da") or (int(State.quests.get("kerze", 0)) == 2 and not f.has("jonte_tot")): li.append(["jonte", -236.1, 3.5, "Sitting_Idle"])
	if int(f.get("v_lichter", 0)) in [1, 3]: li.append(["iven", -236.6, -3.2, "Idle"])
	if f.has("grete_gerettet"): li.append(["bergerin", -238.2, 1.4, "Sitting_Idle"])
	for q: Array in li: var n := Npc.neu(q[0], Vector3(q[1], 5.47, q[2]), 90, q[3]); add_child(n); _npcs[q[0]] = [n]

func _ereignis(n: String) -> void:
	if n == "abspann": await _ruhe(); _over = true; State.quest("glocke", 5); await create_tween().tween_property(hud, "fade", 1.0, 1.4).finished; get_tree().change_scene_to_file("res://ui/abspann.tscn")
