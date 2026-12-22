extends Node
var _bad := 0
var _n := 0
func ok(c: bool, t: String) -> void:
	_n += 1
	if not c: _bad += 1; print("FEHLER  ", t)

func _ready() -> void:
	var seen := {}
	# Schaden
	ok(Rules.damage(10, 1.0, 0, false, false, false) == 10, "Grundschaden")
	ok(Rules.damage(10, 1.0, 100, false, false, false) == 5, "Ruestung 100 halbiert")
	ok(Rules.damage(20, 1.0, 0, true, false, false) == 27, "Bonus bei gebrochener Haltung")
	ok(Rules.damage(1, 0.01, 500, false, false, false) == 1, "Mindestschaden 1")
	ok(Rules.damage(10, 1.0, -50, false, false, false) == 10, "negative Ruestung zaehlt als 0")
	# Aufloesungsgrenze
	ok(Game.render_scale(Vector2i(1280, 800)) == 1.0, "Deck rechnet in voller Aufloesung"); ok(absf(Game.render_scale(Vector2i(1920, 1080)) - 0.728) < 0.01, "Dock-Aufloesung begrenzt")
	# Haltung
	ok(Rules.poise_hit(30, 10) == [20.0, false], "Haltung sinkt"); ok(Rules.poise_hit(10, 10) == [0.0, true], "Haltung bricht bei genau 0")
	# Trefferbogen
	var f := Vector3(0, 0, 1)
	ok(Rules.in_arc(Vector3.ZERO, f, Vector3(0, 0, 2), 2.3, 90), "vorn trifft"); ok(not Rules.in_arc(Vector3.ZERO, f, Vector3(0, 0, -2), 2.3, 90), "hinten nicht")
	ok(not Rules.in_arc(Vector3.ZERO, f, Vector3(0, 0, 4), 2.3, 90), "zu weit weg"); ok(Rules.in_arc(Vector3.ZERO, f, Vector3(0, 0, -2), 2.3, 360), "Rundumschlag trifft hinten")
	ok(Rules.in_arc(Vector3.ZERO, f, Vector3(0, 0, 2.6), 2.3, 90, 0.36), "Koerperradius zaehlt")
	# Kosten und Abklingzeit
	ok(not Rules.can_use({"cost": 30}, 29, 0), "zu wenig Kraft"); ok(Rules.can_use({"cost": 30}, 30, 0), "genug Kraft"); ok(not Rules.can_use({}, 100, 0.1), "Abklingzeit sperrt")
	# Befehlsschlange
	var q := CommandQueue.new()
	for i in 3: ok(q.add({"kind": "move", "point": Vector3(i, 0, 0)}), "Befehl %d" % i)
	ok(not q.add({"kind": "move"}), "vierter Befehl abgelehnt"); q.undo(); ok(q.items.size() == 2, "Rueckgaengig"); q.done(); ok(q.current().point.x == 1.0, "Reihenfolge")
	var dead := Actor.create("salzling"); dead.state = Actor.S.DEAD
	q.clear(); q.add({"kind": "use", "slot": "attack", "target": dead}); q.add({"kind": "move", "point": Vector3.ONE})
	ok(q.current().kind == "move", "Befehl auf totes Ziel faellt weg")
	var gone := Actor.create("salzling"); q.clear(); q.add({"kind": "use", "slot": "attack", "target": gone}); gone.free()
	ok(q.current().is_empty(), "Befehl auf entferntes Ziel faellt weg"); dead.free()
	# Formation: Plaetze ueberschneiden sich nicht
	for k in 4: for i in 5: for j in i: ok(Rules.formation(k, i).distance_to(Rules.formation(k, j)) > 1.2, "Formation %d Plaetze %d/%d" % [k, i, j])
	# Daten: Verweise, Clips, Zeiten
	var lib := CharacterBuilder.library()
	for u: String in Abilities.UNITS:
		var d: Dictionary = Abilities.UNITS[u]
		ok(CharacterBuilder.LOOKS.has(d.look), u + ": Aussehen"); ok(lib.has_animation(d.idle), u + ": Ruheanimation")
		for s: String in d.slots: ok(Abilities.D.has(d.slots[s]), "%s: Faehigkeit %s" % [u, d.slots[s]])
	for a: String in Abilities.D:
		for s: Dictionary in Abilities.D[a].chain:
			ok(lib.has_animation(s.clip), a + ": Clip " + s.clip)
			ok(s.end <= lib.get_animation(s.clip).length + 0.01, a + ": Ende innerhalb des Clips"); ok(s.hits[-1] < s.end, a + ": Treffer vor Ende")
			if s.has("rec"): ok(lib.has_animation(s.rec), a + ": Ausklang")
	# Jedes Material der Modelle findet eine Farbtextur
	for dir: String in ["props", "village", "chars", "monsters"]:
		for fn in ResourceLoader.list_directory("res://art/models/" + dir):
			if not (fn.ends_with(".gltf") or fn.ends_with(".glb")): continue
			var s: Node = (load("res://art/models/%s/%s" % [dir, fn]) as PackedScene).instantiate()
			for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
				for k in mi.mesh.get_surface_count():
					var mn := mi.mesh.surface_get_material(k).resource_name
					if not seen.has(mn): seen[mn] = true; ok(Materials.make(mn).get_shader_parameter("albedo_tex") != null, "Material ohne Textur: " + mn)
			s.free()
	print("TESTS %d, Fehler %d" % [_n, _bad]); get_tree().quit(1 if _bad else 0)
