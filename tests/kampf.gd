extends "res://tests/pruefer.gd"
## Setzt jede einzelne Faehigkeit in einer leeren Arena ein und prueft ihre Wirkung. Danach jeder besondere Knoten im Gefecht.
var held: Actor
func _ready() -> void:
	State.kapitel = "weite"
	Save.probe_ordner(); var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b)
	var teil := 0; var a := OS.get_cmdline_user_args(); if a.size() > 0: teil = int(a[0])
	var kl: Array = PathsHero.D.keys() + PathsParty.D.keys()
	# Teile 0 bis 6: Klassen, 7 bis 13: deren Umwandlungen, 14: Dinge und Gegner. tools/tests.sh verteilt sie
	assert(kl.size() == 7)
	if teil < 7: await _klasse(kl[teil])
	elif teil < 14: await _ausbau(kl[teil - 7])
	else: await _dinge(); await _gegner()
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

## Jede Umwandlung einmal im Gefecht, zusammen mit allen normalen Knoten der Faehigkeit
func _ausbau(kl: String) -> void:
	var t := SkillTree.fuer(kl); var h := _figur(kl); var alle: Array = h.start_slots().values(); for id: String in t.nodes: if t.nodes[id].skill != "": alle.append(t.nodes[id].skill)
	for s: String in alle:
		var slot: String = {"grund": "attack", "kern": "core", "fertig": "skill1", "ult": "ult"}[Abilities.typ(Abilities.D[s])]; h.belegung = {slot: s}
		for u: Dictionary in Ausbau.ebene(s, 3):
			h.ausbau = {s: Ausbau.knoten(s).keys().filter(func(x: String) -> bool: return not x.begins_with("um_")) + [u.id]}; h.geaendert(); var q := await _arena(h); var f: Actor = q[0]; var es: Array = q[1]; var a := held.ability(slot); var m := "%s, %s: " % [s, u.name]; held.hp *= 0.5
			for i in 3: es[i].position.z = 1.9; es[i].wish = Vector3.ZERO
			if a.has("combo"): for e: Actor in es: e.setze(a.combo, 5.0, held)
			if u.um == "richten": for e: Actor in es: e.hp = e.max_hp * 0.3
			if u.um == "frei": es[1].hp = 1.0; es[1].poise = 9999.0
			if u.um != "frei": for e: Actor in es: e.max_hp *= 60.0; e.hp *= 60.0   # sonst faellt alles beim ersten Schlag
			if u.um == "sog": for e: Actor in es: e.d = e.d.duplicate(); e.d["boss"] = false   # Bosse lassen sich kaum ziehen
			if u.um == "sog": var rand := minf(2.6, float(a.radius) - 0.1) if a.kind == "zone" else 2.6; es[0].position.x = -rand; es[2].position.x = rand
			await get_tree().physics_frame; var hp0 := 0.0; for e: Actor in es: hp0 += e.hp
			var fs := f.absorb; var fh := f.hp; var weit: float = es[0].global_position.distance_to(es[2].global_position); var hs := held.hp; var kr := held.power
			ok(held.use(slot, es[1] if not a.kind in Ausbau.STILL else null, es[1].global_position if a.kind == "zone" else Vector3.INF), m + "laesst sich einsetzen")
			var gesehen := {}; var nah := weit; var zahl := {}; var cd0 := held.cd_left(slot); var tote := false
			for i in 900:
				await get_tree().physics_frame
				for n in get_children():
					if n is Projectile: zahl[n.get_instance_id()] = 1; if n._zurueck: gesehen["heim"] = 1
					if n is Zone:
						zahl[n.get_instance_id()] = 1; if n.a.has("folgt"): gesehen["folgt"] = 1
						if n.a.get("proc", false): gesehen["feld"] = 1
					if n is ChainBolt: zahl[n.get_instance_id()] = 1; if n._zurueck: gesehen["heim"] = 1
				if not held._spaeter.is_empty(): gesehen["spaeter"] = 1
				if f.absorb > fs: gesehen["segen"] = 1
				if held.absorb > 0.0: gesehen["schild"] = 1
				for e: Variant in es:
					if is_instance_valid(e) and e.hat("netz"): gesehen["netz"] = 1
					if not is_instance_valid(e) or e.is_dead(): tote = true
				if is_instance_valid(es[0]) and is_instance_valid(es[2]): nah = minf(nah, es[0].global_position.distance_to(es[2].global_position))
				held.invuln = 1.0; if i > 70 and held.state == Actor.S.FREE and held._spaeter.is_empty() and not get_children().any(func(n: Node) -> bool: return n is Zone or n is Projectile or n is ChainBolt): break
			var hp1 := 0.0; for e: Variant in es: if is_instance_valid(e): hp1 += maxf(e.hp, 0.0)
			if a.chain[0].dmg > 0.0 or a.has("knall"): ok(hp1 < hp0, m + "macht Schaden")
			ok(is_finite(held.hp) and held.state != Actor.S.ACT and held.position.length() < 40.0 and get_child_count() < 120, m + "bleibt stabil (%d Knoten)" % get_child_count())
			match u.um:
				"teilen": ok(zahl.size() >= 2 or a.kind == "linie", m + "teilt sich")
				"feld": ok(gesehen.has("feld"), m + "hinterlaesst ein Feld")
				"kehrt": ok(gesehen.has("heim") or (a.kind == "linie" and gesehen.has("spaeter")), m + "kehrt zurueck")
				"echo", "knall": ok(gesehen.has("spaeter") or (u.um == "knall" and a.kind == "zone"), m + "wirkt nach")
				"sog": ok(nah < weit - 0.25, m + "zieht zusammen (%.2f auf %.2f)" % [weit, nah])
				"starre": ok(gesehen.has("netz"), m + "haelt fest")
				"gruppe": ok(gesehen.has("segen") or f.hp > fh or not f.buffs.is_empty(), m + "wirkt auf die Gruppe")
				"schild": ok(gesehen.has("schild") or gesehen.has("segen"), m + "gibt einen Schild")
				"drei": ok(zahl.size() >= 3, m + "drei Flaechen")
				"folgt": ok(gesehen.has("folgt"), m + "wandert")
				"raub": ok(held.hp > hs or a.has("buff"), m + "raubt Leben")
				"frei" when a.kind in Ausbau.STILL: ok(a.laedt >= 3.0, m + "laedt nach")
				"frei": ok(tote and (held.power >= minf(kr - float(a.cost) * 0.5, 100.0) if a.has("cost") else held.cd_left(slot) < cd0 - 2.0 or cd0 < 2.0), m + "ist wieder bereit (Kraft %d nach %d, Abklingzeit %.1f nach %.1f, tot %s)" % [held.power, kr, held.cd_left(slot), cd0, tote])

