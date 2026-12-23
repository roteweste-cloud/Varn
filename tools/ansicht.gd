extends Node
## Rundgang mit der Spielkamera: -- --klasse x --gebiet g --ansicht <ordner> <x:z,x:z,...> [--flag a,b]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var a := OS.get_cmdline_user_args(); var i := a.find("--ansicht"); var m: Gebiet = get_parent(); get_window().size = Vector2i(1280, 800); Game.using_pad = true
	for k in 70: await get_tree().process_frame
	if "--tief" in a: await _tief(m, a[i + 1], a[i + 2]); return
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
