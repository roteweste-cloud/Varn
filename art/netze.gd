class_name Netze
## Kleine Formen aus Rechnung fuer Bewuchs und Bauten: Felsen, Muscheln, Rippen, Halme, Korallen, Kristalle. Jede Form entsteht einmal.
static var _da := {}
static func mesh(n: String) -> Mesh:
	if not _da.has(n): _da[n] = _baue(n)
	return _da[n]
static func _z(keim: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = keim; return r
static func _baue(n: String) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var z := _z(hash(n))
	match n.trim_suffix("2").trim_suffix("3"):
		"fels", "kiesel": st.set_smooth_group(-1); klumpen(st, Vector3(0, 0.25, 0), Vector3(0.62, 0.5, 0.55), 9 if n != "kiesel" else 6, 6 if n != "kiesel" else 4, 0.34, z)
		"knolle": for i in 4: klumpen(st, Vector3(z.randf_range(-0.3, 0.3), 0.18, z.randf_range(-0.3, 0.3)), Vector3.ONE * z.randf_range(0.22, 0.4), 10, 6, 0.10, z)
		"busch": st.set_smooth_group(-1); for i in 7: klumpen(st, Vector3(z.randf_range(-0.4, 0.4), z.randf_range(0.25, 0.6), z.randf_range(-0.4, 0.4)), Vector3.ONE * z.randf_range(0.25, 0.4), 7, 5, 0.45, z)
		"muschel": faecher(st, 0.55, 11, 0.24)
		"rippe": rohr(st, _bogen(z), [0.17, 0.16, 0.14, 0.11, 0.08, 0.03], 7)
		"halm":
			for i in 9:
				var a := z.randf() * TAU; var p := Vector3(cos(a), 0, sin(a)) * z.randf_range(0.02, 0.26); var h := z.randf_range(0.5, 1.0); var q := p + Vector3(cos(a) * 0.32 * h, h, sin(a) * 0.32 * h); var s := Vector3(-sin(a), 0, cos(a)) * 0.026; var m := p.lerp(q, 0.55) + Vector3.UP * 0.12
				for f: Array in [[p - s, m - s * 0.8, p + s], [p + s, m - s * 0.8, m + s * 0.8], [m - s * 0.8, q, m + s * 0.8]]:
					for k: int in [0, 1, 2]: st.add_vertex(f[k])
					for k: int in [0, 2, 1]: st.add_vertex(f[k])
		"koralle": for i in 6: _ast(st, Vector3.ZERO, Vector3(z.randf_range(-0.5, 0.5), 1.0, z.randf_range(-0.5, 0.5)).normalized(), z.randf_range(0.4, 0.62), 0.075, 2, z)
		"kristall": st.set_smooth_group(-1); for i in 4: _prisma(st, Vector3(z.randf_range(-0.18, 0.18), -0.1, z.randf_range(-0.18, 0.18)) if i > 0 else Vector3(0, -0.1, 0), Vector3(z.randf_range(-0.45, 0.45), 1, z.randf_range(-0.45, 0.45)).normalized() if i > 0 else Vector3.UP, z.randf_range(0.45, 0.8) if i > 0 else 1.15, 0.13 if i == 0 else 0.08)
		"pfosten": rohr(st, [Vector3(0, -1.6, 0), Vector3(0.01, 0, 0), Vector3(0, 0.8, 0.01)], [0.13, 0.13, 0.12], 8, true)
		"stiel": rohr(st, [Vector3.ZERO, Vector3(0.03, 0.4, 0), Vector3(0.10, 0.75, 0.03)], [0.035, 0.025, 0.02], 5)
		"hut": klumpen(st, Vector3(0.10, 0.80, 0.03), Vector3(0.24, 0.12, 0.24), 12, 6, 0.02, z)
		"glimm": klumpen(st, Vector3(0.10, 0.84, 0.03), Vector3(0.10, 0.13, 0.10), 8, 6, 0.0, z)
	st.generate_normals(); return st.commit()

# --- Bausteine ---
static func klumpen(st: SurfaceTool, m: Vector3, r: Vector3, seg: int, ringe: int, rauh: float, z: RandomNumberGenerator) -> void:
	var p := []; for j in ringe + 1:
		var row := []; var t := PI * j / ringe
		for i in seg: var a := TAU * i / seg; var f := 1.0 + (z.randf_range(-rauh, rauh) if j > 0 and j < ringe else 0.0); row.append(m + Vector3(sin(t) * cos(a) * r.x, cos(t) * r.y, sin(t) * sin(a) * r.z) * f)
		p.append(row)
	for j in ringe: for i in seg:
		var k := (i + 1) % seg; for v: Vector3 in [p[j][i], p[j + 1][k], p[j + 1][i], p[j][i], p[j][k], p[j + 1][k]]: st.add_vertex(v)
static func rohr(st: SurfaceTool, punkte: Array, radien: Array, seg := 8, deckel := false) -> void:
	var ringe := []
	for i in punkte.size():
		var y: Vector3 = (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized(); var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized(); var w := x.cross(y).normalized(); var row := []
		for k in seg: var a := TAU * k / seg; row.append(punkte[i] + (x * cos(a) + w * sin(a)) * float(radien[i]))
		ringe.append(row)
	for i in punkte.size() - 1: for k in seg: var n := (k + 1) % seg; for v: Vector3 in [ringe[i][k], ringe[i + 1][k], ringe[i + 1][n], ringe[i][k], ringe[i + 1][n], ringe[i][n]]: st.add_vertex(v)
	if deckel: for k in seg: for v: Vector3 in [punkte[-1], ringe[-1][(k + 1) % seg], ringe[-1][k]]: st.add_vertex(v)
static func _bogen(_z_: RandomNumberGenerator) -> Array: return range(6).map(func(i: int) -> Vector3: var a := i * 0.36; return Vector3(sin(a) * 1.05 - 0.1, -0.2 + (1.0 - cos(a)) * 0.55 + i * 0.26, 0.0))
static func _ast(st: SurfaceTool, p: Vector3, d: Vector3, l: float, r: float, tief: int, z: RandomNumberGenerator) -> void:
	var q := p + d * l; rohr(st, [p, p.lerp(q, 0.5) + Vector3(z.randf_range(-0.05, 0.05), 0, z.randf_range(-0.05, 0.05)), q], [r, r * 0.8, r * 0.55], 6, true)
	if tief > 0: for i in 2: _ast(st, q, (d + Vector3(z.randf_range(-0.8, 0.8), 0.2, z.randf_range(-0.8, 0.8))).normalized(), l * 0.62, r * 0.6, tief - 1, z)
static func _prisma(st: SurfaceTool, p: Vector3, d: Vector3, h: float, r: float) -> void:
	var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK).normalized(); var w := x.cross(d).normalized()
	for k in 6:
		var a := x * cos(k * TAU / 6) + w * sin(k * TAU / 6); var b := x * cos((k + 1) * TAU / 6) + w * sin((k + 1) * TAU / 6); var p0 := p + a * r; var p1 := p + b * r; var q0 := p + d * h * 0.76 + a * r * 1.1; var q1 := p + d * h * 0.76 + b * r * 1.1; var s := p + d * h
		for v: Vector3 in [p0, q0, p1, p1, q0, q1, q0, s, q1]: st.add_vertex(v)
## Gerippter Faecher, auf der Kante stehend
static func faecher(st: SurfaceTool, r: float, n: int, bauch: float) -> void:
	var pk := func(i: int, j: int) -> Vector3:
		var a := lerpf(0.12, PI - 0.12, float(i) / (n * 2)); var t := j / 4.0; var rr := r * t * (1.0 + (0.05 if i % 2 else -0.03) * t); return Vector3(cos(a) * rr, sin(a) * rr, sin(PI * t * 0.85) * bauch * (1.0 if i % 2 else 0.86))
	for i in n * 2: for j in 4:
		var a: Vector3 = pk.call(i, j); var b: Vector3 = pk.call(i + 1, j); var c: Vector3 = pk.call(i + 1, j + 1); var d: Vector3 = pk.call(i, j + 1)
		for v: Vector3 in [a, c, b, a, d, c, a, b, c, a, c, d]: st.add_vertex(v)
## Kuppel mit Rippen: Haus aus einer Schale. offen = Winkel der Tuer
static func kuppel(r: float, h: float, rippen := 9, tief := 0.07, spitz := 1.0, seg := 54) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ringe := 14
	var pk := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % seg) / seg; var t := PI * 0.5 * j / ringe; var f := 1.0 + tief * (absf(cos(a * rippen * 0.5)) * 2.0 - 1.0) * cos(t) + 0.025 * sin(t * 26.0); return Vector3(cos(a) * cos(t) * r * f, pow(sin(t), spitz) * h, sin(a) * cos(t) * r * f * 0.92)
	for j in ringe: for i in seg: for q: Array in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: st.add_vertex(pk.call(q[0], q[1]))
	st.index(); st.generate_normals(); return st.commit()
