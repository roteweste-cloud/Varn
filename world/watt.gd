extends Gebiet
## Das Watt: Schlick, Wracks, Nebel. Fuehrt Kampf und Pause ein, Hinterhalt von Karsks Trupp zwischen zwei Schiffshaelften.
const PRIELE := [[Vector2(-13.5, -14), Vector2(-12.2, -1.5), 3.6], [Vector2(1.5, 15), Vector2(-0.5, 1.5), 3.4], [Vector2(0.5, 8.6), Vector2(21.5, 8.8), 2.7], [Vector2(-32, -13.2), Vector2(18, -13.4), 3.0]]
const LAGER := Vector3(8.6, 0, -8.6)
const JONTE := Vector3(5.2, 0, 4.5)
const PLANKE := Vector3(10.6, 0, 8.7)
const BENTE := Vector3(18.6, 0.3, -1.0)
const TRUHE := Vector3(-19.4, 0, -7.4)
var bente: Actor
var _bande: Array = []
var _gefragt := false
var _pause_gezeigt := false

func _einrichten() -> void:
	id = "watt"; klang = "ambiente_watt"; blick = 100.0; stufe_f = 1.45; rudel_f = 1.35; stille = "Das Watt ist still"
	feld = Rect2(-32, -21, 72, 38); grenze = Rect2(-28, -11, 62, 23.6)
	tore = {"": Vector3(-25.6, 0.3, 1.0), "treppe": Vector3(-25.6, 0.3, 1.0), "stadt": Vector3(28.0, 0.3, -8.6)}

func _umwelt(e: Environment, m: DirectionalLight3D) -> void:
	var hell := State.flags.has("kailicht")
	e.background_color = Color(0.022, 0.045, 0.055); e.ambient_light_color = Color(0.30, 0.46, 0.52); e.ambient_light_energy = 0.55
	e.fog_light_color = Color(0.10, 0.19, 0.21); e.fog_density = 0.011 if hell else 0.021; e.fog_height = 0.8; e.fog_height_density = 0.10 if hell else 0.18
	m.rotation_degrees = Vector3(-44, -40, 0); m.light_color = Color(0.62, 0.80, 0.90); m.light_energy = 0.95

static func _abstand(p: Vector2, a: Vector2, b: Vector2) -> float: var d := b - a; return p.distance_to(a + d * clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0))
func hoehe(x: float, z: float) -> float:
	var h := super(x, z) * 0.9; var p := Vector2(x, z)
	for q: Array in PRIELE: h -= smoothstep(float(q[2]) * 0.62, float(q[2]) * 0.2, _abstand(p, q[0], q[1]) + _ground.get_noise_2d(x * 2.0, z * 2.0) * 0.7) * 0.75
	return h
func _boden() -> Material:
	var m := ShaderMaterial.new(); m.shader = load("res://art/shaders/watt_ground.gdshader"); m.set_shader_parameter("noise_tex", Materials.noise()); m.set_shader_parameter("fein_tex", load("res://art/textures/ph_rock_wall_10_diffuse.jpg")); return m

func _bauen() -> void:
	wasser(-0.24, Color(0.10, 0.22, 0.23), Color(0.014, 0.045, 0.055)); nebel(3, 0.26 if State.flags.has("kailicht") else 0.50, 58.0)
	for i in PRIELE.size(): if i != 2: wand(PRIELE[i][0], PRIELE[i][1], float(PRIELE[i][2]) * 0.95)
	wand(Vector2(0.5, 8.6), Vector2(8.6, 8.7), 2.4); wand(Vector2(12.6, 8.7), Vector2(21.5, 8.8), 2.4)
	wand(Vector2(-31, -11.9), Vector2(20, -11.9)); wand(Vector2(-31, 13.2), Vector2(36, 13.2)); wand(Vector2(-28.4, -14), Vector2(-28.4, 14)); wand(Vector2(35, -14), Vector2(35, 14))
	# Kaimauer mit Ebbtreppe im Westen
	mauer(Vector2(-30.2, -21), Vector2(-30.2, -1.2), 5.0, 1.6); mauer(Vector2(-30.2, 3.2), Vector2(-30.2, 16), 5.0, 1.6)
	var platte := stoff(STEIN, Color(0.80, 0.80, 0.74), 0.8); for i in 14: quader(Vector3(-28.7 - i * 0.42, 0.12 + i * 0.27, 1.0), Vector3(0.5, 0.3, 4.2), platte)
	birne(Vector3(-29.2, 2.2, -1.4), Color(3.0, 1.8, 0.8), 0.13); _omni(Vector3(-28.6, 2.4, -0.6), Color(1.0, 0.68, 0.36), 3.4, 8.0, true); birne(Vector3(-29.2, 2.2, 3.4), Color(3.0, 1.8, 0.8), 0.13)
	if State.flags.has("kailicht"): _kailicht()
	_wracks(); _stadtmauer(); _treibgut()

