class_name Getier
## Macht aus den vorhandenen Skeletten andere Voelker und Tiere: Schalen, Fuehler, Masken, Stacheln, Leuchtpunkte an den Knochen.
## LOOKS[..].zier = [[Art, Farbe, Zusatz...], ...]. Orte sind in der Ruhehaltung gedacht (Meter, z nach vorn).
static func schmuecke(skel: Skeleton3D, zier: Array) -> void:
	for q: Array in zier: Getier.new()._mach(skel, q)
var s: Skeleton3D
var at: BoneAttachment3D
func _an(k: String) -> bool:
	var i := s.find_bone(k); if i < 0: return false
	at = BoneAttachment3D.new(); at.name = "Zier"; s.add_child(at); at.bone_name = k; return true
func _teil(me: Mesh, m: Material, p: Vector3, dreh := Vector3.ZERO, gr := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; at.add_child(mi)
	mi.transform = s.get_bone_global_rest(s.find_bone(at.bone_name)).affine_inverse() * Transform3D(Basis.from_euler(Vector3(deg_to_rad(dreh.x), deg_to_rad(dreh.y), deg_to_rad(dreh.z))).scaled_local(gr), p)
static var _mats := {}
## Horn und Schale: gewachsene Oberflaeche ohne eigene Texturkoordinaten
static func _st(c: Color, rauh := 0.55) -> Material:
	var k := "%s%s" % [c, rauh]; if _mats.has(k): return _mats[k]
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c.r * 1.15, c.g * 1.15, c.b * 1.15); m.roughness = rauh + 0.15; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 2.6
	m.albedo_texture = load("res://art/textures/%s_diffuse.jpg" % Themen.FELS); m.normal_enabled = true; m.normal_texture = load("res://art/textures/%s_nor_gl.jpg" % Themen.FELS); m.normal_scale = 0.8; _mats[k] = m; return m
static func _glueh(c: Color, k := 1.8) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * k, c.g * k, c.b * k); return m
static func _kugel(r: float) -> Mesh: var k := SphereMesh.new(); k.radius = r; k.height = r * 2.0; k.radial_segments = 14; k.rings = 8; return k
static func _spitze(r: float, h: float) -> Mesh: var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = r; c.height = h; c.radial_segments = 7; c.rings = 1; return c
static func _wende(me: Mesh) -> Mesh:
	var a := me.surface_get_arrays(0); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; ix.reverse(); a[Mesh.ARRAY_INDEX] = ix; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in n.size(): n[i] = -n[i]
	a[Mesh.ARRAY_NORMAL] = n; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o
