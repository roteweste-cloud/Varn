class_name Fx
## Kurzlebige Effekte. Alle teilen dieselben Shader und Farben.
static func _flat(parent: Node, at: Vector3, r: float, mode: int, color: Color, time: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * r * 2.0; mi.mesh = q
	var m := ShaderMaterial.new(); m.shader = preload("res://art/shaders/fx_flat.gdshader")
	m.set_shader_parameter("color", color); m.set_shader_parameter("mode", mode); m.set_shader_parameter("noise_tex", Materials.noise())
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); mi.global_position = at + Vector3.UP * 0.07
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, time)
	tw.tween_callback(mi.queue_free)
	return mi

static func ring(p: Node, at: Vector3, r: float, c: Color) -> void:
	_flat(p, at, r, 0, c, 0.45).get_instance_id(); burst(p, at + Vector3.UP * 0.2, c, 22)

static func zone(p: Node, at: Vector3, r: float, c: Color, time: float, warn: bool) -> void:
	var z := _flat(p, at, r, 2, c, time)
	(z.material_override as ShaderMaterial).set_shader_parameter("strength", 1.5 if warn else 0.9)

static func slash(p: Node, a: Actor, r: float, arc: float, side: int, c: Color) -> void:
	var s := _flat(p, a.global_position, r, 1, c, 0.24)
	s.global_position = a.global_position + Vector3.UP * 1.05 + a.forward() * 0.2
	s.rotation = Vector3(0.10, a.facing, 0.16 * side); s.scale.x = side
	(s.material_override as ShaderMaterial).set_shader_parameter("arc", minf(arc, 3.8))
	(s.material_override as ShaderMaterial).set_shader_parameter("strength", 2.2)

static var _spark: QuadMesh
static func burst(p: Node, at: Vector3, c: Color, n: int, dir := Vector3.UP) -> void:
	if _spark == null:
		_spark = QuadMesh.new(); _spark.size = Vector2(0.035, 0.16)
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true;
		m.cull_mode = BaseMaterial3D.CULL_DISABLED; _spark.material = m
	var g := CPUParticles3D.new(); g.mesh = _spark; g.amount = n; g.one_shot = true; g.explosiveness = 1.0; g.lifetime = 0.45
	g.direction = (dir + Vector3.UP * 0.5).normalized(); g.spread = 55.0; g.initial_velocity_min = 2.5; g.initial_velocity_max = 7.0
	g.gravity = Vector3(0, -12, 0); g.particle_flag_align_y = true; g.color = c
	var cu := Curve.new(); cu.add_point(Vector2(0, 1)); cu.add_point(Vector2(1, 0)); g.scale_amount_curve = cu
	p.add_child(g); g.global_position = at; g.emitting = true; g.finished.connect(g.queue_free)

static func dust(p: Node, at: Vector3) -> void: burst(p, at + Vector3.UP * 0.1, Color(0.45, 0.6, 0.6, 0.5), 10)
