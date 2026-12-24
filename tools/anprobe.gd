extends Node
## Zeigt Figuren mit Ausruestung im Studiolicht als Bogen. Aufruf: res://tools/anprobe.tscn -- <datei.jpg> <spalten> <figur|bewegung:zeit|drehung|platz=linie:stufe:farbe,...> ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if "--kulisse" in a: Materials.kulisse = true; a.remove_at(a.find("--kulisse")); var gr := Image.create(1, 1, false, Image.FORMAT_RGBA8); gr.fill(Color(0.34, 0.36, 0.44, 0.62)); RenderingServer.global_shader_parameter_set("kul_grund", ImageTexture.create_from_image(gr))
	get_window().size = Vector2i(320, 200); var vp := SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.size = Vector2i(440, 600); add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.12, 0.14); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.42, 0.52, 0.60); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.35; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	for q: Array in [[Vector3(-38, -42, 0), Color(1.0, 0.84, 0.64), 2.6], [Vector3(-18, 148, 0), Color(0.42, 0.82, 0.88), 2.2], [Vector3(-8, 62, 0), Color(0.55, 0.62, 0.75), 0.6]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; vp.add_child(l)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 18.0; cam.position = Vector3(0, 1.25, 7.0); cam.look_at(Vector3(0, 1.0, 0)); cam.make_current(); var sp := int(a[1]); var li := a.slice(2); var bogen := Image.create(440 * sp, 600 * ceili(float(li.size()) / sp), false, Image.FORMAT_RGB8)
	for i in li.size():
		var p := li[i].split("|"); var t := {}
		for x: String in (p[3].split(",", false) if p.size() > 3 else PackedStringArray()): var kv := x.split("="); var w := kv[1].split(":"); t[kv[0]] = [w[0], int(w[1]), Color(w[2]) if w.size() > 2 else null]
		var c := CharacterBuilder.build(p[0], t); vp.add_child(c); c.scale = Vector3.ONE; c.rotation_degrees.y = float(p[2]); var b := p[1].split(":"); var ap: AnimationPlayer = c.get_node("Anim"); ap.play(b[0]); ap.seek(float(b[1]) if b.size() > 1 else 0.6, true); ap.speed_scale = 0.0; var bh := c.find_child("Beidhand", true, false); if bh: bh.art = Beidhand.RUHE if b[0].contains("Idle") or b[0].begins_with("Jog") or b[0].begins_with("Walk") else Beidhand.HIEB
		for k in 24: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); bogen.blit_rect(im, Rect2i(0, 0, 440, 600), Vector2i(440 * (i % sp), 600 * (i / sp))); vp.remove_child(c); c.free()
	bogen.save_jpg(a[0], 0.88); get_tree().quit()