## Die grosse Kailaterne wirft einen Streifen ueber den ganzen Weg.
func _kailicht() -> void:
	birne(Vector3(-32.5, 8.0, 2.0), Color(6.0, 3.8, 1.7), 0.8); var s := SpotLight3D.new(); s.position = Vector3(-31.0, 8.0, 2.0); s.light_color = Color(1.0, 0.74, 0.42); s.light_energy = 40.0; s.spot_range = 90.0; s.spot_angle = 9.0; s.spot_attenuation = 0.35; s.spot_angle_attenuation = 1.4
	add_child(s); s.look_at(Vector3(18, 0, -1.5))

func _wracks() -> void:
	var t := Color(0.42, 0.42, 0.38)
	# Kleines Wrack mit Seekiste
	schiff(Vector3(-20.6, -0.5, -9.0), 62, 9.0, 3.2, 1.9, 0.55, Vector3(0, 0, 16), 0.0, 1.0, t, 11); _solid(Vector3(-20.6, 0.8, -9.0), Vector3(2.4, 2.4, 8.4), deg_to_rad(62))
	var k := put("props/Chest_Wood", TRUHE + Vector3.DOWN * 0.12, 20, 1.15, Vector3(7, 0, -6), true, {"tint": Color(0.6, 0.55, 0.46)}); k.name = "Truhe"
	# Grosses Wrack hinter dem Weg, Landmarke
	schiff(Vector3(-4.0, -0.9, -15.0), 82, 17.0, 5.6, 3.4, 0.62, Vector3(0, 0, 13), 0.0, 1.0, t, 12); quader(Vector3(-4.6, 3.6, -15.2), Vector3(0.34, 9.0, 0.34), stoff(HOLZ, t, 0.8), 0, false, Vector3(9, 0, 13)); quader(Vector3(-4.9, 5.8, -14.5), Vector3(4.6, 0.2, 0.2), stoff(HOLZ, t, 0.8), 24, false, Vector3(0, 0, 9))
	# Das zerbrochene Schiff an der Engstelle
	schiff(Vector3(15.4, -0.7, -5.2), 176, 15.0, 5.0, 3.0, 0.42, Vector3(0, 0, -7), 0.36, 1.0, t, 13); _solid(Vector3(15.2, 1.2, -7.4), Vector3(4.2, 4.0, 7.4))
	schiff(Vector3(15.8, -0.7, 0.8), 172, 15.0, 5.0, 3.0, 0.50, Vector3(0, 0, 6), 0.0, 0.44, t, 13); _solid(Vector3(15.6, 1.2, 4.9), Vector3(4.0, 4.0, 6.4))
	# Jontes Wrack
	schiff(Vector3(4.8, -0.5, 6.0), 100, 6.4, 2.4, 1.4, 0.45, Vector3(0, 0, 19), 0.0, 1.0, t, 14); _solid(Vector3(4.8, 0.6, 6.1), Vector3(5.6, 1.8, 1.4))
	# Ferne Umrisse
	for q: Array in [[-24.0, -18.0, 30.0, 11.0], [9.0, -18.5, -35.0, 13.0]]: schiff(Vector3(q[0], -0.8, q[1]), q[2], q[3], 4.0, 2.6, 0.6, Vector3(0, 0, 10), 0.0, 1.0, t, int(q[3])); quader(Vector3(q[0], 3.0, q[1]), Vector3(0.26, 7.0, 0.26), stoff(HOLZ, t, 0.8), 0, false, Vector3(-6, 0, 12))

