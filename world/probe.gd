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
	var o := wahl("--schau", ""); if o != "": _schau(o)
	if "--messe" in OS.get_cmdline_user_args(): _messe()
func _schau(o: String) -> void:
	for q: String in wahl("--stell", "").split(",", false): var w := q.split("="); var ob: Object = _mond if w[0][0] == "m" else party.cam; ob.set(w[0].substr(2), str_to_var(w[1]))   # Lichtwerte ausprobieren, m.shadow_bias=0.1
	get_window().size = Vector2i(int(wahl("--breite", "1920")), int(wahl("--hoch", "1200"))); await get_tree().create_timer(3.4).timeout
	var t := Time.get_ticks_usec(); var z := []; var n := 0
	for q: String in wahl("--orte", "1:0.5,-8:3,8:-3.5,4:7,-6:-6").split(","):
		var p := q.split_floats(":"); for m in party.members: m.global_position = Vector3(p[0] + n * 1.2, 0.2, p[1] + n * 0.5); m.velocity = Vector3.ZERO; m.facing = deg_to_rad(60.0 if n else 20.0); n += 1
		n = 0; for k in 70: await get_tree().process_frame; if k > 25: z.append(RenderingServer.viewport_get_measured_render_time_gpu(get_window().get_viewport_rid()))
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/schau_%s.png" % [o, q.replace(":", "_")])
		if "--beide" in OS.get_cmdline_user_args(): fassung("kaiprobe_b"); hud._msgs.clear(); for k in 3: await RenderingServer.frame_post_draw
		if kulisse.pfad.ends_with("_b") and "--beide" in OS.get_cmdline_user_args(): get_viewport().get_texture().get_image().save_png("%s/schau_%s_b.png" % [o, q.replace(":", "_")]); fassung("kaiprobe"); hud._msgs.clear()
	z.sort(); print("GPU Median %.1f ms, 95 %% %.1f ms, Grafikspeicher %.0f MB, Bildzeit gesamt %.1f s" % [z[z.size() / 2], z[int(z.size() * 0.95)], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, (Time.get_ticks_usec() - t) / 1e6]); Save.probe_weg(); get_tree().quit()
## F9 wechselt zwischen den Fassungen (gerechnet, mit Gemini uebermalt), F8 schaltet die Kailaterne, F7 stellt die Gegner neu auf
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	match (e as InputEventKey).keycode:
		KEY_F7: get_tree().reload_current_scene()
		KEY_F8: kulisse.licht_an.z = 0.0 if kulisse.licht_an.z > 0.5 else 1.0
		KEY_F9: fassung("kaiprobe" if kulisse.pfad.ends_with("_b") else "kaiprobe_b")
func fassung(n: String) -> void:
	if not Kulisse.hat(n): return
	for k: Vector2i in kulisse._laeuft: WorkerThreadPool.wait_for_task_completion(kulisse._laeuft[k])
	kulisse._laeuft.clear(); kulisse._fertig.clear(); kulisse.pfad = "res://art/kulisse/" + n
	for k: Vector2i in kulisse._da: (kulisse._da[k] as Node).queue_free()
	kulisse._da.clear(); for k: Vector2i in kulisse._noetig(0): kulisse._da[k] = kulisse._zeige(k, kulisse._lies(k))
	Game.message.emit("Mit Gemini übermalt" if n.ends_with("_b") else "Nur gerechnet", Color(0.93, 0.86, 0.70))
## --messe: was kostet welcher Teil des Bildes? Schaltet nacheinander einzelne Teile ab und misst die Grafikzeit
func _messe() -> void:
	get_window().size = Vector2i(int(wahl("--breite", "1920")), int(wahl("--hoch", "1200"))); await get_tree().create_timer(3.0).timeout
	var w := get_window(); var e := _welt(); var teile := kulisse.get_children();
	var rauch: Array = teile.filter(func(q: Node) -> bool: return q is GPUParticles3D); var lampen: Array = teile.filter(func(q: Node) -> bool: return q is OmniLight3D); var bilder: Array = kulisse._da.values(); var aa := w.msaa_3d
	var zeige := func(l: Array, an: bool) -> void: for q: Node3D in l: q.visible = an
	var faelle := {"alles": [func() -> void: pass, func() -> void: pass], "ohne Kantenglaettung": [func() -> void: w.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: w.msaa_3d = aa], "MSAA 2x": [func() -> void: w.msaa_3d = Viewport.MSAA_2X, func() -> void: w.msaa_3d = aa],
		"ohne Rauch": [zeige.bind(rauch, false), zeige.bind(rauch, true)], "ohne Lampen": [zeige.bind(lampen, false), zeige.bind(lampen, true)],
		"ohne Leuchten": [func() -> void: e.glow_enabled = false, func() -> void: e.glow_enabled = true], "ohne Schatten": [func() -> void: _mond.shadow_enabled = false, func() -> void: _mond.shadow_enabled = true], "ohne Bild": [zeige.bind(bilder, false), zeige.bind(bilder, true)],
		"ohne Figuren": [zeige.bind(party.members, false), zeige.bind(party.members, true)], "ohne Oberflaeche": [func() -> void: hud.visible = false, func() -> void: hud.visible = true], "weiche Schatten hoch": [func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH), func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)],
		"ohne 3D": [func() -> void: w.disable_3d = true, func() -> void: w.disable_3d = false], "leere Welt": [func() -> void: for q: Node in get_children(): if q is Node3D: q.visible = false, func() -> void: for q: Node in get_children(): if q is Node3D: q.visible = true],
		"leer, ohne Glaettung": [func() -> void: w.msaa_3d = Viewport.MSAA_DISABLED; for q: Node in get_children(): if q is Node3D: q.visible = false, func() -> void: w.msaa_3d = aa; for q: Node in get_children(): if q is Node3D: q.visible = true]}
	var miss := func() -> float:
		var z := []; for k in 40: await get_tree().process_frame; if k > 12: z.append(RenderingServer.viewport_get_measured_render_time_gpu(w.get_viewport_rid()))
		z.sort(); return z[z.size() / 2]
	await get_tree().create_timer(9.0).timeout   # die Grafikkarte taktet erst nach etwa zehn Sekunden hoch
	for n: String in faelle:   # Vergleichswert direkt davor, sonst taeuscht der Takt der Grafikkarte
		var vor: float = await miss.call(); faelle[n][0].call(); var mit: float = await miss.call(); faelle[n][1].call(); print("MESSE %-22s %5.1f -> %5.1f ms" % [n, vor, mit])
	Save.probe_weg(); get_tree().quit()
func _welt() -> Environment: var l := find_children("*", "WorldEnvironment", true, false); return (l[0] as WorldEnvironment).environment if not l.is_empty() else get_viewport().find_world_3d().environment