## Drehkoerper aus einem Profil (Radius, Hoehe)
static func dreh(profil: Array, seg := 24) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profil.size() - 1: for i in seg:
		var a := TAU * i / seg; var b := TAU * (i + 1) / seg; var p: Vector2 = profil[j]; var q: Vector2 = profil[j + 1]
		var v := [Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(a) * q.x, q.y, sin(a) * q.x), Vector3(cos(b) * p.x, p.y, sin(b) * p.x), Vector3(cos(b) * q.x, q.y, sin(b) * q.x)]
		for k: int in [0, 1, 2, 2, 1, 3]: st.set_uv(Vector2(float(i) / seg * 4.0, p.y)); st.add_vertex(v[k])
	st.index(); st.generate_normals(); st.generate_tangents(); return st.commit()
## Tuch zwischen vier Ecken, durchhaengend
static func tuch(a: Vector3, b: Vector3, c: Vector3, d: Vector3, hang: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 8
	var pk := func(i: int, j: int) -> Vector3: var u := float(i) / n; var w := float(j) / n; return a.lerp(b, u).lerp(d.lerp(c, u), w) + Vector3.DOWN * hang * (4.0 * u * (1.0 - u)) * (0.4 + 2.4 * w * (1.0 - w))
	for i in n: for j in n: for q: Array in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]: st.set_uv(Vector2(float(q[0]) / n, float(q[1]) / n)); st.add_vertex(pk.call(q[0], q[1]))
	st.index(); st.generate_normals(); return st.commit()
