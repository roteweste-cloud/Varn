class_name Figurbild
extends SubViewport
## Lebendes Modell einer Figur fuer das Ausruestungsfenster. Eigene kleine Welt, gezeichnet nur, solange zeige() aufgerufen wird.
var dreh := -14.0
var _ort: Node3D
var _was := ""
var _zuletzt := 0
func _init() -> void:
	own_world_3d = true; transparent_bg = true; msaa_3d = Viewport.MSAA_4X; render_target_update_mode = SubViewport.UPDATE_DISABLED; process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.42, 0.52, 0.60); e.ambient_light_energy = 0.65; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.35
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	for q: Array in [[Vector3(-38, -42, 0), Color(1.0, 0.84, 0.64), 2.5], [Vector3(-18, 148, 0), Color(0.42, 0.82, 0.88), 2.2], [Vector3(-8, 62, 0), Color(0.55, 0.62, 0.75), 0.5]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; add_child(l)
	var c := Camera3D.new(); add_child(c); c.fov = 18.0; c.position = Vector3(0, 1.25, 7.2); c.look_at(Vector3(0, 0.99, 0)); c.make_current(); _ort = Node3D.new(); add_child(_ort)
## gr = Groesse in Bildschirmpunkten, wird fuer scharfe Anzeige verdoppelt
func zeige(look: String, teile: Dictionary, idle: String, gr: Vector2) -> Texture2D:
	var s := Vector2i(gr * 2.0); if size != s: size = s
	var was := look + str(teile) + idle; _zuletzt = Engine.get_process_frames(); render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if was != _was:
		_was = was; for k in _ort.get_children(): _ort.remove_child(k); k.queue_free()
		var c := CharacterBuilder.build(look, teile); _ort.add_child(c); c.scale = Vector3.ONE * clampf(c.scale.x, 0.9, 1.06); for l in c.find_children("*", "OmniLight3D", true, false): l.visible = false
		(c.get_node("Anim") as AnimationPlayer).play(idle)
	_ort.rotation_degrees.y = dreh; return get_texture()
func _process(_d: float) -> void: if Engine.get_process_frames() > _zuletzt + 2 and render_target_update_mode != SubViewport.UPDATE_DISABLED: render_target_update_mode = SubViewport.UPDATE_DISABLED
