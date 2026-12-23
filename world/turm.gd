extends Gebiet
## Der Glockenturm: drei Terrassen ueber dem steigenden Meer, oben die siebte Glocke. Endkampf gegen die Stimmgeberin, danach die Entscheidung.
const MITTE := Vector3(-28.0, 7.2, -3.0)
const RUND := 12.0
const GLOCKE := Vector3(-34.6, 7.2, -9.6)
const LAGER := Vector3(15.0, 0, 15.4)
const MAREN := Vector3(-36.8, 7.2, -4.2)
var boss: Actor
var _see: MeshInstance3D
var _gross: Node3D
var _angesprochen := false
var _schranken: Array = []
var _ringe: Array = []

func _einrichten() -> void:
	id = "turm"; klang = "ambiente_turm"; stufe_f = 2.25; rudel_f = 2.0; tief_f = 1.15; blick = 270.0; raster = 0.5
	feld = Rect2(-44, -18, 70, 42); grenze = Rect2(-39.6, -14.6, 61, 34.4)
	tore = {"": Vector3(19.6, 0.3, 12.6)}

func _umwelt(e: Environment, m: DirectionalLight3D) -> void:
	e.background_color = Color(0.016, 0.036, 0.050); e.ambient_light_color = Color(0.28, 0.42, 0.52); e.ambient_light_energy = 0.55
	e.fog_light_color = Color(0.07, 0.15, 0.19); e.fog_density = 0.007; e.fog_height = -1.0; e.fog_height_density = 0.12
	m.rotation_degrees = Vector3(-46, -32, 0); m.light_color = Color(0.62, 0.80, 0.95); m.light_energy = 1.15

func hoehe(x: float, z: float) -> float:
	var n := super(x, z) * 0.22
	if Vector2(x - MITTE.x, z - MITTE.z).length() < RUND + 0.6: return n + 7.2
	if x >= 8.0 and x <= 22.0 and z >= 8.0 and z <= 20.0: return n
	if x >= 2.0 and x < 8.0 and z > 12.0 and z < 15.6: return n + lerpf(2.4, 0.0, (x - 2.0) / 6.0)
	if x >= -10.0 and x < 2.0 and z >= 8.0 and z <= 20.0: return n + 2.4
	if x > -6.4 and x < -2.6 and z >= 2.0 and z < 8.0: return n + lerpf(4.8, 2.4, (z - 2.0) / 6.0)
	if x >= -10.0 and x <= 4.0 and z >= -8.0 and z < 2.0: return n + 4.8
	if x > -16.6 and x < -10.0 and z > -5.0 and z < -1.4: return n + lerpf(7.2, 4.8, clampf((x + 16.0) / 6.0, 0.0, 1.0))
	return n - 4.0
func _boden() -> Material: return pflaster(-0.22)