func _stadtmauer() -> void:
	mauer(Vector2(19.5, -12.6), Vector2(25.4, -12.4), 4.6, 1.5); mauer(Vector2(30.6, -12.4), Vector2(38, -12.6), 5.2, 1.5); var st := stoff(STEIN, Color(0.60, 0.66, 0.65))
	for x: float in [25.6, 30.4]: quader(Vector3(x, 2.9, -12.2), Vector3(1.7, 6.6, 1.9), st, 0.0, true); quader(Vector3(x, 6.3, -12.2), Vector3(2.0, 0.3, 2.2), st); _crystals(Vector3(x + (1.5 if x > 28 else -1.5), 0, -10.7), 9, 0.7)
	quader(Vector3(28, 5.6, -12.2), Vector3(3.4, 1.1, 1.5), st); quader(Vector3(28, 1.8, -14.6), Vector3(4.4, 5.0, 0.2), _fenster(false)); _omni(Vector3(28, 2.2, -13.0), Color(0.34, 0.92, 0.86), 2.4, 7.0, false)
	for s: float in [-1.0, 1.0]: quader(Vector3(28 + s * 2.1, 1.9, -13.6), Vector3(0.18, 4.0, 2.0), stoff(HOLZ, Color(0.36, 0.40, 0.38), 0.6), s * 12)
	for x: float in [25.6, 30.4]: birne(Vector3(x, 3.4, -11.1), Color(1.0, 2.6, 2.3), 0.1)

func _treibgut() -> void:
	var p := "props/"; for q: Array in [["Barrel", -22.0, 5.4, 30], ["Crate_Wooden", -8.4, 9.6, 20], ["Barrel", 4.0, -9.8, 0], ["Crate_Wooden", 24.0, 5.4, 40], ["Barrel", 30.6, 2.0, 10], ["Cage_Small", 12.0, 2.6, 15]]: put(p + str(q[0]), Vector3(q[1], -0.12, q[2]), q[3], 1.0, Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), true)
	for q: Array in [["Rope_1", -18.0, 2.0], ["Bucket_Wooden_1", -9.6, 3.4], ["Chain_Coil", 11.4, -4.0], ["Rope_3", 22.6, 1.6], ["Vase_Rubble_Medium", 25.0, -7.4], ["Bottle_1", -23.4, -2.2], ["Bag", 20.8, -4.6], ["Pot_1", 31.8, -6.4]]: put(p + str(q[0]), Vector3(q[1], 0.0, q[2]), randf() * 360, 1.25, Vector3(randf_range(-20, 20), 0, 0), false)
	var h := stoff(HOLZ, Color(0.36, 0.34, 0.30), 0.9); for i in 26: var x := randf_range(-27, 34); var z := randf_range(-11, 12.5); if absf(z - 1.0) > 2.5: quader(Vector3(x, randf_range(0.1, 0.5), z), Vector3(0.16, randf_range(0.7, 1.7), 0.16), h, randf() * 90, false, Vector3(randf_range(-16, 16), 0, randf_range(-16, 16)))
	# Alte Wegzeichen mit Laterne fuehren von der Treppe zum Tor
	for q: Array in [[-21.0, 3.4, true], [-9.2, 8.8, false], [3.4, -2.2, true], [22.4, -5.6, true]]: pfahl(Vector3(q[0], -0.1, q[1]), 150, q[0] == 3.4, q[2])
	for q: Array in [[Vector3(-16.0, 0, 9.6), 12, 0.8], [Vector3(12.0, 0, -10.4), 10, 0.7], [Vector3(31.6, 0, 7.4), 14, 0.9]]: _crystals(q[0], q[1], q[2])

