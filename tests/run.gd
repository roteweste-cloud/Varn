extends "res://tests/pruefer.gd"
func _ready() -> void:
	State.kapitel = "weite"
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
	_eigenschaften()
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
	fertig("REGELN")

## Doppelte Kennungen ueberschreiben sich still, deshalb zaehlt hier jede Quelle einzeln
func _eigenschaften() -> void:
	var je := {}; for k: String in Abilities.BASE: je[k] = 1
	for kl: String in SkillTree.alle(): for p: Dictionary in ([PathsEigen.D[kl].eigen] if PathsEigen.D.has(kl) else SkillTree.quelle(kl).pfade): for q: Array in p.skills:
		if q.size() > 1: ok(not je.has(q[0]), "Kennung %s gibt es doppelt" % q[0]); je[q[0]] = 1
		else: ok(Abilities.BASE.has(q[0]), "Kennung %s fehlt im Grundstock" % q[0])
	ok(Abilities.D.size() == je.size(), "Alle Faehigkeiten uebernommen")
	# Rechenregeln
	var p := {"gepanzert": true, "anfaellig": ["blitz"]}; var w := {"widersteht": ["klinge"], "anfaellig": ["wucht"]}; var s := {"schwarm": true}
	ok(Rules.eigen({}, ["klinge"]) == 1.0, "Ohne Eigenschaft bleibt alles gleich"); ok(Rules.eigen(p, ["klinge"]) == Rules.PANZER and Rules.eigen(p, []) == Rules.PANZER, "Panzer daempft"); ok(Rules.eigen(p, ["klinge"], false, true) == 1.0, "Bruch hebt den Panzer auf")
	for t: String in ["wucht", "fluch"]: ok(Rules.eigen(p, [t, "klinge"]) == 1.0, t + " geht durch Panzer")
	ok(Rules.eigen(p, ["blitz"]) == Rules.ANFAELLIG, "Anfaellig schlaegt Panzer"); ok(Rules.eigen(p, ["gift"], false, false, true) == 1.0, "Zustaende kriechen unter den Panzer")
	ok(Rules.eigen(w, ["klinge"]) == Rules.WIDERSTEHT and Rules.eigen(w, ["klinge"], false, true) == 1.0, "Widerstand, mit Bruch keiner"); ok(Rules.eigen(w, ["wucht"]) == Rules.ANFAELLIG and Rules.eigen(w, ["wucht", "klinge"]) == 1.0, "Anfaellig, beides hebt sich auf")
	ok(Rules.eigen(s, ["klinge"]) == 1.0 and Rules.eigen(s, [], true) == Rules.ANFAELLIG, "Schwarm nur gegen Flaeche"); ok(Rules.flaechig(Abilities.D.glockenschlag) and Rules.flaechig(Abilities.D.gezeitenschnitt) and Rules.flaechig(Abilities.D.sog) and not Rules.flaechig(Abilities.D.hieb) and not Rules.flaechig(Abilities.D.harpune), "Was als Flaeche zaehlt")
	# Jeder Gegner ist entschieden, sparsam und verstaendlich
	for u: String in Abilities.UNITS:
		var d: Dictionary = Abilities.UNITS[u]; if d.team == 0: ok(not d.has("eigen"), u + ": Mitstreiter ohne Eigenschaften"); continue
		ok(d.has("eigen") and d.eigen.size() in [1, 2], u + ": eine oder zwei Eigenschaften"); var alle := []
		for k: String in d.eigen:
			ok(Texts.EIGEN.has(k), "%s: Eigenschaft %s" % [u, k]); if not d.eigen[k] is Array: ok(d.eigen[k] == true and Stil.gibt("symbol/" + Texts.EIGEN[k][0]), u + ": Zeichen " + k); continue
			for t: String in d.eigen[k]: ok(Texts.TAG.has(t) and Stil.gibt("symbol/s_" + t) and not t in alle, "%s: Schule %s" % [u, t]); alle.append(t)
			ok(d.eigen[k].size() in [1, 2], u + ": hoechstens zwei Schulen")
		ok(d.hp > 0 and d.base > 0 and d.poise > 0 and d.xp >= 0 and d.speed > 0.0, u + ": gueltige Werte")
		var tx := Texts.eigen(d.eigen); ok(tx.size() == d.eigen.size() and tx.all(func(q: Array) -> bool: return q[1] != "" and q[2].length() > 20 and not "{" in q[2] and q[2].ends_with(".")), u + ": Texte vollstaendig")
		# Jede Klasse hat mindestens zwei Faehigkeiten, denen der Gegner nicht widersteht
		for kl: String in SkillTree.alle():
			var n := 0; for q: Dictionary in SkillTree.quelle(kl).pfade: for sk: Array in q.skills: var a: Dictionary = Abilities.D[sk[0]]; if a.chain[0].dmg > 0.0 and (Rules.eigen(d.eigen, a.tags, Rules.flaechig(a)) >= 1.0 or (a.has("status") and Actor.DOT.has(a.status[0])) or a.chain[0].poise >= 30): n += 1
			ok(n >= 2, "%s hat gegen %s nur %d Antworten" % [kl, u, n])