## Unsichtbare Kante in der Hoehe y
func _zaun(a: Vector2, b: Vector2, y: float, dick := 0.4) -> void: var d := b - a; _solid(Vector3((a.x + b.x) * 0.5, y + 1.6, (a.y + b.y) * 0.5), Vector3(d.length() + dick, 4.6, dick), -d.angle())
## Terrasse mit gemauerten Vorderseiten und niedriger Bruestung. luecken = Oeffnungen je Seite (o, s, w, n) als [von, bis]
func _terrasse(r: Rect2, y: float, luecken: Dictionary) -> void:
	var st := stoff(STEIN, Color(0.50, 0.56, 0.57)); var ka := stoff(STEIN, Color(0.70, 0.76, 0.74))
	for s: String in ["o", "s", "w", "n"]:
		var laengs := s in ["s", "n"]; var fest := r.end.x if s == "o" else (r.position.x if s == "w" else (r.end.y if s == "s" else r.position.y)); var a := r.position.x if laengs else r.position.y; var b := r.end.x if laengs else r.end.y
		var aus := 0.25 if s in ["o", "s"] else -0.25; var l: Array = luecken.get(s, []); var st0 := a
		for q: Array in l + [[b, b]]:
			if q[0] > st0 + 0.1:
				var mi := (st0 + float(q[0])) * 0.5; var la := float(q[0]) - st0
				if laengs: _zaun(Vector2(st0, fest + aus * 0.4), Vector2(q[0], fest + aus * 0.4), y); quader(Vector3(mi, y + 0.30, fest + aus), Vector3(la, 0.18, 0.5), ka)
				else: _zaun(Vector2(fest + aus * 0.4, st0), Vector2(fest + aus * 0.4, q[0]), y); quader(Vector3(fest + aus, y + 0.30, mi), Vector3(0.5, 0.18, la), ka)
				if laengs: quader(Vector3(mi, (y - 4.2) * 0.5 + 0.1, fest + aus), Vector3(la + 0.5, y + 4.4, 0.7), st)
				else: quader(Vector3(fest + aus, (y - 4.2) * 0.5 + 0.1, mi), Vector3(0.7, y + 4.4, la + 0.5), st)
			st0 = q[1]
		for q: Array in l:
			for e: float in [q[0], q[1]]: var p := Vector3(e, y + 0.55, fest + aus) if laengs else Vector3(fest + aus, y + 0.55, e); quader(p, Vector3(0.62, 1.2, 0.62), ka); 

func _bauen() -> void:
	_see = wasser(-1.3 if not State.flags.has(_tot(20)) else 5.6, Color(0.09, 0.24, 0.28), Color(0.010, 0.040, 0.058)); nebel(2, 0.18, 80.0)
	_terrasse(Rect2(8, 8, 14, 12), 0.0, {"w": [[12.0, 15.6]]}); _terrasse(Rect2(-10, 8, 12, 12), 2.4, {"o": [[12.0, 15.6]], "n": [[-6.4, -2.6]]}); _terrasse(Rect2(-10, -8, 14, 10), 4.8, {"s": [[-6.4, -2.6]], "w": [[-5.0, -1.4]]})
	var ka := stoff(STEIN, Color(0.66, 0.72, 0.70)); var st := stoff(STEIN, Color(0.50, 0.56, 0.57))
	# Wangen der drei Rampen
	for z: float in [11.85, 15.75]: rampe(Vector3(8.0, 0.35, z), Vector3(2.0, 2.75, z), 0.4, ka, 5.0); _solid(Vector3(5, 2.6, z), Vector3(6, 5, 0.3))
	for x: float in [-6.55, -2.45]: rampe(Vector3(x, 2.75, 8.0), Vector3(x, 5.15, 2.0), 0.4, ka, 7.0); _solid(Vector3(x, 5.0, 5), Vector3(0.3, 5, 6))
	for z: float in [-5.15, -1.25]: rampe(Vector3(-10.0, 5.15, z), Vector3(-16.2, 7.6, z), 0.4, ka, 9.0); _solid(Vector3(-13.2, 7.6, z), Vector3(6.6, 5, 0.3))
	_rund(st, ka); _glockenstuhl(); _schmuck(ka)