func _ort(k: String) -> Vector3: return s.get_bone_global_rest(s.find_bone(k)).origin
func _mach(skel: Skeleton3D, q: Array) -> void:
	s = skel; var c: Color = q[1]; var f: float = q[2] if q.size() > 2 else 1.0
	match q[0]:
		"panzer":   # Rueckenschale mit Rippen
			if _an("spine_03"): var o := _ort("spine_03"); var me := Netze.kuppel(0.27 * f, 0.20 * f, 9, 0.045, 0.8, 45); for k: Array in [[1.0, _st(c)], [0.95, _st(c.darkened(0.45))]]: _teil(me if k[0] == 1.0 else _wende(me), k[1], o + Vector3(0, -0.06, -0.075), Vector3(-82, 0, 0), Vector3(1.05, k[0], 1.30))
		"schultern":
			for e: String in ["_l", "_r"]: if _an("upperarm" + e): var o := _ort("upperarm" + e); _teil(Netze.kuppel(0.14 * f, 0.12 * f, 7, 0.10, 1.0, 28), _st(c), o + Vector3(0.03 * signf(o.x), 0.03, 0), Vector3(0, 0, -34.0 * signf(o.x)))
		"arme":
			for e: String in ["_l", "_r"]: if _an("lowerarm" + e): var o := _ort("lowerarm" + e).lerp(_ort("hand" + e), 0.45); var d := (_ort("hand" + e) - _ort("lowerarm" + e)).normalized(); _teil(Netze.kuppel(0.075 * f, 0.17 * f, 5, 0.10, 1.0, 24), _st(c), o - d * 0.10, Vector3(0, 0, rad_to_deg(atan2(-d.x, d.y))))
		"stirn":    # Stirnplatte
			if _an("Head"): var o := _ort("Head"); _teil(Netze.kuppel(0.118 * f, 0.13 * f, 5, 0.08, 1.0, 30), _st(c), o + Vector3(0, 0.125, 0.02), Vector3(6, 0, 0), Vector3(1.0, 1.0, 1.28))
		"fuehler":
			if _an("Head"): var o := _ort("Head"); for e: float in [-1.0, 1.0]: for i in 5: _teil(_kugel(0.014 - i * 0.0016), _st(c) if i < 4 else _glueh(c, 1.4), o + Vector3(e * (0.05 + i * 0.022), 0.22 + i * 0.055 - i * i * 0.005, 0.07 + i * 0.030), Vector3.ZERO, Vector3(1, 2.6, 1))
		"maske":    # Glatte Maske mit zwei Schlitzen
			if _an("Head"):
				var o := _ort("Head"); _teil(_kugel(0.112 * f), _st(c, 0.3), o + Vector3(0, 0.09, 0.045), Vector3.ZERO, Vector3(0.86, 1.18, 0.95))
				for e: float in [-1.0, 1.0]: _teil(_kugel(0.017), _glueh(q[3] if q.size() > 3 else Color(0.2, 0.9, 0.85), 1.6), o + Vector3(e * 0.037, 0.105, 0.148), Vector3(0, 0, e * 12.0), Vector3(1.5, 0.32, 0.5))
		"spitzhaupt": # Sichelhaube der Hohen
			if _an("Head"): var o := _ort("Head"); for i in 7: var a := (i - 3) * 0.36; _teil(_spitze(0.022, 0.24 + 0.09 * cos(a) * f), _st(c, 0.4) if i % 2 else _glueh(c, 1.1), o + Vector3(sin(a) * 0.12, 0.17 + cos(a) * 0.14, -0.03), Vector3(-16, 0, -rad_to_deg(a)))
		"punkte":   # Leuchtende Punkte auf Haut und Kleid
			for k: Array in [["spine_03", 6, 0.13], ["spine_01", 5, 0.12], ["Head", 4, 0.10]]: if _an(k[0]): var o := _ort(k[0]); for i in int(k[1]): var a := (i - (int(k[1]) - 1) * 0.5) * 0.42; _teil(_kugel(0.0095 * f), _glueh(c, 1.05), o + Vector3(sin(a) * float(k[2]), 0.02 + 0.05 * cos(i * 2.3), cos(a) * float(k[2]) + 0.012))
		"ohren":    # Runde Ohren und Schnurrhaare der Molen
			if _an("Head"): var o := _ort("Head"); for e: float in [-1.0, 1.0]: _teil(_kugel(0.042 * f), _st(c, 0.9), o + Vector3(e * 0.092, 0.195, -0.005), Vector3(0, e * 20.0, 0), Vector3(1, 1, 0.45)); _teil(_kugel(0.026 * f), _st(c.lightened(0.3), 0.9), o + Vector3(e * 0.092, 0.195, 0.013), Vector3(0, e * 20.0, 0), Vector3(1, 1, 0.4))
		"schwanz":
			if _an("pelvis"): var o := _ort("pelvis"); for i in 7: _teil(_kugel(0.062 - i * 0.004), _st(c, 0.9), o + Vector3(0.03 * sin(i * 0.9), -0.06 - i * 0.085 + i * i * 0.008, -0.12 - i * 0.062), Vector3.ZERO, Vector3(1.0, 1.25, 1.0))
		"stacheln":
			if _an("spine_03"): var o := _ort("spine_03"); for i in 9: var a := (i % 3 - 1) * 0.55; _teil(_spitze(0.045 * f, 0.34 * f), _st(c), o + Vector3(sin(a) * 0.17, 0.10 - (i / 3) * 0.16, -0.16), Vector3(-62.0, 0, rad_to_deg(-a)))
		"kristalle":
			if _an("spine_03"): var o := _ort("spine_03"); for i in 5: _teil(Netze.mesh("kristall"), _glueh(c, 0.7), o + Vector3((i - 2) * 0.09, 0.05 + 0.05 * (i % 2), -0.12), Vector3(-40, i * 50, (2 - i) * 18), Vector3.ONE * (0.20 + 0.06 * (i % 3)) * f)
		"laterne":  # Angel mit Licht vor der Stirn
			if _an("Head"): var o := _ort("Head"); for i in 6: _teil(_kugel(0.018), _st(Color(0.2, 0.2, 0.24)), o + Vector3(0, 0.24 + sin(i * 0.5) * 0.20, 0.03 + i * 0.09), Vector3.ZERO, Vector3(1, 1, 2.6))
			if at: _teil(_kugel(0.075 * f), _glueh(c, 2.6), _ort("Head") + Vector3(0, 0.30, 0.56))
		"zangen":
			for e: String in ["_l", "_r"]: if _an("hand" + e): var o := _ort("hand" + e); var v := signf(o.x); for g: float in [-1.0, 1.0]: _teil(_spitze(0.075 * f, 0.42 * f), _st(c), o + Vector3(v * 0.20 * f, 0.0, g * 0.07 * f), Vector3(g * 14.0, 0, -90.0 * v))
		"tentakel":
			if _an("Head"): var o := _ort("Head"); for i in 6: for k in 5: _teil(_kugel(0.035 - k * 0.005), _st(c, 0.35), o + Vector3((i - 2.5) * 0.032 * (1.0 + k * 0.25), 0.02 - k * 0.075, 0.09 + 0.022 * sin(k * 1.3 + i)), Vector3.ZERO, Vector3(1, 1.7, 1))
		"papier":   # Zettel am Kleid
			if _an("spine_02"): var o := _ort("spine_02"); for i in 6: var b := BoxMesh.new(); b.size = Vector3(0.085, 0.11, 0.004); _teil(b, _st(c, 0.95), o + Vector3((i % 3 - 1) * 0.10, 0.10 - (i / 3) * 0.15, 0.155 - absf(i % 3 - 1) * 0.03), Vector3(-6, (i % 3 - 1) * 24.0, (i * 37) % 22 - 11))
		"schaerpe":
			if _an("spine_02"): var o := _ort("spine_02"); var t := TorusMesh.new(); t.inner_radius = 0.165; t.outer_radius = 0.20; t.rings = 28; t.ring_segments = 6; _teil(t, _st(c, 0.95), o + Vector3(0, 0.03, 0.0), Vector3(0, 0, 42), Vector3(1.12, 1.3, 0.80))
