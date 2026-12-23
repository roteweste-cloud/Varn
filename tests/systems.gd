extends "res://tests/pruefer.gd"
## Baum, Fortschritt, Beute, Speichern, Gespraeche. Ohne Szene.
func _ready() -> void:
	await get_tree().process_frame; Save.probe_ordner(); baeume(); held(); beute(); speichern(); anfang(); gespraeche(); dabei(); tasten(); ausgaenge(); updates(); oberflaeche(); karte(); Save.probe_weg(); fertig("SYSTEME")

func baeume() -> void:
	var skills := {}
	for k: String in PathsHero.D.keys() + PathsParty.D.keys():
		var t := SkillTree.fuer(k); var q := SkillTree.quelle(k); var n: int = q.pfade.size(); ok(n == 6, k + ": sechs Pfade")
		ok(q.syn.size() == n, k + ": je Nachbarpaar eine Synergie"); ok(t.verbunden(t.nodes.keys()), k + ": alle Knoten erreichbar")
		ok(t.nodes.size() >= 600 and t.nodes.size() <= 700, "%s: %d Knoten" % [k, t.nodes.size()])
		for i in n:
			var w := t.weg([SkillTree.MITTE], "a%d_s3" % i).size(); ok(w >= 26 and w <= 30, "%s Pfad %d: Endfaehigkeit kostet %d" % [k, i, w]); ok(t.nodes.values().filter(func(x: Dictionary) -> bool: return x.pfad == i).size() >= 75, "%s Pfad %d: gross genug" % [k, i])
			ok(q.pfade[i].gross.size() >= 6 and q.pfade[i].weit.size() == 3, "%s Pfad %d: grosse Knoten und Aussenwerte" % [k, i])
			for sk: Array in q.pfade[i].skills: ok(not skills.has(sk[0]), "Faehigkeit %s nur einmal" % sk[0]); skills[sk[0]] = 1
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
		for s: String in (Abilities.KLASSEN[k].slots.values() if Abilities.KLASSEN.has(k) else []): for tg: String in Abilities.D[s].tags: tags[tg] = true
		for p: Dictionary in q.pfade: for m: Array in p.klein + p.weit: if str(m[0]).begins_with("s_"): ok(tags.has(str(m[0]).substr(2)), "%s: %s wirkt auf nichts" % [k, m[0]])

	# Alle Baeume haben dieselbe Gestalt, deshalb genuegt einer: keine zwei Linien kreuzen sich
	var g := SkillTree.fuer("klingenwacht"); var li := []
	for a: String in g.nodes: for b: String in g.links[a]: if a < b: li.append([a, b])
	for i in li.size(): for j in range(i + 1, li.size()):
		var x: Array = li[i]; var y: Array = li[j]; if x[0] in y or x[1] in y: continue
		if Geometry2D.segment_intersects_segment(g.nodes[x[0]].pos, g.nodes[x[1]].pos, g.nodes[y[0]].pos, g.nodes[y[1]].pos) != null: ok(false, "Linien kreuzen sich: %s und %s" % [x, y])
	for k: String in PathsHero.D.keys() + PathsParty.D.keys(): ok(SkillTree.fuer(k).links == g.links, k + ": gleiche Gestalt")
	for m: String in Texts.MOD.keys() + SkillTree.ATTR: ok(TreeView.KAT.has(Stil.kategorie(m)), "Kategorie fuer " + m)

## Nimmt der Reihe nach alles mit, was die Punkte hergeben. Wahr, wenn das letzte Ziel erreicht ist
func _nimm_alle(a: Hero, ziele: Array) -> bool:
	a.vergiss_alles(); var gut := false
	for z: String in ziele: gut = z in a.baum or a.nimm(z)
	return gut