func _rund(st: Material, ka: Material) -> void:
	var n := 32
	for i in n:
		var w := TAU * i / n; var p := MITTE + Vector3(cos(w), 0, sin(w)) * (RUND + 0.25); var yaw := -rad_to_deg(w) + 90.0; var br := TAU * RUND / n + 0.35
		if absf(p.z + 3.2) < 2.0 and p.x > MITTE.x: continue
		quader(Vector3(p.x, 1.6, p.z), Vector3(br, 11.6, 0.8), st, yaw); _solid(p + Vector3.UP * 2.0, Vector3(br, 6, 0.6), deg_to_rad(yaw))
		var hinten := cos(w) + sin(w) < -0.35
		if hinten:   # stehen gebliebener Turmmantel mit Fensterboegen
			var h := 4.4 + 1.9 * sin(i * 2.3) + (1.4 if i % 4 == 0 else 0.0)
			if i % 3 == 1: quader(p + Vector3.UP * 0.6, Vector3(br, 1.2, 0.9), st, yaw); quader(p + Vector3.UP * (h * 0.5 + 2.1), Vector3(br, maxf(h - 3.6, 0.5), 0.9), st, yaw)
			else: quader(p + Vector3.UP * h * 0.5, Vector3(br, h, 0.9), st, yaw)
			if i % 4 == 0: quader(p * Vector3(1, 1, 1) + Vector3.UP * h * 0.5, Vector3(0.7, h + 0.4, 1.5), ka, yaw)
		else: quader(p + Vector3.UP * 0.30, Vector3(br, 0.22, 0.62), ka, yaw)
	# Eingelegte Kreise im Boden: hier schwang der Ton
	for r: float in [4.0, 7.6, 11.0]:
		var to := TorusMesh.new(); to.inner_radius = r - 0.06; to.outer_radius = r + 0.06; to.rings = 64; to.ring_segments = 4; var mi := MeshInstance3D.new(); mi.mesh = to; mi.position = MITTE + Vector3.UP * 0.02; mi.scale.y = 0.4; mi.material_override = Materials.make("MI_Trim_Metal", {"wetness": 0.6, "salt": 0.3, "tint": Color(0.85, 0.66, 0.42)}); add_child(mi)

func _glockenstuhl() -> void:
	var h := stoff(HOLZ, Color(0.40, 0.34, 0.30), 0.7)
	for s: float in [-1.0, 1.0]:
		var p := GLOCKE + Vector3(s * 2.5, 0, -s * 2.5) * 0.78; quader(p + Vector3.UP * 3.2, Vector3(0.6, 6.6, 0.6), h, 45, true); quader(p + Vector3(0.7, 1.5, 0.7), Vector3(0.3, 4.0, 0.3), h, 45, false, Vector3(-26, 0, 0))
	quader(GLOCKE + Vector3.UP * 6.3, Vector3(6.6, 0.6, 0.6), h, 45); _gross = glocke(GLOCKE + Vector3.UP * 5.9, 3.7, Color(0.92, 0.72, 0.44)); _solid(GLOCKE + Vector3.UP * 2, Vector3(2.4, 6, 2.4), PI * 0.25)
	_omni(GLOCKE + Vector3(1.6, 1.4, 1.6), Color(0.36, 0.95, 0.88), 4.0, 11.0, false); _omni(GLOCKE + Vector3(2.6, 5.0, 2.6), Color(1.0, 0.76, 0.46), 3.0, 12.0, true)
	for q: Array in [[Vector3(-3.0, 0, 3.6), 14, 1.2], [Vector3(3.4, 0, -2.4), 12, 1.1]]: _crystals(GLOCKE + q[0], q[1], q[2])

