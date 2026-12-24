class_name Gewand
## Stoff, der mitschwingt: Umhang, Rock, Netz. Entsteht aus Rechnung am Skelett, haengt an eigenen Knochenketten (SpringBoneSimulator3D).
const HALS := Vector3(0, 0, -0.035)

static func stoff(f: Color, art := "tuch", opt := {}) -> ShaderMaterial:
	var o := {"character": true, "tint": f, "saturation": 0.95}; o.merge(opt, true)
	var m := Materials.make("Glatt", o).duplicate() as ShaderMaterial; m.shader = load("res://art/shaders/figur_tuch.gdshader"); m.set_shader_parameter("vertex_tint", 1.0)
	if art == "tuch": m.set_shader_parameter("gewebe", 1.0)
	if art == "netz": m.set_shader_parameter("maschen", 26.0)
	return m

static func _kurve(k: Array, t: float) -> Array:
	for i in k.size() - 1:
		if t <= k[i + 1][0]:
			var f: float = (t - k[i][0]) / (k[i + 1][0] - k[i][0]); f = f * f * (3.0 - 2.0 * f) * 0.4 + f * 0.6; var o := []; for j in range(1, k[i].size()): o.append(lerpf(k[i][j], k[i + 1][j], f))
			return o
	return k[-1].slice(1)

