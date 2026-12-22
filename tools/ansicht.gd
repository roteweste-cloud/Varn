extends Node
## Rundgang mit der Spielkamera: -- --klasse x --gebiet g --ansicht <ordner> <x:z,x:z,...> [--flag a,b]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var a := OS.get_cmdline_user_args(); var i := a.find("--ansicht"); var m: Gebiet = get_parent(); get_window().size = Vector2i(1280, 800); Game.using_pad = true
	for k in 70: await get_tree().process_frame
	var t := PackedInt32Array()
	for e: Actor in get_tree().get_nodes_in_group("team1"): e.sicht = 0.0; e.alert = false
	for q: String in a[i + 2].split(","):
		var p := q.split(":"); var l := m.party.leader(); var n := 0
		if Game.talking: m.hud.dialog._springe("ende")
		for f in m.party.members: f.global_position = Vector3(float(p[0]) + n * 1.1, maxf(m.hoehe(float(p[0]), float(p[1])), 0.0) + 0.3, float(p[1]) + n * 0.7); f.velocity = Vector3.ZERO; n += 1
		m.party._cam_at = l.global_position; m.set_process(false)
		for k in 45: m._lamp.position = l.global_position + Vector3(0.9, 2.3, 0.9); await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[i + 1], m.id, q.replace(":", "_")], 0.86); t.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000)
	print("ANSICHT ", m.id, " Dreiecke in Tausend ", t); Save.probe_weg(); get_tree().quit()