func held() -> void:
	var h := Hero.neu("held", "klingenwacht"); var t := h.tree()
	ok(h.punkte_frei() == 8, "8 Startpunkte"); ok(h.nimm("a0_s1"), "Weg zur ersten Faehigkeit"); ok(h.punkte_frei() == 5, "3 Punkte verbraucht"); ok(h.belegung.get("skill1", "") == "kielwasser", "neue Faehigkeit wird belegt")
	ok(not h.nimm("a0_s3"), "zu weit ohne Punkte"); ok(h.punkte_frei() == 5, "Fehlversuch kostet nichts")
	ok(not h.vergiss("a0_1"), "Stamm haengt an anderem"); ok(h.vergiss("a0_s1"), "Ende laesst sich vergessen"); ok(not h.belegung.has("skill1"), "vergessene Faehigkeit verlaesst den Platz")
	var r := h.gib_xp(Hero.SCHWELLEN[1] / Hero.JE_STUFE + 1); ok(r.punkte == 1 and r.stufen == 0, "Punkt schon vor dem Aufstieg")
	h.gib_xp(99999); ok(h.stufe() == 6, "Hoechststufe"); ok(h.attr_frei == 5, "Attributpunkte"); var ges := h.punkte_gesamt(); ok(ges == 43, "43 Punkte aus Stufen, sind %d" % ges); h.bonus_punkte = 2; ok(h.punkte_gesamt() == 45, "45 Punkte im Prolog")
	# Wunsch des Nutzers: ein Endskill ODER eine tiefe Kombination, nie alles
	for k: String in PathsHero.D.keys() + PathsParty.D.keys():
		var u := "held"; for x: String in Abilities.GEFAEHRTEN: if Abilities.GEFAEHRTEN[x].klasse == k: u = x
		var a := Hero.neu(u, k); a.gib_xp(99999); a.bonus_punkte = 2; var n: int = a.tree().pfade.size(); ok(a.punkte_gesamt() == 45, k + ": 45 Punkte")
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

func beute() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7; var z := [0, 0, 0, 0]; var n := 4000
	for i in n:
		var it := Items.wuerfle(rng, 1 + i % 6, ["klinge", "axt", "harpune"]); z[int(it.rar)] += 1
		if i < 400: ok(it.slot in Items.SLOTS and it.name != "", "Gegenstand vollstaendig"); ok(it.slot != "waffe" or it.typ in ["klinge", "axt", "harpune"], "Waffe passt zur Gruppe: " + it.name); ok(Items.text(it).size() > 0, "Gegenstand hat Werte")
	ok(z[0] > z[1] and z[1] > z[2] and z[2] > z[3] and z[3] > 0, "Seltenheiten gestaffelt %s" % [z]); print("BEUTE Verteilung in Prozent: ", z.map(func(q: int) -> float: return snappedf(q * 100.0 / n, 0.1)))
	ok(Items.EINZEL.size() == 12, "12 Einzelstuecke")
	for e: String in Items.EINZEL: var it := Items.einzel(e); ok(Items.text(it).size() > 0 and it.slot in Items.SLOTS, e); for k: String in it.mods: Texts.mod(k, it.mods[k])
	for i in 30: ok(Items.wuerfle(rng, 3, ["klinge"], 9000.0, true, Items.EINZEL.keys()).rar == 2, "vorhandene Einzelstuecke fallen nicht doppelt")

func speichern() -> void:
	State.neues_spiel("schattengaenger", 2, true); State.aufnehmen("iven"); State.gib_xp(300); State.gold = 77; State.flags["x"] = 1; State.quest("markt", 1); State.zustimmung.hedda = 12
	State.beutel = []; State.gib_item(Items.einzel("schuldschein")); State.gib_item(Items.wuerfle(State.rng, 3, ["dolch"])); ok(State.anlegen(State.held(), 0), "anlegen"); State.helden.sefka.regeln = [{"wenn": "ziel_3", "dann": "skill1"}]; State.helden.sefka.nur_befehl = ["ult"]; State.platz = {"x": 1.5, "z": -2.0}
	var vorher := JSON.stringify(State.to_dict(), "", true); var bl := str(State.held().blatt()); ok(Save.schreiben("1"), "schreiben"); State.neues_spiel("glutweber"); ok(Save.laden("1"), "laden")
	var a: Dictionary = JSON.parse_string(vorher); var b: Dictionary = JSON.parse_string(JSON.stringify(State.to_dict(), "", true)); a.erase("wann"); b.erase("wann"); ok(a == b, "Spielstand identisch nach Laden"); ok(str(State.held().blatt()) == bl, "Kampfwerte identisch"); ok(State.held().tree().gueltig(State.held().baum), "Baum gueltig"); ok(Save.neuester() == "1", "neuester Stand")
	ok(Save.schreiben("1"), "zweites Schreiben"); var f := FileAccess.open(Save.pfad("1"), FileAccess.WRITE); f.store_string("{kaputt"); f.close(); ok(Save.laden("1"), "beschaedigte Datei: voriger Stand springt ein"); ok(not Save.laden("3"), "leerer Platz laedt nicht")
	var d := State.to_dict().duplicate(true); d.version = 99; ok(not State.from_dict(d), "Stand einer neueren Version wird abgelehnt")
	var hd := State.held().to_dict().duplicate(true); hd.baum = ["mitte", "a3_s3"]; var hh := Hero.from_dict(hd); ok(hh.baum.size() == 1 and hh.punkte_frei() > 0, "ungueltiger Baum gibt Punkte zurueck")
	ok(FileAccess.get_file_as_string(Save.pfad("1")) != "" and not Save.zeile("1").ends_with("leer"), "Anzeigezeile")

