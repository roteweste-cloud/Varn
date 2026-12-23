class_name Schmiede
## Baut Waffen, Schilde und Kopfbedeckungen im Code. Laengsachse Y zeigt aus der Faust nach oben, die Schneide nach X, Ursprung in der Faust.
static var _st := {}
static var _bi := {}
## Glatter Stoff im Hauptshader. muster: "", "ketten", "schuppen", "kork", "holz", "leder"
static func stoff(f: Color, rauh := 0.6, metall := 0.0, muster := "", leuchten := 0.0) -> ShaderMaterial:
	var key := [f, rauh, metall, muster, leuchten]
	if _st.has(key): return _st[key]
	var m := Materials.make("Glatt", {"character": true, "tint": f, "wetness": 0.3, "rim": 0.45, "saturation": 0.92, "glow": leuchten}).duplicate() as ShaderMaterial
	var i := Image.create(1, 1, false, Image.FORMAT_RGB8); i.fill(Color(1, rauh, 1)); m.set_shader_parameter("orm_tex", ImageTexture.create_from_image(i)); m.set_shader_parameter("metal_strength", metall)
	if muster != "": m.set_shader_parameter("albedo_tex", _muster(muster)[0]); m.set_shader_parameter("normal_tex", _muster(muster)[1])
	if leuchten > 0.0: i = Image.create(1, 1, false, Image.FORMAT_RGB8); i.fill(Color.WHITE); m.set_shader_parameter("emissive_tex", ImageTexture.create_from_image(i)); m.set_shader_parameter("glow_color", f)
	_st[key] = m; return m
## Kachelbare Muster: Hoehenbild, daraus Helligkeit und Normalen
static func _muster(n: String) -> Array:
	if _bi.has(n): return _bi[n]
	var g := 128; var h := Image.create(g, g, false, Image.FORMAT_RGB8); var no := FastNoiseLite.new(); no.frequency = 0.09; no.seed = 7
	for y in g: for x in g:
		var u := float(x) / g; var v := float(y) / g; var w := 0.5
		match n:
			"ketten":
				var q := Vector2(fposmod(u * 4.0 + (0.5 if int(v * 8.0) % 2 else 0.0), 1.0) - 0.5, fposmod(v * 8.0, 1.0) - 0.5); w = 1.0 - clampf(absf(Vector2(q.x, q.y * 0.8).length() - 0.32) * 6.0, 0.0, 1.0)
			"schuppen":
				var r := int(v * 6.0); var a := fposmod(u * 4.0 + (0.5 if r % 2 else 0.0), 1.0) - 0.5; var b := fposmod(v * 6.0, 1.0); w = clampf(b * 0.75 + 0.25, 0.0, 1.0) if absf(a) < 0.5 * sqrt(clampf(1.15 - b, 0.0, 1.0)) + 0.06 else 0.12
			"kork": w = 0.62 + no.get_noise_2d(x * 1.6, y * 1.6) * 0.75
			"holz": w = 0.62 + 0.12 + no.get_noise_2d(x * 2.6, y * 0.28) * 0.28 - (0.45 if x % 32 < 2 else 0.0)
			"leder": w = 0.7 + no.get_noise_2d(x * 1.1, y * 1.1) * 0.35
		h.set_pixel(x, y, Color.WHITE * clampf(w, 0.0, 1.0))
	var alb := Image.create(g, g, false, Image.FORMAT_RGB8)
	for y in g: for x in g: alb.set_pixel(x, y, Color.WHITE * lerpf(0.42, 1.0, h.get_pixel(x, y).r))
	h.bump_map_to_normal_map(5.0); alb.generate_mipmaps(); h.generate_mipmaps(); _bi[n] = [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(h)]; return _bi[n]