func _schmuck(ka: Material) -> void:
	for q: Array in [[Vector3(9.2, 0, 18.8), 135], [Vector3(20.8, 0, 9.2), 225]]: pfahl(q[0], q[1], q[1] == 135)
	for q: Array in [[-8.8, 2.4, 18.6], [0.8, 2.4, 9.2], [-8.8, 4.8, -6.8], [2.8, 4.8, 0.8]]:
		var p := Vector3(q[0], q[1], q[2]); quader(p + Vector3.UP * 0.55, Vector3(0.8, 1.2, 0.8), ka, 12, true); birne(p + Vector3.UP * 1.45, Color(1.0, 2.5, 2.2), 0.13); _omni(p + Vector3.UP * 1.8, Color(0.36, 0.9, 0.84), 2.2, 7.5, false)
	var pr := "props/"; for q: Array in [["Barrel", 20.6, 0.0, 18.4], ["Crate_Wooden", 19.4, 0.0, 19.0], ["Chain_Coil", 9.6, 0.0, 9.6], ["Barrel", -8.6, 2.4, 9.4], ["Crate_Wooden", 0.6, 2.4, 18.8], ["Bench", -9.0, 2.4, 13.6], ["Rope_1", 3.0, 4.8, -6.6]]: put(pr + str(q[0]), Vector3(q[1], q[2], q[3]), randf() * 360, 1.05)
	for q: Array in [[Vector3(20.6, 0, 14.6), 9, 0.7], [Vector3(-9.0, 2.4, 11.4), 10, 0.8], [Vector3(2.8, 4.8, -4.2), 12, 0.9]]: _crystals(q[0], q[1], q[2])
	# Kleine Glocken an den Terrassen: sie schwingen, obwohl niemand laeutet
	for q: Array in [[Vector3(-0.6, 2.4, 19.0), 0], [Vector3(-9.0, 4.8, 1.0), 0]]:
		for s: float in [-0.8, 0.8]: quader(q[0] + Vector3(s, 1.2, 0), Vector3(0.14, 2.4, 0.14), stoff(HOLZ, Color(0.42, 0.34, 0.28), 0.9))
		quader(q[0] + Vector3(0, 2.4, 0), Vector3(1.9, 0.16, 0.18), stoff(HOLZ, Color(0.42, 0.34, 0.28), 0.9)); var g := glocke(q[0] + Vector3.UP * 2.3, 0.9); _solid(q[0] + Vector3.UP, Vector3(1.8, 2, 0.5)); var tw := g.create_tween().set_loops().set_trans(Tween.TRANS_SINE); tw.tween_property(g, "rotation:x", 0.22, 1.4); tw.tween_property(g, "rotation:x", -0.22, 1.4)
	# Weit draussen ragt Tiefvarn aus dem Wasser
	for q: Array in [[-30.0, -26.0, 5.0], [-14.0, -17.0, 3.4], [2.0, -16.0, 4.0], [-44.0, -14.0, 6.0], [12.0, -9.0, 2.6], [18.0, -4.0, 1.4]]: quader(Vector3(q[0], float(q[2]) * 0.5 - 4.0, q[1]), Vector3(3.6, q[2] + 4.0, 3.2), stoff(STEIN, Color(0.30, 0.36, 0.38)), randf() * 40)

func _inhalt() -> void:
	State.quest("archiv", 5); State.quest("glocke", 2); lager(LAGER); ding(Vector3(21.2, 0, 12.6), "Hinab ins Archiv", "turm_zurueck", Callable(), 0.4)
	if State.flags.has(_tot(20)): _nachher()
	else:
		var n := Npc.neu("maren", MAREN, 70, "Sitting_Idle"); add_child(n); n.still(); var i := Interact.neu(MAREN, "", Callable(), func() -> bool: return false); add_child(i); _npcs["maren"] = [n, i]
		var ei := StandardMaterial3D.new(); ei.albedo_color = Color(0.30, 0.75, 0.70, 0.45); ei.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ei.emission_enabled = true; ei.emission = Color(0.10, 0.45, 0.42); ei.roughness = 0.1
		for k in 7: var w := TAU * k / 7; var s := quader(MAREN + Vector3(cos(w) * 0.8, 0.9, sin(w) * 0.8), Vector3(0.16, 2.2 + 0.5 * sin(k * 2.0), 0.16), ei, 45, false, Vector3(sin(w) * 14, 0, -cos(w) * 14)); _fessel.append(s)
var _fessel: Array = []

func _feinde() -> void:
	gruppe(0, [["glockenwaechter", -1.4, 13.8], ["echo", -4.6, 10.6], ["echo", -5.0, 16.8]], 7.0)
	gruppe(4, [["chor", -5.4, -5.6], ["chor", 1.4, -5.0], ["echo", -1.6, -3.4], ["glockenwaechter", -8.4, -3.2]], 7.5)
	falle(10, Vector3(12.0, 0, 13.6), 3.4, [["ertrunkener", 10.0, 17.6], ["ertrunkener", 10.4, 10.0], ["irrlicht", 9.0, 13.4]])
	if not State.flags.has(_tot(20)):
		boss = _spawn("stimme", MITTE + Vector3(-3.0, 0.4, -3.0), false, -1, 1.0 if State.gruppe.size() > 3 else 1.3); boss.facing = PI * 0.25; boss.sicht = 0.0; boss.invuln = 9999.0; var h: StimmeBrain = boss.brain; h.phase.connect(_phase); h.schlag.connect(_schlag)