## Neubeginn, Lizenz, Auftraege, alte Spielstaende
func anfang() -> void:
	State.neuer_anfang(1); ok(State.gebiet == "kai" and State.gruppe == ["held"] and State.quests.is_empty(), "Neubeginn allein am Kai")
	State.flags["plus_kraft"] = 1; State.flags["plus_zaeh"] = 1; State.setze_klasse("glutweber"); var kl: Dictionary = Abilities.KLASSEN.glutweber.attr
	ok(State.held().klasse == "glutweber" and int(State.held().attr.kraft) == int(kl.kraft) + 1 and int(State.held().attr.zaeh) == int(kl.zaeh) + 1, "Antworten werden Attribute"); ok(State.held().punkte_frei() == Hero.START_PUNKTE and State.held().ausr.keys().size() >= 0, "Punkte frei")
	var d := State.to_dict().duplicate(true); d.gebiet = "watt"; d.platz = {"x": 3.0, "z": 1.0}; ok(State.from_dict(JSON.parse_string(JSON.stringify(d))) and State.gebiet == "watt" and State.held().klasse == "glutweber", "Gebiet wird geladen")
	State.neues_spiel("klingenwacht", 1, true); d = State.to_dict().duplicate(true); d.version = 1; d.erase("gebiet"); d.erase("waren"); d.quests = {"markt": 2}; d.flags = {"tot0": 1, "tot9": 1, "licht1": 1}; ok(State.from_dict(JSON.parse_string(JSON.stringify(d))), "Stand aus 0.2.0 laedt")
	ok(State.gebiet == "markt" and not State.flags.has("tot0") and State.flags.has("licht1") and State.quests.get("markt", 0) == 1, "Stand aus 0.2.0 landet im neuen Markt")
	for q: String in Quests.D: var x: Dictionary = Quests.D[q]; ok(x.kurz.size() == x.stufen.size() - 1, q + ": Kurztext je offener Stufe"); ok(not x.lohn.has("item") or Items.EINZEL.has(x.lohn.item), q + ": Lohn gibt es")
	for g: String in Gebiete.D: ok(ResourceLoader.exists(Gebiete.D[g].szene), g + ": Szene")

