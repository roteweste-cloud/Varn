extends Node
## Rendert Brustbilder und Ganzfiguren mit Studiolicht auf durchsichtigem Grund.
## Aufruf: res://tools/figuren.tscn -- <ordner> [brust,ganz] [nur diese Kennungen, mit Komma]
const KOPF := {"schlickfresser": 0.0}
const HALTUNG := {"hedda": "Idle_Shield", "held": "Sword_Idle", "held_w": "Sword_Idle", "schatten": "Sword_Idle", "schatten_w": "Sword_Idle", "zoellner": "Idle_Shield", "wache": "Idle_FoldArms", "harm": "Idle_FoldArms", "bente": "Idle_FoldArms"}
const FIGUREN := ["held", "held_w", "schatten", "schatten_w", "glut", "glut_w", "hedda", "sefka", "iven", "dorrin", "maren", "pell", "ollo", "nele", "harm", "jonte", "bente", "bergerin", "zoellner", "wache", "stimme"]
var vp: SubViewport
var cam: Camera3D
var ort: Node3D
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); get_window().size = Vector2i(320, 200); Engine.max_fps = 0
	vp = SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_8X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.42, 0.52, 0.60); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.ssao_enabled = true; e.ssao_radius = 0.25; e.ssao_intensity = 2.0
	var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	# Warmes Hauptlicht von oben links, kuehles Kantenlicht von hinten
	for q: Array in [[Vector3(-38, -42, 0), Color(1.0, 0.84, 0.64), 2.5, true], [Vector3(-18, 148, 0), Color(0.42, 0.82, 0.88), 2.2, false], [Vector3(-8, 62, 0), Color(0.55, 0.62, 0.75), 0.4, false]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]; l.directional_shadow_max_distance = 8.0; vp.add_child(l)
	cam = Camera3D.new(); vp.add_child(cam); cam.make_current(); ort = Node3D.new(); vp.add_child(ort)
	var was: Array = a[1].split(",") if a.size() > 1 else ["brust", "ganz"]; var nur: Array = Array(a[2].split(",")) if a.size() > 2 else []
	for f: String in FIGUREN:
		if not nur.is_empty() and not f in nur: continue
		if "brust" in was: await _brust(f, a[0] + "/brust_%s.png" % f)
		if "ganz" in was: await _ganz(f, a[0] + "/ganz_%s.png" % f)
	get_tree().quit()

func leeren() -> void:
	for k in ort.get_children(): ort.remove_child(k); k.queue_free()
func foto(p: String) -> void:
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png(p)
func _figur(f: String, waffen: bool) -> Node3D:
	leeren(); var c := CharacterBuilder.build(f); ort.add_child(c); c.scale = Vector3.ONE
	if not waffen: for h in c.find_children("Halt_*", "", true, false): h.visible = false
	for l in c.find_children("*", "OmniLight3D", true, false): l.visible = false
	var ap: AnimationPlayer = c.get_node("Anim"); ap.play(HALTUNG.get(f, "Idle") if waffen else "Idle"); ap.seek(0.6, true); ap.pause(); return c
func _brust(f: String, p: String) -> void:
	vp.size = Vector2i(960, 1280); var c := _figur(f, false); await get_tree().process_frame; await get_tree().process_frame
	var s: Skeleton3D = c.get_node("Skeleton3D"); var k: Vector3 = s.global_transform * s.get_bone_global_pose(s.find_bone("Head")).origin
	c.rotation_degrees.y = -24; await get_tree().process_frame; k = s.global_transform * s.get_bone_global_pose(s.find_bone("Head")).origin
	cam.fov = 20.0; cam.position = k + Vector3(0, 0.05, 2.35); cam.look_at(k + Vector3(0, -0.045, 0)); await foto(p)
func _ganz(f: String, p: String) -> void:
	vp.size = Vector2i(1100, 1500); var c := _figur(f, true); c.rotation_degrees.y = -14
	cam.fov = 18.0; cam.position = Vector3(0, 1.15, 7.1); cam.look_at(Vector3(0, 0.93, 0)); await foto(p)
