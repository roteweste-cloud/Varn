extends "res://tests/pruefer.gd"
## Baum, Fortschritt, Beute, Speichern, Gespraeche. Ohne Szene.
func _ready() -> void:
	await get_tree().process_frame; Save.probe_ordner(); prolog(); State.kapitel = "weite"; skripte(); baeume(); held(); ausbau(); beute(); zusatzwerte(); anlegen(); umwandeln(); speichern(); anfang(); stand_3_0(); werte(); gefaehrten(); vergangenheit(); await charakterbau(); gespraeche(); kampagne(); dabei(); tasten(); ausgaenge(); updates(); oberflaeche(); karten_passen(); karte(); Save.probe_weg(); fertig("SYSTEME")

## Die Figur, die in diesem Baum lernt: eine Klasse der Hauptfigur oder ein Gefaehrte mit eigenem Baum
func _figur(k: String) -> Hero: return Hero.neu("held", k) if Abilities.KLASSEN.has(k) else Hero.neu(k)
func baeume() -> void:
	var skills := {}
	for k: String in SkillTree.alle():
		var t := SkillTree.fuer(k); var q := SkillTree.quelle(k); var n: int = q.pfade.size(); ok(n == 6, k + ": sechs Pfade")
		ok(q.syn.size() == n, k + ": je Nachbarpaar eine Synergie"); ok(t.verbunden(t.nodes.keys()), k + ": alle Knoten erreichbar")
		ok(t.nodes.size() >= 600 and t.nodes.size() <= 700, "%s: %d Knoten" % [k, t.nodes.size()])
		for i in n:
			var w := t.weg([SkillTree.MITTE], "a%d_s3" % i).size(); ok(w >= 26 and w <= 30, "%s Pfad %d: Endfaehigkeit kostet %d" % [k, i, w]); ok(t.nodes.values().filter(func(x: Dictionary) -> bool: return x.pfad == i).size() >= 75, "%s Pfad %d: gross genug" % [k, i])
			ok(q.pfade[i].gross.size() >= 6 and q.pfade[i].weit.size() == 3, "%s Pfad %d: grosse Knoten und Aussenwerte" % [k, i])
			for sk: Array in q.pfade[i].skills: if not PathsEigen.D.has(k) or i == n - 1: ok(not skills.has(sk[0]), "Faehigkeit %s nur einmal" % sk[0]); skills[sk[0]] = 1
			ok(t.weg([SkillTree.MITTE], "a%d_s1" % i).size() == 3, k + ": erste Faehigkeit nach 3 Punkten")
		var orte := {}
		for id: String in t.nodes:
			var nd: Dictionary = t.nodes[id]; Texts.knoten(nd); ok(Texts.knotenname(nd) != "", id + ": Name")
			for b: String in t.nodes: if b > id: if t.nodes[b].pos.distance_to(nd.pos) < 30.0: ok(false, "%s: %s und %s ueberlappen" % [k, id, b])
			for m: String in nd.mods: ok(m in SkillTree.ATTR or Texts.MOD.has(m) or (m.begins_with("s_") and Texts.TAG.has(m.substr(2))), "%s %s: Wert %s bekannt" % [k, id, m])
			for x: Dictionary in nd.extra.get("bei", []):
				ok(Texts.BEI.has(x.bei), id + ": Ausloeser " + x.bei); ok(not x.has("tag") or Texts.TAG.has(x.tag), id + ": Schule"); ok(x.keys().any(func(y: String) -> bool: return y in ["status", "kraft", "heil", "schild", "cd", "buff", "welle"]), id + ": Ausloeser ohne Wirkung")
		# Jede Schule, die ein Baum verstaerkt, kommt in seinen Faehigkeiten auch vor.
		var tags := {}
		for p: Dictionary in q.pfade: for s: Array in p.skills: for tg: String in Abilities.D[s[0]].tags: tags[tg] = true
		for s: String in _figur(k).start_slots().values(): for tg: String in Abilities.D[s].tags: tags[tg] = true
		for p: Dictionary in q.pfade: for m: Array in p.klein + p.weit: if str(m[0]).begins_with("s_"): ok(tags.has(str(m[0]).substr(2)), "%s: %s wirkt auf nichts" % [k, m[0]])

	# Alle Baeume haben dieselbe Gestalt, deshalb genuegt einer: keine zwei Linien kreuzen sich
	var g := SkillTree.fuer("klingenwacht"); var li := []
	for a: String in g.nodes: for b: String in g.links[a]: if a < b: li.append([a, b])
	for i in li.size(): for j in range(i + 1, li.size()):
		var x: Array = li[i]; var y: Array = li[j]; if x[0] in y or x[1] in y: continue
		if Geometry2D.segment_intersects_segment(g.nodes[x[0]].pos, g.nodes[x[1]].pos, g.nodes[y[0]].pos, g.nodes[y[1]].pos) != null: ok(false, "Linien kreuzen sich: %s und %s" % [x, y])
	for k: String in SkillTree.alle(): ok(SkillTree.fuer(k).links == g.links, k + ": gleiche Gestalt")
	for m: String in Texts.MOD.keys() + SkillTree.ATTR: ok(TreeView.KAT.has(Stil.kategorie(m)), "Kategorie fuer " + m)

## Nimmt der Reihe nach alles mit, was die Punkte hergeben. Wahr, wenn das letzte Ziel erreicht ist
func _nimm_alle(a: Hero, ziele: Array) -> bool:
	a.vergiss_alles(); var gut := false
	for z: String in ziele: gut = z in a.baum or a.nimm(z)
	return gut

## Der Prolog: genau 15 Punkte, vier Faehigkeiten, kein Ausbau, der aeussere Baum im Nebel, feste Funde
func prolog() -> void:
	ok(State.kapitel == "prolog", "Das Spiel beginnt im Prolog"); State.neuer_anfang()
	for k: String in Abilities.KLASSEN:
		State.neuer_anfang(1, {"klasse": k}); State.aufnehmen("sefka"); var h := State.held(); var s: Hero = State.helden.sefka
		ok(h.punkte_frei() == 0 and h.bekannt().size() == 2 and h.belegung.size() == 2, k + ": beginnt mit zwei Faehigkeiten und ohne Punkte"); ok(s.punkte_frei() == 0 and s.bekannt().size() == 2, "Sefka ebenso")
		State.gib_xp(Hero.schwellen()[1]); ok(h.punkte_frei() == 3 and not h.nimm("a0_s1") and h.gesperrt("a0_s1") == "platz", k + ": ohne Platz keine Faehigkeit"); ok(h.gesperrt("a0_l5") == "platz", "Auch nicht auf dem Weg nach draussen"); ok(h.nimm("a1_2") and h.punkte_frei() == 1, "Passive gehen immer")
		State.oeffne_platz(1); State.oeffne_platz(1); ok(State.plaetze == 1 and h.punkte_frei() == 4 and s.punkte_frei() == 6, "Ein Platz bringt drei Punkte, nur einmal"); ok(h.nimm("a1_s1") and h.belegung.has("skill1") and not h.nimm("a0_s1"), "Eine Faehigkeit, keine zweite")
		State.oeffne_platz(2); State.gib_xp(99999); ok(h.stufe() == 4 and h.punkte_gesamt() == 15 and s.punkte_gesamt() == 15, k + ": 15 Punkte am Ende, sind %d" % h.punkte_gesamt()); ok(h.nimm("a0_s1") and h.belegung.has("skill2") and not h.nimm("a2_s1") and h.bekannt().size() == 4, "Vier Faehigkeiten, keine fuenfte")
		ok(not h.belege("skill3", h.belegung.skill1) and h.belege("skill2", h.belegung.skill1), "Nur offene Plaetze"); ok(not h.baue_aus(h.belegung.attack, "a0") and h.ausbau.is_empty(), "Ausbau bleibt zu"); ok(h.gesperrt("a0_s3") == "nebel" and h.gesperrt("a0_l18") == "nebel", "Aussen liegt Nebel")
		State.aufnehmen("maren"); ok(State.helden.maren.punkte_gesamt() == 15 and State.helden.maren.bekannt().size() == 4 and State.helden.maren.punkte_frei() >= 0, "Maren kommt gleich stark")
		h.vergiss_alles(); ok(h.nimm("a0_s2") == (h.gelernt(h.tree().weg(h.baum, "a0_s2")) <= 2), "Zweite Faehigkeit eines Pfads in Reichweite")
		var d: Dictionary = JSON.parse_string(JSON.stringify(State.to_dict())); var vor := str(h.belegung) + str(h.baum); ok(State.from_dict(d) and State.kapitel == "prolog" and State.plaetze == 2 and str(State.held().belegung) + str(State.held().baum) == vor, k + ": Prolog uebersteht das Laden")
	# Funde: vollstaendig, schwach, tragbar, jedes nur einmal
	var legendaer := 0; State.neuer_anfang(); State.aufnehmen("sefka")
	for id: String in Items.Dinge.FUNDE:
		var it := Items.einzel(id); _ding(it); legendaer += int(int(it.rar) == 3); ok((it.tier <= 3 or not Items.Dinge.FUNDE_PROLOG.has(id)) and Items.spruch(it) != "" and not "–" in Items.spruch(it), id + ": schwach und mit Spruch"); ok(ResourceLoader.exists("res://art/ui/ding/%s.png" % Items.bild(it)) or ResourceLoader.exists("res://art/ui/ding/%s.webp" % Items.bild(it)), id + ": Bild " + Items.bild(it))
		ok(["held", "sefka"].any(func(u: String) -> bool: return Abilities.KLASSEN.keys().any(func(k: String) -> bool: return Items.passt(it, Hero.neu(u, k if u == "held" else "")))), id + ": jemand traegt es")
	ok(legendaer >= 1, "Mindestens ein legendaeres Stueck"); for q: Dictionary in Items.Dinge.JE_WAFFE.values(): for w: String in q: ok(Items.Dinge.FUNDE.has(q[w]) and Items.Dinge.FUNDE[q[w]][2] == w, "Fund je Waffe " + w)
	State.gib_stueck("zoll"); State.gib_stueck("zoll"); ok(State.beutel.size() == 1 and State.beutel[0].einzel == "zoll_klinge", "Fund passt zur Waffe und kommt einmal")
	State.gib_stueck("splitter"); ok(State.anlegen(State.held(), 1), "Splitter anlegen"); State.wandle_stueck("splitter", "siebenklang"); ok(State.held().ausr.relikt.einzel == "siebenklang" and State.held().extra().bei.size() == 1 and State.beutel.size() == 1, "Der Splitter erwacht dort, wo er steckt")
	for f: String in DirAccess.get_files_at("res://story/dialoge"):
		for w: String in ["item ", "wird "]:
			for m: PackedStringArray in [FileAccess.get_file_as_string("res://story/dialoge/" + f).split(w)]: for i in range(1, m.size()): var id := m[i].get_slice(";", 0).get_slice("\n", 0).get_slice(" ", 0); if Items.EINZEL.has(id): ok(false, f + ": altes Einzelstueck " + id)
	for q: String in Quests.D: var l: Dictionary = Quests.D[q].get("lohn", {}); ok(not l.has("punkt") and (not l.has("item") or Items.Dinge.FUNDE.has(l.item)), q + ": Lohn passt zum Prolog")
	for w: String in Items.Dinge.WAREN_PROLOG: ok(Items.Dinge.WAREN[w].size() == 3, w + ": drei Waren")