## Gefaehrten sprechen nur, wenn sie dabei sind. Ausnahme: ihr eigenes Kennenlernen.
func dabei() -> void:
	var eigen := {"hedda": ["hedda"], "sefka": ["sefka", "sefka_watt", "sefka_kapelle", "konflikt", "stimme_ende"], "iven": ["iven", "iven_lichter"], "dorrin": ["dorrin", "dorrin_kapelle", "konflikt"]}
	for f: String in DirAccess.get_files_at(Dialog.ORDNER):
		if not f.ends_with(".dlg"): continue
		var id := f.trim_suffix(".dlg"); var fehlt := {}
		for i in 60:
			State.neues_spiel("klingenwacht"); for u: String in ["hedda", "sefka"]: State.entlassen(u)
			for u: String in ["hedda", "sefka", "iven", "dorrin"]: if randf() < 0.4: State.aufnehmen(u)
			for x: String in ["marke", "kailicht", "oel", "hedda_frei", "bente_tot", "bente_verschont", "kiste_hedda", "zoll_name", "seite_name", "sefka_voraus", "dorrin_seite", "marken_hedda", "taufbuch", "maren_frei", "einig", "konflikt"]: if randf() < 0.5: State.flags[x] = 1
			for q: String in Quests.D: State.quests[q] = randi() % (Quests.D[q].stufen.size() + 1)
			State.gold = randi() % 100; var da := State.gruppe.duplicate(); var bx := DialogBox.new(); add_child(bx)
			bx.gesagt.connect(func(wer: String) -> void: if eigen.has(wer) and not wer in da and not wer in State.gruppe and not id in eigen[wer] and id != "gehen_" + wer: fehlt[wer] = 1)
			bx.starte(id); var s := 0
			while bx.d != null and s < 200: s += 1; if bx._wahl.is_empty(): bx._weiter()
			else: bx.waehle(randi() % bx._wahl.size())
			bx.free()
		ok(fehlt.is_empty(), "%s: %s spricht, ohne dabei zu sein" % [id, fehlt.keys()])
	Game.talking = false

