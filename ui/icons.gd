class_name Icons
## Eigene Zeichen je Faehigkeit aus einfachen Strichen. Form = Art der Wirkung, kleines Zeichen = Schule.
const SCHULE := {"feuer": Color(1.0, 0.5, 0.2), "wasser": Color(0.4, 0.7, 1.0), "licht": Color(1.0, 0.88, 0.5), "gift": Color(0.55, 0.9, 0.3), "blut": Color(0.95, 0.28, 0.28), "blitz": Color(0.75, 0.75, 1.0), "frost": Color(0.7, 0.85, 1.0), "fluch": Color(0.75, 0.5, 0.95), "zeit": Color(0.95, 0.85, 0.55), "schatten": Color(0.6, 0.7, 0.85), "falle": Color(0.9, 0.62, 0.32), "ruf": Color(0.96, 0.78, 0.4)}

static func zeichne(ci: CanvasItem, c: Vector2, a: Dictionary, col: Color, gr := 1.0) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE * gr); _form(ci, Vector2.ZERO, a, col)
	for t: String in a.get("tags", []):
		if SCHULE.has(t): _schule(ci, Vector2(17, -17), t); break
	ci.draw_set_transform(Vector2.ZERO)

static func _schule(ci: CanvasItem, c: Vector2, t: String) -> void:
	var f: Color = SCHULE[t]
	ci.draw_circle(c, 8, Color(0.03, 0.055, 0.065))
	match t:
		"feuer": ci.draw_colored_polygon([c + Vector2(0, -7), c + Vector2(5, 2), c + Vector2(0, 6), c + Vector2(-5, 2)], f)
		"wasser", "blut", "gift": ci.draw_circle(c + Vector2(0, 2), 4, f); ci.draw_colored_polygon([c + Vector2(0, -7), c + Vector2(3.6, 0.5), c + Vector2(-3.6, 0.5)], f)
		"licht": ci.draw_circle(c, 3, f); for k in 6: ci.draw_line(c + Vector2.from_angle(k * TAU / 6) * 4.5, c + Vector2.from_angle(k * TAU / 6) * 7.5, f, 1.6)
		"blitz": ci.draw_polyline([c + Vector2(2, -7), c + Vector2(-3, 0), c + Vector2(3, 0), c + Vector2(-2, 7)], f, 2.2)
		"frost": for k in 3: ci.draw_line(c - Vector2.from_angle(k * PI / 3) * 6.5, c + Vector2.from_angle(k * PI / 3) * 6.5, f, 1.8)
		"zeit": ci.draw_arc(c, 6, 0, TAU, 16, f, 1.8); ci.draw_polyline([c + Vector2(0, -4), c, c + Vector2(3, 2)], f, 1.8)
		_: ci.draw_colored_polygon([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)], f)

static func _form(ci: CanvasItem, c: Vector2, a: Dictionary, col: Color) -> void:
	match a.get("name", ""):
		"Hieb": ci.draw_line(c + Vector2(-16, 14), c + Vector2(15, -17), col, 4); ci.draw_line(c + Vector2(-15, 4), c + Vector2(-5, 14), col, 4)
		"Gezeitenschnitt": ci.draw_arc(c + Vector2(0, 8), 20, PI * 1.05, PI * 1.95, 18, col, 5); ci.draw_arc(c + Vector2(0, 14), 20, PI * 1.15, PI * 1.85, 18, Color(col, 0.5), 3)
		"Brandungsstoß", "Rammbock":
			for k in 3: ci.draw_polyline([c + Vector2(-16 + k * 11, -13), c + Vector2(-5 + k * 11, 0), c + Vector2(-16 + k * 11, 13)], Color(col, 0.4 + k * 0.3), 4)
		"Glockenschlag": ci.draw_arc(c + Vector2(0, 2), 13, PI, TAU, 16, col, 4); ci.draw_line(c + Vector2(-18, 11), c + Vector2(18, 11), col, 4); ci.draw_line(c + Vector2(-13, 2), c + Vector2(-16, 11), col, 4); ci.draw_line(c + Vector2(13, 2), c + Vector2(16, 11), col, 4); ci.draw_circle(c + Vector2(0, 17), 4, col)
		"Axthieb": ci.draw_line(c + Vector2(-10, 18), c + Vector2(8, -16), col, 4); ci.draw_arc(c + Vector2(4, -8), 12, -PI * 0.5, PI * 0.35, 10, col, 6)
		"Schildstoß": ci.draw_arc(c, 17, 0, TAU, 24, col, 4); ci.draw_circle(c, 5, col)
		"Zu mir!": ci.draw_arc(c, 19, 0, TAU, 24, Color(col, 0.5), 2); ci.draw_line(c + Vector2(0, -12), c + Vector2(0, 5), col, 5); ci.draw_circle(c + Vector2(0, 13), 3.5, col)
		"Harpune", "Widerhaken":
			ci.draw_line(c + Vector2(-17, 17), c + Vector2(15, -15), col, 4); ci.draw_polyline([c + Vector2(3, -17), c + Vector2(17, -17), c + Vector2(17, -3)], col, 4)
			if a.name == "Widerhaken": ci.draw_polyline([c + Vector2(-7, -7), c + Vector2(7, -7), c + Vector2(7, 7)], Color(col, 0.6), 3)
		"Fangnetz":
			for k in 4: ci.draw_line(c + Vector2(-16 + k * 11, -16), c + Vector2(-16 + k * 11, 16), col, 2); ci.draw_line(c + Vector2(-16, -16 + k * 11), c + Vector2(16, -16 + k * 11), col, 2)
		"Sogfalle": for k in 3: ci.draw_arc(c, 6 + k * 6, k * 2.1, k * 2.1 + PI * 1.3, 16, Color(col, 1.0 - k * 0.22), 3)
		_: _art(ci, c, a, col)