func held() -> void:
	var h := Hero.neu("held", "klingenwacht"); var t := h.tree()
	ok(h.punkte_frei() == 8, "8 Startpunkte"); ok(h.nimm("a0_s1"), "Weg zur ersten Faehigkeit"); ok(h.punkte_frei() == 5, "3 Punkte verbraucht"); ok(h.belegung.get("skill1", "") == "kielwasser", "neue Faehigkeit wird belegt")
	ok(not h.nimm("a0_s3"), "zu weit ohne Punkte"); ok(h.punkte_frei() == 5, "Fehlversuch kostet nichts")
	ok(not h.vergiss("a0_1"), "Stamm haengt an anderem"); ok(h.vergiss("a0_s1"), "Ende laesst sich vergessen"); ok(not h.belegung.has("skill1"), "vergessene Faehigkeit verlaesst den Platz")
	var r := h.gib_xp(Hero.schwellen()[1] / int(Kapitel.wert("je_stufe")) + 1); ok(r.punkte == 1 and r.stufen == 0, "Punkt schon vor dem Aufstieg")
	h.gib_xp(99999); ok(h.stufe() == 6, "Hoechststufe"); ok(h.attr_frei == 5, "Attributpunkte"); var ges := h.punkte_gesamt(); ok(ges == 43, "43 Punkte aus Stufen, sind %d" % ges); h.bonus_punkte = 2; ok(h.punkte_gesamt() == 45, "45 Punkte im Prolog")
	# Wunsch des Nutzers: ein Endskill ODER eine tiefe Kombination, nie alles
	for k: String in SkillTree.alle():
		var a := _figur(k); a.gib_xp(99999); a.bonus_punkte = 2; var n: int = a.tree().pfade.size(); ok(a.punkte_gesamt() == 45, k + ": 45 Punkte")
		for i in n:
			for z: String in ["s1", "s2", "s3"]:
				a.vergiss_alles(); var id := "a%d_%s" % [i, z]; ok(a.nimm(id), "%s: %s erreichbar" % [k, id]); var sk: String = a.tree().nodes[id].skill; ok(sk in a.bekannt(), sk + ": gelernt")
				var platz: Array = Hero.SLOTS.filter(func(p: String) -> bool: return a.passt(p, sk)); ok(not platz.is_empty() and a.belege(platz[-1], sk) and a.belegung[platz[-1]] == sk, sk + ": laesst sich belegen"); ok(Texts.faehigkeit(a.wirksam(sk), 13.0).size() > 1, sk + ": Text")
			for j in n: if j != i: ok(not _nimm_alle(a, ["a%d_s3" % i, "a%d_s3" % j]), "%s: keine zwei Endfaehigkeiten %d+%d" % [k, i, j])
		for i in n:
			var j := (i + 1) % n; var tief: Array = []; for q: int in [i, j]: for z: String in ["s2", "l7", "r7"]: tief.append("a%d_%s" % [q, z])
			ok(_nimm_alle(a, tief + ["syn%d" % i]) and ("a%d_s2" % i) in a.baum and ("a%d_s2" % j) in a.baum, "%s: tiefe Kombination %d+%d mit Synergie" % [k, i, j]); ok(a.tree().gueltig(a.baum), k + ": Kombination gueltig")
			# Auch auf den sparsamsten Wegen (gerade, ueber den inneren und den mittleren Ring) schliessen sich Synergie und Endfaehigkeit aus
			for w: Array in [["a%d_s3" % i, "a%d_s2" % j, "a%d_l7" % j], ["a%d_l8" % j, "b%d_0" % i, "a%d_s3" % i, "a%d_s2" % j, "a%d_l7" % j], ["a%d_l13" % j, "r%d_0" % i, "a%d_s3" % i, "a%d_l14" % j]]: ok(not _nimm_alle(a, w + ["syn%d" % i]), "%s: Endfaehigkeit und Synergie zugleich %s" % [k, w])
	var s := Hero.neu("held", "glutweber"); s.gib_xp(99999); ok(s.nimm("a0_s2"), "Pfad 1"); ok(not s.nimm("syn0"), "Synergie braucht beide Pfade")
	# Werte kommen an
	var b := Hero.neu("held", "klingenwacht"); var vor := b.wirksam("gezeitenschnitt"); b.gib_xp(99999); b.nimm("a0_l7"); b.nimm("a0_r7"); var nach := b.wirksam("gezeitenschnitt")
	ok(nach.chain[0].dmg > vor.chain[0].dmg, "Klingenbonus wirkt"); ok(nach.cost < vor.cost, "guenstiger"); ok(nach.reach > vor.reach, "weiter"); ok(Abilities.D.gezeitenschnitt.chain[0].dmg == 2.4, "Vorlage bleibt unberuehrt")
	var lp: float = b.blatt().hp; b.ausr["ruestung"] = Items.einzel("taufkleid"); b.geaendert(); ok(b.blatt().hp > lp, "Ruestung erhoeht Leben"); ok(b.extra().bei.any(func(x: Dictionary) -> bool: return x.bei == "getroffen"), "Einzelstueck bringt Ausloeser")
	for id: String in Abilities.D: if Abilities.D[id].tags.size() > 0: ok(Texts.faehigkeit(b.wirksam(id), 13.0).size() > 0, id + ": Text")

## Der kleine Baum jeder Faehigkeit: vollstaendig, jeder Knoten wirkt und ist sichtbar, Regeln, Punkte, Speichern
func ausbau() -> void:
	var alle := {}; var art := {}; var namen := {}
	for k: String in SkillTree.alle(): for p: Dictionary in SkillTree.quelle(k).pfade: for q: Array in p.skills: alle[q[0]] = k
	for k: String in Abilities.KLASSEN: for x: String in Abilities.KLASSEN[k].slots.values(): alle[x] = k
	for u: String in Abilities.GEFAEHRTEN: for x: String in Abilities.UNITS[u].slots.values(): alle[x] = Abilities.GEFAEHRTEN[u].klasse
	for x: String in Ausbau.UM: ok(alle.has(x), x + ": Ausbau ohne Spielfigur")
	var roh := str(Abilities.D); var hoch := [0.0, ""]; var tief := [9.0, ""]
	for x: String in alle:
		var kn := Ausbau.knoten(x); var um := Ausbau.ebene(x, 3); ok(Ausbau.ebene(x, 1).size() == 5 and Ausbau.ebene(x, 2).size() == 4 and um.size() in [2, 3], "%s: 5, 4 und 2 bis 3 Knoten" % x)
		var h := Hero.neu("held", "klingenwacht"); var ohne := h.wirksam(x); var bau := {}
		for id: String in kn:
			var n: Dictionary = kn[id]; var mit := h.wirksam(x, [id]); ok(mit != ohne, "%s: %s aendert nichts" % [x, n.name]); var a := str(Texts.werte(ohne, 13.0)); ok(str(Texts.werte(mit, 13.0)) != a, "%s: %s bleibt in den Zahlen unsichtbar" % [x, n.name])
			var t := Ausbau.text(n, ohne); ok(t.length() > 5 and not "%s" in t and not "%d" in t and not "  " in t, "%s %s: Text „%s“" % [x, id, t]); ok(n.name != "" and Stil.gibt("symbol/" + n.zeichen), "%s %s: Name und Zeichen %s" % [x, id, n.zeichen])
			if n.has("um"):
				art[n.um] = art.get(n.um, 0) + 1; ok(not namen.has(n.name), "Name %s doppelt: %s und %s" % [n.name, x, namen.get(n.name, "")]); namen[n.name] = x
				if ohne.chain[0].dmg > 0.0: var v := Ausbau.einzelziel(mit) / Ausbau.einzelziel(ohne); ok(v <= 1.6 and v >= 0.4, "%s %s: Einzelziel %.2f" % [x, n.name, v]); if v > hoch[0]: hoch = [v, x + " " + n.name]
				if ohne.chain[0].dmg > 0.0: var v := Ausbau.einzelziel(mit) / Ausbau.einzelziel(ohne); if v < tief[0]: tief = [v, x + " " + n.name]
			else: ok(not bau.has(str([n.bau, n.wert])) and not bau.has(n.name), "%s: %s doppelt" % [x, n.name]); bau[str([n.bau, n.wert])] = 1; bau[n.name] = 1
		# Alles zusammen, wie es die Regeln zulassen, bleibt eine brauchbare Faehigkeit
		for u: Dictionary in um: var voll: Array = kn.keys().filter(func(id: String) -> bool: return not id.begins_with("um_")) + [u.id]; ok(Ausbau.gueltig(x, voll) and Ausbau.kosten(x, voll) == 21, x + ": voller Ausbau kostet 21"); var a := h.wirksam(x, voll); ok(a.get("cost", 5.0) >= 5.0 and a.get("cd", 1.0) > 0.5 and is_finite(Ausbau.einzelziel(a)) and Texts.faehigkeit(a, 13.0).size() > 1, x + ": voll ausgebaut"); var z := Ausbau.einzelziel(ohne); ok(z <= 0.0 or Ausbau.einzelziel(a) / z < 3.0, "%s %s voll: %.2f" % [x, u.name, Ausbau.einzelziel(a) / maxf(z, 0.01)])
		ok(not Ausbau.gueltig(x, um.map(func(q: Dictionary) -> String: return q.id).slice(0, 2) + kn.keys().slice(0, 9)), x + ": nur eine Umwandlung")
	ok(str(Abilities.D) == roh, "Vorlagen bleiben unberuehrt"); print("AUSBAU %d Faehigkeiten, %d Umwandlungen %s, Einzelziel %.2f (%s) bis %.2f (%s)" % [alle.size(), namen.size(), art, tief[0], tief[1], hoch[0], hoch[1]])
	# Regeln
	var h := Hero.neu("held", "glutweber"); h.gib_xp(99999); h.bonus_punkte = 2; ok(not h.baue_aus("glutball", "b0") and not h.baue_aus("glutball", "um_teilen") and not h.baue_aus("feuerlanze", "a0") and not h.baue_aus("glutball", "quatsch"), "Ebenen und Unbekanntes gesperrt")
	ok(h.baue_aus("glutball", "a0") and h.punkte_frei() == 43 and not h.baue_aus("glutball", "a0") and not h.baue_aus("glutball", "b0"), "Erster Knoten kostet 2"); ok(h.baue_aus("glutball", "a1") and h.baue_aus("glutball", "b0") and not h.baue_aus("glutball", "um_teilen") and h.baue_aus("glutball", "b1") and h.baue_aus("glutball", "um_teilen") and not h.baue_aus("glutball", "um_feld"), "Schwellen 4 und 8, eine Umwandlung")
	ok(h.punkte_frei() == 34 and h.ausbau_punkte("glutball") == 11 and h.wirksam("glutball").n == 3 + int("n" == Ausbau.knoten("glutball").b1.bau), "Elf Punkte bis zur Umwandlung"); ok(not h.baue_ab("glutball", "a0") and not h.baue_ab("glutball", "b1"), "Schwellen halten"); ok(h.baue_aus("glutball", "a2") and h.baue_ab("glutball", "b1") and h.baue_ab("glutball", "um_teilen") and h.punkte_frei() == 37, "Mit Ersatz geht es")
	var kop := h.kopie(); ok(kop.ausbau_punkte("glutball") == 8 and kop.punkte_frei() == h.punkte_frei(), "Kopie kennt den Ausbau")
	ok(h.nimm("a0_s1") and h.baue_aus("feuerlanze", "a0"), "Gelernte Faehigkeit ausbauen"); var f := h.punkte_frei(); ok(h.vergiss("a0_s1") and h.punkte_frei() == f + 3 and not h.ausbau.has("feuerlanze"), "Vergessen gibt den Ausbau zurueck"); h.baue_alles_ab("glutball"); ok(h.punkte_frei() == 43, "Alles abgebaut"); h.baue_aus("glutball", "a0"); h.vergiss_alles(); ok(h.punkte_frei() == 45, "Alles vergessen")
	# Speichern und Laden
	h.nimm("a0_s1"); for k: String in ["a0", "a1", "b0", "b1", "um_feld"]: ok(h.baue_aus("feuerlanze", k), "Ausbau " + k)
	h.baue_aus("glutball", "a3"); var d: Dictionary = JSON.parse_string(JSON.stringify(h.to_dict())); var g := Hero.from_dict(d); ok(g.ausbau == h.ausbau and g.punkte_frei() == h.punkte_frei() and str(g.wirksam("feuerlanze")) == str(h.wirksam("feuerlanze")), "Ausbau uebersteht das Laden")
	d = JSON.parse_string(JSON.stringify(h.to_dict())); d.erase("ausbau"); ok(Hero.from_dict(d).ausbau.is_empty(), "Alter Stand ohne Ausbau"); d["ausbau"] = {"glutball": ["a0", "a0"], "feuerlanze": ["b0"], "sonnenkern": ["a0"], "gibtsnicht": ["a0"], "flammenstoss": ["a1", "a2"], "hieb": "x"}; g = Hero.from_dict(d); ok(g.ausbau == {"flammenstoss": ["a1", "a2"]}, "Ungueltiger Ausbau gibt Punkte zurueck: %s" % g.ausbau)
	d.xp = 0; d.bonus = 0; d.baum = ["mitte"]; d.ausbau = {"flammenstoss": ["a0", "a1", "a2"], "glutball": ["a0", "a1"]}; g = Hero.from_dict(d); ok(g.ausbau.is_empty() and g.punkte_frei() == 8, "Zu viele Punkte geben alles zurueck")
	# Pruefrechnung mit den 45 Punkten des Prologs
	for k: String in SkillTree.alle():
		var a := _figur(k); a.gib_xp(99999); a.bonus_punkte = 2; var kern: String = a.belegung.core; var grund: String = a.belegung.attack
		ok(a.nimm("a0_s3") and a.punkte_frei() >= 15, k + ": nach der Endfaehigkeit bleiben 15"); ok(a.verteile_ausbau() and not Ausbau.umwandlung(kern, a.ausbau_von(kern)).is_empty() and a.ausbau_punkte(kern) >= 11 and a.punkte_frei() >= 0 and a.punkte_frei() < 3, "%s: Endfaehigkeit und eine gut ausgebaute (%s, frei %d)" % [k, a.ausbau, a.punkte_frei()])
		ok(a.ausbau.values().filter(func(l: Array) -> bool: return l.any(func(x: String) -> bool: return x.begins_with("um_"))).size() == 1, k + ": aber keine zwei Umwandlungen")
		a.vergiss_alles(); for x: String in [kern, grund]: while Ausbau.umwandlung(x, a.ausbau_von(x)).is_empty() and a.baue_aus(x, Ausbau.naechster(x, a.ausbau_von(x), a.punkte_frei())): pass
		ok(a.ausbau_kosten() == 22 and a.nimm("a0_s2") and a.punkte_frei() >= 8 and not a.nimm("a0_s3"), k + ": zwei Umwandlungen und breite Passive, dann keine Endfaehigkeit")
		a.vergiss_alles(); a.belegung = a.start_slots().duplicate(); a.verteile_ausbau(); ok(a.ausbau_kosten() == 42 and a.punkte_frei() == 3, k + ": zwei Faehigkeiten ganz voll kosten fast alles (%d)" % a.ausbau_kosten())
	# Ansicht: laesst sich fuer jede Faehigkeit oeffnen, Vergleich stimmt, falsche werden abgelehnt
	var v := AusbauView.new(); add_child(v); var e := Hero.neu("held", "klingenwacht"); v.oeffne(e, "springflut"); ok(not v.offen, "Ungelernte Faehigkeit oeffnet nicht"); v.oeffne(e, "hieb", true); ok(v.offen and v.fokus != "", "Ansicht offen"); e.gib_xp(99999); v.nimm("a0"); ok(e.ausbau_punkte("hieb") == 2, "Lernen in der Ansicht"); var w := v.vergleich("a0"); ok(str(Texts.werte(w[0], 13.0)) != str(Texts.werte(w[1], 13.0)), "Vergleich eines gelernten Knotens"); v.vergiss("a0"); ok(e.ausbau.is_empty(), "Vergessen in der Ansicht"); v.nimm("a0"); v.alles(); ok(not e.ausbau.is_empty(), "Erst der zweite Druck loescht"); v.alles(); ok(e.ausbau.is_empty(), "Alles vergessen"); v.schliesse()
	# Passt jeder Text? Karte mit drei Umwandlungen: 114 breit, Knotenname: zwei Zeilen zu 135, Beschreibung: zwei Zeilen zu 784
	var fett := Stil.schrift("fett")
	for x: String in alle:
		var drei := Ausbau.ebene(x, 3).size() == 3; var roh_ := Hero.neu("held", "klingenwacht").wirksam(x)
		for n: Dictionary in Ausbau.knoten(x).values():
			if n.has("um"):
				var gr := 19; var w_ := 114.0 if drei else 200.0; for wort: String in str(n.name).split(" "): while gr > 1 and v.breite(wort, gr, fett) > w_: gr -= 1
				ok(gr >= 14 and v.absatzhoehe(n.name, gr, w_, fett) <= 80.0, "%s: Name „%s“ passt nicht auf die Karte (%d)" % [x, n.name, gr])
			else: ok(v.absatzhoehe(n.name, 17, 135.0) <= 2.1 * v.absatzhoehe("A", 17, 135.0), "%s: Name „%s“ zu lang" % [x, n.name])
			ok(v.absatzhoehe(Ausbau.text(n, roh_) + ".", 18, 784.0) <= 2.1 * v.absatzhoehe("A", 18, 784.0), "%s: Beschreibung von „%s“ zu lang" % [x, n.name])
	v.free()

