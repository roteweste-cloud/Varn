class_name Schiff
## Schiffsruempfe aus Rechnung: Spanten, Planken und Kiel. bruch = Anteil fehlender Planken, von/bis schneidet ein Stueck heraus.
## Laengsachse +Z = Bug, Kiel liegt bei y = 0.
static func _halb(s: float, b: float) -> float: return b * 0.5 * pow(1.0 - pow(maxf((s - 0.45) / 0.55, 0.0), 2.2), 0.8) * lerpf(0.68, 1.0, smoothstep(0.0, 0.35, s))
static func punkt(s: float, t: float, l: float, b: float, h: float) -> Vector3:
	var oben := h * (1.0 + 0.4 * pow(absf(s - 0.45) / 0.55, 2.0)); var kiel := h * 0.6 * pow(maxf((s - 0.78) / 0.22, 0.0), 2.0)
	return Vector3(_halb(s, b) * pow(absf(t), 0.55) * signf(t), lerpf(kiel, oben, pow(absf(t), 1.9)), (s - 0.5) * l)

static func rumpf(l: float, b: float, h: float, bruch := 0.0, von := 0.0, bis := 1.0, keim := 1) -> ArrayMesh:
	var rng := RandomNumberGenerator.new(); rng.seed = keim; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ns := maxi(int(l * 1.5), 8); var nt := 14
	for j in nt:
		var t0 := lerpf(-1.0, 1.0, float(j) / nt); var t1 := lerpf(-1.0, 1.0, (j + 0.93) / nt); var hoch := absf((t0 + t1) * 0.5); var weg := false
		for i in ns:
			var s0 := float(i) / ns; var s1 := float(i + 1) / ns; if s0 < von or s1 > bis: continue
			# Planken fehlen in laengeren Stuecken und eher oben
			if rng.randf() < 0.45: weg = rng.randf() < bruch * (0.35 + 1.1 * hoch)
			if weg: continue
			_vier(st, punkt(s0, t0, l, b, h), punkt(s1, t0, l, b, h), punkt(s1, t1, l, b, h), punkt(s0, t1, l, b, h))
	# Spanten ragen dort hervor, wo Planken fehlen
	var schritt := maxi(int(ns / maxf(l * 0.8, 1.0)), 1)
	for i in range(0, ns + 1, schritt):
		var s := clampf(float(i) / ns, 0.0, 0.97); if s < von or s > bis: continue
		var kurz_ := 1.0 - (rng.randf() * 0.55 * bruch)
		for seite: float in [-1.0, 1.0]:
			for k in 7: _balken(st, punkt(s, seite * maxf(k / 7.0, 0.02) * kurz_, l, b * 0.96, h), punkt(s, seite * (k + 1) / 7.0 * kurz_, l, b * 0.96, h), 0.13 * sqrt(h))
	for i in ns: if float(i) / ns >= von and float(i + 1) / ns <= bis: _balken(st, punkt(float(i) / ns, 0.0, l, b, h), punkt(minf(float(i + 1) / ns, 0.99), 0.0, l, b, h), 0.2 * sqrt(h))
	st.generate_normals()
	return st.commit()

static func _vier(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: for v: Vector3 in [a, b, c, a, c, d]: st.add_vertex(v)
static func _balken(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var y := (b - a); if y.length() < 0.01: return
	y = y.normalized(); var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized() * r * 0.5; var z := y.cross(x).normalized() * r * 0.5
	var e := [-x - z, x - z, x + z, -x + z]
	for k in 4: var p: Vector3 = e[k]; var q: Vector3 = e[(k + 1) % 4]; _vier(st, a + p, b + p, b + q, a + q)
	_vier(st, b + e[0], b + e[3], b + e[2], b + e[1])