func _inhalt() -> void:
	lager(LAGER); ding(Vector3(-27.0, 0, 1.0), "Die Ebbtreppe hinauf", "watt_zurueck", Callable(), 0.4); ding(Vector3(28.0, 0, -10.4), "Stadttor von Tiefvarn", "watt_tor", Callable(), 0.6)
	ding(TRUHE, "Seekiste", "truhe_watt", func() -> bool: return not State.flags.has("truhe_watt"), 0.3)
	# Der Mast ueber den Priel
	var mast := Node3D.new(); mast.position = Vector3(PLANKE.x, 0.15, 6.0); mast.rotation.y = PI * 0.5; _stat.add_child(mast); var mb := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.0, 0.24, 5.6); mb.mesh = bm; mb.material_override = stoff(HOLZ, Color(0.5, 0.47, 0.42), 0.7); mast.add_child(mb)
	_solid(Vector3(PLANKE.x, -0.13, PLANKE.z), Vector3(1.6, 0.3, 6.0))
	sperre("planke", mast, Vector3(PLANKE.x, 1.5, PLANKE.z), Vector3(3.4, 6, 2.4), func(b: Node3D) -> void: b.create_tween().set_parallel().tween_property(b, "rotation:y", 0.0, 0.7); b.create_tween().tween_property(b, "position", Vector3(PLANKE.x, -0.06, PLANKE.z), 0.7))
	ding(Vector3(PLANKE.x, 0, 7.0), "Gebrochener Mast", "planke", func() -> bool: return not State.flags.has("planke"), 0.3)
	if State.flags.has("kailicht"):
		if not State.flags.has("jonte_da"): _npc("jonte", "jonte", JONTE, 300, "jonte", "Dem Mann aufhelfen", "Sitting_Idle")
	else:
		var n := Npc.neu("jonte", JONTE, 300, "Sitting_Idle"); add_child(n); n.still(); add_child(Interact.neu(JONTE, "Reglose Gestalt", _rede.bind("jonte_tot", null), func() -> bool: return not State.flags.has("jonte_tot")))
	add_child(Lehre.neu(hud, [
		["angriff", "{attack} greift an. Treffer laden den blauen Balken: deine Kraft.", _kampf, func() -> bool: return party.leader().power > 62.0],
		["kern", "{core} setzt die Kraft für einen starken Schlag ein.", _kampf, func() -> bool: return party.leader().state == Actor.S.ACT and not party.leader()._act.get("grund", false)],
		["rolle", "{dodge} weicht aus. Rote Kreise am Boden kündigen schwere Treffer an.", _kampf, func() -> bool: return party.leader().state == Actor.S.DODGE],
		["pause", "Die Zeit steht. Zeiger mit dem Stick (oder der Maus) auf einen Gegner schieben, dann eine Fähigkeitstaste drücken: Das merkt einen Befehl vor.\n{member_next} wechselt die Figur, {tactical} lässt die Zeit weiterlaufen.", func() -> bool: return _pause_gezeigt, func() -> bool: return not Game.tactical],
		["trank", "{trank} trinkt einen Heiltrank. Am Lagerfeuer werden alle wieder gesund.", func() -> bool: return party.leader().hp < party.leader().max_hp * 0.5, func() -> bool: return party.leader().hp > party.leader().max_hp * 0.6]] + Lehre.warum(party)))

func _kampf() -> bool: return party.in_fight()

func _feinde() -> void:
	gruppe(0, [["ertrunkener", -16.2, 4.4], ["ertrunkener", -14.4, 6.0]], 7.0)
	falle(2, Vector3(-6.4, 0, 5.2), 4.8, [["wattling", -8.6, 7.4], ["wattling", -4.6, 7.4], ["wattling", -4.0, 3.4], ["ertrunkener", -7.0, 2.2]])
	gruppe(6, [["irrlicht", 3.6, -5.6], ["wattling", 1.6, -7.4], ["wattling", 2.4, -3.8]], 8.0)
	falle(16, Vector3(-18.8, 0, -6.0), 3.4, [["wattling", -16.8, -7.4], ["wattling", -21.4, -4.6]])
	if not State.flags.has("bente_fertig"): _hinterhalt()
	falle(20, Vector3(26.4, 0, -2.6), 5.0, [["wattling", 24.6, 0.6], ["wattling", 29.4, -0.4], ["irrlicht", 31.0, -5.0], ["ertrunkener", 26.8, 1.8]], 1.8)   # letzter Kampf vor der Stadt: ab hier zaehlen verteilte Punkte

## Karsks Leute stehen bereit, handeln aber erst nach dem Gespraech.
func _hinterhalt() -> void:
	var li := [["bente", 18.6, -1.0], ["karsk_klinge", 17.6, 1.4], ["karsk_speer", 21.4, -3.4], ["karsk_klinge", 20.4, 1.8], ["karsk_speer", 21.6, 0.6]]
	for i in li.size():
		if State.flags.has(_tot(10 + i)): continue
		var a := _spawn(li[i][0], Vector3(li[i][1], hoehe(li[i][1], li[i][2]) + 0.3, li[i][2]), false, 10 + i); a.facing = -PI * 0.5; a.sicht = 0.0; a.invuln = 9999.0; _bande.append(a)
		if i == 0: bente = a; a.boden = 0.18