func beute() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7; var z := [0, 0, 0, 0]; var n := 6000; var arten := {}; var bu := 0
	State.neues_spiel("klingenwacht"); var typen := State.waffentypen(); ok(typen.has("klinge") and typen.has("schild") and typen.has("netz"), "Typen der Gruppe")
	for i in n:
		var it := Items.wuerfle(rng, 1 + i % 6, typen); z[int(it.rar)] += 1; arten[it.slot] = arten.get(it.slot, 0) + 1; bu += int(it.werte.any(func(w: Dictionary) -> bool: return w.art == "buerde"))
		if i < 1500: _ding(it); ok(State.mitglieder().any(func(h: Hero) -> bool: return Items.passt(it, h)), "Jemand kann tragen: " + it.name)
	ok(z[0] > z[1] and z[1] > z[2] and z[2] > z[3] and z[3] > 0, "Seltenheiten gestaffelt %s" % [z]); print("BEUTE Verteilung in Prozent: ", z.map(func(q: int) -> float: return snappedf(q * 100.0 / n, 0.1)), ", Bürden ", snappedf(bu * 100.0 / n, 0.1))
	var sum := 0; for s: String in Items.HAEUFIG: sum += int(Items.HAEUFIG[s])
	for s: String in Items.HAEUFIG: ok(absf(arten.get(s, 0) / float(n) - Items.HAEUFIG[s] / float(sum)) < 0.025, "Anteil von %s in der Beute: %d" % [s, arten.get(s, 0)])
	for t in [1, 6]:
		var m := 0.0; for i in 400: m += Items.wuerfle(rng, t, typen).tier / 400.0
		ok(m < 1.6 if t == 1 else m > 4.0, "Stufe der Beute bei Gruppenstufe %d: %.1f" % [t, m])
	for i in 200: ok(not Items.wuerfle(rng, 3, ["dolch"]).slot == "nebenhand", "Ohne Traeger keine Nebenhand")
	# Einzelstuecke
	ok(Items.EINZEL.size() >= 24, "Einzelstuecke: %d" % Items.EINZEL.size()); var je := {}
	for e: String in Items.EINZEL: var it := Items.einzel(e); _ding(it); je[it.slot] = 1; ok(Items.spruch(it) != "" and not "–" in Items.spruch(it), e + ": Spruch"); ok(Abilities.KLASSEN.keys().any(func(k: String) -> bool: return Items.passt(it, Hero.neu("held", k))) or Abilities.GEFAEHRTEN.keys().any(func(u: String) -> bool: return Items.passt(it, Hero.neu(u))), e + ": jemand traegt es")
	for s: String in Items.SLOT_NAME: ok(je.has(s), "Einzelstueck fuer " + s)
	for i in 30: ok(Items.wuerfle(rng, 3, ["klinge"], 9000.0, true, Items.EINZEL.keys()).rar == 2, "vorhandene Einzelstuecke fallen nicht doppelt")

## Ein Gegenstand ist vollstaendig, jeder Wert liegt in seiner Spanne, und die Summe stimmt.
func _ding(it: Dictionary) -> void:
	for f: String in ["name", "slot", "typ", "basis", "haende", "tier", "rar", "wert", "spanne", "ruest", "eigen", "werte", "mods"]: ok(it.has(f), "%s: Feld %s" % [it.name, f])
	ok(Items.SLOT_NAME.has(it.slot) and it.tier >= 1 and it.tier <= 5 and Items.zeilen(it).size() > 0 and Items.artname(it) != "", it.name + ": vollstaendig"); ok(it.slot != "waffe" or (it.spanne.size() == 2 and it.spanne[0] < it.spanne[1] and it.haende > 0), it.name + ": Schadensspanne")
	var b: Dictionary = Items.Dinge.BASIS.get(it.basis, {}); ok(it.has("einzel") or not b.is_empty(), it.name + ": Grundtyp")
	if b.has("spannen"): for i in 2: ok(it.spanne[i] >= b.spannen[i][0] and it.spanne[i] <= b.spannen[i][1], it.name + ": Schaden in der Spanne")
	if b.has("ruest"): ok(it.ruest >= b.ruest[0] and it.ruest <= b.ruest[1], it.name + ": Ruestung in der Spanne")
	var m := {"ruestung": float(it.ruest)}; var k := {}
	for e: String in it.eigen: m[e] = m.get(e, 0.0) + it.eigen[e]
	for w: Dictionary in it.werte:
		ok(w.v >= w.min - 0.001 and w.v <= w.max + 0.001 and w.stufe >= 1 and w.stufe <= 5 and w.art in ["praefix", "suffix", "buerde"], "%s: %s = %s in %s bis %s" % [it.name, w.k, w.v, w.min, w.max]); ok(not k.has(w.k), it.name + ": Wert doppelt: " + w.k); k[w.k] = 1
		if w.art == "buerde": ok(w.v < 0.0 and not w.has("extra"), "%s: Buerde %s ist kein Nachteil" % [it.name, w.k])
		if not w.has("extra"): m[w.k] = m.get(w.k, 0.0) + w.v
	for e: String in m: ok(absf(m[e] - it.mods.get(e, 0.0)) < 0.011, "%s: Summe %s" % [it.name, e])
	for e: String in it.mods: ok(m.has(e) and Texts.mod(e, it.mods[e]) != "", "%s: Wert %s" % [it.name, e])
	ok(ResourceLoader.exists(Stil.O + Stil.ding(it) + ".png") or ResourceLoader.exists(Stil.O + Stil.ding(it) + ".webp"), it.name + ": Bild oder Ersatz " + Stil.ding(it))

## Alles, was eine Figur im Kampf ausmacht
func _abdruck(h: Hero) -> String:
	var s := str(h.blatt()) + str(h.extra()); for id: String in h.tree().nodes: if h.tree().nodes[id].skill != "": s += str(h.wirksam(h.tree().nodes[id].skill))
	return s + str(h.wirksam(h.start_slots().attack)) + str(h.wirksam(h.start_slots().core))
func zusatzwerte() -> void:
	var D := Items.Dinge; var rng := RandomNumberGenerator.new(); rng.seed = 3; var figuren := []; for k: String in Abilities.KLASSEN: figuren.append(Hero.neu("held", k))
	for u: String in Abilities.GEFAEHRTEN: figuren.append(Hero.neu(u))
	# Werte, die erst im Gefecht zaehlen, muessen dort auch gelesen werden
	var quell := ""; for f: String in ["combat/actor.gd", "combat/effects.gd", "party/party.gd", "world/gebiet.gd"]: quell += FileAccess.get_file_as_string("res://" + f)
	print("GEGENSTÄNDE Grundtypen %d, Zusatzwerte %d, Bürden %d, Einzelstücke %d" % [D.BASIS.size(), D.AFFIX.size(), D.BUERDEN.size(), D.EINZEL.size()]); ok(D.AFFIX.size() >= 45, "genug Zusatzwerte")
	for l: String in D.LINIEN:   # klarer Fortschritt je Linie
		var vor := 0.0
		for s: Array in D.LINIEN[l].dinge:
			var b: Dictionary = D.BASIS[D.id_von(s[0])]; var w: float = (b.spannen[0][0] + b.spannen[0][1] + b.spannen[1][0] + b.spannen[1][1]) if b.has("spannen") else ((b.ruest[0] + b.ruest[1]) if b.has("ruest") else s[2]); ok(w > vor, s[0] + ": besser als die Stufe davor"); vor = w; ok(not b.eigen.is_empty(), s[0] + ": Eigenheit")
			if b.has("spannen"): ok(b.spannen[0][1] < b.spannen[1][0], s[0] + ": Spannen getrennt")
	for w: String in D.LINIEN: if D.LINIEN[w].slot in ["waffe", "nebenhand"]: ok(D.LINIEN[w].dinge.map(func(s: Array) -> int: return s[2]) == [1, 2, 3, 4, 5], w + ": fuenf Stufen")
	for s: String in Items.SLOT_NAME: for t in 5: ok(D.BASIS.values().any(func(b: Dictionary) -> bool: return b.slot == s and b.tier == t + 1), "%s hat Stufe %d" % [s, t + 1])
	for id: String in D.AFFIX:
		var a: Array = D.AFFIX[id]; ok(a[0] in ["p", "s"] and a[2] != "" and a[4].size() == 5, id + ": vollstaendig"); for i in 4: ok(a[4][i][0] <= a[4][i][1] and a[4][i + 1][0] >= a[4][i][0] and a[4][i + 1][1] >= a[4][i][1], id + ": Stufen steigen")
		_wirkt(figuren, quell, id, a[3], Items.eintrag(rng, a[1], "praefix", a[4][2], 3, a[5] if a.size() > 5 else {}), false)
	for id: String in D.BUERDEN:
		var q: Array = D.BUERDEN[id]; _wirkt(figuren, quell, id + " Vorteil", q[1], Items.eintrag(rng, q[2], "praefix", q[3][2], 3, Items._vorlage(q[2])), false); _wirkt(figuren, quell, id + " Nachteil", q[1], Items.eintrag(rng, q[4], "buerde", q[5][2], 3), true); ok(q[3].size() == 5 and q[5].size() == 5, id + ": fuenf Stufen")
	for s: String in Items.STIL: for k: String in Items.STIL[s][1]: ok(Texts.MOD.has(k), "Stil %s: %s" % [s, k])
