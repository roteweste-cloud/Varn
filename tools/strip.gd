extends Node3D
## Bildfolge von Bewegungsablaeufen: jede Zeile ein Ablauf, alle 0,1 s ein Bild.
var a: Actor
func _ready() -> void:
	get_window().size = Vector2i(320, 320)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); var e := env.environment
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.15, 0.19, 0.21); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.8, 0.85); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env); var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 30, 0); sun.light_energy = 1.8; sun.shadow_enabled = true; add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.3, 0.34, 0.35); fl.material_override = fm; add_child(fl)
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b)
	var cam := Camera3D.new(); cam.fov = 30; add_child(cam); cam.make_current()
	var rows := [["held", "lauf"], ["held", "seit"], ["held", "folge"], ["held", "rolle"], ["hedda", "skill1"], ["sefka", "attack"]]
	var sheet := Image.create(12 * 160, rows.size() * 160, false, Image.FORMAT_RGB8)
	for r in rows.size():
		a = Actor.create(rows[r][0]); a.add_to_group("team0"); add_child(a); a.facing = deg_to_rad(55); a.power = 100
		for i in 20: await get_tree().physics_frame
		for k in 12:
			var f := Vector3(sin(deg_to_rad(55)), 0, cos(deg_to_rad(55)))
			match rows[r][1]:
				"lauf": a.wish = f if k < 9 else Vector3.ZERO
				"seit": a.aim = f; a.wish = f.rotated(Vector3.UP, PI * 0.5)
				"folge": a.use("attack")
				"rolle": if k == 1: a.dodge(f)
				_: if k == 0: a.use(rows[r][1])
			for i in 6: await get_tree().physics_frame
			cam.look_at_from_position(a.global_position + Vector3(0, 2.2, 5.2), a.global_position + Vector3.UP * 0.95)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(160, 160, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, 160, 160), Vector2i(k * 160, r * 160))
		a.remove_from_group("team0"); a.queue_free()
	sheet.save_png(OS.get_cmdline_user_args()[0]); get_tree().quit()