## Stoffbahn um den Koerper. profil = [t, y, halbe Breite, halbe Tiefe, Mitte z], von..bis = Winkel in Grad (0 = Ruecken, 180 = vorn)
static func bahn(skel: Skeleton3D, n: String, m: Material, profil: Array, von: float, bis: float, ketten: int, glieder: int, fest: String, ab: float, falten: float, fetzen: float, wert: Dictionary, keim := 1) -> MeshInstance3D:
	var r := RandomNumberGenerator.new(); r.seed = keim; var rau := FastNoiseLite.new(); rau.seed = keim; rau.frequency = 0.9; var zu := bis - von >= 359.0; var sp := 72 if zu else 60; var ze := 26
	var punkt := func(a: float, t: float) -> Vector3: var q := _kurve(profil, t); return Vector3(-sin(a) * float(q[1]), q[0], float(q[3]) - cos(a) * float(q[2]))
	# Knochenketten
	var namen := []; var haut := Skin.new(); haut.add_named_bind(fest, skel.get_bone_global_rest(skel.find_bone(fest)).affine_inverse()); var bind := {}
	for k in ketten:
		var a := deg_to_rad(lerpf(von, bis, (k + (0.0 if zu else 0.5)) / ketten)); var vor := skel.find_bone(fest); var li := []
		if n == "rock" and absf(sin(a)) > 0.25: vor = skel.find_bone("thigh_r" if sin(a) > 0.0 else "thigh_l")   # die Bahnen vor einem Bein gehen mit ihm
		for g in glieder + 1:
			var p: Vector3 = punkt.call(a, lerpf(ab, 1.0, float(g) / glieder)); var b := skel.add_bone("%s_%d_%d" % [n, k, g]); skel.set_bone_parent(b, vor)
			var ziel: Vector3 = punkt.call(a, lerpf(ab, 1.0, minf(float(g + 1) / glieder, 1.0))) if g < glieder else p + Vector3.DOWN * 0.1; var y := (ziel - p).normalized(); var x := Vector3(cos(a), 0, -sin(a)); x = (x - y * x.dot(y)).normalized(); var welt := Transform3D(Basis(x, y, x.cross(y)), p)
			skel.set_bone_rest(b, skel.get_bone_global_rest(vor).affine_inverse() * welt); skel.reset_bone_pose(b); vor = b; li.append(b); haut.add_named_bind(skel.get_bone_name(b), welt.affine_inverse()); bind[Vector2i(k, g)] = haut.get_bind_count() - 1
		namen.append(li)
	var ve := PackedVector3Array(); var uv := PackedVector2Array(); var fa := PackedColorArray(); var bo := PackedInt32Array(); var we := PackedFloat32Array(); var idx := PackedInt32Array(); var laenge := []
	for i in sp + 1: laenge.append(1.0 - fetzen * (0.5 + 0.5 * rau.get_noise_1d(i * 1.7)) * (0.35 + 0.65 * r.randf()) if i % 2 else 1.0 - fetzen * 0.25 * (0.5 + 0.5 * rau.get_noise_1d(i * 0.6)))
	if zu: laenge[sp] = laenge[0]
	for i in sp + 1:
		var u := float(i) / sp; var a := deg_to_rad(lerpf(von, bis, u))
		for j in ze + 1:
			var t := float(j) / ze * float(laenge[i]); var p: Vector3 = punkt.call(a, t); var tief := smoothstep(ab * 0.6, 1.0, t); var ph := a * (9.0 if not zu else 11.0) + sin(a * 3.0 + keim) * 1.1 + t * 0.7; var w := sin(ph) + 0.35 * sin(ph * 2.0 + 1.0)
			p += Vector3(-sin(a), 0, -cos(a)) * w * falten * (0.25 + tief); ve.append(p); uv.append(Vector2(u * (1.6 if not zu else 1.9), t)); var h := 0.80 + 0.22 * w * (0.3 + 0.7 * tief); fa.append(Color(h, h, h))
			# Gewichte: zwei Ketten, zwei Glieder
			var s := (t - ab) / (1.0 - ab) * glieder - 0.5; var g0 := floori(s); var fg := s - g0; var kk := u * ketten - (0.0 if zu else 0.5); var k0 := floori(kk); var fk := kk - k0; var ks := []
			for e: Array in [[k0, 1.0 - fk], [k0 + 1, fk]]: ks.append([posmod(e[0], ketten) if zu else clampi(e[0], 0, ketten - 1), e[1]])
			for e: Array in ks: for q: Array in [[g0, 1.0 - fg], [g0 + 1, fg]]: bo.append(0 if q[0] < 0 else bind[Vector2i(e[0], mini(q[0], glieder - 1))]); we.append(float(e[1]) * float(q[1]))
	for i in sp: for j in ze: var q := i * (ze + 1) + j; idx.append_array([q, q + ze + 1, q + 1, q + 1, q + ze + 1, q + ze + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = ve; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_COLOR] = fa; arr[Mesh.ARRAY_BONES] = bo; arr[Mesh.ARRAY_WEIGHTS] = we; arr[Mesh.ARRAY_INDEX] = idx
	var mi := _netz(skel, arr, haut, m); mi.name = "Stoff_" + n; _feder(skel, n, namen, wert); return mi

static func _netz(skel: Skeleton3D, arr: Array, haut: Skin, m: Material) -> MeshInstance3D:
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var st := SurfaceTool.new(); st.create_from(am, 0); st.generate_normals(); st.generate_tangents()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.skin = haut; mi.material_override = m; skel.add_child(mi); mi.skeleton = NodePath(".."); mi.extra_cull_margin = 0.6; return mi

static func _feder(skel: Skeleton3D, n: String, ketten: Array, w: Dictionary) -> void:
	var s := SpringBoneSimulator3D.new(); s.name = "Feder_" + n; s.setting_count = ketten.size()
	for i in ketten.size():
		var li: Array = ketten[i]; s.set_root_bone_name(i, skel.get_bone_name(li[0])); s.set_end_bone_name(i, skel.get_bone_name(li[-1])); s.set_stiffness(i, w.get("steif", 0.9)); s.set_drag(i, w.get("zaeh", 0.45)); s.set_gravity(i, w.get("schwer", 1.6)); s.set_radius(i, w.get("dick", 0.03)); s.set_enable_all_child_collisions(i, true)
	skel.add_child(s)
	for q: Array in [["thigh_l", 0.118, 0.46], ["thigh_r", 0.118, 0.46], ["calf_l", 0.075, 0.44], ["calf_r", 0.075, 0.44], ["spine_02", 0.125, 0.40], ["pelvis", 0.135, 0.27]]:
		var c := SpringBoneCollisionCapsule3D.new(); s.add_child(c); c.bone_name = q[0]; c.radius = q[1]; c.height = maxf(q[2], q[1] * 2.0 + 0.01)
		var re := skel.get_bone_global_rest(skel.find_bone(q[0])); var ob: Vector3 = re.origin; var hin := Vector3.DOWN if (q[0] as String).contains("_") and not (q[0] as String).begins_with("spine") else Vector3.ZERO
		var welt := Transform3D(Basis.IDENTITY, ob + hin * float(q[2]) * 0.5); var lo := re.affine_inverse() * welt; c.position_offset = lo.origin; c.rotation_offset = lo.basis.get_rotation_quaternion()

const UMHANG := [[0.0, 1.505, 0.085, 0.085, -0.035], [0.07, 1.475, 0.155, 0.115, -0.03], [0.15, 1.42, 0.215, 0.145, -0.03], [0.26, 1.28, 0.235, 0.175, -0.035], [0.55, 0.92, 0.25, 0.23, -0.04], [1.0, 0.36, 0.33, 0.31, -0.06]]
const ROCK := [[0.0, 1.06, 0.145, 0.120, -0.02], [0.18, 0.97, 0.186, 0.168, -0.030], [1.0, 0.50, 0.275, 0.265, -0.01]]
const KRAGEN := [[0.0, 1.515, 0.088, 0.090, -0.03], [0.22, 1.485, 0.150, 0.118, -0.025], [0.5, 1.435, 0.222, 0.150, -0.02], [1.0, 1.29, 0.262, 0.185, -0.015]]
static func umhang(skel: Skeleton3D, f: Color, fetzen := 0.10, lang := 1.0, keim := 1) -> void:
	var p := UMHANG.duplicate(true); for q: Array in p: if q[0] > 0.3: q[1] = 1.28 - (1.28 - float(q[1])) * lang
	bahn(skel, "umhang", stoff(f), p, -118.0, 118.0, 5, 4, "spine_03", 0.22, 0.020, fetzen, {"steif": 0.55, "zaeh": 0.42, "schwer": 2.2, "dick": 0.035}, keim)
static func rock(skel: Skeleton3D, f: Color, fetzen := 0.05, lang := 1.0, keim := 2, art := "tuch") -> void:
	var p := ROCK.duplicate(true); p[2][1] = 0.97 - 0.47 * lang; bahn(skel, "rock", stoff(f, art), p, -180.0, 180.0, 10, 2, "pelvis", 0.2, 0.011, fetzen, {"steif": 1.4, "zaeh": 0.5, "schwer": 1.6, "dick": 0.03}, keim)

## Schulterkragen mit ausgefranstem Rand, deckt den Ansatz von Umhang und Aermeln
static func kragen(skel: Skeleton3D, f: Color, fetzen := 0.2, keim := 3) -> void:
	bahn(skel, "kragen", stoff(f), KRAGEN, -180.0, 180.0, 8, 1, "spine_03", 0.55, 0.008, fetzen, {"steif": 2.5, "zaeh": 0.6, "schwer": 0.8, "dick": 0.02}, keim)

## Lederschuerze vorn ueber dem Rock
const SCHUERZE := [[0.0, 1.08, 0.150, 0.132, -0.015], [0.20, 0.97, 0.196, 0.180, -0.022], [1.0, 0.50, 0.290, 0.285, -0.005]]
static func schuerze(skel: Skeleton3D, f: Color, lang := 1.0, keim := 5) -> void:
	var p := SCHUERZE.duplicate(true); p[2][1] = 0.97 - 0.47 * lang; bahn(skel, "schuerze", stoff(f, "leder"), p, 128.0, 232.0, 4, 2, "pelvis", 0.25, 0.004, 0.02, {"steif": 1.8, "zaeh": 0.55, "schwer": 1.8, "dick": 0.03}, keim)

## Lange Straehnen, die vorn aus der Kapuze ueber die Schultern fallen und mitschwingen
static func straehnen(skel: Skeleton3D, f: Color, lang := 0.3) -> void:
	for e: Array in [["straehne_l", 226.0, 262.0, 7], ["straehne_r", 98.0, 134.0, 8]]:
		var p := [[0.0, 1.66, 0.080, 0.080, 0.020], [0.35, 1.57, 0.094, 0.110, 0.022], [0.62, 1.49, 0.112, 0.150, 0.016], [1.0, 1.60 - lang, 0.116, 0.150, 0.000]]
		var m := stoff(f, "haar"); m.set_shader_parameter("straehnig", 1.0); bahn(skel, e[0], m, p, e[1], e[2], 1, 4, "Head", 0.28, 0.010, 0.38, {"steif": 0.5, "zaeh": 0.4, "schwer": 1.6, "dick": 0.02}, e[3])

## Schaerpe von der linken Schulter zur rechten Huefte, als Fischernetz oder Riemen
static func schaerpe(skel: Skeleton3D, m: Material, breit := 0.11, ab := 0.016) -> void:
	var haut := Skin.new(); var kn := ["spine_03", "spine_02", "spine_01"]; for k: String in kn: haut.add_named_bind(k, skel.get_bone_global_rest(skel.find_bone(k)).affine_inverse())
	var ve := PackedVector3Array(); var uv := PackedVector2Array(); var fa := PackedColorArray(); var bo := PackedInt32Array(); var we := PackedFloat32Array(); var idx := PackedInt32Array(); var n := 48; var q := 8
	for i in n + 1:
		var a := TAU * i / n; var y := 1.215 + 0.245 * sin(a); var br := lerpf(0.158, 0.175, clampf((1.42 - y) / 0.4, 0, 1)); var ti := lerpf(0.118, 0.128, sin(PI * clampf((y - 0.98) / 0.45, 0, 1)))
		for j in q + 1:
			var v := float(j) / q - 0.5; var p := Vector3((br + ab) * sin(a), y, -0.012 + (ti + ab) * cos(a)); var auf := Vector3(-0.80 * sin(a) * 0.4 - 0.55, 0.83, 0).normalized(); p += auf * v * breit * (1.0 + 0.25 * sin(a * 3.0)) + Vector3(sin(a), 0, cos(a)) * (0.012 * cos(v * 9.0 + a * 4.0) + 0.008 * sin(a * 13.0 + v * 5.0))
			ve.append(p); uv.append(Vector2(a * 0.16, v * breit)); var h := 0.85 + 0.15 * cos(v * 9.0 + a * 4.0); fa.append(Color(h, h, h)); var g := [clampf((p.y - 1.17) / 0.12, 0, 1), 0.0, clampf((1.16 - p.y) / 0.11, 0, 1), 0.0]; g[1] = 1.0 - g[0] - g[2]; bo.append_array([0, 1, 2, 0]); we.append_array([g[0], g[1], g[2], 0.0])
	for i in n: for j in q: var k := i * (q + 1) + j; idx.append_array([k, k + 1, k + q + 1, k + 1, k + q + 2, k + q + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = ve; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_COLOR] = fa; arr[Mesh.ARRAY_BONES] = bo; arr[Mesh.ARRAY_WEIGHTS] = we; arr[Mesh.ARRAY_INDEX] = idx; _netz(skel, arr, haut, m)

## Schlankere Glieder: Punkte an Armen und Beinen ruecken entlang der Normalen nach innen
static var _duenn := {}
static func schlank(mesh: Mesh, skin: Skin, skel: Skeleton3D, wie := 0.013) -> Mesh:
	if _duenn.has(mesh): return _duenn[mesh]
	var an := {}; for i in skin.get_bind_count():
		var bn := str(skin.get_bind_name(i)); if bn == "": bn = skel.get_bone_name(skin.get_bind_bone(i))
		an[i] = 1.0 if bn.begins_with("thigh") else (0.75 if bn.begins_with("calf") or bn.begins_with("upperarm") else (0.45 if bn.begins_with("lowerarm") or bn == "pelvis" else 0.0))
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s); for c: int in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_TEX_UV2]: arr[c] = null
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]; var ve: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var no: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var per := bo.size() / ve.size()
		for v in ve.size():
			var w := 0.0; for k in per: w += we[v * per + k] * float(an[bo[v * per + k]])
			ve[v] -= no[v] * w * wie
		arr[Mesh.ARRAY_VERTEX] = ve; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); out.surface_set_material(s, mesh.surface_get_material(s))
	_duenn[mesh] = out; return out

