extends Node
## Rundgang mit der Spielkamera: -- --klasse x --gebiet g --ansicht <ordner> <x:z,x:z,...> [--flag a,b]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var a := OS.get_cmdline_user_args(); var i := a.find("--ansicht"); var m: Gebiet = get_parent(); get_window().size = Vector2i(1280, 800); Game.using_pad = true
	for k in 70: await get_tree().process_frame
	if "--rede" in a: await _gespraech(m, a[i + 1], a[a.find("--rede") + 1]); return
	if "--karte" in a: await _karte(m, a[i + 1]); return
	if "--tief" in a: await _tief(m, a[i + 1], a[i + 2]); return
	if "--wege" in a: _wege(m); return
	if "--nachspiel" in a: await _nachspiel(a[i + 1], a[i + 2]); return
	var t := PackedInt32Array()
	for e: Actor in get_tree().get_nodes_in_group("team1"): e.sicht = 0.0; e.alert = false
	for q: String in a[i + 2].split(","):
		var p := q.split(":"); var l := m.party.leader(); var n := 0
		if Game.talking: m.hud.dialog._springe("ende")
		for f in m.party.members: f.global_position = Vector3(float(p[0]) + n * 1.1, maxf(m.hoehe(float(p[0]), float(p[1])), 0.0) + 0.3, float(p[1]) + n * 0.7); f.velocity = Vector3.ZERO; n += 1
		m.party._cam_at = l.global_position; m.set_process(false)
		for k in 45: m._lamp.position = l.global_position + Vector3(0.9, 2.3, 0.9); await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[i + 1], m.id, q.replace(":", "_")], 0.86); t.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000)
	if "--zerlege" in a: await _zerlege(m)
	print("ANSICHT ", m.id, " Dreiecke in Tausend ", t); Save.probe_weg(); get_tree().quit()

## Ein Gespraech, Bild je Sprecher: --rede <marke,marke>
func _gespraech(m: Gebiet, ordner: String, marken: String) -> void:
	if Game.talking: m.hud.dialog._springe("ende"); for n in 10: await get_tree().process_frame
	var da := {}
	for r: String in marken.split(","):
		m._rede(r, null); for n in 30: await get_tree().process_frame
		var b: DialogBox = m.hud.dialog
		for zug in 24:
			if b.d == null: break
			var wer := str(b._z.get("wer", "leer"))
			if not da.has(wer): da[wer] = 1; for n in 60: await get_tree().process_frame
			if da[wer] == 1: da[wer] = 2; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/rede_%s_%s.jpg" % [ordner, r, wer], 0.86)
			if b._wahl.is_empty(): b._weiter()
			else: b.waehle(0)
			for n in 12: await get_tree().process_frame
	Save.probe_weg(); get_tree().quit()

## Reisekarte des Gebiets, alle Ziele bekannt
func _karte(m: Gebiet, ordner: String) -> void:
	if Game.talking: m.hud.dialog._springe("ende"); await get_tree().process_frame
	var k := Reisekarte.new(); k.g = m
	for id: String in Gebiete.D: State.flags["kennt_" + id] = 1
	m.hud.get_parent().add_child(k); k.get_parent().move_child(k, m.hud.get_index() + 1); for n in 20: await get_tree().process_frame
	var ar := OS.get_cmdline_user_args(); if "--ereignis" in ar: m._rede(ar[ar.find("--ereignis") + 1], null); for n in 60: await get_tree().process_frame   # Begebenheit unterwegs ueber der Karte
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/karte_%s.jpg" % [ordner, m.id], 0.86); Save.probe_weg(); get_tree().quit()

## Seiten des Nachspiels, Stand ueber --stand, Entscheidungen ueber --flag
func _nachspiel(ordner: String, welche: String) -> void:
	name = "Nachspielbilder"; reparent(get_tree().root); get_tree().change_scene_to_file("res://ui/nachspiel.tscn"); for k in 30: await get_tree().process_frame
	var t: Node = get_tree().current_scene; print("NACHSPIEL Seiten ", t._s.size())
	for q: String in welche.split(","):
		t._i = int(q) if int(q) >= 0 else t._s.size() + 2 + int(q); t._t = 0.0; for k in 90: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/nachspiel_%s.jpg" % [ordner, q], 0.86)
	Save.probe_weg(); get_tree().quit()

