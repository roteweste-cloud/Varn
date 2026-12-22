extends Node3D
## Bildprobe: Figuren nebeneinander in bestimmten Posen. Aufruf: -- <ordner> <figur:clip:zeit> ...
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1280, 800)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.16, 0.2, 0.22)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.6, 0.7, 0.75); env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 35, 0); sun.light_energy = 1.6; sun.shadow_enabled = true; add_child(sun)
	var items := args.slice(1)
	var per := ceili(items.size() / 2.0) if items.size() > 4 else items.size()
	for i in items.size():
		var p := items[i].split(":")
		var c := CharacterBuilder.build(p[0]); add_child(c)
		c.position = Vector3((i % per - (per - 1) * 0.5) * 1.7, 0.0 if i < per else -2.3, 0)
		c.rotation_degrees.y = float(p[3]) if p.size() > 3 else 0.0
		var ap: AnimationPlayer = c.get_node("Anim"); ap.play(p[1]); ap.seek(float(p[2]), true); ap.pause()
	var cam := Camera3D.new(); add_child(cam); cam.fov = 35
	var rows := 1 if items.size() <= per else 2
	cam.position = Vector3(0, 0.95 if rows == 1 else -0.2, maxf(per * 1.75, rows * 3.9)); cam.make_current()
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