## Legt ein Stueck mit genau einem Zusatzwert an und vergleicht mit demselben Stueck ohne ihn.
func _wirkt(figuren: Array, quell: String, id: String, wo: Array, w: Dictionary, schlecht: bool) -> void:
	var getragen := false; var wirkt := false
	for h: Hero in figuren: for b: Dictionary in Items.Dinge.BASIS.values():
		if b.tier != 3 or not (b.slot in wo or b.typ in wo): continue
		var it := Items.schlicht(b.id); var p := Items.plaetze(it, h); if p.is_empty(): continue
		getragen = true; h.ausr = {p[0]: it}; h.geaendert(); var vor := _abdruck(h); var alt := h.kopie(); it = it.duplicate(true); it.werte = [w]; Items.rechne(it); h.ausr = {p[0]: it}; h.geaendert()
		if schlecht: ok(h.mod(w.k) < alt.mod(w.k) and h.blatt().hp <= alt.blatt().hp and h.blatt().armor <= alt.blatt().armor and h.blatt().poise <= alt.blatt().poise and h.blatt().speed <= alt.blatt().speed, id + ": wirklich nachteilig")
		wirkt = wirkt or _abdruck(h) != vor or (h.mod(w.k) != alt.mod(w.k) and "mod(\"%s\")" % w.k in quell); h.ausr = {}; h.geaendert()
		if wirkt: return
	ok(getragen, id + ": kommt auf keinem tragbaren Stueck vor"); ok(wirkt, id + ": veraendert nichts")

## Zwoelf Plaetze, Haende, Kampfstile, Vergleich
func anlegen() -> void:
	State.neues_spiel("klingenwacht"); var h := State.held(); ok(h.ausr.keys().size() == 3 and h.kampfstil() == "einhand" and State.helden.hedda.kampfstil() == "schild" and State.helden.sefka.kampfstil() == "zweihand", "Startausruestung")
	for u: String in Abilities.GEFAEHRTEN: var g := Hero.neu(u); g.starte_ausruestung(); ok(g.ausr.has("haupthand") and g.ausr.has("ruestung") and g.ausr.has("stiefel"), u + ": Startausruestung")
	State.beutel = [Items.schlicht("fassdeckel"), Items.schlicht("buhnenschwert"), Items.schlicht("bergersaebel"), Items.schlicht("treibholzstab"), Items.schlicht("salzring"), Items.schlicht("tauring")]
	ok(not State.anlegen(h, 3), "Stab passt nicht zur Klingenwacht"); ok(not State.anlegen(h, 0, "haupthand"), "Schild nicht in die Haupthand"); ok(State.anlegen(h, 0) and h.kampfstil() == "schild", "Schild angelegt")
	ok(State.anlegen(h, 0) and h.ausr.haupthand.basis == "buhnenschwert" and not h.ausr.has("nebenhand") and State.beutel.size() == 6 and h.kampfstil() == "zweihand", "Zweihandwaffe raeumt beide Haende")
	var i := _im_beutel("fassdeckel"); ok(State.anlegen(h, i) and not h.ausr.has("haupthand") and h.ausr.nebenhand.basis == "fassdeckel" and _im_beutel("buhnenschwert") >= 0, "Schild raeumt die Zweihandwaffe")
	ok(State.anlegen(h, _im_beutel("deichschwert")) and h.ausr.haupthand.basis == "deichschwert", "Einhandwaffe in die freie Haupthand"); ok(State.anlegen(h, _im_beutel("bergersaebel"), "nebenhand") and h.kampfstil() == "zwei_waffen" and h.blatt().wuerfe.size() == 2, "Zweite Klinge")
	var bl := h.blatt(); ok(bl.base > bl.base_min and bl.base < bl.base_max, "Mittelwert zwischen den Grenzen"); ok(State.anlegen(h, _im_beutel("salzring")) and State.anlegen(h, _im_beutel("tauring")) and h.ausr.ring1.basis == "salzring" and h.ausr.ring2.basis == "tauring", "Zwei Ringe")
	ok(State.ablegen(h, "ring1") and not h.ausr.has("ring1") and not State.ablegen(h, "ring1"), "Ablegen")
	# Voller Beutel: eine Zweihandwaffe verdraengt zwei Stuecke
	while State.beutel.size() < State.BEUTEL_MAX: State.beutel.append(Items.schlicht("salzring"))
	var vor := JSON.stringify(h.ausr); ok(not State.anlegen(h, _im_beutel("buhnenschwert")) and JSON.stringify(h.ausr) == vor and State.beutel.size() == State.BEUTEL_MAX, "Voller Beutel lehnt ab"); ok(not State.ablegen(h, "stiefel"), "Voller Beutel: kein Ablegen")
	State.beutel.pop_back(); ok(State.anlegen(h, _im_beutel("buhnenschwert")) and State.beutel.size() == State.BEUTEL_MAX, "Mit einem freien Fach geht es")
	bl = h.blatt(); ok(is_equal_approx(bl.base, (bl.base_min + bl.base_max) * 0.5), "Eine Waffe: base ist die Mitte"); h.ausr = {}; h.geaendert(); ok(h.blatt().base > 5.0 and h.blatt().base < bl.base, "Mit blossen Haenden")
	for q: Array in [["schattengaenger", ["muschelmesser", "kappmesser"], "zwei_waffen"], ["glutweber", ["kerzenhalter", "seeglas"], "fokus"], ["glutweber", ["kerzenhalter", "talglaterne"], "fokus"], ["sefka", ["aalstecher", "krabbennetz"], "netz"], ["hedda", ["zimmermannsaxt"], "zweihand"], ["maren", ["dreizack"], "zweihand"], ["iven", ["kerzenhalter"], "einhand"]]:
		var g := Hero.neu("held", q[0]) if Abilities.KLASSEN.has(q[0]) else Hero.neu(q[0]); for id: String in q[1]: var it := Items.schlicht(id); ok(Items.passt(it, g), "%s traegt %s" % [q[0], id]); g.lege_an(it, Items.platz_fuer(it, g))
		ok(g.kampfstil() == q[2], "%s mit %s: %s" % [q[0], q[1], g.kampfstil()]); for k: String in Items.STIL[q[2]][1]: ok(g.mod(k) >= Items.STIL[q[2]][1][k], "Stil wirkt: " + k)
	# Vergleich
	var a := Hero.neu("held", "klingenwacht"); a.starte_ausruestung(); var stand := JSON.stringify(a.to_dict()); var v := Items.vergleich(Items.einzel("panzer"), a.ausr.ruestung, a); ok(JSON.stringify(a.to_dict()) == stand, "Anprobe laesst die Figur unberuehrt")
	var je := {}; for x: Dictionary in v: je[x.name] = x
	for n: String in ["Leben", "Schaden", "Rüstung", "Haltung", "Kritische Treffer", "Tempo"]: ok(je.has(n), "Vergleich zeigt " + n)
	ok(je["Rüstung"].besser and not je["Tempo"].besser and not je["Tempo"].gleich and je["Schaden"].gleich and je.has(Texts.modname("dornen")), "Vergleich stimmt"); v = Items.vergleich(Items.schlicht("fassdeckel"), {}, a); ok(v.any(func(x: Dictionary) -> bool: return x.name == Texts.modname("block") and x.besser), "Vergleich mit freiem Platz"); ok(Items.vergleich(Items.schlicht("treibholzstab"), {}, a).is_empty(), "Kein Vergleich fuer Unpassendes")
	# Laden: acht verschiedene Angebote, mindestens solide
	State.neues_spiel("glutweber")
	for wer: String in Handel.LEUTE.keys().filter(func(w: String) -> bool: return not Items.Dinge.WAREN.has(w)):
		var ha := Handel.new(); add_child(ha); ha.oeffne(wer, null); var li: Array = State.waren[wer]; var arten := {}; for it: Dictionary in li: _ding(it); arten[it.slot] = 1; ok(int(it.rar) > 0 and State.gold >= 0 and Handel.preis(it) > Handel.ankauf(it), wer + ": Angebot")
		ok(li.size() == Handel.LEUTE[wer][2] and arten.size() >= 6, "%s: %d Angebote, %d Arten" % [wer, li.size(), arten.size()]); ha.schliesse(); ha.free()
func _im_beutel(id: String) -> int:
	for i in State.beutel.size(): if State.beutel[i].basis == id: return i
	return -1

## Spielstand aus 1.2.0 mit fuenf Plaetzen und alten Gegenstaenden
func umwandeln() -> void:
	var alt: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/spielstand_v2.json")); var roh := JSON.stringify(alt); ok(State.from_dict(alt) and JSON.stringify(alt) == roh, "Alter Stand laedt und bleibt selbst unveraendert"); var h := State.held()
	ok(h.ausr.keys().all(func(s: String) -> bool: return s in Items.PLAETZE) and h.ausr.haupthand.name == "Bergersäbel der Eile" and h.ausr.ring1.name == "Tauring der Stärke" and h.ausr.relikt.einzel == "letzte_kerze", "Plaetze umbenannt"); ok(State.beutel.size() == 4 and State.waren.ollo.size() == 2, "Nichts verloren")
	for it: Dictionary in State.beutel + State.waren.ollo + h.ausr.values() + State.helden.sefka.ausr.values():
		for f: String in ["basis", "haende", "tier", "spanne", "ruest", "eigen", "werte", "mods"]: ok(it.has(f), "%s: Feld %s ergaenzt" % [it.name, f])
		ok(Items.zeilen(it).size() > 0 and it.werte.all(func(w: Dictionary) -> bool: return w.v >= w.min and w.v <= w.max and w.stufe >= 1), it.name + ": Zeilen und Spannen"); ok(Stil.ding(it).begins_with("ding/"), it.name + ": Bild bleibt")
	for q: Array in [["held", "haupthand", "angriff_tempo", 8.0], ["held", "haupthand", "schaden", 7.0], ["held", "ruestung", "ruestung", 19.0], ["held", "ruestung", "dornen", 21.0], ["held", "ruestung", "leben", 41.0], ["held", "stiefel", "leben", 22.0], ["held", "ring1", "kraft", 1.0], ["held", "relikt", "gewinn", 15.0], ["sefka", "haupthand", "geschosse", 1.0]]: ok(is_equal_approx(State.helden[q[0]].ausr[q[1]].mods.get(q[2], 0.0), q[3]), "Wert erhalten: %s %s" % [q[1], q[2]])
	var w: Array = h.ausr.haupthand.spanne; ok(absf((w[0] + w[1]) * 0.5 - Hero.WAFFENTEIL - 2.1) < 0.6, "Grundschaden erhalten: %s" % [w]); ok(State.helden.hedda.ausr.has("haupthand") and State.helden.hedda.ausr.has("nebenhand"), "Leere Haende bekommen schlichte Waffen")
	ok(State.beutel[1].basis == "schmugglerdolch" and State.beutel[0].slot == "relikt" and State.beutel[3].einzel == "ebbstiefel", "Beutel umgewandelt"); var eins := JSON.stringify(State.to_dict(), "", true); var d: Dictionary = JSON.parse_string(eins); ok(int(d.version) == State.VERSION and State.from_dict(JSON.parse_string(eins)), "Neuer Stand laedt"); var e: Dictionary = JSON.parse_string(JSON.stringify(State.to_dict(), "", true)); d.erase("wann"); e.erase("wann"); ok(d == e, "Zweimal laden aendert nichts mehr")