func gespraeche() -> void:
	var g := {}; var l := {}; var n := 0
	for f: String in DirAccess.get_files_at(Dialog.ORDNER):
		if not f.ends_with(".dlg"): continue
		n += 1; var d := Dialog.lade(f.trim_suffix(".dlg")); var p := d.pruefe(g, l); ok(p.is_empty(), "\n   ".join(p))
	var re := RegEx.create_from_string("State\\.flags\\[\"([a-z_]+)\"\\] = |oeffne_sperre\\(\"([a-z_]+)\"|sperre\\(\"([a-z_]+)\"")   # setzt das Gebiet selbst
	for f: String in DirAccess.get_files_at("res://world"): if f.ends_with(".gd"): for m: RegExMatch in re.search_all(FileAccess.get_file_as_string("res://world/" + f)): g[m.get_string(1) + m.get_string(2) + m.get_string(3)] = true
	for x: String in ["torschluessel", "marke_da", "bente_fertig"]: g[x] = true
	ok(n >= 40, "Gespraeche gefunden"); for x: String in l: ok(g.has(x), "%sFlag %s wird gelesen, aber nie gesetzt" % [l[x], x])
	var k := Dialog.new(); k.id = "falsch"; k.lies("@start\nheld: Hallo\n@tot\nheld: x\n-> weg"); var fe := k.pruefe({}, {}); ok(fe.size() >= 2, "Pruefer erkennt Sackgasse und tote Marke")
	State.neues_spiel("klingenwacht"); ok(Dialog.gilt("kraft>=4"), "Attribut"); ok(not Dialog.gilt("kraft>=9"), "Attribut zu klein"); ok(Dialog.gilt("mit:hedda & !mit:iven"), "Verknuepfung"); ok(Dialog.gilt("!flag:nix"), "Verneinung"); ok(Dialog.gilt("quest:markt=0"), "Auftrag"); ok(not Dialog.gilt("unsinn"), "Unbekanntes gilt nie")
	# Jedes Gespraech mit vielen Zufallswegen durchspielen: endet immer
	for f: String in DirAccess.get_files_at(Dialog.ORDNER):
		if not f.ends_with(".dlg"): continue
		for i in 40:
			State.neues_spiel(["klingenwacht", "schattengaenger", "glutweber"][i % 3]); if i % 2: State.aufnehmen("iven"); State.aufnehmen("dorrin")
			var bx := DialogBox.new(); add_child(bx); bx.starte(f.trim_suffix(".dlg")); var s := 0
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
	for n: String in ["kai", "watt", "markt", "archiv", "turm", "kampf", "boss", "flucht", "titel", "abspann"]:
		var st := load("res://audio/musik/%s.wav" % n) as AudioStreamWAV; ok(st != null and absf(st.get_length() - 40.0) < 0.01 and st.stereo, "Musik " + n)
	for a in [1, 2, 3]:
		for i in 30:
			State.neues_spiel("klingenwacht"); State.flags["ausgang"] = a
			for u: String in ["sefka", "hedda"]: if randf() < 0.5: State.entlassen(u)
			for u: String in ["iven", "dorrin"]: if randf() < 0.5: State.aufnehmen(u)
			for x: String in ["marken_hedda", "hedda_frei", "einig", "weg_dorrin", "konflikt", "kailicht", "tote_frei", "bente_tot", "grete_verraten", "grete_gerettet"]: if randf() < 0.5: State.flags[x] = 1
			var ab: Control = (load("res://ui/abspann.tscn") as PackedScene).instantiate(); add_child(ab); ok(ab._s.size() >= 5, "Abspann %d hat nur %d Seiten" % [a, ab._s.size()]); ok(a in ab.gesehen(), "Ausgang gemerkt"); ab.free()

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
func oberflaeche() -> void:
	var f := {"dodge": 1}; f.erase("dodge"); var fehlt := FileAccess.get_file_as_string("res://tools/ui/fehlende_kacheln.md")   # noch nicht gemalt, das Symbol springt ein
	for k: String in PathsHero.D.keys() + PathsParty.D.keys():
		var t := SkillTree.fuer(k)
		for id: String in t.nodes: if t.nodes[id].art != "start": var sy := Icons.symbolname(Stil.knoten(t.nodes[id])); ok(Stil.gibt("symbol/" + sy), "%s %s: Symbol %s" % [k, id, sy])
		for id: String in t.nodes: if t.nodes[id].art in ["gross", "regel", "synergie"]: var ka := "%s_%s" % [t.klasse, id]; ok(Stil.gibt("kachel/" + ka) or "| %s |" % ka in fehlt, "Gemaltes Bild " + ka)
		for p: Dictionary in SkillTree.quelle(k).pfade: for a: Array in p.skills: f[a[0]] = 1
	for k: String in Abilities.KLASSEN: for a: String in Abilities.KLASSEN[k].slots.values(): if a != "": f[a] = 1
	for u: String in ["held", "hedda", "sefka", "iven", "dorrin", "maren"]: if Abilities.UNITS.has(u): for a: String in Abilities.UNITS[u].slots.values(): if a != "": f[a] = 1
	for a: String in f: ok(Stil.gibt("symbol/" + Icons.symbolname(a)), "Symbol fuer Faehigkeit " + a)
	for a: String in Abilities.D: if Abilities.D[a].has("status"): ok(Stil.gibt("symbol/st_" + str(Abilities.D[a].status[0])), "Symbol fuer Zustand " + str(Abilities.D[a].status[0]))
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for i in 1500: var it := Items.wuerfle(rng, 1 + i % 6, Items.BASIS.waffe.keys(), 80.0); if not Stil.ding(it).begins_with("ding/"): ok(false, "Bild fuer " + it.name)
	for a: String in f.keys() + ["leer", "gesperrt", "trank", "ausweichen"]: ok(Stil.gibt("kachel/" + a) or "| %s |" % a in fehlt, "Gemaltes Bild " + a)
	var bv := TreeView.new(); bv.zeige(State.held()); bv.ziel = "a5_l7"; bv.zeige(State.helden.hedda); ok(State.helden.hedda.tree().nodes.has(bv.ziel), "Baum: Auswahl passt nach dem Figurenwechsel"); bv.free()
	for e: String in Items.EINZEL: ok(Stil.gibt("ding/" + e), "Bild fuer Einzelstueck " + e)
	for w: String in Dialog.SPRECHER: if w != "held" and Dialog.SPRECHER[w] != "": ok(Stil.gibt("portraet/" + Stil.sprecher(w)), "Portraet von " + w)
	for w: String in Handel.LEUTE: ok(Stil.gibt("portraet/" + Stil.sprecher(w)), "Portraet von " + w)
	for k: String in Abilities.KLASSEN: for g: String in ["", "w"]: var h := Hero.neu("held", k); h.gestalt = g; ok(Stil.gibt("portraet/" + Stil.figur(h)) and Stil.gibt("figur/" + Stil.figur(h)), "Bilder fuer " + Stil.figur(h))
	for u: String in ["hedda", "sefka", "iven", "dorrin"]: ok(Stil.gibt("portraet/" + u) and Stil.gibt("figur/" + u), "Bilder fuer " + u)
	for g: String in Gebiete.D.keys() + ["titel"]: ok(Stil.gibt("gemaelde/" + g), "Gemaelde " + g)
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