func _tick(_d: float) -> void:
	if State.flags.has(_tot(20)) and not State.flags.has("aldis_ende") and _npcs.has("stimme") and hud.fade < 0.05 and not Game.talking: State.flags["aldis_ende"] = 1; _rede("stimme_ende", null)   # Spiel mitten im Sieg beendet
	if not State.flags.has("turm_begonnen") and hud.fade < 0.05 and not Game.talking: State.flags["turm_begonnen"] = 1; _rede("turm_start", null)
	if boss and is_instance_valid(boss) and not boss.alert and not _angesprochen and not Game.talking and not _over and not party.in_fight() and party.leader().flach(MITTE) < 11.0:
		_angesprochen = true; _rede("stimme", null); party.redet_mit = boss

func _exit_tree() -> void: super(); CompanionBrain.schutz = []
func _kampf() -> void:
	_schranke(true); boss.invuln = 0.0; boss.alert = true; Sfx.play("glocke_gross", GLOCKE)
	if State.flags.has("aldis_erkannt"): boss.hp *= 0.9; boss.brich(); Game.message.emit("Für einen Moment vergisst sie das Lied", Hud.TEAL)
func _schranke(zu: bool) -> void:
	for n: Node in _schranken: n.queue_free()
	_schranken.clear()
	if zu:
		for i in party.members.size():
			var f := party.members[i]; if f.flach(MITTE) > RUND - 0.8: f.global_position = MITTE + Vector3(8.0 - 0.9 * (i / 3), 0.4, -1.4 + 1.1 * (i % 3)); f.velocity = Vector3.ZERO
		var ei := StandardMaterial3D.new(); ei.albedo_color = Color(0.20, 0.52, 0.50); ei.emission_enabled = true; ei.emission = Color(0.12, 0.55, 0.50); ei.emission_energy_multiplier = 0.8; ei.roughness = 0.3
		_schranken.append(_solid(Vector3(-15.8, 9.0, -3.2), Vector3(0.9, 6, 4.2)))
		for k in 7: var s := quader(Vector3(-15.8, 5.0, -3.2 + (k - 3) * 0.55), Vector3(0.12, 2.1, 0.12), ei, 45); _schranken.append(s); s.create_tween().tween_property(s, "position:y", 8.2, 0.4 + k * 0.05)
	await get_tree().process_frame; _nav.bake_navigation_mesh(DisplayServer.get_name() != "headless")

func _helfer(art: String, n: int) -> void:
	for i in n: var w := PI * 0.2 + TAU * i / n; var p := MITTE + Vector3(cos(w), 0, sin(w)) * 7.5; _spawn(art, p + Vector3.UP * 0.3, true)
func _phase(n: int) -> void:
	var viele := State.gruppe.size() >= 4
	match n:
		2: _helfer("chor", 2 if viele else 1); Game.message.emit("Der Chor fällt ein. Bringt ihn zum Schweigen!", Hud.TEAL)
		3: _maren()
		5: _helfer("echo", 3 if viele else 2); Game.message.emit("Die Glocke schwingt schneller", Hud.GOLD); _steige(6.5, 26.0)
		9: _besiegt()
func _steige(y: float, t: float) -> void: _see.create_tween().tween_property(_see, "position:y", y, t)

func _maren() -> void:
	for i in 10: await get_tree().process_frame
	Sfx.play("glocke_gross", GLOCKE); Game.shake = 0.6; _rede("stimme_maren", null); party.redet_mit = boss
