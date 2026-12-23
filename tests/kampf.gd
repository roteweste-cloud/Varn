extends "res://tests/pruefer.gd"
## Setzt jede einzelne Faehigkeit in einer leeren Arena ein und prueft ihre Wirkung. Danach jeder besondere Knoten im Gefecht.
var held: Actor
func _ready() -> void:
	Save.probe_ordner(); var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b)
	var teil := 0; var a := OS.get_cmdline_user_args(); if a.size() > 0: teil = int(a[0])
	var kl: Array = PathsHero.D.keys() + PathsParty.D.keys()
	for i in kl.size(): if i % 3 == teil: await _klasse(kl[i])
	Save.probe_weg(); fertig("KAMPF %d" % teil)

func _figur(kl: String) -> Hero:
	var u := "held"
	for g: String in Abilities.GEFAEHRTEN: if Abilities.GEFAEHRTEN[g].klasse == kl: u = g
	var h := Hero.neu(u, kl if u == "held" else ""); h.gib_xp(99999); return h

func _arena(h: Hero) -> Array:
	for n in get_children(): if n is Actor or n is Zone or n is Projectile or n is ChainBolt: n.free()
	held = Actor.aus_held(h); held.add_to_group("team0"); add_child(held); held.position = Vector3(0, 0.1, 0); held.power = 100.0
	var f := Actor.aus_held(Hero.neu("iven")); f.add_to_group("team0"); f.position = Vector3(-1.2, 0.1, 0.5); add_child(f); f.hp = f.max_hp * 0.35
	var es := []
	for i in 3: var e := Actor.gegner("schlickfresser", 4.0); e.add_to_group("team1"); e.position = Vector3(-1.4 + i * 1.4, 0.1, 2.2); e.alert = true; add_child(e); es.append(e)
	for i in 3: await get_tree().physics_frame
	return [f, es]

func _klasse(kl: String) -> void:
	var t := SkillTree.fuer(kl); var h := _figur(kl); var alle: Array = h.start_slots().values()
	for id: String in t.nodes: if t.nodes[id].skill != "": alle.append(t.nodes[id].skill)
	for s: String in alle:
		var a: Dictionary = Abilities.D[s]; var slot: String = {"grund": "attack", "kern": "core", "fertig": "skill1", "ult": "ult"}[Abilities.typ(a)]
		h.belegung[slot] = s; h.geaendert(); var q := await _arena(h); var f: Actor = q[0]; var es: Array = q[1]
		if a.has("combo"): for e: Actor in es: e.setze(a.combo, 5.0, held)
		# Gefaehrten setzen sie in der passenden Lage von sich aus ein
		var ki: String = a.get("ki", "immer"); if not a.get("grund", false): ok(ki in ["immer", "nah", "nah_dran", "gruppe", "schutz", "bedroht", "heil", "buff", "kombo", "ohne_status"] and Tactics.lohnt(a, held, es[1], 5.0 if ki == "nah" else 2.2), s + ": lohnt sich fuer Gefaehrten")
		var hp0 := 0.0; for e: Actor in es: hp0 += e.hp
		var fh := f.hp; var halb := held.hp; if a.kind == "heil": held.hp *= 0.9; halb = held.hp
		ok(held.use(slot, es[1] if not a.kind in ["buff", "heil", "taunt"] else null, es[1].global_position if a.kind == "zone" else Vector3.INF), s + ": laesst sich einsetzen")
		var bf := false; var sch := false; var st := false
		for i in 170:
			await get_tree().physics_frame; bf = bf or not held.buffs.is_empty() or not f.buffs.is_empty(); sch = sch or held.absorb > 0.0 or f.absorb > 0.0 or held.guard > 0.0
			if a.has("status"): st = st or es.any(func(e: Actor) -> bool: return e.hat(a.status[0]))
			if held.state == Actor.S.FREE and i > 60 and (a.kind != "zone" or i > 110 + 40 * float(a.get("erst", 0.0))): break
		var hp1 := 0.0; for e: Actor in es: hp1 += e.hp
		if a.chain[0].dmg > 0.0: ok(hp1 < hp0, s + ": macht Schaden")
		if a.has("status"): ok(st, s + ": setzt Zustand " + a.status[0])
		if a.has("buff"): ok(bf, s + ": staerkt")
		if a.has("schild") or a.kind == "taunt": ok(sch, s + ": schuetzt")
		if a.has("heil") and (a.get("wen", "") != "selbst"): ok(f.hp > fh, s + ": heilt Mitstreiter")
		ok(held.state != Actor.S.ACT, s + ": Bewegung endet"); ok(held.position.y < 1.0 and held.position.y > -0.5 and held.position.length() < 30.0, s + ": Figur bleibt im Feld")
	# Alle besonderen Knoten zugleich: nichts darf abstuerzen oder endlos ausloesen
	h.baum = t.nodes.keys(); for id: String in t.nodes: if t.nodes[id].art == "regel": h.baum.erase(id)
	h.geaendert(); h.belegung = h.start_slots().duplicate(); for i in 3: h.belegung["skill%d" % (i + 1)] = alle.filter(func(x: String) -> bool: return Abilities.typ(Abilities.D[x]) == "fertig")[i]
	var r := await _arena(h); held.hp = held.max_hp
	for i in 260:
		await get_tree().physics_frame; held.power = 100.0; for k: String in held.cds: held.cds[k] = 0.0
		var z: Array = held.foes(); if z.is_empty(): break
		held.use(["attack", "core", "skill1", "skill2", "skill3"][i / 9 % 5], z[0], z[0].global_position); if i % 40 == 20: held.take_hit(z[0], {"kind": "melee", "tags": []}, {"dmg": 0.1, "poise": 0.0}); held.dodge(Vector3.BACK)
	ok(held.hp > 0.0 and is_finite(held.hp) and get_child_count() < 400, kl + ": voller Baum im Gefecht stabil"); ok(r[1].size() == 3, "Arena")
	# Jeder Wesenszug veraendert etwas
	for id: String in t.nodes: if t.nodes[id].art == "regel": h.vergiss_alles(); var v := str(h.mods()) + str(h.extra()); h.baum.append(id); h.geaendert(); ok(str(h.mods()) + str(h.extra()) != v, kl + ": Wesenszug " + t.nodes[id].name)