## Kommt man vom Eingang zu allem, was im Plan steht? Auch zu dem, was erst spaeter erscheint
func _wege(m: Gebiet) -> void:
	var o: Dictionary = Kampagne.PLAN.get(m.id, {}); var li := []; var karte := m.get_world_3d().navigation_map; var ab := m.party.leader().global_position; var n := 0
	for q: Array in o.get("leute", []): li.append([q[6], q[2], q[3], 2.4])
	for k: String in ["dinge", "funde", "ausgaenge"]: for q: Array in o.get(k, []): li.append([q[2], q[0], q[1], 2.2])
	for k: String in o.tore: li.append(["Tor " + k, o.tore[k].x, o.tore[k].y, 0.8])
	if o.has("lager"): li.append(["Lager", o.lager[0], o.lager[1], 2.2])
	for f: Dictionary in o.get("feinde", []): for q: Array in f.liste: li.append(["Gegner " + q[0], q[1], q[2], 1.2])
	for q: Array in li:
		var p := Vector3(q[1], m.hoehe(q[1], q[2]), q[2]); var w := NavigationServer3D.map_get_path(karte, ab, p, true); var z: Vector3 = w[-1] if w.size() else ab; var d := Vector2(z.x - p.x, z.z - p.z).length()
		if d > q[3]: n += 1; print("WEG %s: %s bei %.1f/%.1f, Weg endet %.1f/%.1f (%.1f)" % [m.id, q[0], p.x, p.z, z.x, z.z, d])
	print("WEGE %s geprueft: %d, offen %d" % [m.id, li.size(), n]); Save.probe_weg(); get_tree().quit()

## Gemaelde-Vorlagen: tiefe Kamera ohne Figuren und Anzeigen. Orte als x:z:blick:hoehe:neigung:oeffnung
func _tief(m: Gebiet, ordner: String, orte: String) -> void:
	get_window().size = Vector2i(1920, 1200); for l: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false): l.visible = false
	m.set_process(false); Game.talking = true; var c := Camera3D.new(); add_child(c); var n := 0
	for f: Node3D in get_tree().get_nodes_in_group("team0") + get_tree().get_nodes_in_group("team1"): f.visible = false
	for q: String in orte.split(","):
		var p := q.split_floats(":"); c.position = Vector3(p[0], p[3], p[1]); c.rotation_degrees = Vector3(p[4], p[2], 0); c.fov = p[5]; c.make_current(); m._lamp.position = c.position - c.basis.z * 7.0; n += 1
		for k in 40: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [ordner, m.id, n])
	Save.probe_weg(); get_tree().quit()

## Was kostet die Grafik am letzten Ort? Schaltet Teile einzeln ab und misst die Grafikzeit.
func _zerlege(m: Gebiet) -> void:
	var w := get_window(); w.scaling_3d_scale = 1.0; Game.grafik = 1; var e: Environment = m.find_children("*", "WorldEnvironment", true, false)[0].environment; var li := m.find_children("*", "OmniLight3D", true, false); var mo: DirectionalLight3D = m.find_children("*", "DirectionalLight3D", true, false)[0]
	var ne := m.find_children("*", "MeshInstance3D", true, false).filter(func(x: MeshInstance3D) -> bool: return x.material_override is ShaderMaterial and (x.material_override as ShaderMaterial).shader.resource_path.ends_with("fog_sheet.gdshader"))
	var mm := m.find_children("*", "MultiMeshInstance3D", true, false); var wa := m.find_children("*", "MeshInstance3D", true, false).filter(func(x: MeshInstance3D) -> bool: return x.material_override is ShaderMaterial and (x.material_override as ShaderMaterial).shader.resource_path.ends_with("ebb_water.gdshader"))
	var sch := li.filter(func(l: OmniLight3D) -> bool: return l.shadow_enabled); print("LICHTER ", li.size(), " mit Schatten ", sch.size(), " Nebel ", ne.size(), " Mengen ", mm.size())
	var teile := {"alles": func(_n: bool) -> void: pass, "ohne Nebel": func(n: bool) -> void: for x: Node3D in ne: x.visible = n, "ohne Lampen": func(n: bool) -> void: for x: Node3D in li: x.visible = n, "ohne Lampenschatten": func(n: bool) -> void: for x: OmniLight3D in sch: x.shadow_enabled = n,
		"ohne Mondschatten": func(n: bool) -> void: mo.shadow_enabled = n, "ohne SSAO": func(n: bool) -> void: e.ssao_enabled = n, "ohne Glow": func(n: bool) -> void: e.glow_enabled = n, "ohne Wasser": func(n: bool) -> void: for x: Node3D in wa: x.visible = n, "ohne Mengen": func(n: bool) -> void: for x: Node3D in mm: x.visible = n}
	var vp := w.get_viewport_rid()
	for k: String in teile:
		(teile[k] as Callable).call(false); var z := []
		for i in 45: await get_tree().process_frame; if i > 14: z.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		z.sort(); print("ZERLEGT %-20s %.1f ms" % [k, z[15]]); (teile[k] as Callable).call(true)