func speichern() -> void:
	State.neues_spiel("schattengaenger", 2, true); State.aufnehmen("iven"); State.gib_xp(300); State.gold = 77; State.flags["x"] = 1; State.quest("markt", 1); State.zustimmung.hedda = 12
	State.beutel = []; State.gib_item(Items.einzel("schuldschein")); for i in 40: State.gib_item(Items.wuerfle(State.rng, 1 + i % 6, State.waffentypen(), 200.0))
	for g: Hero in State.mitglieder(): for p: String in Items.PLAETZE: for i in State.beutel.size(): if not g.ausr.has(p) and p in Items.plaetze(State.beutel[i], g): State.anlegen(g, i, p); break
	ok(State.anlegen(State.held(), 0) and "schuldschein" in State.held().ausr.haupthand.get("einzel", ""), "anlegen"); State.helden.sefka.regeln = [{"wenn": "ziel_3", "dann": "skill1"}]; State.helden.sefka.nur_befehl = ["ult"]; State.platz = {"x": 1.5, "z": -2.0}
	var vorher := JSON.stringify(State.to_dict(), "", true); var bl := str(State.held().blatt()); ok(Save.schreiben("1"), "schreiben"); State.neues_spiel("glutweber"); ok(Save.laden("1"), "laden")
	var a: Dictionary = JSON.parse_string(vorher); var b: Dictionary = JSON.parse_string(JSON.stringify(State.to_dict(), "", true)); a.erase("wann"); b.erase("wann"); ok(a == b, "Spielstand identisch nach Laden"); ok(str(State.held().blatt()) == bl, "Kampfwerte identisch"); ok(State.held().tree().gueltig(State.held().baum), "Baum gueltig"); ok(Save.neuester() == "1", "neuester Stand")
	ok(Save.schreiben("1"), "zweites Schreiben")
	# Ausstehende Szenen ueberstehen das Beenden
	State.gebiet = "um_glocke"; State.folge = "um_abschied"; State.offen = ["um_guss|um_sunna_aus"]; State.weg = "schiff:"; ok(Save.schreiben("2"), "schreiben mitten in der Szene"); State.neues_spiel("glutweber"); ok(State.offen.is_empty(), "Neues Spiel ohne alte Szenen")
	ok(Save.laden("2") and State.offen == ["um_guss|um_sunna_aus", "um_glocke|um_abschied"] and State.weg == "schiff:" and State.folge == "", "Ausstehende Szenen kommen nach dem Laden"); ok(Save.laden("1"), "zurueck zum ersten Stand")
	var f := FileAccess.open(Save.pfad("1"), FileAccess.WRITE); f.store_string("{kaputt"); f.close(); ok(Save.laden("1"), "beschaedigte Datei: voriger Stand springt ein"); ok(not Save.laden("3"), "leerer Platz laedt nicht")
	# Staende aus Version 2: bleiben sichtbar, lassen sich nicht fortsetzen, werden beim Ueberschreiben gesichert
	var v2 := State.to_dict().duplicate(true); v2.version = 3; v2.erase("kapitel"); var af := FileAccess.open(Save.pfad("3"), FileAccess.WRITE); af.store_string(JSON.stringify(v2)); af.close()
	ok(not Save.laden("3") and "Version 2" in Save.zeile("3") and not Save.fortsetzbar("3") and Save.neuester() != "3", "Alter Stand wird erkannt"); ok(Save.schreiben("3") and Save.laden("3"), "Platz wieder nutzbar")
	var gesichert := Array(DirAccess.get_files_at(Save.ordner)).filter(func(x: String) -> bool: return x.begins_with("vor_version_3_3")); ok(gesichert.size() == 1 and JSON.parse_string(FileAccess.get_file_as_string(Save.ordner + gesichert[0])).version == 3, "Alter Stand liegt gesichert daneben"); Save.schreiben("3"); Save.schreiben("3"); ok(FileAccess.file_exists(Save.ordner + gesichert[0]), "Sicherung bleibt"); DirAccess.remove_absolute(Save.pfad("3")); DirAccess.remove_absolute(Save.pfad("3") + ".alt")
	var d := State.to_dict().duplicate(true); d.version = 99; ok(not State.from_dict(d), "Stand einer neueren Version wird abgelehnt")
	var hd := State.held().to_dict().duplicate(true); hd.baum = ["mitte", "a3_s3"]; var hh := Hero.from_dict(hd); ok(hh.baum.size() == 1 and hh.punkte_frei() > 0, "ungueltiger Baum gibt Punkte zurueck")
	ok(FileAccess.get_file_as_string(Save.pfad("1")) != "" and not Save.zeile("1").ends_with("leer"), "Anzeigezeile")

## Neubeginn, Auftraege, alte Spielstaende
func anfang() -> void:
	State.neuer_anfang(1); ok(State.gebiet == "kai" and State.gruppe == ["held"] and State.quests.is_empty(), "Neubeginn allein am Kai")
	State.neuer_anfang(1, {"klasse": "glutweber", "name": "Swantje", "gestalt": "w", "herkunft": "werft", "attr": {"kraft": 3, "gewandt": 1, "geist": 4, "zaeh": 2, "gespuer": 2}, "haar": 2, "stoff": 3, "portraet": Gestalt.portraets()[1]}); var h := State.held()
	ok(h.klasse == "glutweber" and h.name == "Swantje" and h.gestalt == "w" and h.titel() == "Glutweberin" and h.bild() == Gestalt.portraets()[1], "Der Bau kommt an"); ok(int(h.attr.kraft) == 4 and int(h.attr.geist) == 4 and State.herkunft == "werft", "Die Werft gibt einen Punkt Kraft"); ok(h.punkte_frei() == int(Kapitel.wert("start")) and h.ausr.has("haupthand"), "Punkte frei, Waffe da")
	var d := State.to_dict().duplicate(true); d.gebiet = "watt"; d.platz = {"x": 3.0, "z": 1.0}; ok(State.from_dict(JSON.parse_string(JSON.stringify(d))) and State.gebiet == "watt" and State.held().klasse == "glutweber" and State.herkunft == "werft" and State.held().haar == 2 and State.held().stoff == 3 and State.held().bild() == Gestalt.portraets()[1], "Gebiet, Vergangenheit und Gestalt werden geladen")
	State.neues_spiel("klingenwacht", 1, true); d = State.to_dict().duplicate(true); d.version = 1; d.erase("gebiet"); d.erase("waren"); d.quests = {"markt": 2}; d.flags = {"tot0": 1, "tot9": 1, "licht1": 1}; ok(State.from_dict(JSON.parse_string(JSON.stringify(d))), "Stand aus 0.2.0 laedt")
	ok(State.gebiet == "markt" and not State.flags.has("tot0") and State.flags.has("licht1") and State.quests.get("markt", 0) == 1, "Stand aus 0.2.0 landet im neuen Markt")
	for q: String in Quests.D: var x: Dictionary = Quests.D[q]; ok(x.kurz.size() == x.stufen.size() - 1, q + ": Kurztext je offener Stufe"); ok(not x.lohn.has("item") or Items.gibt_es(x.lohn.item), q + ": Lohn gibt es")
	for g: String in Gebiete.D: ok(ResourceLoader.exists(Gebiete.D[g].szene), g + ": Szene")

## Im Prolog kaempft nur Sefka mit. Ist sie nach dem Streit vorausgegangen, darf sie bis zur Glocke nirgends mitreden
func dabei() -> void:
	for f: String in DirAccess.get_files_at(Dialog.ORDNER):
		if f.ends_with(".dlg"): for z: String in FileAccess.get_file_as_string(Dialog.ORDNER + f).split("\n"): ok(not z.contains("beitritt ") or z.contains("beitritt sefka"), f + ": nur Sefka tritt bei")
	for id: String in ["lager", "turm_start", "turmtreppe", "turm_zurueck", "archiv_zurueck", "stimme", "pegelrad", "kapellentor", "findbuch", "gezeitenkarte", "register", "taufbuch"]:
		var fehlt := {}
		for i in 40:
			State.neuer_anfang(1); for x: String in ["archiv_begonnen", "archivschluessel", "flutkurbel", "taufbuch", "konflikt", "sefka_voraus"]: State.flags[x] = 1
			if i % 2: State.flags["turm_begonnen"] = 1; State.quests["marken"] = 1
			var bx := DialogBox.new(); add_child(bx); bx.gesagt.connect(func(wer: String) -> void: if wer == "sefka": fehlt[wer] = 1); bx.starte(id); var s := 0
			while bx.d != null and s < 200: s += 1; if bx._wahl.is_empty(): bx._weiter()
			else: bx.waehle(randi() % bx._wahl.size())
			bx.free()
		ok(fehlt.is_empty(), id + ": Sefka spricht, obwohl sie vorausgegangen ist")
	Game.talking = false; State.kapitel = "weite"

var _gesetzt := {}
var _gelesen := {}
## Jedes Kapitel: alles, worauf ein Gebiet verweist, gibt es, und jeder Ort, jedes Ding und jeder Gegner steht auf begehbarem Boden
func kampagne() -> void:
	var benutzt := {}; var text := ""
	for f: String in DirAccess.get_files_at(Dialog.TEXTE): text += FileAccess.get_file_as_string(Dialog.TEXTE + f)
	var bed := func(b: String, wo: String) -> void:
		for x: String in b.split("&", false): var q := Dialog.zerlege(x.strip_edges()); ok(not q.is_empty(), wo + ": Bedingung " + x); if not q.is_empty() and q.art == "flag": ok(_gesetzt.has(q.was), wo + ": Flag %s wird nie gesetzt" % q.was)
	var rede := func(d: String, wo: String) -> void: benutzt[d] = 1; ok(d == "" or Dialog.gibt(d), wo + ": Gespraech %s fehlt" % d)
	for g: String in Kampagne.PLAN:
		var o: Dictionary = Kampagne.PLAN[g]; ok(Gebiete.D.has(g), g + ": Gebiet fehlt"); var pl := Ort.new(); pl.o = o; pl.t = {"steil": 1}; pl.id = g
		var frei := func(x: float, z: float, wo: String) -> void: var m := pl._miss(Vector2(x, z)); ok(m.x < -0.35, "%s: %s bei %.1f/%.1f liegt ausserhalb (%.1f)" % [g, wo, x, z, m.x])
		for n: String in o.tore: frei.call(o.tore[n].x, o.tore[n].y, "Tor " + n)
		if o.has("anfang"): rede.call(o.anfang, g); bed.call(o.get("anfang_wenn", ""), g)
		for q: Array in o.get("leute", []): frei.call(q[2], q[3], q[0]); rede.call(q[5], g); ok(Dialog.SPRECHER.has(q[0]), g + ": Sprecher " + q[0]); ok(CharacterBuilder.LOOKS.has(q[1]), g + ": Aussehen " + q[1]); if q.size() > 8: bed.call(q[8], g)
		for q: Array in o.get("dinge", []): frei.call(q[0], q[1], q[2]); rede.call(q[3], g); if q.size() > 4: bed.call(q[4], g)
		for q: Array in o.get("zonen", []): rede.call(q[3], g); if q.size() > 4: bed.call(q[4], g)
		for q: Array in o.get("funde", []):
			frei.call(q[0], q[1], q[2]); var w: String = q[3].get_slice(" ", 0); ok((w in ["gold", "trank"] and int(q[3].get_slice(" ", 1)) > 0 and " " in q[3]) or (w == "teil" and Kampagne.WERKE.has(q[3].get_slice(" ", 1))) or Items.gibt_es(w), g + ": Fund " + q[3]); if q.size() > 4: bed.call(q[4], g)
		for q: Array in o.get("ausgaenge", []):
			frei.call(q[0], q[1], q[2]); if q.size() > 4: bed.call(q[4], g)
			if not q[3] in ["karte", "land", "weiter"]: var z: String = q[3].get_slice(":", 0); ok(Kampagne.PLAN.has(z), g + ": Ausgang nach " + z); if Kampagne.PLAN.has(z): ok(q[3].get_slice(":", 1) == q[3] or Kampagne.PLAN[z].tore.has(q[3].get_slice(":", 1)), g + ": Tor " + q[3])
		for f: Dictionary in o.get("feinde", []):
			if f.has("danach"): rede.call(f.danach, g)
			bed.call(f.get("wenn", ""), g); for q: Array in f.liste: frei.call(q[1], q[2], q[0]); ok(Abilities.UNITS.has(q[0]), g + ": Gegner " + q[0])
		if Gebiete.D[g].has("karte"): ok(Kampagne.KARTEN.has(Gebiete.D[g].karte[0]), g + ": Karte"); ok(Gebiete.D[g].has("wenn") or "karte " + g in text or "kennt_" + g in text or o.has("immer") or Kampagne.PLAN.values().any(func(p: Dictionary) -> bool: return p.get("ausgaenge", []).any(func(q: Array) -> bool: return q[3].get_slice(":", 0) == g)) or "geh " + g in text, g + ": niemand erzaehlt davon")
		if Gebiete.D[g].has("wenn"): bed.call(Gebiete.D[g].wenn, g)
		pl.free()
	for q: Array in Kampagne.REISEN: rede.call(q[3], "Reise " + q[0]); bed.call(q[2], "Reise " + q[0])
	for q: Array in Lagerfeuer.D: rede.call(q[2], "Lager " + q[0]); bed.call(q[1], "Lager " + q[0])
	for k: String in Kampagne.WERKE:
		for i in 3: ok("teil %s %d" % [k, i + 1] in text or Kampagne.PLAN.values().any(func(p: Dictionary) -> bool: return p.get("funde", []).any(func(q: Array) -> bool: return q[3] == "teil %s %d" % [k, i + 1])), "Werkstueck %s: Teil %d liegt nirgends" % [k, i + 1])
		for q: Array in Kampagne.WERKE[k].fassungen: ok(Items.gibt_es(q[0]), "Werkstueck %s: Fassung %s" % [k, q[0]])
	for w: String in Items.Dinge.WAREN: for x: String in Items.Dinge.WAREN[w]: ok(Items.gibt_es(x), w + ": Ware " + x)
	for q: String in Quests.D: if q[0] in "ktsuzaf" and q.contains("_") and Kampagne.PLAN.size() > 0 and "quest %s 1" % q in text: for i in Quests.D[q].stufen.size(): ok("quest %s %d" % [q, i + 1] in text or (i + 1 == Quests.D[q].stufen.size() and "versprechen %s " % q in text), "Auftrag %s: Stufe %d wird nie gesetzt" % [q, i + 1])
	for d: String in Dialog._buch(): ok(benutzt.has(d) or "rede " + d in text or d.begins_with("schiff_") or d.begins_with("gef_") or d == "posten", "Gespraech %s wird nirgends benutzt" % d)

