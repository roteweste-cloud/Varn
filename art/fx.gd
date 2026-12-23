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

static func zone(p: Node, at: Vector3, r: float, c: Color, time: float, warn: bool) -> Node3D:
	var z := _flat(p, at, r, 2, c, time)
	(z.material_override as ShaderMaterial).set_shader_parameter("strength", 1.5 if warn else (0.9 if time < 1.0 else 0.38)); return z

## Warnstreifen vor einem Linienangriff
static func streifen(p: Node, at: Vector3, yaw: float, l: float, breit: float, c: Color, time: float) -> void:
	var mi := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(breit * 2.0, l); mi.mesh = q; var m := _glow(c, 0.9); m.albedo_color.a = 0.0; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); mi.rotation.y = yaw; mi.global_position = at + Vector3(sin(yaw), 0, cos(yaw)) * l * 0.5 + Vector3.UP * 0.08
	var tw := mi.create_tween(); tw.tween_property(m, "albedo_color:a", 0.42, time * 0.8); tw.tween_property(m, "albedo_color:a", 0.0, time * 0.2 + 0.1); tw.tween_callback(mi.queue_free)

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

static func _glow(c: Color, k := 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(c.r * k, c.g * k, c.b * k, 1.0); return m

static func orb(c: Color, r: float) -> Node3D:
	var n := Node3D.new()
	for q: Array in [[r, 3.0, 1.0], [r * 1.9, 0.9, 0.35]]:
		var mi := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = q[0]; s.height = q[0] * 2.0; s.radial_segments = 14; s.rings = 7; mi.mesh = s
		var m := _glow(c, q[1]); m.albedo_color.a = q[2]; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	return n

## Strahl von a nach b, verblasst schnell
static func beam(p: Node, a: Vector3, b: Vector3, w: float, c: Color, time := 0.32) -> void:
	var l := a.distance_to(b); if l < 0.2: return
	for q: Array in [[w * 0.35, 2.6, 0.9], [w * 1.2, 0.8, 0.35]]:
		var mi := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = q[0] * 0.5; cy.bottom_radius = q[0] * 0.5; cy.height = l; cy.radial_segments = 8; cy.rings = 0; mi.mesh = cy
		var m := _glow(c, q[1]); m.albedo_color.a = q[2]; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi); var y := (b - a) / l; var x := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.98 else Vector3.RIGHT
		mi.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
		var tw := mi.create_tween().set_parallel(); tw.tween_property(m, "albedo_color:a", 0.0, time); tw.tween_property(mi, "scale", Vector3(0.2, 1.0, 0.2), time)
		tw.chain().tween_callback(mi.queue_free)
	for i in 5: burst(p, a.lerp(b, (i + 0.5) / 5.0), c, 5)

static func bolt(p: Node, a: Vector3, b: Vector3, c: Color) -> void:
	var von := a; var n := maxi(int(a.distance_to(b) / 0.9), 2)
	for i in range(1, n + 1):
		var zu := a.lerp(b, float(i) / n) + (Vector3(randf_range(-0.28, 0.28), randf_range(-0.28, 0.28), randf_range(-0.28, 0.28)) if i < n else Vector3.ZERO)
		beam_kurz(p, von, zu, c); von = zu
	burst(p, b, c, 8)

static func beam_kurz(p: Node, a: Vector3, b: Vector3, c: Color) -> void:
	var l := a.distance_to(b); if l < 0.05: return
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.06, 0.06, l * 1.06); mi.mesh = bm; var m := _glow(c, 3.2); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); mi.global_position = (a + b) * 0.5
	if absf((b - a).normalized().y) < 0.99: mi.look_at(b)
	var tw := mi.create_tween(); tw.tween_property(m, "albedo_color:a", 0.0, 0.2); tw.tween_callback(mi.queue_free)

static func cone(p: Node, a: Actor, r: float, arc: float, c: Color) -> void:
	for i in 7:
		var w := deg_to_rad(arc) * ((i + 0.5) / 7.0 - 0.5); var v := a.forward().rotated(Vector3.UP, w)
		beam(p, a.global_position + Vector3.UP * 1.0 + v * 0.5, a.global_position + Vector3.UP * 0.6 + v * r * randf_range(0.8, 1.0), 0.45, c, 0.26)