# --- Grundformen ---
static func _teil(n: Node3D, me: Mesh, m: Material, p := Vector3.ZERO, dreh := Vector3.ZERO, gr := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.position = p; mi.rotation_degrees = dreh; mi.scale = gr; n.add_child(mi); return mi
static func stange(n: Node3D, r0: float, r1: float, h: float, p: Vector3, m: Material, dreh := Vector3.ZERO, seg := 10) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = r0; c.bottom_radius = r1; c.height = h; c.radial_segments = seg; c.rings = 1; return _teil(n, c, m, p, dreh)
static func kugel(n: Node3D, r: float, p: Vector3, m: Material, gr := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = 16; s.rings = 8; return _teil(n, s, m, p, Vector3.ZERO, gr)
static func reif(n: Node3D, r: float, d: float, p: Vector3, m: Material, dreh := Vector3.ZERO, gr := Vector3.ONE) -> MeshInstance3D:
	var t := TorusMesh.new(); t.inner_radius = r - d; t.outer_radius = r + d; t.rings = 24; t.ring_segments = 8; return _teil(n, t, m, p, dreh, gr)
static func klotz(n: Node3D, g: Vector3, p: Vector3, m: Material, dreh := Vector3.ZERO) -> MeshInstance3D: var b := BoxMesh.new(); b.size = g; return _teil(n, b, m, p, dreh)
## Flaches Stueck aus einem Umriss in XY: in der Mitte d dick, zum Rand hin auf eine Schneide geschliffen. innen = Anteil der ebenen Flaeche
static func platte(n: Node3D, um: PackedVector2Array, d: float, m: Material, innen := 0.55, p := Vector3.ZERO, dreh := Vector3.ZERO, woelb := 0.0, rand := 0.0) -> MeshInstance3D:
	var c := Vector2.ZERO; for q in um: c += q / um.size()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var idx := Geometry2D.triangulate_polygon(um); var r2 := 0.0001; for q in um: r2 = maxf(r2, (q - c).length_squared())
	var inn := PackedVector2Array()
	for i in um.size():   # nach innen gerueckt, schmale Stellen schrumpfen hoechstens auf die Mittellinie
		var e := (um[(i + 1) % um.size()] - um[i - 1]).normalized().orthogonal(); if not Geometry2D.is_point_in_polygon(um[i] + e * 0.001, um): e = -e
		var weit := 0.0
		for k in 24:
			if not Geometry2D.is_point_in_polygon(um[i] + e * 0.008 * (k + 1), um): break
			weit = 0.008 * (k + 1)
		inn.append(um[i] + e * minf(weit * 0.5, maxf(weit * 0.5 * (1.0 - innen), 0.004)))
	var pu := func(v: Vector2, z: float) -> void: st.set_uv(v * 2.2 + Vector2(0.5, 0.5)); st.add_vertex(Vector3(v.x, v.y, z + woelb * (1.0 - (v - c).length_squared() / r2)))
	var links := Geometry2D.is_polygon_clockwise(um)
	for s: float in [1.0, -1.0]:
		var um_dreh := (s > 0.0) == links
		for t in range(0, idx.size(), 3):
			for k: int in ([0, 1, 2] if um_dreh else [0, 2, 1]): pu.call(inn[idx[t + k]], s * d * 0.5)
		for i in um.size():
			var j := (i + 1) % um.size(); var ecken := [[um[i], s * rand], [um[j], s * rand], [inn[j], s * d * 0.5], [um[i], s * rand], [inn[j], s * d * 0.5], [inn[i], s * d * 0.5]]
			if not um_dreh: ecken.reverse()
			for q: Array in ecken: pu.call(q[0], q[1])
	if rand > 0.0:
		for i in um.size():
			var j := (i + 1) % um.size(); var ecken := [[um[i], rand], [um[i], -rand], [um[j], -rand], [um[i], rand], [um[j], -rand], [um[j], rand]]
			if links: ecken.reverse()
			for q: Array in ecken: pu.call(q[0], q[1])
	st.generate_normals(); return _teil(n, st.commit(), _beid(m), p, dreh)
## Selbst gebaute Formen zeigen beide Seiten, damit kein Innenrand fehlt
static func _beid(m: Material) -> Material: return m
## Drehkoerper um Y aus [Radius, Hoehe]. form(winkel, r, y) -> Vector3 verbiegt ihn, Winkel 0 zeigt nach vorn (+Z)
static func drehteil(n: Node3D, profil: Array, m: Material, p := Vector3.ZERO, form := Callable(), seg := 28, kachel := Vector2(6, 6)) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var z := profil.size()
	for innen in 2:
		for i in z: for k in seg + 1:
			var a := TAU * k / seg; var r: float = profil[i][0]; var y: float = profil[i][1]; var v: Vector3 = form.call(a, r, y) if form.is_valid() else Vector3(sin(a) * r, y, cos(a) * r)
			st.set_smooth_group(innen); st.set_uv(Vector2(kachel.x * k / seg, kachel.y * i / z)); st.add_vertex(v * (1.0 if innen == 0 else 0.985))
	for innen in 2:
		var o := innen * z * (seg + 1)
		for i in z - 1: for k in seg:
			var a := o + i * (seg + 1) + k; var b := a + 1; var c := a + seg + 1; var d := c + 1
			for q: int in ([a, c, b, b, c, d] if innen == 0 else [a, b, c, b, d, c]): st.add_index(q)
	st.generate_normals(); return _teil(n, st.commit(), m, p)

# --- Farben je Stufe ---
static func metall(t: int) -> ShaderMaterial: return stoff([Color(0.42, 0.34, 0.28), Color(0.46, 0.47, 0.48), Color(0.66, 0.69, 0.72), Color(0.52, 0.66, 0.76), Color(0.88, 0.66, 0.36)][t - 1], [0.62, 0.48, 0.34, 0.26, 0.26][t - 1], 0.9)
static func zier(t: int) -> ShaderMaterial: return stoff([Color(0.30, 0.28, 0.26), Color(0.52, 0.40, 0.24), Color(0.68, 0.50, 0.26), Color(0.86, 0.68, 0.34), Color(0.42, 0.74, 0.70)][t - 1], 0.4, 0.85)
static func holz(t: int) -> ShaderMaterial: return stoff([Color(0.60, 0.48, 0.36), Color(0.50, 0.34, 0.22), Color(0.42, 0.26, 0.17), Color(0.30, 0.20, 0.17), Color(0.24, 0.17, 0.16)][t - 1], 0.75, 0.0, "holz")
static func leder(t: int) -> ShaderMaterial: return stoff([Color(0.40, 0.30, 0.22), Color(0.32, 0.21, 0.14), Color(0.24, 0.16, 0.13), Color(0.16, 0.18, 0.22), Color(0.40, 0.14, 0.12)][t - 1], 0.7, 0.0, "leder")

# --- Klingen ---
## [Laenge, Breite, Bauch, Kruemmung, Ruecken gerade?, Parier 0 Stab, 1 geschwungen, 2 Korb, 3 Glocke]
const KLINGEN := {
	"klinge": [[0.74, 0.030, 0.0, 0.0, false, 0], [0.80, 0.026, 0.010, 0.16, true, 1], [0.80, 0.026, 0.016, 0.0, false, 1], [0.88, 0.019, 0.0, 0.0, false, 2], [0.84, 0.034, 0.012, 0.06, true, 3]],
	"kurzklinge": [[0.42, 0.026, 0.0, 0.0, true, 0], [0.48, 0.024, 0.014, 0.0, true, 0], [0.58, 0.018, 0.0, 0.0, false, 1], [0.62, 0.022, 0.010, 0.12, true, 2], [0.60, 0.026, 0.018, 0.20, true, 1]],
	"dolch": [[0.26, 0.022, 0.008, 0.0, true, 0], [0.30, 0.020, 0.0, 0.0, false, 0], [0.33, 0.017, 0.010, 0.07, true, 0], [0.36, 0.013, 0.0, 0.0, false, 1], [0.36, 0.024, 0.006, 0.12, true, 1]],
	"grossklinge": [[1.05, 0.038, 0.0, 0.0, false, 0], [1.08, 0.048, 0.010, 0.0, true, 0], [1.16, 0.036, 0.018, 0.0, false, 1], [1.12, 0.058, 0.020, 0.0, true, 1], [1.22, 0.044, 0.020, 0.0, false, 3]]}
static func klinge(linie: String, t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var q: Array = KLINGEN[linie][t - 1]; var zwei := linie == "grossklinge"; var me := metall(t); var zi := zier(t); if ton.a > 0.0: me = stoff(ton, 0.3, 0.9)
	var fuss := 0.06 if not zwei else 0.10; var unten := (-0.07 if linie == "dolch" else -0.09) if not zwei else -0.30
	stange(n, 0.015, 0.017, fuss - unten, Vector3(0, (fuss + unten) * 0.5, 0), leder(t)); kugel(n, 0.026 if not zwei else 0.034, Vector3(0, unten - 0.01, 0), zi)
	for i in (5 if zwei else 2): reif(n, 0.018, 0.0025, Vector3(0, lerpf(unten + 0.03, fuss - 0.03, i / (4.0 if zwei else 1.0)), 0), zi)
	var L: float = q[0]; var li := PackedVector2Array(); var re := PackedVector2Array(); var st := 12
	for i in st + 1:
		var s := float(i) / st; var w: float = q[1] * (1.0 - 0.18 * s) + q[2] * sin(PI * clampf(s * 1.15 - 0.1, 0.0, 1.0)); var spitz := clampf((1.0 - s) / 0.2, 0.0, 1.0); var x: float = -q[3] * L * s * s
		re.append(Vector2(x + w * (sqrt(spitz) if q[4] else spitz), fuss + 0.015 + L * s)); li.append(Vector2(x - w * (1.0 if q[4] else spitz), fuss + 0.015 + L * s))
	li.reverse(); if not q[4]: li.remove_at(0)
	re.append_array(li); platte(n, re, 0.013 if not zwei else 0.017, me, 0.35)
	if t >= 3 and linie != "dolch": klotz(n, Vector3(0.008, L * 0.5, 0.017 if not zwei else 0.021), Vector3(-q[3] * L * 0.06, fuss + 0.02 + L * 0.27, 0), zi)
	var br: float = {"dolch": 0.05, "kurzklinge": 0.065, "klinge": 0.10, "grossklinge": 0.15}[linie]
	match int(q[5]):
		0: klotz(n, Vector3(br * 2.0, 0.022, 0.03), Vector3(0, fuss, 0), zi)
		1:
			for s: float in [-1.0, 1.0]: stange(n, 0.007, 0.012, br, Vector3(s * br * 0.48, fuss + 0.012, 0), zi, Vector3(0, 0, -s * 68)); kugel(n, 0.012, Vector3(s * br * 0.95, fuss + 0.03, 0), zi)
		2: kugel(n, 0.055, Vector3(0, fuss - 0.005, 0), zi, Vector3(1, 0.35, 1)); reif(n, 0.075, 0.005, Vector3(0.01, (fuss + unten) * 0.5, 0), zi, Vector3(90, 0, 0), Vector3(0.75, 1, 1))
		3: drehteil(n, [[0.012, 0.05], [0.03, 0.04], [0.036, 0.015], [0.055, -0.01], [0.052, -0.016]], zi, Vector3(0, fuss, 0)); klotz(n, Vector3(br * 1.8, 0.018, 0.022), Vector3(0, fuss + 0.02, 0), zi)
	return n

# --- Aexte, Speere, Staebe ---
static func _bogen(r: float, h: float, tief: float, haken := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array([Vector2(0.0, h * 0.28)])
	for i in 9: var a := lerpf(1.0, -1.0, i / 8.0); o.append(Vector2(r - tief * a * a, h * a - (haken if i == 8 else 0.0)))
	o.append(Vector2(0.0, -h * 0.28)); return o
static func axt(gross: bool, t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var me := metall(t); var zi := zier(t); if ton.a > 0.0: me = stoff(ton, 0.32, 0.9)
	var oben := 0.86 if gross else 0.50; var unten := -0.46 if gross else -0.14; stange(n, 0.017, 0.020, oben - unten, Vector3(0, (oben + unten) * 0.5, 0), holz(t)); kugel(n, 0.026, Vector3(0, unten, 0), zi)
	for y: float in [0.0, 0.05, -0.05]: reif(n, 0.021, 0.003, Vector3(0, y, 0), leder(t))
	var kopf := oben - 0.10; var f := 1.35 if gross else 1.0; klotz(n, Vector3(0.05, 0.10 * f, 0.045), Vector3(0, kopf, 0), zi)
	var r: float = [0.13, 0.15, 0.16, 0.19, 0.20][t - 1] * f; var h: float = [0.075, 0.09, 0.11, 0.12, 0.15][t - 1] * f; var um := _bogen(r, h, 0.03 * f, [0.0, 0.0, 0.05, 0.0, 0.02][t - 1] * f)
	platte(n, um, 0.030, me, 0.25, Vector3(0.015, kopf, 0))
	if (gross and t in [4, 5]) or (not gross and t == 5): platte(n, um, 0.030, me, 0.25, Vector3(-0.015, kopf, 0), Vector3(0, 180, 0))
	elif t >= 2: platte(n, PackedVector2Array([Vector2(0, 0.03 * f), Vector2(0.10 * f, 0.0), Vector2(0, -0.03 * f)]), 0.03, me, 0.3, Vector3(-0.015, kopf, 0), Vector3(0, 180, 0))
	else: klotz(n, Vector3(0.05, 0.06, 0.05), Vector3(-0.04, kopf, 0), me)
	if gross: stange(n, 0.0, 0.018, 0.14, Vector3(0, oben + 0.05, 0), me, Vector3.ZERO, 4)
	return n
static func speer(kurz_: bool, t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var me := metall(t); var zi := zier(t); if ton.a > 0.0: me = stoff(ton, 0.3, 0.9)
	var L := 1.15 if kurz_ else 1.62; var o := L * 0.5 + (0.05 if kurz_ else 0.12); stange(n, 0.013, 0.015, L, Vector3(0, o - L * 0.5, 0), holz(t)); stange(n, 0.022, 0.015, 0.08, Vector3(0, o, 0), zi)
	for y: float in [-0.06, 0.0, 0.06]: reif(n, 0.017, 0.003, Vector3(0, y, 0), leder(t))
	var bl: float = [0.17, 0.22, 0.20, 0.24, 0.27][t - 1]
	if not kurz_ and t == 4:   # Dreizack
		klotz(n, Vector3(0.20, 0.024, 0.026), Vector3(0, o + 0.05, 0), me)
		for x: float in [-0.09, 0.0, 0.09]: platte(n, PackedVector2Array([Vector2(0.012, 0), Vector2(0.012, 0.15), Vector2(0.026, 0.15), Vector2(0, 0.24), Vector2(-0.026, 0.15), Vector2(-0.012, 0.15), Vector2(-0.012, 0)]), 0.016, me, 0.3, Vector3(x, o + 0.05 + (0.04 if x == 0.0 else 0.0), 0))
		return n
	platte(n, PackedVector2Array([Vector2(0.010, 0), Vector2(0.034, bl * 0.34), Vector2(0, bl), Vector2(-0.034, bl * 0.34), Vector2(-0.010, 0)]), 0.018, me, 0.3, Vector3(0, o + 0.03, 0))
	var hak := 0 if kurz_ and t < 3 else (1 if t in [1, 2, 4] else 2)
	for i in hak: for s: float in [-1.0, 1.0]: platte(n, PackedVector2Array([Vector2(0, 0.02), Vector2(0.055, -0.055), Vector2(0.004, -0.012)]), 0.014, me, 0.3, Vector3(0, o + 0.05 - i * 0.075, 0), Vector3(0, 0 if s > 0 else 180, 0))
	if not kurz_: for i in 6: reif(n, 0.02, 0.005, Vector3(0, -o * 0.62 + i * 0.012, 0), stoff(Color(0.72, 0.62, 0.44), 0.9))
	return n
## art: "glut", "kerze", "salz" bestimmt das Licht an der Spitze
static func stab(kurz_: bool, t: int, art: String, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var ho := holz(t); var zi := zier(t); var L := 0.52 if kurz_ else 1.55; var u := -0.12 if kurz_ else -0.78; var o := u + L; var f: Color = ton if ton.a > 0.0 else {"glut": Color(1.0, 0.48, 0.18), "kerze": Color(1.0, 0.82, 0.5), "salz": Color(0.45, 0.72, 1.0)}.get(art, Color(0.5, 0.9, 0.85))
	stange(n, 0.015 if kurz_ else 0.018, 0.012 if kurz_ else 0.022, L, Vector3(0, (o + u) * 0.5, 0), ho if t != 4 else stoff(Color(0.84, 0.78, 0.66), 0.55, 0.0, "leder")); for y: float in [-0.05, 0.05]: reif(n, 0.021, 0.004, Vector3(0, y, 0), leder(t))
	var g := 0.7 if kurz_ else 1.0
	if art == "kerze" and t < 5: stange(n, 0.055 * g, 0.02, 0.035, Vector3(0, o, 0), zi); stange(n, 0.026 * g, 0.03 * g, 0.12 * g, Vector3(0, o + 0.07 * g, 0), stoff(Color(0.90, 0.85, 0.70), 0.7))
	var y := o + (0.16 * g if art == "kerze" and t < 5 else 0.09 * g)
	match t:
		1: pass
		2: for s: float in [-1.0, 1.0]: stange(n, 0.004, 0.013 * g, 0.17 * g, Vector3(s * 0.045 * g, o + 0.06 * g, 0), ho, Vector3(0, 0, -s * 22))
		3: reif(n, 0.085 * g, 0.008 * g, Vector3(0, y, 0), zi, Vector3(90, 0, 0)); stange(n, 0.026 * g, 0.018, 0.06, Vector3(0, o - 0.01, 0), zi)
		4: for k in 4: stange(n, 0.003, 0.012 * g, 0.20 * g, Vector3(0.055 * g, o + 0.08 * g, 0).rotated(Vector3.UP, TAU * k / 4.0), stoff(Color(0.90, 0.84, 0.70), 0.5), Vector3(0, rad_to_deg(TAU * k / 4.0), 12))
		5:
			for k in 5: stange(n, 0.006 * g, 0.006 * g, 0.18 * g, Vector3(0.062 * g, y, 0).rotated(Vector3.UP, TAU * k / 5.0), zi)
			for d: float in [-0.09, 0.09]: stange(n, (0.045 if d > 0 else 0.075) * g, (0.075 if d > 0 else 0.03) * g, 0.03, Vector3(0, y + d * g, 0), zi)
	var k := Fx.orb(f, (0.034 if art == "kerze" and t < 5 else 0.05) * g); k.position.y = y; n.add_child(k); if art == "salz": k.scale = Vector3(0.8, 1.6, 0.8)
	return n

# --- Nebenhand ---
static func schild(t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var zi := metall(t) if t < 5 else zier(4); var um := PackedVector2Array(); var ho := holz(t); if ton.a > 0.0: ho = stoff(ton, 0.7, 0.0, "holz")
	match t:   # Umriss in XY, gewoelbt nach vorn (+Z)
		1, 2: for i in 20: um.append(Vector2.from_angle(TAU * i / 20) * (0.27 if t == 1 else 0.31))
		3: um = PackedVector2Array([Vector2(-0.24, 0.36), Vector2(0.24, 0.36), Vector2(0.27, 0.0), Vector2(0.22, -0.36), Vector2(-0.22, -0.36), Vector2(-0.27, 0.0)])
		4: for i in 21: var a := lerpf(-0.42, PI + 0.42, i / 20.0); um.append(Vector2(cos(a) * 0.33, sin(a) * 0.33 + 0.02) * (1.0 + 0.035 * cos(i * PI)))
		5: for q: Vector2 in [Vector2(-0.27, 0.34), Vector2(-0.12, 0.42), Vector2(0.12, 0.42), Vector2(0.27, 0.34), Vector2(0.28, 0.0), Vector2(0.20, -0.30), Vector2(0.0, -0.52), Vector2(-0.20, -0.30), Vector2(-0.28, 0.0)]: um.append(q)
	if t == 4: um.append(Vector2(0, -0.36)); ho = stoff(Color(0.78, 0.70, 0.62) if ton.a == 0.0 else ton, 0.35, 0.15)
	platte(n, um, 0.03, ho if t < 5 else stoff(Color(0.20, 0.34, 0.38), 0.45, 0.3), 0.9, Vector3.ZERO, Vector3.ZERO, 0.07, 0.012)
	for i in um.size(): var a := um[i]; var b := um[(i + 1) % um.size()]; stange(n, 0.012, 0.012, a.distance_to(b) * 1.04, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.004), zi, Vector3(0, 0, rad_to_deg((b - a).angle()) - 90), 6)
	if t == 4: for i in 7: var a := lerpf(0.15, PI - 0.15, i / 6.0); var e := Vector2(cos(a), sin(a)) * 0.30; stange(n, 0.012, 0.005, e.distance_to(Vector2(0, -0.30)), Vector3(e.x * 0.5, (e.y - 0.30) * 0.5, 0.075), stoff(Color(0.90, 0.84, 0.76), 0.35, 0.1), Vector3(0, 0, rad_to_deg((e - Vector2(0, -0.30)).angle()) - 90), 6)
	if t != 4: kugel(n, 0.075, Vector3(0, 0, 0.07), zi, Vector3(1, 1, 0.6))
	if t in [2, 3]: for y: float in ([0.0] if t == 2 else [-0.2, 0.2]): klotz(n, Vector3(0.52, 0.045, 0.012), Vector3(0, y, 0.075 - absf(y) * 0.12), zi)
	if t == 5: klotz(n, Vector3(0.045, 0.80, 0.014), Vector3(0, -0.04, 0.074), zi); klotz(n, Vector3(0.50, 0.045, 0.014), Vector3(0, 0.12, 0.072), zi)
	return n
static func fokus(t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var f: Color = ton if ton.a > 0.0 else [Color(0.45, 0.85, 0.70), Color(0.95, 0.75, 0.40), Color(0.75, 0.80, 0.90), Color(0.45, 0.65, 1.0), Color(0.40, 0.95, 0.85)][t - 1]; var zi := zier(maxi(t, 2))
	var k := Fx.orb(f, [0.05, 0.035, 0.03, 0.055, 0.05][t - 1]); n.add_child(k); k.position.y = 0.05
	match t:
		2: stange(n, 0.07, 0.07, 0.02, Vector3(0, 0.02, 0), zi, Vector3.ZERO, 20)
		3: stange(n, 0.0, 0.035, 0.12, Vector3(0, -0.07, 0), stoff(Color(0.8, 0.83, 0.88), 0.12, 1.0), Vector3(180, 0, 0)); reif(n, 0.05, 0.005, Vector3(0, 0.05, 0), zi)
		4: stange(n, 0.05, 0.06, 0.03, Vector3(0, -0.02, 0), zi); reif(n, 0.07, 0.005, Vector3(0, 0.05, 0), zi, Vector3(90, 0, 0))
		5: for q: Array in [[0.075, Vector3(90, 0, 0)], [0.09, Vector3(90, 60, 0)], [0.105, Vector3(20, 0, 0)]]: reif(n, q[0], 0.005, Vector3(0, 0.05, 0), zi, q[1])
	return n
static func laterne(t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Lot.new(); var zi := metall(clampi(t, 1, 3)) if t < 5 else zier(4); var f: Color = ton if ton.a > 0.0 else [Color(1.0, 0.66, 0.30), Color(1.0, 0.72, 0.36), Color(1.0, 0.86, 0.55), Color(0.45, 0.95, 0.85), Color(1.0, 0.92, 0.70)][t - 1]; var r: float = [0.05, 0.055, 0.055, 0.06, 0.07][t - 1]
	reif(n, 0.045, 0.004, Vector3(0, -0.04, 0), zi, Vector3(90, 0, 0)); stange(n, 0.012, r * 1.25, 0.05, Vector3(0, -0.10, 0), zi, Vector3.ZERO, 6 if t < 5 else 12); stange(n, r * 1.15, r * 1.2, 0.025, Vector3(0, -0.285, 0), zi, Vector3.ZERO, 6 if t < 5 else 12)
	for k in 6: stange(n, 0.004, 0.004, 0.155, Vector3(r, -0.20, 0).rotated(Vector3.UP, TAU * (k + 0.5) / 6.0), zi, Vector3.ZERO, 5)
	if t == 3: for a: float in [120.0, 180.0, 240.0]: klotz(n, Vector3(0.055, 0.14, 0.004), Vector3(0, -0.20, r).rotated(Vector3.UP, deg_to_rad(a)), zi, Vector3(0, a, 0))
	var k := Fx.orb(f, r * 0.55); k.position.y = -0.20; n.add_child(k); return n
static func netz(t: int, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Lot.new(); var m := stoff(ton if ton.a > 0.0 else [Color(0.62, 0.54, 0.40), Color(0.52, 0.48, 0.40), Color(0.36, 0.42, 0.40), Color(0.30, 0.26, 0.24), Color(0.78, 0.82, 0.86)][t - 1], 0.9 if t < 5 else 0.35, 0.0 if t < 5 else 0.8)
	for i in 5: reif(n, 0.085 - i * 0.006, 0.007, Vector3(sin(i * 2.1) * 0.012, -0.10 - i * 0.012, cos(i * 1.7) * 0.02), m, Vector3(82 + i * 5, i * 24, 0), Vector3(1, 1, 1.35))
	for k in 7: var a := TAU * k / 7.0; stange(n, 0.004, 0.004, 0.26, Vector3(cos(a) * 0.03, -0.26, sin(a) * 0.05), m, Vector3(sin(a) * 16, 0, cos(a) * -12), 4); kugel(n, 0.013, Vector3(cos(a) * 0.055, -0.385, sin(a) * 0.09), metall(clampi(t, 1, 5)))
	return n
## Haengt immer senkrecht, egal wie die Hand steht
class Lot extends Node3D:
	func _process(_d: float) -> void: if is_inside_tree(): var v := get_parent_node_3d().global_basis.x; global_basis = Basis(Vector3.UP, atan2(v.x, v.z)).scaled(get_parent_node_3d().global_basis.get_scale())

# --- Kopfbedeckungen: Ursprung = Scheitel, w = halbe Kopfbreite, l = halbe Kopflaenge ---
static func hut(linie: String, t: int, w: float, l: float, ton := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new(); var f := Vector2(w + 0.012, l + 0.014); var oval := func(a: float, r: float, y: float) -> Vector3: return Vector3(sin(a) * r * f.x, y, cos(a) * r * f.y)
	if linie == "taucherglocke":
		var cu := stoff(Color(0.80, 0.50, 0.30), 0.3, 0.9); var ms := stoff(Color(0.86, 0.68, 0.34), 0.3, 0.9); var r := l + 0.07
		var ku := drehteil(n, [[0.01, r], [0.45 * r, r * 0.9], [0.8 * r, r * 0.6], [r, 0.0], [0.86 * r, -r * 0.5], [0.78 * r, -r * 0.72]], cu, Vector3(0, -l * 1.05, 0)); ku.name = "Kugel"; reif(n, 0.80 * r, 0.014, Vector3(0, -l * 1.05 - r * 0.72, 0), ms)
		for a: float in [0.0, 90.0, -90.0]:
			var d := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(a)); var g := 0.070 if a == 0.0 else 0.042; reif(n, g, 0.011, Vector3(0, -l * 1.0, 0) + d * r * 0.93, ms, Vector3(90, a, 0)); stange(n, g, g, 0.012, Vector3(0, -l * 1.0, 0) + d * r * 0.95, stoff(Color(0.35, 0.85, 0.80), 0.1, 0.0, "", 0.7), Vector3(90, a, 0), 20)
		return n
	if linie == "mutze":
		var c: Color = ton if ton.a > 0.0 else [Color(0.86, 0.66, 0.22), Color(0.16, 0.15, 0.15), Color(0.16, 0.24, 0.36), Color(0.13, 0.17, 0.26), Color(0.12, 0.13, 0.20)][t - 1]; var s := stoff(c, 0.45 if t < 3 else 0.85, 0.0, "leder"); var go := zier(4)
		match t:
			1, 2:   # breite Krempe, hinten lang
				var kr := func(a: float, r: float, y: float) -> Vector3: var h := (1.0 - cos(a)) * 0.5; var x := maxf(r - 1.0, 0.0); return Vector3(sin(a) * r * f.x, y - x * h * 0.10, cos(a) * (r + x * h * 0.55) * f.y)
				drehteil(n, [[0.02, 0.035], [0.45, 0.028], [0.82, -0.005], [1.0, -0.055], [1.02, -0.085], [1.35, -0.098], [1.62, -0.118]], s, Vector3.ZERO, kr)
			3, 4:   # flache Muetze mit Schirm
				drehteil(n, [[0.02, 0.045], [0.8, 0.045], [1.18, 0.030], [1.20, 0.008], [1.02, -0.028], [1.01, -0.075]], s, Vector3.ZERO, func(a: float, r: float, y: float) -> Vector3: return Vector3(sin(a) * r * f.x, y + cos(a) * 0.018 * clampf(r, 0.0, 1.0), cos(a) * r * f.y))
				drehteil(n, [[1.025, -0.045], [1.02, -0.072]], stoff(Color(0.10, 0.09, 0.09), 0.4) if t == 3 else go, Vector3.ZERO, oval)
				drehteil(n, [[1.0, -0.068], [1.42, -0.096]], stoff(Color(0.07, 0.07, 0.08), 0.2), Vector3.ZERO, func(a: float, r: float, y: float) -> Vector3: var x := maxf(cos(a), 0.0); var rr := lerpf(1.0, r, sqrt(x)); return Vector3(sin(a) * rr * f.x, lerpf(-0.068, y, x), cos(a) * rr * f.y))
				kugel(n, 0.018, Vector3(0, -0.022, f.y * 1.08), go, Vector3(1, 1, 0.5))
			5:   # Dreispitz
				var auf := func(a: float, r: float, y: float) -> Vector3: var x := maxf(r - 1.0, 0.0); var s3 := 0.5 + 0.5 * cos(a * 3.0); var rr := 1.0 + x * lerpf(0.35, 1.25, s3); return Vector3(sin(a) * rr * f.x, y + x * lerpf(0.26, 0.05, s3), cos(a) * rr * f.y)
				drehteil(n, [[0.02, 0.045], [0.6, 0.040], [0.95, 0.0], [1.0, -0.060], [1.3, -0.055], [1.6, -0.045]], s, Vector3.ZERO, auf, 36); drehteil(n, [[1.575, -0.044], [1.62, -0.040]], go, Vector3.ZERO, auf, 36); drehteil(n, [[1.015, -0.03], [1.02, -0.055]], go, Vector3.ZERO, oval)
		return n
	var m := metall([1, 2, 4, 4, 5][t - 1]); if ton.a > 0.0: m = stoff(ton, 0.3, 0.9)
	var zi := zier(clampi(t, 2, 5))
	match t:
		1: drehteil(n, [[0.02, 0.040], [0.5, 0.030], [0.86, -0.005], [1.02, -0.065], [1.04, -0.080], [1.38, -0.100], [1.40, -0.106]], m, Vector3.ZERO, oval); drehteil(n, [[1.04, -0.05], [1.05, -0.074]], leder(1), Vector3.ZERO, oval)
		2:
			drehteil(n, [[0.01, 0.075], [0.30, 0.050], [0.66, 0.018], [0.95, -0.045], [1.05, -0.100], [1.06, -0.108]], m, Vector3.ZERO, oval); klotz(n, Vector3(0.022, 0.085, 0.008), Vector3(0, -0.135, f.y * 1.07), m); drehteil(n, [[1.065, -0.088], [1.075, -0.110]], zi, Vector3.ZERO, oval)
		3:
			var ri := func(a: float, r: float, y: float) -> Vector3: var k := r * (1.0 + 0.045 * cos(a * 14.0) * clampf(r, 0.0, 1.0)); return Vector3(sin(a) * k * f.x, y, cos(a) * k * f.y)
			drehteil(n, [[0.02, 0.055], [0.5, 0.042], [0.88, 0.0], [1.06, -0.065], [1.12, -0.105]], stoff(Color(0.80, 0.70, 0.62) if ton.a == 0.0 else ton, 0.3, 0.2), Vector3.ZERO, ri, 56); drehteil(n, [[1.10, -0.095], [1.13, -0.112]], zi, Vector3.ZERO, oval)
		4:
			drehteil(n, [[0.02, 0.045], [0.5, 0.035], [0.88, 0.0], [1.04, -0.060], [1.07, -0.110]], m, Vector3.ZERO, oval)
			for s: float in [-1.0, 1.0]: platte(n, PackedVector2Array([Vector2(-0.030, 0.0), Vector2(0.045, 0.0), Vector2(0.060, -0.055), Vector2(0.040, -0.100), Vector2(0.0, -0.075)]), 0.010, m, 0.5, Vector3(s * f.x * 1.06, -0.095, f.y * 0.18), Vector3(0, -90, 0))   # Wangenklappen
			var fa := PackedVector2Array([Vector2(-f.y * 1.02, -0.055)])   # Muschelkamm von der Stirn bis in den Nacken
			for k in 15: var a := PI - PI * k / 14.0; var rr := 1.0 + (0.10 if k % 2 == 0 else 0.0); fa.append(Vector2(cos(a) * f.y * 1.02 * rr, -0.045 + sin(a) * 0.145 * rr))
			fa.append(Vector2(f.y * 1.02, -0.055)); platte(n, fa, 0.016, zi, 0.5, Vector3.ZERO, Vector3(0, 90, 0))
		5: drehteil(n, [[0.10, 0.085], [0.34, 0.075], [0.62, 0.058], [0.86, 0.010], [1.02, -0.050], [1.10, -0.095], [1.26, -0.130], [1.27, -0.138]], m, Vector3.ZERO, oval); drehteil(n, [[1.065, -0.065], [1.10, -0.080]], zi, Vector3.ZERO, oval); reif(n, 0.022, 0.006, Vector3(0, 0.105, 0), zi, Vector3(90, 0, 0))
	return n