## Jedes Skript des Spiels muss sich uebersetzen lassen, auch die der Gebiete, die sonst kein Test laedt
func skripte() -> void:
	for o: String in ["art", "combat", "core", "data", "party", "story", "ui", "world", "tools"]:
		for f: String in DirAccess.get_files_at("res://" + o): if f.ends_with(".gd"): var sk := load("res://%s/%s" % [o, f]) as GDScript; ok(sk != null and sk.can_instantiate(), "Skript %s/%s laedt" % [o, f])
func gespraeche() -> void:
	var g := {}; var l := {}; var n := 0
	for f: String in Dialog.alle():
		n += 1; var d := Dialog.lade(f); var p := d.pruefe(g, l); ok(p.is_empty(), "\n   ".join(p))
	var re := RegEx.create_from_string("State\\.flags\\[\"([a-z_]+)\"\\] = |oeffne_sperre\\(\"([a-z_]+)\"|sperre\\(\"([a-z_]+)\"")   # setzt das Gebiet selbst
	for f: String in DirAccess.get_files_at("res://world"): if f.ends_with(".gd"): for m: RegExMatch in re.search_all(FileAccess.get_file_as_string("res://world/" + f)): g[m.get_string(1) + m.get_string(2) + m.get_string(3)] = true
	for x: String in ["torschluessel", "marke_da", "bente_fertig", "v_lichter", "licht1", "licht2", "pegel", "pegel_folge", "ausgang"]: g[x] = true
	for u: String in Abilities.UNITS: for k: String in ["anfaellig", "widersteht"]: for t: String in Abilities.UNITS[u].get(k, []): ok(Texts.TAG.has(t), "%s: unbekannte Schule %s" % [u, t])
	for u: String in Abilities.GEFAEHRTEN:   # jeder Gefaehrte laesst sich mit voller Ausruestung darstellen
		var h := Hero.neu(u); var c := CharacterBuilder.build(h.bild() if CharacterBuilder.LOOKS.has(h.bild()) else str(Abilities.UNITS[u].look), {"ruestung": ["panzer", 3, null], "stiefel": ["stiefel", 3, null], "handschuhe": ["handschuhe", 3, null], "guertel": ["guertel", 3, null], "helm": ["helm", 3, null]}); ok(c.has_node("Skeleton3D"), u + " mit Ausruestung"); c.free()
	# "if x: return; y()" in einer Zeile: y laeuft nie. So blieb das Spiel einmal nach einer Niederlage haengen
	var rx := RegEx.create_from_string("(?m)\\bif [^:\\n]*: return\\b[^;\\n]*; ")
	# "if a: b; if c: d" und darunter elif: das elif gehoert dann zum inneren if. So blieben Figuren stehen, die gehen sollten
	var rz := RegEx.create_from_string("(?m)^(\\t*)(?:el)?if [^\\n]*[;:] if [^\\n]*: [^\\n]*\\n\\1(?:elif|else)\\b[^\\n]*")
	for o: String in ["art", "combat", "core", "data", "kampagne", "party", "story", "ui", "world"]:
		for f: String in DirAccess.get_files_at("res://" + o): if f.ends_with(".gd"): var m := rx.search(FileAccess.get_file_as_string("res://%s/%s" % [o, f])); ok(m == null, "%s/%s: tote Anweisung nach return: %s" % [o, f, m.get_string() if m else ""])
		for f: String in DirAccess.get_files_at("res://" + o): if f.ends_with(".gd"): var m := rz.search(FileAccess.get_file_as_string("res://%s/%s" % [o, f])); ok(m == null, "%s/%s: elif am falschen if: %s" % [o, f, m.get_string().left(90) if m else ""])
	# Wortwechsel beim Gehen: Kennung nur einmal, Sprecher bekannt, kurz genug, Flags werden irgendwo gesetzt
	var uw := {}
	for q: Array in Unterwegs.D:
		ok(not uw.has(q[0]) and (Gebiete.D.has(q[1]) or str(q[1]).ends_with("*")) and q[3] >= 3.0, "Wortwechsel " + q[0]); uw[q[0]] = 1
		for z: Array in q[5]: ok(Dialog.SPRECHER.has(z[0]) and str(z[1]).length() <= 90, "Wortwechsel %s: %s" % [q[0], z[1]])
		for b: String in str(q[4]).split("&", false): var x := Dialog.zerlege(b.strip_edges()); ok(not x.is_empty(), "Bedingung " + b); if x.get("art", "") == "flag": l[x.was] = "Wortwechsel %s: " % q[0]
	for gg: String in Kampagne.PLAN: for x: String in ["kennt_", "war_", "da_"]: g[x + gg] = true
	for gg: String in Kampagne.PLAN: for i in Kampagne.PLAN[gg].get("feinde", []).size(): g["%s_g%d" % [gg, i]] = true
	for q: String in Quests.D: g["v_" + q] = true
	for q: Array in Lagerfeuer.D: g["lf_" + q[0]] = true
	for q: String in Kapitel.D: g["posten_" + q] = true
	for q: String in Kampagne.WERKE: g["fertig_" + q] = true
	for u: String in Abilities.GEFAEHRTEN: for x: String in ["fort_", "verrat_", "zurueck_"]: g[x + u] = true
	for x: String in ["nie", "klang_a", "klang_b", "klang_c", "posten", "market_tot3", "market_tot4", "market_tot5", "market_tot8", "market_tot9", "market_tot15", "archiv_tot4", "archiv_tot5", "verrat", "verrat_vorbei"]: g[x] = true
	for q: Array in (load("res://kampagne/nachspiel.gd") as GDScript).get_script_constant_map().SEITEN:
		ok(Stil.gibt("gemaelde/" + q[1]), "Nachspiel: Gemaelde " + q[1])
		for z: Array in q[2]: for b: String in str(z[0]).split("&", false): var x := Dialog.zerlege(b.strip_edges()); ok(not x.is_empty(), "Nachspiel: Bedingung " + b); if x.get("art", "") == "flag": l[x.was] = "Nachspiel %s: " % q[0]
	_gesetzt = g; _gelesen = l
	ok(n >= 40, "Gespraeche gefunden"); for x: String in l: ok(g.has(x), "%sFlag %s wird gelesen, aber nie gesetzt" % [l[x], x])
	var k := Dialog.new(); k.id = "falsch"; k.lies("@start\nheld: Hallo\n@tot\nheld: x\n-> weg"); var fe := k.pruefe({}, {}); ok(fe.size() >= 2, "Pruefer erkennt Sackgasse und tote Marke")
	State.neues_spiel("klingenwacht"); ok(Dialog.gilt("kraft>=4"), "Attribut"); ok(not Dialog.gilt("kraft>=9"), "Attribut zu klein"); ok(Dialog.gilt("mit:hedda & !mit:iven"), "Verknuepfung"); ok(Dialog.gilt("!flag:nix"), "Verneinung"); ok(Dialog.gilt("quest:markt=0"), "Auftrag"); ok(not Dialog.gilt("unsinn"), "Unbekanntes gilt nie")
	# Jedes Gespraech mit vielen Zufallswegen durchspielen: endet immer
	for f: String in Dialog.alle():
		for i in 40 if FileAccess.file_exists(Dialog.ORDNER + f + ".dlg") else 15:
			State.neues_spiel(["klingenwacht", "schattengaenger", "glutweber"][i % 3]); if i % 2: State.aufnehmen("iven"); State.aufnehmen("dorrin")
			var bx := DialogBox.new(); add_child(bx); bx.starte(f); var s := 0
			while bx.d != null and s < 300: s += 1; if bx._wahl.is_empty(): bx._weiter() 
			else: bx.waehle(randi() % bx._wahl.size())
			if s >= 300: ok(false, f + ": Gespraech endet nicht")
			bx.free()
	Game.talking = false

func tasten() -> void:
	var g := Game; g.eigene.clear()
	ok(g.belege("skill1", false, KEY_R) == "", "freie Taste ohne Tausch"); ok(Ui.new() != null and g.belegt("skill1", false) == KEY_R, "neue Taste gilt")
	ok(g.belege("skill2", false, KEY_R) == "skill1", "vergebene Taste tauscht"); ok(g.belegt("skill1", false) == KEY_2, "Tausch gibt die alte Taste weiter")
	ok(g.belege("attack", true, JOY_BUTTON_B) == "dodge", "Knopf tauscht"); ok(g.belegt("dodge", true) == JOY_BUTTON_X, "Ausweichen liegt nun auf X")
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_B; e.pressed = true; ok(InputMap.event_is_action(e, "attack") and not InputMap.event_is_action(e, "dodge"), "Eingabe folgt der Belegung")
	ok(g.belege("skill2", true, JOY_BUTTON_A) == "interact" and str(g.belegt("interact", true)) == "RT", "Schultertaste tauscht mit Knopf")
	ok(not Game.gueltig("ult", true, 3) and not Game.gueltig("attack", true, "quatsch") and not Game.gueltig("unfug", false, KEY_A), "Unsinn wird abgelehnt")
	for pad: bool in [false, true]:
		var da := {}; for a: String in g.BELEGBAR: var c: Variant = g.belegt(a, pad); if c != null: ok(not da.has(str(c)), "%s doppelt belegt" % a); da[str(c)] = a
	for a: String in g.BELEGBAR: for pad: bool in [false, true]: ok(Ui.code_name(g.belegt(a, pad), pad) != "", "Name fuer " + a)
	g.tasten_zurueck(); ok(g.eigene.is_empty() and str(g.belegt("dodge", true)) == str(JOY_BUTTON_B), "Standard wiederhergestellt")

func ausgaenge() -> void:
	for n: String in ["kai", "watt", "markt", "archiv", "turm", "kampf", "flucht", "titel", "abspann", "karr", "treib", "sirr", "umbra", "salm", "ansil", "schiff", "stadt", "nacht"]:
		var st := load("res://audio/musik/%s.wav" % n) as AudioStreamWAV; ok(st != null and absf(st.get_length() - 40.0) < 0.01 and st.stereo, "Musik " + n)
	for a in [1, 2, 3]:
		for i in 30:
			State.neues_spiel("klingenwacht"); State.flags["ausgang"] = a
			State.flags["konflikt"] = 1; State.flags["einig" if randf() < 0.5 else "sefka_voraus"] = 1; State.flags[["sechs_glocken", "dorrin_ertappt", "nix"][randi() % 3]] = 1
			for q: String in Quests.D: if Quests.versprechen(q): State.quests[q] = randi() % 3; if randf() < 0.6: State.loese(q, ["gehalten", "gebrochen"][randi() % 2])
			var ab: Control = (load("res://ui/abspann.tscn") as PackedScene).instantiate(); add_child(ab); ok(ab._s.size() == 3 and ab._s.all(func(x: String) -> bool: return x != ""), "Abspann %d hat %d Seiten" % [a, ab._s.size()]); ok(a in ab.gesehen(), "Ausgang gemerkt"); ok(int(Save.daten("prolog").get("flags", {}).get("ausgang", 0)) == a, "Stand fuer Kapitel 1 liegt bereit"); ab.free()