static func _art(ci: CanvasItem, c: Vector2, a: Dictionary, col: Color) -> void:
	var hits: int = a.chain[0].hits.size() if a.has("chain") else 1
	match a.get("kind", ""):
		"melee":
			for k in mini(hits, 3): ci.draw_arc(c + Vector2(-8 + k * 5, 12 - k * 2), 19, PI * 1.12 + k * 0.12, PI * 1.78 + k * 0.12, 14, Color(col, 1.0 - k * 0.25), 4.5 - k)
			if hits == 1: ci.draw_line(c + Vector2(-14, 15), c + Vector2(13, -14), col, 3.5)
		"burst":
			ci.draw_circle(c, 5, col)
			for k in 8: ci.draw_line(c + Vector2.from_angle(k * PI / 4) * 9, c + Vector2.from_angle(k * PI / 4) * (19 if k % 2 == 0 else 14), col, 3.5)
			if hits > 1: ci.draw_arc(c, 19, 0, TAU, 24, Color(col, 0.5), 2)
		"shot":
			var n := mini(int(a.get("n", 1)), 5)
			for k in n:
				var v := Vector2.UP.rotated((k - (n - 1) * 0.5) * 0.34); var f := c + Vector2(0, 16)
				ci.draw_line(f + v * 8, f + v * 31, col, 3); ci.draw_circle(f + v * 32, 3.5 if not a.has("platzt") else 7.0, col)
		"zone": ci.draw_arc(c, 18, 0, TAU, 26, col, 3); ci.draw_arc(c, 11, 0.4, PI * 1.5, 18, Color(col, 0.7), 3); ci.draw_circle(c, 4, col)
		"kette":
			ci.draw_polyline([c + Vector2(-18, -6), c + Vector2(-7, 7), c + Vector2(3, -7), c + Vector2(17, 8)], col, 4)
			for p: Vector2 in [Vector2(-18, -6), Vector2(3, -7), Vector2(17, 8)]: ci.draw_circle(c + p, 4.5, col)
		"linie": ci.draw_line(c + Vector2(-17, 17), c + Vector2(14, -14), Color(col, 0.35), 13); ci.draw_line(c + Vector2(-17, 17), c + Vector2(17, -17), col, 4)
		"blink": ci.draw_dashed_line(c + Vector2(-19, 8), c + Vector2(8, 8), Color(col, 0.7), 3, 5); ci.draw_polyline([c + Vector2(1, -8), c + Vector2(16, 5), c + Vector2(1, 17)], col, 4)
		"buff": for k in 3: ci.draw_polyline([c + Vector2(-13, 14 - k * 11), c + Vector2(0, 3 - k * 11), c + Vector2(13, 14 - k * 11)], Color(col, 0.45 + k * 0.27), 4)
		"heil": ci.draw_line(c + Vector2(0, 15), c + Vector2(0, -4), col, 7); ci.draw_colored_polygon([c + Vector2(0, -19), c + Vector2(6, -9), c + Vector2(0, -4), c + Vector2(-6, -9)], col); ci.draw_arc(c + Vector2(0, -9), 14, PI * 0.95, PI * 2.05, 16, Color(col, 0.5), 2)
		"taunt": ci.draw_polyline([c + Vector2(-14, -14), c + Vector2(14, -14), c + Vector2(13, 4), c + Vector2(0, 18), c + Vector2(-13, 4), c + Vector2(-14, -14)], col, 4); ci.draw_line(c + Vector2(0, -7), c + Vector2(0, 7), col, 4)
		_: ci.draw_arc(c + Vector2(0, -4), 13, -PI * 0.8, PI * 0.55, 18, col, 4); ci.draw_polyline([c + Vector2(-2, 3), c + Vector2(4, 10), c + Vector2(11, 3)], col, 4)