func _los() -> void:
	for a: Variant in _bande: if is_instance_valid(a): a.invuln = 0.0; a.alert = true
	if State.flags.has("karsk_klein"): for i: int in [3, 4]: if i < _bande.size(): _verschwinde(_bande[i])
func _verschwinde(a: Variant) -> void:
	if not is_instance_valid(a) or a.is_dead(): return
	a.remove_from_group("team1"); a.collision_layer = 0; a.alert = false; if a.brain: a.brain.queue_free(); a.brain = null
	a.wish = Vector3(1, 0, 0.3).normalized() * 0.9; a.aim = Vector3.ZERO; a.invuln = 9999.0
	await get_tree().create_timer(2.6).timeout; if is_instance_valid(a): a.queue_free()

## Das erste Feuer: beginnt von selbst am Lager. Wer vorbeilaeuft, wird am Stadttor zurueckgeholt
func _am_feuer() -> void:
	await _ruhe(); if State.flags.has("feuer_watt") or _over: return
	Game.talking = true; hud.titel = ""; hud.untertitel = ""; hud.schlaege = -1; hud.gemaelde = "nebel"; await create_tween().tween_property(hud, "fade", 1.0, 0.5).finished
	for k in party.members.size(): var m := party.members[k]; if m.is_dead(): m.revive(0.5)
	for k in party.members.size(): var m := party.members[k]; m.global_position = LAGER + Vector3(-1.4 + 2.6 * k, 0.4, 1.6); m.velocity = Vector3.ZERO; m.facing = PI if k == 0 else PI * 1.2
	await create_tween().tween_property(hud, "fade", 0.0, 0.7).finished; hud.gemaelde = ""; Game.talking = false; _rede("feuer", null)

func _tick(_d: float) -> void:
	if not State.flags.has("feuer_watt") and State.flags.has("watt_begonnen") and not Game.talking and not _over and not party.in_fight() and party.leader().flach(LAGER) < 4.5: _rede("feuer", null)
	if not State.flags.has("watt_begonnen") and hud.fade < 0.05 and not Game.talking: State.flags["watt_begonnen"] = 1; _rede("watt_start", null)
	if bente and is_instance_valid(bente) and not State.flags.has("bente_fertig") and not Game.talking and not _over:
		if not _gefragt and party.leader().flach(BENTE) < 7.5 and not party.in_fight(): _gefragt = true; party.redet_mit = null; _rede("bente_watt", null); party.redet_mit = bente
		elif bente.alert and bente.hp <= bente.max_hp * 0.19: _aufgeben()
	# Zweite Begegnung: Zeit anhalten und die Pause erklaeren
	if not _pause_gezeigt and not State.flags.has("lehre_pause") and State.flags.has(_tot(0)) and State.flags.has(_tot(1)) and party.in_fight() and not Game.talking and hud.lehre == "" and State.gruppe.size() > 1:
		_pause_gezeigt = true; Game.tactical = true

func _aufgeben() -> void:
	State.flags["bente_fertig"] = 1
	for a: Variant in _bande: if is_instance_valid(a) and not a.is_dead(): a.invuln = 9999.0; a.alert = false; a.sicht = 0.0; a.wish = Vector3.ZERO; if a.brain: a.brain.queue_free(); a.brain = null
	for i in 20: await get_tree().process_frame
	_rede("bente_ende", null); party.redet_mit = bente

func _ereignis(n: String) -> void:
	match n:
		"zum_kai": await _ruhe(); reise("kai", "treppe")
		"zum_markt": await _ruhe(); reise("markt", "")
		"schleuse": oeffne_sperre("planke")
		"feuer": _am_feuer()
		"bente_kampf": _los()
		"bente_weg":
			State.flags["bente_fertig"] = 1; State.gib_xp(30 if State.flags.has("bente_verschont") else 10)
			for i in _bande.size(): State.flags[_tot(10 + i)] = 1; _verschwinde(_bande[i])
			_fertig_melden()
		"bente_tot":
			for i in range(1, _bande.size()): State.flags[_tot(10 + i)] = 1; _verschwinde(_bande[i])
			bente.invuln = 0.0; bente.boden = 0.0; bente.leide(bente.max_hp, party.leader(), "zustand")
func _fertig_melden() -> void:
	await _ruhe(); if _fallen.is_empty() and get_tree().get_nodes_in_group("team1").all(func(e: Actor) -> bool: return e.is_dead()): Game.area_cleared.emit()