## Versionsvergleich, Antwort von GitHub, Entpacken und Dateitausch samt Rueckweg
func updates() -> void:
	for q: Array in [["v1.1.0", "1.0.0", true], ["1.0.0", "1.0.0", false], ["1.10.0", "1.9.9", true], ["1.0", "1.0.0", false], ["1.0.1", "1.0", true], ["0.9.9", "1.0.0", false]]: ok(Update.neuer(q[0], q[1]) == q[2], "Version %s neuer als %s: %s" % q)
	ok(Update.teile("v1.x").is_empty() and Update.teile("").is_empty(), "Keine Version")
	var p := {"name": "Varn-Windows-x64.zip", "browser_download_url": Update.PAKETE + "v2.0.0/Varn-Windows-x64.zip", "digest": "sha256:" + "a".repeat(64), "size": 5}
	var a := {"tag_name": "v2.0.0", "body": "## 2.0.0\r\n- Neu\r\n\r\n## Herunterladen\r\n| x |", "assets": [p]}; var r := Update.lies(a, "Varn-Windows-x64.zip")
	ok(r.get("version") == "2.0.0" and r.get("notizen") == "## 2.0.0\n- Neu", "Angebot gelesen"); ok(Update.lies(a, "Varn-SteamDeck.tar.gz").is_empty(), "Paket fehlt")
	for q: Array in [["browser_download_url", "https://example.com/x.zip"], ["digest", ""], ["size", 0]]: var k := p.duplicate(); k[q[0]] = q[1]; ok(Update.lies({"tag_name": "v2.0.0", "assets": [k]}, p.name).is_empty(), "Abgelehnt bei falschem Feld " + q[0])
	ok("## " + Update.version() in Neuigkeiten.verlauf().get_slice("\n## ", 0) + "\n## " + Neuigkeiten.verlauf().get_slice("\n## ", 1), "CHANGELOG.md beginnt mit der aktuellen Version")
	var o := Save.ordner + "update"; DirAccess.make_dir_recursive_absolute(o + "/ziel"); DirAccess.make_dir_recursive_absolute(o + "/boese")
	for boese: bool in [false, true]:
		var z := ZIPPacker.new(); z.open(o + "/p.zip"); for n: String in ["Varn/Varn.exe", "Varn/Varn.pck"] + (["Varn/../boese.txt"] if boese else []): z.start_file(n); z.write_file(n.to_utf8_buffer()); z.close_file()
		z.close(); var s := FileAccess.get_sha256(o + "/p.zip"); var f := Update._pruefe_und_entpacke(o + "/p.zip", s, o + ("/boese" if boese else "/neu"), true, "Varn.exe"); ok((f != "") == boese, "ZIP entpackt: %s" % f)
	ok(not FileAccess.file_exists(o + "/boese.txt"), "Kein Ausbruch aus dem Ordner"); ok(Update._pruefe_und_entpacke(o + "/p.zip", "0", o + "/neu", true, "Varn.exe") != "", "Falsche Pruefsumme abgelehnt")
	ok(FileAccess.get_file_as_string(o + "/neu/Varn.pck") == "Varn/Varn.pck", "Inhalt stimmt")
	for n: String in ["Varn.exe", "Varn.pck", "eigenes.txt"]: Update._schreibe(o + "/ziel/" + n, "alt".to_utf8_buffer())
	# Ein Ordner auf dem Platz der gesicherten Datei laesst das Umbenennen mitten im Tausch scheitern
	DirAccess.make_dir_recursive_absolute(o + "/ziel/Varn.pck" + Update.ALT + "/x"); ok(not Update.tausche(o + "/neu", o + "/ziel"), "Tausch scheitert"); ok(FileAccess.get_file_as_string(o + "/ziel/Varn.exe") == "alt" and FileAccess.get_file_as_string(o + "/ziel/Varn.pck") == "alt", "Alter Stand ist zurueck"); Update.leere(o + "/ziel/Varn.pck" + Update.ALT)
	ok(Update.tausche(o + "/neu", o + "/ziel"), "Tausch klappt"); ok(FileAccess.get_file_as_string(o + "/ziel/Varn.exe") == "Varn/Varn.exe" and FileAccess.get_file_as_string(o + "/ziel/eigenes.txt") == "alt", "Neue Dateien da, fremde unberuehrt"); Update.leere(o)

## Zu allem, was im Spiel vorkommt, gibt es ein Bild, und die Schrift kennt jedes Zeichen.
## Die Karte jedes Gegenstands passt bei 1280x720 samt Vergleich ins Fenster, auch neben jedem anderen
func karten_passen() -> void:
	var u := Ui.new(); add_child(u); var rng := RandomNumberGenerator.new(); rng.seed = 5; var li := Items.EINZEL.keys().map(func(e: String) -> Dictionary: return Items.einzel(e)); var hoch := 0.0; var wer := ""
	for i in 1500: li.append(Items.wuerfle(rng, 1 + i % 6, Items.TYP_NAME.keys(), 200.0))
	for it: Dictionary in li: var n := u.dingkarte(Rect2(0, 0, 262, 0), it, "x", false); if n > hoch: hoch = n; wer = it.name
	print("KARTE  hoechste %d: %s" % [roundi(hoch), wer]); ok(hoch <= 560.0, "Karte zu hoch: %s, %d" % [wer, hoch]); u.free()
func oberflaeche() -> void:
	var f := {"dodge": 1}; f.erase("dodge"); var kfehlt := FileAccess.get_file_as_string("res://tools/ui/fehlende_kacheln.md")   # noch nicht gemalt, das Symbol springt ein
	for k: String in SkillTree.alle():
		var t := SkillTree.fuer(k)
		for id: String in t.nodes: if t.nodes[id].art != "start": var sy := Icons.symbolname(Stil.knoten(t.nodes[id])); ok(Stil.gibt("symbol/" + sy), "%s %s: Symbol %s" % [k, id, sy])
		for id: String in t.nodes: if t.nodes[id].art in ["gross", "regel", "synergie"]: var ka := t.kachel(id); ok(Stil.gibt("kachel/" + ka) or "| %s |" % ka in kfehlt, "Gemaltes Bild " + ka)
		for p: Dictionary in SkillTree.quelle(k).pfade: for a: Array in p.skills: f[a[0]] = 1
	for k: String in Abilities.KLASSEN: for a: String in Abilities.KLASSEN[k].slots.values(): if a != "": f[a] = 1
	for u: String in ["held", "hedda", "sefka", "iven", "dorrin", "maren"]: if Abilities.UNITS.has(u): for a: String in Abilities.UNITS[u].slots.values(): if a != "": f[a] = 1
	for a: String in f: ok(Stil.gibt("symbol/" + Icons.symbolname(a)), "Symbol fuer Faehigkeit " + a)
	for a: String in Abilities.D: if Abilities.D[a].has("status"): ok(Stil.gibt("symbol/st_" + str(Abilities.D[a].status[0])), "Symbol fuer Zustand " + str(Abilities.D[a].status[0]))
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	# Gemaelde oder Ersatzzeichen, und was noch fehlt, steht in der Liste fuer den Maler
	var liste := FileAccess.get_file_as_string("res://tools/ui/fehlende_dinge.md"); var fehlt := {}
	for b: Dictionary in Items.Dinge.BASIS.values(): if not Stil.gibt("ding/" + b.bild): fehlt[b.bild] = 1
	for e: String in Items.EINZEL: if not Stil.gibt("ding/" + e): fehlt[e] = 1
	for b: String in fehlt: ok("`%s`" % b in liste, "Fehlendes Bild %s steht in der Liste" % b)
	ok(fehlt.size() <= 90, "Hoechstens 90 neue Bilder, sind %d" % fehlt.size())
	for s: String in Items.PLAETZE + Items.SLOT_NAME.keys(): ok(ResourceLoader.exists(Stil.O + Stil.platzsymbol(s) + ".png"), "Zeichen fuer Platz " + s)
	for a: String in f.keys() + ["leer", "gesperrt", "trank", "ausweichen"]: ok(Stil.gibt("kachel/" + a) or "| %s |" % a in kfehlt, "Gemaltes Bild " + a)
	var bv := TreeView.new(); bv.zeige(State.held()); bv.ziel = "a5_l7"; bv.zeige(State.helden.hedda); ok(State.helden.hedda.tree().nodes.has(bv.ziel), "Baum: Auswahl passt nach dem Figurenwechsel"); bv.free()
	for w: String in Dialog.SPRECHER: if not w in ["held", "harro", "ansgar", "fremder"] and Dialog.SPRECHER[w] != "": ok(Stil.gibt("portraet/" + Stil.sprecher(w)), "Portraet von " + w)   # die drei Ertrunkenen sprechen ohne Bild
	for w: String in Handel.LEUTE: ok(Stil.gibt("portraet/" + Stil.sprecher(w)), "Portraet von " + w)
	for k: String in Abilities.KLASSEN: for g: String in ["", "w"]: var h := Hero.neu("held", k); h.gestalt = g; ok(Stil.gibt("portraet/" + Stil.figur(h)) and Stil.gibt("figur/" + Stil.figur(h)), "Bilder fuer " + Stil.figur(h))
	for u: String in ["hedda", "sefka", "iven", "dorrin"]: ok(Stil.gibt("portraet/" + u) and Stil.gibt("figur/" + u), "Bilder fuer " + u)
	for g: String in Gebiete.D.keys() + ["titel"]: ok(Stil.gibt("gemaelde/" + g if g == "titel" else Gebiete.gemaelde(g)), "Gemaelde " + g)
	for z: Array in Menu.ZEICHEN: ok(Stil.gibt("symbol/" + Kartenansicht.symbolname(z[0])), "Kartenzeichen " + z[0])
	var zeichen := {}; var ordner := ["res://ui", "res://data", "res://core", "res://party", "res://story", "res://story/dialoge", "res://world", "res://combat"]
	for o: String in ordner: for n: String in DirAccess.get_files_at(o): if n.get_extension() in ["gd", "dlg"]: for c: String in FileAccess.get_file_as_string(o + "/" + n): zeichen[c] = n
	for c: String in Neuigkeiten.verlauf(): zeichen[c] = "CHANGELOG"
	for c: String in zeichen: if c.unicode_at(0) > 32 and not c in ["☰", "⧉"]: for a: String in ["text", "fett", "kursiv", "titel"]: ok(Stil.schrift(a).has_char(c.unicode_at(0)), "Zeichen %s aus %s in Schrift %s" % [c, zeichen[c], a])

func karte() -> void:
	var z := PackedByteArray(); z.resize(1003); for i in z.size(): z[i] = 255 if (i * 7) % 5 < 2 else 0
	ok(Karte.lies(Karte.schreib(z), z.size()) == z, "Erkundetes bleibt gleich"); ok(Karte.lies("", 50).count(0) == 50, "Neues Gebiet ist verdeckt"); ok(Karte.lies(Karte.schreib(z), 2000).count(0) == 2000, "Falsche Groesse wird verworfen")
	State.neues_spiel("klingenwacht", 1, true); ok(State.erkundet.is_empty(), "Neues Spiel ohne Karte"); State.erkundet["kai"] = Karte.schreib(z); ok(Save.schreiben("2"), "schreiben"); State.neues_spiel("glutweber"); ok(Save.laden("2") and Karte.lies(State.erkundet.get("kai", ""), z.size()) == z, "Karte uebersteht Speichern und Laden")
	# Spielstand aus 1.1.0: kennt den Schluessel noch nicht
	var d := State.to_dict(); d.erase("erkundet"); ok(State.from_dict(JSON.parse_string(JSON.stringify(d))) and State.erkundet.is_empty(), "Alter Spielstand laedt")

