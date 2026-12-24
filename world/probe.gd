extends Gebiet
## Probe der gemalten Kulisse: ein Stueck Laternenkai mit Sefka und einem Uebungskampf. Gehoert nicht zum Spiel.
## godot --path . res://world/probe.tscn -- [--klasse glutweber] [--bild kaiprobe] [--schau <ordner>] [--ruhig]
static func wahl(n: String, sonst: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(n); return a[i + 1] if i >= 0 else sonst
func _einrichten() -> void:
	Save.probe_ordner(); State.neues_spiel(wahl("--klasse", "klingenwacht"), 1, true); for u: String in State.gruppe.duplicate(): if u != "held": State.entlassen(u)
	State.aufnehmen("sefka"); for i in 8: State.flags["schlag%d" % i] = 1
	id = "kai"; klang = "ambiente_kai"; bild = wahl("--bild", "kaiprobe"); blick = 200.0; feld = Rect2(-21, -14, 36, 25); grenze = Rect2(-16.5, -9.5, 30, 18.8); tore = {"": Vector3(1.0, 0.2, 0.5)}; State.platz = {}
func hoehe(_x: float, _z: float) -> float: return 0.0
func _inhalt() -> void:
	_npc("ollo", "ollo", Vector3(-0.9, 0, -6.9), 0.0, "", "Lizenzamt", "Idle")
func _feinde() -> void:
	if not "--ruhig" in OS.get_cmdline_user_args(): gruppe(0, [["karsk_klinge", -11.0, 3.2], ["karsk_speer", -12.6, 5.6], ["karsk_klinge", -9.6, 5.2]], 7.5); gruppe(10, [["ertrunkener", 8.5, 5.6], ["salzling", 10.4, 6.6], ["ertrunkener", 7.4, 7.2]], 6.0)
	if not "--zeige" in OS.get_cmdline_user_args(): _belege.call_deferred()
	var o := wahl("--schau", ""); if o != "": _schau(o)
	if "--zeige" in OS.get_cmdline_user_args(): _zeige(wahl("--zeige", ""))
	if "--messe" in OS.get_cmdline_user_args(): _messe()
func _schau(o: String) -> void:
	for q: String in wahl("--stell", "").split(",", false): var w := q.split("="); var ob: Object = _mond if w[0][0] == "m" else party.cam; ob.set(w[0].substr(2), str_to_var(w[1]))   # Lichtwerte ausprobieren, m.shadow_bias=0.1
	get_window().size = Vector2i(int(wahl("--breite", "1920")), int(wahl("--hoch", "1200"))); await get_tree().create_timer(3.4).timeout
	var t := Time.get_ticks_usec(); var z := []; var n := 0
	for q: String in wahl("--orte", "1:0.5,-8:3,8:-3.5,4:7,-6:-6").split(","):
		var p := q.split_floats(":"); for m in party.members: m.global_position = Vector3(p[0] + n * 1.2, 0.2, p[1] + n * 0.5); m.velocity = Vector3.ZERO; m.facing = deg_to_rad(60.0 if n else 20.0); n += 1
		n = 0; for k in 70: await get_tree().process_frame; if k > 25: z.append(RenderingServer.viewport_get_measured_render_time_gpu(get_window().get_viewport_rid()))
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/schau_%s.png" % [o, q.replace(":", "_")])
	z.sort(); print("GPU Median %.1f ms, 95 %% %.1f ms, Grafikspeicher %.0f MB, Bildzeit gesamt %.1f s" % [z[z.size() / 2], z[int(z.size() * 0.95)], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, (Time.get_ticks_usec() - t) / 1e6]); Save.probe_weg(); get_tree().quit()
## F6 legt die naechsten Faehigkeiten in die Leiste, F7 stellt die Gegner neu auf, F8 schaltet die Kailaterne
static var _satz := 0
func _belege() -> void:
	for m in party.members:
		var h: Hero = m.hero; var je := {"kern": [h.start_slots().core], "fertig": [], "ult": []}
		for n: Dictionary in h.tree().nodes.values(): if n.skill != "" and int(n.tiefe) <= int(Kapitel.wert("tiefe")): je[Abilities.typ(Abilities.D[n.skill])].append(n.skill)
		h.belegung = {"attack": h.start_slots().attack, "core": je.kern[_satz % je.kern.size()]}
		for i in mini(3, je.fertig.size()): h.belegung["skill%d" % (i + 1)] = je.fertig[(_satz * 3 + i) % je.fertig.size()]
		if not je.ult.is_empty(): h.belegung["ult"] = je.ult[_satz % je.ult.size()]
		h.geaendert(); m.auffrischen()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	match (e as InputEventKey).keycode:
		KEY_F6: _satz += 1; _belege()
		KEY_F7: get_tree().reload_current_scene()
		KEY_F8: kulisse.licht_an.z = 0.0 if kulisse.licht_an.z > 0.5 else 1.0
## --zeige <datei.jpg> --was hieb,glutball [--wer sefka] [--zeiten -0.12,0.02,0.12,0.3,0.7]: Faehigkeiten im Bild, eine Reihe je Faehigkeit, Zeiten ab dem Treffer in Sekunden
func _zeige(o: String) -> void:
	get_window().size = Vector2i(1920, 1200); var g := Vector2i(480, 420); var li := wahl("--was", "hieb").split(","); var ze := wahl("--zeiten", "-0.12,0.02,0.12,0.3,0.7").split_floats(","); var bogen := Image.create(g.x * ze.size(), g.y * li.size(), false, Image.FORMAT_RGB8)
	await get_tree().create_timer(2.5).timeout; var ich: Actor = party.members[0]; for m in party.members: if m.unit == wahl("--wer", ""): ich = m; party.select(party.members.find(m))
	hud.visible = false; for m in party.members: m.brain.set_physics_process(false); m.brain.set_process(false); m.wish = Vector3.ZERO; if m != ich: m.global_position = Vector3(-12, 0.2, 3)
	var fe: Array = get_tree().get_nodes_in_group("team1"); for i in fe.size(): var f: Actor = fe[i]; f.brain.set_physics_process(false); f.brain.set_process(false); f.max_hp = 1e6; f.hp = 1e6; f.d = f.d.duplicate(); f.d.poise = 1e6; f.poise = 1e6; f.wish = Vector3.ZERO
	for i in li.size():
		var a: Dictionary = Abilities.D[li[i]]; var ort := Vector3(1.0, 0.1, 1.5); ich.global_position = ort; ich.velocity = Vector3.ZERO; ich.power = 100.0; ich.cds.clear(); ich.facing = 0.45; var weit := clampf(float(a.reach) * 0.7, 1.7, 5.0)
		for k in fe.size(): fe[k].zust.clear(); fe[k].buffs.clear(); fe[k].global_position = ort + Vector3(sin(0.45), 0, cos(0.45)) * weit + Vector3(k % 2 - 0.5, 0, k / 2) * 1.5 * float(k > 0) if k < 3 else Vector3(-12 + k, 0.1, 6); fe[k].facing = 0.45 + PI; fe[k].velocity = Vector3.ZERO; fe[k].model.rotation.y = fe[k].facing
		await get_tree().create_timer(1.2).timeout; ich.state = Actor.S.FREE; ich._abil = ich._abil.duplicate(); ich._abil["probe"] = a; ich._chain_until = 0.0; ich.use("probe", fe[0]); var st := ich._step; var tr := (float(st.hits[0]) - float(st.get("from", 0.0))) / float(st.speed) / ich._rate; var t0 := Time.get_ticks_usec(); var war := Game.shake; Game.shake = 0.0 * war
		for k in ze.size():
			while (Time.get_ticks_usec() - t0) / 1e6 < tr + ze[k]: await get_tree().process_frame; Game.shake = 0.0
			await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var c := get_viewport().get_camera_3d().unproject_position(ort + Vector3(sin(0.45), 0, cos(0.45)) * minf(weit * 0.5, 2.0) + Vector3.UP * 0.8) * (Vector2(im.get_size()) / get_viewport().get_visible_rect().size); bogen.blit_rect(im, Rect2i(Vector2i(c) - g / 2, g), Vector2i(g.x * k, g.y * i))
	bogen.save_jpg(o, 0.88); Save.probe_weg(); get_tree().quit()
## --messe: was kostet welcher Teil des Bildes? Schaltet nacheinander einzelne Teile ab und misst die Grafikzeit
func _messe() -> void:
	get_window().size = Vector2i(int(wahl("--breite", "1920")), int(wahl("--hoch", "1200"))); await get_tree().create_timer(3.0).timeout; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0   # sonst taktet die Grafikkarte herunter und jede Messung luegt
	var w := get_window(); var e := _welt(); var teile := kulisse.get_children();
	var rauch: Array = teile.filter(func(q: Node) -> bool: return q is GPUParticles3D); var lampen: Array = teile.filter(func(q: Node) -> bool: return q is OmniLight3D); var bilder: Array = kulisse._da.values(); var aa := w.msaa_3d
	var alle: Array = party.members + get_tree().get_nodes_in_group("team1"); var netze := []; for q: Node in alle: netze.append_array(q.find_children("*", "MeshInstance3D", true, false))
	var umriss := netze.map(func(q: MeshInstance3D) -> Material: return q.material_overlay); var tuch := netze.filter(func(q: MeshInstance3D) -> bool: return q.material_override is ShaderMaterial and q.material_override.shader.resource_path.ends_with("figur_tuch.gdshader")); var feinde: Array = get_tree().get_nodes_in_group("team1")
	var zeige := func(l: Array, an: bool) -> void: for q: Node3D in l: q.visible = an
	var faelle := {"alles": [func() -> void: pass, func() -> void: pass], "ohne Kantenglaettung": [func() -> void: w.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: w.msaa_3d = aa], "MSAA 2x": [func() -> void: w.msaa_3d = Viewport.MSAA_2X, func() -> void: w.msaa_3d = aa],
		"ohne Rauch": [zeige.bind(rauch, false), zeige.bind(rauch, true)], "ohne Lampen": [zeige.bind(lampen, false), zeige.bind(lampen, true)],
		"ohne Leuchten": [func() -> void: e.glow_enabled = false, func() -> void: e.glow_enabled = true], "ohne Schatten": [func() -> void: _mond.shadow_enabled = false, func() -> void: _mond.shadow_enabled = true], "ohne Bild": [zeige.bind(bilder, false), zeige.bind(bilder, true)],
		"ohne Figuren": [zeige.bind(party.members, false), zeige.bind(party.members, true)], "ohne Oberflaeche": [func() -> void: hud.visible = false, func() -> void: hud.visible = true], "weiche Schatten hoch": [func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH), func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)],
		"ohne Tuch": [zeige.bind(tuch, false), zeige.bind(tuch, true)], "ohne Gegner": [zeige.bind(feinde, false), zeige.bind(feinde, true)], "ohne Umriss": [func() -> void: for q: MeshInstance3D in netze: q.material_overlay = null, func() -> void: for i in netze.size(): netze[i].material_overlay = umriss[i]],
		"ohne 3D": [func() -> void: w.disable_3d = true, func() -> void: w.disable_3d = false], "leere Welt": [func() -> void: for q: Node in get_children(): if q is Node3D: q.visible = false, func() -> void: for q: Node in get_children(): if q is Node3D: q.visible = true],
		"leer, ohne Glaettung": [func() -> void: w.msaa_3d = Viewport.MSAA_DISABLED; for q: Node in get_children(): if q is Node3D: q.visible = false, func() -> void: w.msaa_3d = aa; for q: Node in get_children(): if q is Node3D: q.visible = true]}
	# Schlimmster Fall: drei brennende, giftige und strudelnde Felder, dazu Ring und Kegel im selben Augenblick
	var mitte := party.leader().global_position; faelle["mit vielen Zaubern"] = [func() -> void: for i in 3: Fx.zone(self, mitte + Vector3(i * 4.0 - 4.0, 0, 1.0 - i), 3.5, Color.WHITE, 3.0, false, ["feuer", "wasser", "gift"][i]); Fx.ring(self, mitte, 5.0, Color.WHITE, ["feuer", "klang", "wasser"][i]); Fx.cone(self, party.leader(), 6.0, 90.0, Color.WHITE, "feuer"), func() -> void: pass]
	var miss := func() -> float:   # mittlere Bildzeit
		for k in 6: await get_tree().process_frame
		var t0 := Time.get_ticks_usec(); for k in 45: await get_tree().process_frame
		return (Time.get_ticks_usec() - t0) / 45000.0
	await get_tree().create_timer(20.0).timeout   # die Grafikkarte taktet erst nach etwa zwanzig Sekunden hoch
	for n: String in faelle.keys().filter(func(q: String) -> bool: return wahl("--nur", q).split(",").has(q)):   # Vergleichswert direkt davor, sonst taeuscht der Takt der Grafikkarte
		var vor: float = await miss.call(); faelle[n][0].call(); var mit: float = await miss.call(); faelle[n][1].call(); print("MESSE %-22s %5.1f -> %5.1f ms" % [n, vor, mit])
	Save.probe_weg(); get_tree().quit()
func _welt() -> Environment: var l := find_children("*", "WorldEnvironment", true, false); return (l[0] as WorldEnvironment).environment if not l.is_empty() else get_viewport().find_world_3d().environment
