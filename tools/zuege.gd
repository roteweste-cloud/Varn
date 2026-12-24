extends Node
## Rechnet die Bewegungen aus art/zuege.gd und legt sie nach art/models/anim/zuege.res.
## res://tools/zuege.tscn [-- <bild.jpg> <id[:schritt]> ...]  zeigt dazu je Faehigkeit eine Reihe von Augenblicken: oben von der Seite, unten wie im Spiel
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var t0 := Time.get_ticks_msec()
	Materials.kulisse = true; var gr := Image.create(1, 1, false, Image.FORMAT_RGBA8); gr.fill(Color(0.34, 0.36, 0.44, 0.62)); RenderingServer.global_shader_parameter_set("kul_grund", ImageTexture.create_from_image(gr))
	var f := CharacterBuilder.build("held"); add_child(f); var sk: Skeleton3D = f.get_node("Skeleton3D"); var ohne := _skelett(); add_child(ohne)
	var l := Zuege.alle(ohne, CharacterBuilder.library().get_animation("Sword_Idle")); var err := ResourceSaver.save(l, Zuege.PFAD, ResourceSaver.FLAG_COMPRESS); print("ZUEGE %d Bewegungen in %d ms, Speichern %s" % [l.get_animation_list().size(), Time.get_ticks_msec() - t0, error_string(err)])
	Zuege._lib = l; f.free(); if a.size() > 1: await _zeige(a[0], a.slice(1), l)
	get_tree().quit()
func _skelett() -> Skeleton3D:
	var s: Node = (load("res://art/models/anim/UAL1_Standard.glb") as PackedScene).instantiate(); var b: Node = (load("res://art/models/chars/Superhero_Male_FullBody.gltf") as PackedScene).instantiate(); var k: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]; k.get_parent().remove_child(k); k.owner = null; s.free(); b.free(); for c in k.get_children(): c.free()
	return k
func _zeige(ziel: String, ids: Array, l: AnimationLibrary) -> void:
	get_window().size = Vector2i(320, 200); const B := 200; const H := 230; const N := 8; var vp := SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.size = Vector2i(B, H * 2); add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.36, 0.33, 0.29); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.5, 0.55); var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we); var li := DirectionalLight3D.new(); li.rotation_degrees = Vector3(-42, -50, 0); li.light_color = Color(1.0, 0.86, 0.66); li.light_energy = 2.4; vp.add_child(li)
	vp.size = Vector2i(B, H); var cam := Camera3D.new(); vp.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.75; cam.make_current(); var bogen := Image.create(B * N, H * 2 * ids.size(), false, Image.FORMAT_RGB8)
	for i in ids.size():
		var q: PackedStringArray = (ids[i] as String).split(":"); var id := q[0]; var n := int(q[1]) if q.size() > 1 else 0; var steht := id.begins_with("steht"); var st: Dictionary = {"hits": [1.0]} if steht else Abilities.D[id].chain[n]; var c := CharacterBuilder.build(q[2] if q.size() > 2 else _figur(id)); vp.add_child(c)
		var ap: AnimationPlayer = c.get_node("Anim"); ap.play("z/" + (id if steht else Zuege.name_von(id, n))); ap.speed_scale = 0.0; var ab := float(st.get("from", 0.0)); var hits: Array = st.hits; var bis := float(hits[-1]) + 0.42; var zeiten := []; for k in N: zeiten.append(lerpf(ab, bis, float(k) / (N - 1)))
		for h: float in hits:   # Treffer genau zeigen
			var nah := 0; for k in N: if absf(zeiten[k] - h) < absf(zeiten[nah] - h): nah = k
			zeiten[nah] = h
		for k in N:
			ap.seek(zeiten[k], true); for w in 3: await get_tree().process_frame
			for s in 2:
				if s == 0: cam.position = Vector3(-3.0, 1.35, 2.6); cam.look_at(Vector3(0, 1.0, 0.15))
				else: cam.position = Vector3(3.2, 6.2, 3.2); cam.look_at(Vector3(0, 0.75, 0))
				c.rotation_degrees.y = 0.0 if s == 0 else 20.0; for w in 2: await get_tree().process_frame
				await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
				if hits.has(zeiten[k]): im.fill_rect(Rect2i(0, 0, B, 5), Color(1, 0.3, 0.2))
				bogen.blit_rect(im, Rect2i(0, 0, B, H), Vector2i(B * k, H * (i * 2 + s)))
		vp.remove_child(c); c.free()
	bogen.save_jpg(ziel, 0.85)
func _figur(id: String) -> String: return {"kratzen": "ertrunkener", "saebel": "karsk_klinge", "speerwurf": "karsk_speer", "keule": "salzling"}.get(id, {"dolch": "schatten", "stab": "glut", "speer": "sefka"}.get(Zuege.waffe_von(id), "held"))