## Zwei bis drei stille Kreise entstehen, einer immer in der Naehe der Gruppe.
func _schlag(orte: Array) -> void:
	var l := party.leader().global_position; var w0 := atan2(l.z - MITTE.z, l.x - MITTE.x)
	for i in 3:
		var w: float = w0 + [0.0, 2.1, -2.0][i] + randf_range(-0.35, 0.35); var o := MITTE + Vector3(cos(w), 0, sin(w)) * randf_range(5.0, 7.4); if o.distance_to(GLOCKE) < 4.0: o = MITTE + Vector3(1.0, 0, 5.4)
		orte.append(o); Fx.zone(self, o, StimmeBrain.STILL, Color(1.0, 0.82, 0.45), StimmeBrain.VORLAUF + 0.2, true); var li := _omni(o + Vector3.UP * 1.6, Color(1.0, 0.82, 0.5), 3.0, 5.5, false); get_tree().create_timer(StimmeBrain.VORLAUF, false).timeout.connect(li.queue_free)
	CompanionBrain.schutz = orte; Game.message.emit("Der siebte Schlag! In die stillen Kreise!", Hud.GOLD); Sfx.play("ton", GLOCKE)
	var tw := _gross.create_tween().set_trans(Tween.TRANS_SINE); tw.tween_property(_gross, "rotation", Vector3(0.5, 0, -0.5), StimmeBrain.VORLAUF * 0.92); tw.tween_property(_gross, "rotation", Vector3(-0.35, 0, 0.35), 0.5); tw.tween_property(_gross, "rotation", Vector3(0.2, 0, -0.2), 0.9); tw.tween_property(_gross, "rotation", Vector3.ZERO, 0.9)

func _besiegt() -> void:
	State.flags[_tot(20)] = 1; State.gib_xp(120)
	for e: Actor in get_tree().get_nodes_in_group("team1"): if e != boss and not e.is_dead(): e.leide(e.max_hp * 9.0, party.leader(), "zustand")
	boss.alert = false; boss.brain.queue_free(); boss.brain = null; boss.remove_from_group("team1"); boss.wish = Vector3.ZERO; _schranke(false); Game.shake = 0.5; Sfx.play("zerfall", boss.global_position)
	if not "siebenschlag" in State.einzelstuecke() and State.held().waffentyp() == "klinge": add_child(Loot.neu(MITTE + Vector3(2, 0.05, 1), party, Items.einzel("siebenschlag")))
	for i in 6: add_child(Loot.neu(MITTE + Vector3(-3.0 + i * 1.3, 0.05, 2.4), party, Items.wuerfle(State.rng, State.held().stufe(), State.waffentypen(), 60.0, true, State.einzelstuecke())))
	await get_tree().create_timer(1.6).timeout
	while Game.talking or party.in_fight(): await get_tree().process_frame
	if _over: return
	boss.queue_free(); boss = null; _nachher(); State.flags["aldis_ende"] = 1; await _rede("stimme_ende", null); _sichern()

func _nachher() -> void:
	State.quest("glocke", 3); var p := GLOCKE + Vector3(2.4, 0, 2.4); var n := Npc.neu("stimme", p, 45, "Sitting_Idle"); add_child(n); _npcs["stimme"] = [n]
	ding(p + Vector3(1.4, 0, 1.4), "Vor die Glocke treten", "glocke", Callable(), 0.8)

func _ereignis(n: String) -> void:
	match n:
		"zum_archiv": await _ruhe(); reise("archiv", "turm")
		"stimme_kampf": await _ruhe(); _kampf()
		"maren_frei":
			for s: Node3D in _fessel: s.create_tween().tween_property(s, "position:y", 3.0, 0.7); Fx.burst(self, s.position, Color(0.4, 0.95, 0.88), 8)
			Sfx.play("bruch", MAREN); State.flags["maren_frei"] = 1; State.aufnehmen("maren"); await _ruhe(); (boss.brain as StimmeBrain).weiter(); _steige(3.6, 30.0)
			Game.message.emit("Maren kämpft an deiner Seite", Hud.GOLD)
		"entscheidung": Game.speichere("wende")
		"ausgang1", "ausgang2", "ausgang3":
			State.flags["ausgang"] = int(n.substr(7)); State.quest("glocke", 4); if n == "ausgang3": State.held().name = "Ohne Namen"
			await _ruhe(); Sfx.play("glocke_gross", GLOCKE); Game.shake = 1.0; reise("flut", "")