## Ein Stueck mit genau diesen Werten anlegen und in die Arena stellen
func _mit(mods: Dictionary, extra := {}, kl := "klingenwacht") -> Array:
	var h := _figur(kl); h.starte_ausruestung(); var it := Items.schlicht("salzring"); it.eigen = mods; if not extra.is_empty(): it.werte = [{"k": "x", "v": 1.0, "min": 1.0, "max": 1.0, "stufe": 1, "art": "suffix", "extra": extra}]
	h.lege_an(Items.rechne(it), "ring1"); return await _arena(h)
func _schlaege(n: int) -> Dictionary:
	var o := {"null": 0, "summe": 0.0, "block": 0}; var e: Actor = held.foes()[0]; var f := func(_p: Vector3, _n: int, k: String) -> void: if k == "geblockt": o.block += 1
	Game.damage_shown.connect(f)
	for i in n: held.hp = held.max_hp; held.invuln = 0.0; held.state = Actor.S.FREE; held.take_hit(e, {"kind": "melee", "tags": []}, {"dmg": 1.0, "poise": 0.0}); o.summe += held.max_hp - held.hp; if held.hp == held.max_hp: o["null"] += 1
	Game.damage_shown.disconnect(f); return o
## Was Ausruestung im Gefecht zusaetzlich kann
func _dinge() -> void:
	seed(5); await _mit({"leben": 1}); held.max_hp = 9999.0; var norm := _schlaege(200); ok(norm["null"] == 0 and norm.block == 0, "Ohne Werte trifft jeder Hieb")
	await _mit({"entgehen": 30}); held.max_hp = 9999.0; var r := _schlaege(200); ok(r["null"] > 35 and r["null"] < 90, "Entgehen: %d von 200" % r["null"])
	await _mit({"block": 40}); held.max_hp = 9999.0; r = _schlaege(200); ok(r.block > 55 and r.block < 105 and r.summe < norm.summe * 0.9, "Blocken: %d von 200, Schaden %d statt %d" % [r.block, r.summe, norm.summe])
	var schnitt := {}
	for g: int in [-1, 0, 1]:
		await _mit({"glueck": g}); var m := 0.0; var lo := INF; var hi := 0.0
		for i in 2000: var w := held.wurf(); m += w / 2000.0; lo = minf(lo, w); hi = maxf(hi, w)
		schnitt[g] = m; ok(lo >= held.d.base_min - 0.001 and hi <= held.d.base_max + 0.001, "Wuerfe in der Spanne"); if g == 0: ok(absf(m - held.d.base) < 0.15, "Mittlerer Wurf %.2f, base %.2f" % [m, held.d.base])
	ok(schnitt[-1] < schnitt[0] - 0.3 and schnitt[1] > schnitt[0] + 0.3, "Glueck und Pech %s" % schnitt)
	await _mit({"kraftfluss": 5, "regen": 5, "abwehr": 50}); held.power = 10.0; held.hp = held.max_hp * 0.5; for i in 60: await get_tree().physics_frame
	ok(held.power > 14.0 and held.power < 16.5, "Kraft fliesst: %.1f" % held.power); ok(held.hp > held.max_hp * 0.54, "Leben waechst nach"); held.setze("kaelte", 4.0, held.foes()[0]); ok(is_equal_approx(held.zust.kaelte.t, 2.0), "Zustaende halten kuerzer")
	# Brandspur: das Ausweichen laesst Feuer liegen, das Gegnern schadet
	var q := await _mit({}, {"bei": [{"bei": "rolle", "lache": {"t": 2.6, "r": 1.4, "tag": "feuer", "status": ["brand", 2.0], "dmg": 0.3}}]}); var e: Actor = q[1][1]; e.position = held.position + Vector3(0.0, 0.0, 0.8); var vor := e.hp; held.dodge(Vector3.BACK); for i in 40: await get_tree().physics_frame
	ok(get_children().any(func(n: Node) -> bool: return n is Zone) and e.hp < vor and e.hat("brand"), "Rolle hinterlaesst Feuer")
	# Letzter Rest Leben, aber nur einmal
	await _mit({}, {"regel": "zaehes_leben"}); held.leide(99999.0, held.foes()[0], "zustand"); ok(not held.is_dead() and held.hp > 1.0, "Toedlicher Treffer laesst einen Rest"); held.leide(99999.0, held.foes()[0], "zustand"); ok(held.is_dead(), "Beim zweiten Mal nicht mehr")
	# Trank fuer alle, staerker, mit Rausch
	q = await _mit({"trank": 100}, {"regel": "trank_gruppe", "bei": [{"bei": "trank", "buff": {"t": 8.0, "mods": {"schaden": 20}}}]}); var f: Actor = q[0]; held.hp = 1.0; var fv := f.hp; var p := Party.new(); State.traenke = 2; ok(p.trinke(held), "Trank"); ok(held.hp > held.max_hp * 0.65 and f.hp > fv + f.max_hp * 0.3 and State.traenke == 1, "Trank wirkt doppelt und auf die Gruppe"); ok(held.mod("schaden") >= 20.0, "Rausch"); p.free()
	# Jedes Einzelstueck und jede Vorlage einmal im Gefecht
	for id: String in Items.EINZEL:
		var it := Items.einzel(id); var h: Hero = null
		for kl: String in PathsHero.D.keys() + PathsParty.D.keys(): if h == null: var y := _figur(kl); if Items.passt(it, y): h = y
		h.starte_ausruestung(); h.lege_an(it, Items.platz_fuer(it, h)); q = await _arena(h); held.max_hp = 9999.0; held.hp = 9999.0; var summe := 0.0; for x: Actor in q[1]: summe += x.hp
		for i in 90:
			held.power = 100.0; for k: String in held.cds: held.cds[k] = 0.0
			var z: Array = held.foes(); if z.is_empty(): break
			held.use(["attack", "core"][i / 20 % 2], z[0], z[0].global_position); if i % 30 == 25: held.invuln = 0.0; held.take_hit(z[0], {"kind": "melee", "tags": []}, {"dmg": 0.2, "poise": 0.0}); held.dodge(Vector3.BACK)
			await get_tree().physics_frame
		var nach := 0.0; for x: Variant in q[1]: if is_instance_valid(x): nach += x.hp
		ok(nach < summe and is_finite(held.hp) and get_child_count() < 200, id + ": Gefecht")