## Stand aus 3.0.0: Klasse, Name und Baum der Hauptfigur bleiben, die Werte duerfen einmal neu gesetzt werden, Sefka lernt neu
func stand_3_0() -> void:
	State.neuer_anfang(1, {"klasse": "schattengaenger", "name": "Wiebke", "gestalt": "w"}); State.aufnehmen("sefka"); State.oeffne_platz(2); State.gib_xp(Hero.schwellen()[2]); State.flags["marke"] = 1; State.gebiet = "watt"
	var h := State.held(); ok(h.nimm("a0_s1"), "Ein Weg im Baum"); var d: Dictionary = JSON.parse_string(JSON.stringify(State.to_dict())); d.version = 4; d.erase("herkunft")
	for u: String in d.helden: for k: String in ["portraet", "haar", "stoff", "umbau"]: d.helden[u].erase(k)
	d.helden.held.attr = {"kraft": 2, "gewandt": 7, "geist": 2, "zaeh": 4, "gespuer": 3}; d.helden.held.attr_frei = 1; d.helden.sefka.attr = {"kraft": 2, "gewandt": 5, "geist": 2, "zaeh": 3, "gespuer": 5}; d.helden.sefka.baum = ["mitte", "a0_1", "a0_2", "a0_s1"]; d.helden.sefka.belegung["skill1"] = "speerfaecher"
	var roh := JSON.stringify(d); ok(State.from_dict(d) and JSON.stringify(d) == roh, "Stand aus 3.0.0 laedt und bleibt selbst unveraendert"); h = State.held(); var s: Hero = State.helden.sefka
	ok(h.klasse == "schattengaenger" and h.name == "Wiebke" and "a0_s1" in h.baum and State.herkunft == "alles" and not State.bau_fehlt, "Klasse, Name und Baum bleiben"); ok(s.baum == [SkillTree.MITTE] and s.punkte_frei() == s.punkte_gesamt() and s.belegung.size() == 2 and s.attr == Abilities.GEFAEHRTEN.sefka.attr, "Sefka bekommt ihre Punkte zurueck")
	var vor := Charakterbau.summe(h.attr) + h.attr_frei; ok(h.umbau == 1 and h.nimm_wert("gewandt") and h.nimm_wert("gewandt") and int(h.attr.gewandt) == 5 and h.attr_frei == 3 and h.umbau == 2, "Werte neu verteilen"); while h.nimm_wert("geist"): pass
	ok(int(h.attr.geist) == Werte.MIN and Charakterbau.summe(h.attr) + h.attr_frei == vor, "Nicht unter das Mindeste, und kein Punkt geht verloren")
	var neu: Dictionary = JSON.parse_string(JSON.stringify(State.to_dict())); ok(int(neu.version) == State.VERSION and State.from_dict(neu) and State.held().umbau == 2 and str(State.held().attr) == str(h.attr), "Der umgebaute Stand laedt wieder"); State.held().umbau = 0; ok(not State.held().nimm_wert("gewandt"), "Danach ist es vorbei")
	# Echter Stand, vom Geschichtenbot mit 3.0.0 am Markt geschrieben
	var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/spielstand_v4.json")); var alt: Dictionary = e.helden.held; ok(int(e.version) == 4 and State.from_dict(e) and State.gebiet == "markt" and State.gruppe == ["held", "sefka"], "Echter Stand aus 3.0.0 laedt"); h = State.held(); s = State.helden.sefka
	ok(h.name == alt.name and h.klasse == alt.klasse and h.baum == alt.baum and h.umbau == 1 and s.baum.size() == 1 and s.punkte_frei() == s.punkte_gesamt() and s.ausr.keys() == e.helden.sefka.ausr.keys(), "Figur, Baum und Ausruestung sind noch da"); ok(Save.schreiben("2") and Save.laden("2") and State.held().umbau == 1, "Und wieder speichern")
	d.gebiet = "kai"; d.flags.erase("marke"); ok(State.from_dict(d) and State.bau_fehlt, "Vor dem Lizenzamt gespeichert: der Charakterbau holt die Wahl nach"); State.neuer_anfang(); ok(not State.bau_fehlt, "Danach nicht mehr")

## Werte: jede Klasse und jeder Gefaehrte liegt im Rahmen, jede Schwelle hat Text und Regel, und jeder Wert lohnt sich fuer jede Klasse
func werte() -> void:
	for k: String in Abilities.KLASSEN:
		var q: Dictionary = Abilities.KLASSEN[k]; ok(Charakterbau.summe(q.attr) == Werte.START_SUMME and q.attr.size() == 5 and q.attr.values().all(func(v: int) -> bool: return v >= Werte.MIN and v <= Werte.START_MAX), k + ": Vorschlag geht auf")
		for f: String in ["eigenheit", "kehrseite"]: ok(q[f][0] != "" and str(q[f][1]).ends_with("."), "%s: %s mit Text" % [k, f])
		ok(q.eigenheit[2].size() + q.eigenheit[3].size() > 0 and q.stark.size() == 2 and q.schwach.size() == 2 and q.rat.size() == 2 and q.stufe in [1, 2, 3], k + ": Beschreibung vollstaendig")
	for k: String in Werte.D:
		ok(k in SkillTree.ATTR and Werte.D[k].stufen.keys() == Werte.SCHWELLEN, k + ": drei Schwellen")
		for s: int in Werte.SCHWELLEN: var z: Array = Werte.D[k].stufen[s]; ok(z[0] != "" and str(z[1]).ends_with(".") and (z[2] != "" or not z[3].is_empty()), "%s ab %d: Text und Wirkung" % [k, s])
		for kl: String in Abilities.KLASSEN:
			var h := Hero.neu("held", kl); h.attr = {"kraft": 2, "gewandt": 2, "geist": 2, "zaeh": 2, "gespuer": 2}; h.geaendert(); var vor := _abdruck(h); h.attr[k] = 3; h.geaendert(); ok(_abdruck(h) != vor, "%s: %s bringt etwas" % [kl, k])
	var a := {"kraft": 1, "gewandt": 5, "geist": 8, "zaeh": 2, "gespuer": 4}; ok(Werte.regeln(a) == ["schwach", "flink", "nachhall", "klar"], "Schwellen gelten ab ihrem Wert: %s" % [Werte.regeln(a)])

## Gefaehrtenbaeume: fuenf geliehene Pfade, einer eigen, kein Pfad bei zweien
func gefaehrten() -> void:
	# Wer fuer eine Weile geht, darf nicht vom Schiff zurueckgeholt werden: Er fehlte sonst dort, wo er warten soll
	State.neues_spiel("klingenwacht"); State.kapitel = "m3"; State.aufnehmen("brack"); State.zustimmung.brack = 90; State.flags["posten"] = 1; State.verrate("geht")
	ok(State.flags.has("verrat_brack") and not "brack" in State.gruppe and not "brack" in State.reserve(), "Wer gegangen ist, wartet nicht auf dem Schiff")
	State.verrate("kommt"); ok("brack" in State.gruppe and not State.flags.has("fort_brack") and State.flags.has("verrat_vorbei"), "Wer zurueckkommt, ist wieder dabei")
	# Streit: erst die Warnung, dann der Abschied, und die Ausruestung bleibt da
	for u: String in ["brack", "iven", "dorrin", "bente_g", "pippa", "ilune"]:
		State.neues_spiel("klingenwacht"); State.gruppe = ["held", "sefka"]; State.aufnehmen(u); State.flags["k1_ende"] = 1; State.zustimmung[u] = -25; var stuecke: int = State.helden[u].ausr.values().filter(func(it: Dictionary) -> bool: return int(it.get("rar", 0)) > 0).size(); var vorher := State.beutel.size()
		ok(Lagerfeuer.naechstes() == "streit_" + u, u + ": zuerst die Warnung"); ok(Lagerfeuer.naechstes() == "geht_" + u, u + ": dann der Abschied"); State.geht(u)
		ok(not u in State.gruppe and not u in State.reserve() and State.beutel.size() == vorher + stuecke, u + ": fort, die Stuecke bleiben")
	var wer := {}
	for k: String in PathsEigen.D:
		var q: Dictionary = PathsEigen.D[k]; ok(q.geliehen.size() == 5 and q.syn.size() == 6 and q.eigen.skills.size() == 3, k + ": fuenf geliehen, einer eigen, sechs Verbindungen"); ok(Abilities.GEFAEHRTEN[k].baum == k and Hero.neu(k).tree().pfade.size() == 6, k + ": lernt in diesem Baum")
		for g: Array in q.geliehen: ok(not wer.has(str(g)), "Pfad %s bei zwei Gefaehrten" % [g]); wer[str(g)] = k; ok(SkillTree.quelle(g[0]).pfade.any(func(p: Dictionary) -> bool: return p.id == g[1]), "%s: Pfad %s gibt es" % [k, g])
		for s: Array in q.syn: for kl: String in SkillTree.klassen(): for z: Array in SkillTree.quelle(kl).syn: ok(z[0] != s[0], "Verbindung %s ist wirklich eigen" % s[0])

## Jede Vergangenheit hat mindestens drei eigene Antworten in verschiedenen Gespraechen, gekennzeichnet mit ihrer Marke
func vergangenheit() -> void:
	var je := {}
	for f: String in DirAccess.get_files_at(Dialog.ORDNER):
		if f.ends_with(".dlg"): for z: String in FileAccess.get_file_as_string(Dialog.ORDNER + f).split("\n"):
			if not z.contains("herkunft:"): continue
			var k := z.get_slice("herkunft:", 1).get_slice("}", 0).get_slice(" ", 0).get_slice("&", 0); ok(Herkunft.D.has(k), "%s: Vergangenheit %s" % [f, k])
			if z.contains("} >"): ok(z.contains("[%s]" % Herkunft.D[k].marke), f + ": Antwort ohne Kennzeichen: " + z); je.get_or_add(k, {})[f] = 1
	for k: String in Herkunft.D: if k != "alles": ok(je.get(k, {}).size() >= 3, "%s: eigene Antworten in %d Gespraechen" % [k, je.get(k, {}).size()]); ok(Herkunft.D[k].attr in SkillTree.ATTR, k + ": gibt einen Wert")

## Charakterbau: Punkte gehen auf, Zurueck verliert nichts, unfertig kommt niemand hinunter
func charakterbau() -> void:
	var c := Charakterbau.new(); add_child(c); await get_tree().process_frame; var aus := []; c.fertig.connect(func(b: Dictionary) -> void: aus.append(b)); c.oeffne(); ok(c.offen and c.schritt == Charakterbau.KLASSE and c.frei() == 0, "Offen, mit gueltigem Vorschlag")
	for k: String in Abilities.KLASSEN: c.waehle_klasse(k); ok(c.frei() == 0 and c.werte() == Abilities.KLASSEN[k].attr, k + ": beginnt mit dem Vorschlag"); c.lies_baum(k); ok(c._baum.h.baum_id() == k and c._baum.lesen, k + ": Baum laesst sich lesen"); c._lesen = false
	c.waehle_klasse("kerzenmoench"); ok(not c.gib("kraft", -1) and not c.gib("geist", 1) and not c.gib("zaeh", 1), "Grenzen 1 und 5, nicht mehr als zwoelf Punkte"); ok(c.gib("geist", -1) and c.gib("geist", -1) and c.frei() == 2, "Zwei Punkte frei")
	c.zu(Charakterbau.BLATT); c.weiter(); ok(aus.is_empty() and c.offen and c.schritt == Charakterbau.WERTE, "Mit freien Punkten geht es nicht hinunter"); ok(c.gib("kraft", 1) and c.gib("gewandt", 1) and not c.gib("kraft", 1), "Verteilt"); var w := c.werte().duplicate()
	c.weiter(); c.herkunft = "nebel"; c.weiter(); c.waehle_gestalt("w"); c.haar = 1; ok(c.name_ in Charakterbau.NAMEN["w"], "Der Name wechselt mit der Gestalt"); c.weiter(); for z: String in ["R", "u", "n", "a", "7", " ", " "]: c.tippe(z)
	ok(c.name_ == "Runa ", "Nur Buchstaben und einzelne Luecken: „%s“" % c.name_); for i in 30: c.tippe("a")
	ok(c.name_.length() == Charakterbau.NAME_MAX, "Name bleibt kurz"); while c.name_.length() > 4: c.loesche()
	while c.schritt > Charakterbau.KLASSE: c.zurueck()
	c.waehle_klasse("klingenwacht"); c.waehle_klasse("kerzenmoench"); ok(c.werte() == w and c.herkunft == "nebel" and c.haar == 1 and c.name_ == "Runa", "Zurueck verliert nichts, auch nicht beim Wechsel der Klasse")
	c.zu(Charakterbau.BLATT); c.weiter(); ok(aus.size() == 1 and not c.offen, "Hinab"); State.neuer_anfang(1, aus[0]); var h := State.held(); ok(h.klasse == "kerzenmoench" and h.titel() == "Kerzennonne" and h.name == "Runa" and Charakterbau.summe(h.attr) == Werte.START_SUMME + 1 and int(h.attr.gespuer) == int(w.gespuer) + 1, "Alles kommt im Spiel an")
	c.oeffne(); c.waehle_klasse("glutweber"); c.fertige_figur(); ok(c.schritt == Charakterbau.BLATT and c.frei() == 0, "Fertige Figur"); c.free(); State.kapitel = "weite"