## Entspannter Stand: im Paket stehen alle breitbeinig wie Ringer. Zieht die Fuesse in Ruhe zusammen
class Stand extends SkeletonModifier3D:
	var f := 0.0
	var will := -1.0   # vom Actor gesetzt, sonst entscheidet die laufende Bewegung
	func _process_modification_with_delta(d: float) -> void:
		var s := get_skeleton(); var ap: AnimationPlayer = s.get_parent().get_node_or_null("Anim"); if ap == null: return
		var ruhe := ap.current_animation in ["Idle", "Idle_Talking", "Idle_FoldArms", "Idle_No", "Yes"]; f = move_toward(f, will if will >= 0.0 else (1.0 if ruhe else 0.0), maxf(d, 0.008) * 4.0); if f <= 0.0: return
		for e: Array in [["_l", 1.0], ["_r", -1.0]]:
			var o := s.find_bone("thigh" + str(e[0])); var fu := s.find_bone("foot" + str(e[0])); var a := s.get_bone_global_pose(o); var b := s.get_bone_global_pose(fu); var ist := (b.origin.x - a.origin.x) * float(e[1]); var soll := minf(ist, -0.015); var w := atan2((ist - soll) * float(e[1]), a.origin.y - b.origin.y) * f
			s.set_bone_global_pose(o, Transform3D(Basis(Vector3.BACK, -w) * a.basis, a.origin)); var n := s.get_bone_global_pose(fu); s.set_bone_global_pose(fu, Transform3D(b.basis, n.origin))