## Eigenschaften der Gegner im Gefecht. proc = ohne kritische Treffer, der Wurf ist fest
func _treffer(e: Actor, tags: Array, art := "melee") -> float:
	e.hp = e.max_hp; e.absorb = 0.0; held.d.wuerfe = [[20.0, 20.0]]; e.take_hit(held, {"kind": art, "arc": 90, "tags": tags, "proc": true}, {"dmg": 1.0, "poise": 0.0}); return e.max_hp - e.hp
func _stelle(u: String, at: Vector3) -> Actor:
	var e := Actor.gegner(u, 6.0); e.add_to_group("team1"); e.position = at; e.alert = true; add_child(e); e.brain = EnemyBrain.new().setup(e); e.add_child(e.brain); return e
func _gegner() -> void:
	var q := await _arena(_figur("klingenwacht")); for x: Actor in q[1]: x.free()
	var worte := []; var f := func(_p: Vector3, _n: int, k: String) -> void: worte.append(k)
	Game.damage_shown.connect(f)
	var b := _stelle("buettel", Vector3(0, 0.1, 3.0)); await get_tree().physics_frame; var kl := _treffer(b, ["klinge"]); var wu := _treffer(b, ["wucht"]); var bl := _treffer(b, ["blitz"]); ok(absf(kl / wu - Rules.PANZER) < 0.08 and absf(bl / wu - Rules.ANFAELLIG) < 0.08, "Panzer: Klinge %d, Wucht %d, Blitz %d" % [kl, wu, bl])
	ok("normal+gepanzert" in worte and "normal+anfällig" in worte and "normal" in worte, "Rueckmeldung %s" % [worte]); b.brich(); var br := _treffer(b, ["klinge"]); ok(absf(br / (wu * Rules.BROKEN_BONUS) - 1.0) < 0.08, "Gebrochen schuetzt der Panzer nicht: %d" % br)
	var s := _stelle("salzling", Vector3(2, 0.1, 3.0)); await get_tree().physics_frame; kl = _treffer(s, ["klinge"]); var no := _treffer(s, ["wurf"]); wu = _treffer(s, ["wucht"]); ok(kl < no * 0.72 and wu > no * 1.25 and "normal+widersteht" in worte, "Salzling: Klinge %d, Wurf %d, Wucht %d" % [kl, no, wu])
	var w := _stelle("wattling", Vector3(-2, 0.1, 3.0)); await get_tree().physics_frame; ok(_treffer(w, [], "zone") > _treffer(w, []) * 1.25, "Schwarm ist gegen Flaeche anfaellig")
	Game.damage_shown.disconnect(f)
	# Gefaehrten sparen sich, was abprallt, und erkennen Stuetzer
	ok(Tactics.wirkt(Abilities.D.gezeitenschnitt, s) < 1.0 and Tactics.wirkt(Abilities.D.glockenschlag, s) > 1.0 and Tactics.wirkt(Abilities.D.zu_mir, s) == 1.0, "Wirkung laesst sich abschaetzen"); ok(Tactics.antworten(s, [held]).all(func(x: Array) -> bool: return x[2] > 1.0) and not Tactics.brecher([held]).is_empty(), "Antworten der Gruppe")
	for x: Actor in [b, s, w]: x.free()
	var e := _stelle("ertrunkener", Vector3(5, 0.1, 5.0)); await get_tree().physics_frame; no = _treffer(e, ["klinge"]); var i := _stelle("irrlicht", Vector3(6, 0.1, 6.0)); var j := _stelle("irrlicht", Vector3(7, 0.1, 5.0)); for k in 40: await get_tree().physics_frame
	var ge := _treffer(e, ["klinge"]); ok(e.buffs.has("stuetze") and absf(ge / no - 0.7) < 0.08, "Stuetzer schuetzt: %d statt %d" % [ge, no]); ok(not i.buffs.has("stuetze"), "Stuetzer stuetzen einander nicht"); ok(Tactics.gilt("ziel_stuetzer", held, i, null) and not Tactics.gilt("ziel_panzer", held, i, null), "Regeln der Gefaehrten")
	for x: Actor in [i, j]: x.leide(99999.0, held, "zustand")
	for k in 60: await get_tree().physics_frame
	ok(not e.buffs.has("stuetze") and absf(_treffer(e, ["klinge"]) - no) < 1.5, "Faellt der Stuetzer, endet die Wirkung")
