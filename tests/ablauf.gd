extends "res://tests/pruefer.gd"
## Ganzer Ablauf nur mit Controller-Eingaben: Titel, Charakterbau, Lizenzamt, Baum, Laden, Beitritt, Reise, Markt, Rast, Speichern, Titel, Fortsetzen, Laden.
const DP := {Vector2.LEFT: JOY_BUTTON_DPAD_LEFT, Vector2.RIGHT: JOY_BUTTON_DPAD_RIGHT, Vector2.UP: JOY_BUTTON_DPAD_UP, Vector2.DOWN: JOY_BUTTON_DPAD_DOWN}
var foto := ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Save.probe_ordner()
	var a := OS.get_cmdline_user_args(); if a.size() > 0 and "/" in a[0]: foto = a[0]; get_window().size = Vector2i(1280, 800)
	_start.call_deferred()
## Selbst nicht die aktuelle Szene sein, sonst raeumt der Szenenwechsel den Test weg.
func _start() -> void: reparent(get_tree().root); get_tree().current_scene = null; _lauf()
func _w(n: int) -> void: for i in n: await get_tree().process_frame
func _foto(n: String) -> void:
	if foto == "": return
	await _w(20); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [foto, n], 0.9)
func _knopf(k: int) -> void:
	for an: bool in [true, false]:
		var e := InputEventJoypadButton.new(); e.button_index = k as JoyButton; e.pressed = an; e.pressure = 1.0 if an else 0.0; Input.parse_input_event(e); await _w(3)
func _stick(v: Vector2) -> void:
	for q: Array in [[JOY_AXIS_LEFT_X, v.x], [JOY_AXIS_LEFT_Y, v.y]]: var e := InputEventJoypadMotion.new(); e.axis = q[0]; e.axis_value = q[1]; Input.parse_input_event(e)
func szene() -> Node: return get_tree().current_scene
func _bis(b: Callable, n: int) -> bool:
	for i in n:
		if b.call(): return true
		await _w(1)
	return b.call()
## Mit dem Steuerkreuz bis zu einem bestimmten Feld wandern
func _zu(u: Ui, id: String) -> bool:
	var war := {}
	for i in 24:
		if u.fokus == id: return true
		var von: Rect2; var nach := Rect2()
		for h in u.hots:
			if h.id == u.fokus: von = h.r
			if h.id == id: nach = h.r
		if nach.size == Vector2.ZERO: return false
		var d := nach.get_center() - von.get_center(); var quer := Vector2(signf(d.x), 0); var hoch := Vector2(0, signf(d.y))
		var r := quer if (absf(d.x) > von.size.x * 0.5) != war.has(u.fokus) else hoch
		if r == Vector2.ZERO: r = quer if r == hoch else hoch
		war[u.fokus] = true; await _knopf(DP[r]); await _w(2)
	return u.fokus == id
func _gehe(ziel: String) -> bool:
	for i in 1500:
		var m := szene(); var p: Party = m.party; var a := p.leader()
		if p.nah != null and p.nah.text == ziel: _stick(Vector2.ZERO); await _w(10); return true
		for q: Interact in get_tree().get_nodes_in_group("benutzbar"):
			if q.text != ziel or not q.bereit(): continue
			if a._nav.target_position.distance_to(q.global_position) > 0.5: a._nav.target_position = q.global_position
			var n := a._nav.get_next_path_position() - a.global_position; n.y = 0.0; if n.length() < 0.15: n = q.global_position - a.global_position
			var d := n.rotated(Vector3.UP, -get_viewport().get_camera_3d().global_rotation.y); _stick(Vector2(d.x, d.z).normalized())
		await _w(1)
	_stick(Vector2.ZERO); return false
## Spricht bis zum Ende. Antworten, deren Text einen der Wuensche enthaelt, werden bevorzugt.
func _rede(wunsch: Array) -> int:
	var b: DialogBox = szene().hud.dialog; var n := 0
	while b.d != null and n < 80:
		if b._still > 0.0: await _w(1); continue
		n += 1
		if not b._wahl.is_empty():
			for k in b._wahl.size(): if wunsch.any(func(s: String) -> bool: return s in b._wahl[k].text): ok(await _zu(b, "a%d" % k), "Antwort %d waehlbar" % k); break
		await _knopf(JOY_BUTTON_A)
	return n
func _lauf() -> void:
	# Drei unabhaengige Teile, damit sie gleichzeitig laufen koennen: anfang, stand, ende. Ohne Angabe alle nacheinander
	var a := OS.get_cmdline_user_args(); var teile := ["anfang", "stand", "ende"].filter(func(x: String) -> bool: return x in a); if teile.is_empty(): teile = ["anfang", "stand", "ende"]
	if "anfang" in teile: await _anfang()
	if "stand" in teile: await _stand()
	if "ende" in teile: State.kapitel = "weite"; State.neues_spiel("schattengaenger", 1); State.flags["feuer_markt"] = 1; Gebiete.lade(); await _da("markt"); await _einstellungen(); await _ecke(); await _finale()
	Save.probe_weg(); fertig("ABLAUF " + "+".join(teile))
## Charakterbau nur mit dem Controller: Klasse, Punkte, Vergangenheit, Gestalt, Name, Hinab
func _baue_figur() -> void:
	var c: Charakterbau = szene().bau; ok(c.offen and c.fokus == "kklingenwacht", "Charakterbau offen"); ok(await _zu(c, "kschattengaenger"), "Klasse erreichbar"); await _knopf(JOY_BUTTON_A); ok(c.klasse == "schattengaenger", "Klasse gewaehlt")
	await _knopf(JOY_BUTTON_X); await _w(5); ok(c._lesen, "Talentbaum offen"); await _foto("bau_baum"); await _knopf(JOY_BUTTON_B); await _w(3); ok(not c._lesen and c.offen, "Zurueck zur Wahl")
	await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _w(3); ok(c.schritt == Charakterbau.WERTE and await _zu(c, "-gespuer"), "Werte"); await _knopf(JOY_BUTTON_A); ok(c.frei() == 1 and await _zu(c, "+zaeh"), "Ein Punkt frei"); await _knopf(JOY_BUTTON_A); ok(c.frei() == 0 and int(c.werte().zaeh) == 3, "Punkt umgesetzt"); await _foto("bau_werte")
	ok(await _zu(c, "weiter"), "Weiter erreichbar"); await _knopf(JOY_BUTTON_A); await _w(3); ok(c.schritt == Charakterbau.HERKUNFT and await _zu(c, "habschriften"), "Vergangenheit"); await _knopf(JOY_BUTTON_A)
	await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _w(3); ok(await _zu(c, "gw"), "Gestalt"); await _knopf(JOY_BUTTON_A); await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _w(3); ok(c.schritt == Charakterbau.NAME and await _zu(c, "vWiebke"), "Name"); await _knopf(JOY_BUTTON_A)
	await _knopf(JOY_BUTTON_LEFT_SHOULDER); await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _w(3); ok(c.schritt == Charakterbau.BLATT and c.fokus == "los", "Uebersicht"); await _foto("bau_blatt"); await _knopf(JOY_BUTTON_A)
func _anfang() -> void:
	get_tree().change_scene_to_file("res://ui/title.tscn"); await _w(10)
	ok(szene() is Ui and szene().hots.size() == 4, "Titel ohne Spielstand: Neues Spiel, Einstellungen, Neuigkeiten, Beenden"); await _foto("titel"); await _neuigkeiten(szene(), "t2")
	ok(await _zu(szene(), "t0"), "Neues Spiel waehlbar")
	await _knopf(JOY_BUTTON_A); await _foto("grad"); ok(szene()._stufe == 1 and szene().fokus == "g1", "Schwierigkeit offen, Mitte gewaehlt"); await _knopf(JOY_BUTTON_A); await _w(5)
	await _baue_figur()
	ok(await _da("kai"), "Kai geladen"); ok(State.gruppe == ["held"] and State.held().name == "Wiebke" and State.held().gestalt == "w" and State.held().klasse == "schattengaenger" and State.herkunft == "abschriften" and int(State.held().attr.geist) == 2 and int(State.held().attr.zaeh) == 3, "Start allein am Kai, mit der gebauten Figur")
	ok(await _bis(func() -> bool: return Game.talking, 400), "Ankunft beginnt von selbst"); await _foto("ankunft"); var n := await _rede([]); ok(n < 80 and State.quests.get("abstieg", 0) == 1, "Auftrag Lange Ebbe")
	# Ohne Marke geht es nicht hinunter
	ok(await _gehe("Mit Hedda Rauk sprechen"), "Weg zu Hedda"); await _knopf(JOY_BUTTON_A); await _rede([]); ok(not State.flags.has("unten") and szene().id == "kai", "Wache haelt ohne Marke auf")
	ok(await _gehe("Am Lizenzamt vorsprechen"), "Weg zum Lizenzamt"); await _knopf(JOY_BUTTON_A); await _foto("pell"); n = await _rede(["Und die da", "nicht begeistert", "Seit Wochen", "[Abschriften]", "Kind", "Mehr nicht", "schon einmal"]); await _w(10)
	ok(n < 80 and State.held().klasse == "schattengaenger" and State.flags.has("marke") and State.gruppe == ["held", "sefka"] and szene().party.members.size() == 2 and State.quests.abstieg == 2 and szene().party.leader().hero == State.held(), "Pell gibt die Marke, Sefka ist dabei"); await _foto("held")
	# Baum: ersten Weg lernen
	await _knopf(JOY_BUTTON_BACK); var me: Menu = szene().hud.menu; ok(me.offen and me.reiter == 0 and get_tree().paused, "Gruppenmenue offen, Spiel steht"); await _w(10)
	ok(State.held().punkte_frei() == 0, "Der Prolog beginnt ohne Punkte"); State.oeffne_platz(1); var frei := State.held().punkte_frei(); var gross := State.held().baum.size()
	for i in 2: await _knopf(JOY_BUTTON_DPAD_UP); await _w(4)
	await _knopf(JOY_BUTTON_A); var kosten := frei - State.held().punkte_frei()
	ok(kosten > 0 and State.held().baum.size() == gross + kosten, "Weg im Baum gelernt (%d Punkte, %s)" % [kosten, me.baum.ziel]); ok(kosten == 3 and State.held().belegung.has("skill1") and State.held().bekannt().size() == 3, "Drei Punkte reichen genau fuer die erste Faehigkeit, sie liegt auf dem neuen Platz"); await _foto("baum_neu")
	await _ausruestung(me)
	await _knopf(JOY_BUTTON_B); ok(not me.offen and not get_tree().paused, "Menue zu, Spiel laeuft")
	# Haendler, Beitritt, Treppe
	ok(await _gehe("Mit dem Händler sprechen"), "Weg zu Ollo"); await _knopf(JOY_BUTTON_A); await _rede(["Zeig mir"]); await _w(10); var ha: Handel = szene().hud.handel; ok(ha.offen, "Laden offen"); await _foto("laden_ollo")
	State.gold = 100; var tr := State.traenke; ok(await _zu(ha, "t"), "Trank waehlbar"); await _knopf(JOY_BUTTON_A); ok(State.traenke == tr + 1 and State.gold < 100, "Trank gekauft"); await _knopf(JOY_BUTTON_B); ok(not ha.offen and not Game.menu_open, "Laden zu"); await _w(5)
	ok(await _gehe("Die Ebbtreppe"), "Weg zur Treppe"); await _knopf(JOY_BUTTON_A); await _rede(["Gehen wir"]); ok(await _da("watt"), "Watt geladen"); ok(Save.daten("auto").get("gebiet", "") == "watt", "Ankunft gespeichert"); ok(await _bis(func() -> bool: return Game.talking, 300), "Watt beginnt mit Gespraech"); await _rede([]); await _foto("watt")
	ok(szene().party.members.size() == 2 and not szene().party.in_fight(), "Zu zweit im Watt, noch ruhig")
	# Zurueck und wieder hin: Gegner und Figuren bleiben stimmig
	ok(await _gehe("Die Ebbtreppe hinauf"), "Weg zurueck"); await _knopf(JOY_BUTTON_A); await _rede(["inauf", "urück", "Ja"]); ok(await _da("kai"), "Wieder am Kai"); await _w(60); ok(szene().party.leader().flach(szene().tore.treppe) < 3.0, "Ankunft an der Treppe"); ok(not szene()._npcs.has("bente") and szene()._npcs.has("hedda") and not szene()._npcs.has("sefka"), "Karsk ist unten, Hedda zaehlt an der Treppe")
## Der Markt mit einem fertigen Trupp nach den Regeln der spaeteren Kapitel: Ausbau, Gespraech, Rast, Speichern, Titel, Laden, Niederlage
func _stand() -> void:
	State.kapitel = "weite"; State.neues_spiel("schattengaenger", 1); State.aufnehmen("dorrin"); Gebiete.lade(); ok(await _da("markt"), "Markt geladen"); ok(await _bis(func() -> bool: return Game.talking, 300), "Iven spricht euch am Feuer an"); await _rede(["eingefallen", "lass es"]); ok(State.flags.has("feuer_markt") and State.plaetze >= 2, "Zweiter Platz offen")
	var me: Menu = szene().hud.menu; var n := 0; await _knopf(JOY_BUTTON_BACK); await _w(10); await _ausbau(me); await _knopf(JOY_BUTTON_B)
	ok(await _gehe("Mit dem Mönch sprechen"), "Weg zu Iven"); ok(not szene().party.in_fight() and not State.flags.has("markt_tot0"), "Bis zu Iven bleibt es ruhig"); await _knopf(JOY_BUTTON_A); ok(Game.talking, "Gespraech laeuft"); await _foto("iven")
	n = await _rede(["Gib mir das Licht"]); await _w(20)
	ok(n < 80 and not Game.talking, "Gespraech endet (%d Tastendruecke)" % n); ok(not "iven" in State.gruppe and szene().party.members.size() == 4, "Iven bleibt am Feuer"); ok(State.quests.get("lichter", 0) == 1, "Auftrag Laternen")
	ok(get_tree().get_nodes_in_group("team1").all(func(e: Actor) -> bool: return (is_equal_approx(e.staerke_f, 1.55 * szene().stufe_f) or is_equal_approx(e.staerke_f, 1.55 * szene().stufe_f * szene().rudel_f)) and is_equal_approx(e.max_hp, roundf(Abilities.UNITS[e.unit].hp * e.staerke_f)) and e.hp == e.max_hp), "Gegner passen zur Gruppe"); ok(get_tree().get_nodes_in_group("team1").filter(func(e: Actor) -> bool: return e.unit == "wattling").size() == 2, "Wattlinge kommen zu zweit")
	ok(Save.neuester() == "auto", "Automatisch gespeichert")
	# Rasten oeffnet das Lager
	ok(await _gehe("Rasten"), "Weg zum Lager"); await _knopf(JOY_BUTTON_A); await _w(5); n = await _rede(["ausruhen"]); await _w(10); ok(n < 80 and me.offen and me.am_lager, "Nach der Rast geht das Lagermenue auf")
	# Speichern auf Platz 1
	for i in 6: await _knopf(JOY_BUTTON_RIGHT_SHOULDER)
	ok(me.reiter == Menu.SYSTEM, "Reiter System"); await _w(5); ok(await _zu(me, "sp1"), "Speichern waehlbar"); await _knopf(JOY_BUTTON_A); await _foto("gespeichert")
	ok(not Save.daten("1").is_empty(), "Platz 1 geschrieben"); await _knopf(JOY_BUTTON_A); ok(me._frage != "", "Ueberschreiben fragt nach"); await _foto("frage"); await _knopf(JOY_BUTTON_B); ok(me._frage == "" and me.offen, "B bricht die Frage ab")
	var vor := State.to_dict(); var ort: Vector3 = szene().party.leader().global_position
	await _w(3); ok(await _zu(me, "y7"), "Zum Titelbild waehlbar"); await _knopf(JOY_BUTTON_A); await _w(3); await _ja(me)
	ok(await _bis(func() -> bool: return szene() is Ui, 300), "Zurueck am Titel"); await _w(10); ok(szene().hots.size() == 6, "Titel mit Fortsetzen und Laden"); await _foto("titel2")
	State.neues_spiel("glutweber"); ok(await _zu(szene(), "t2"), "Laden waehlbar"); await _knopf(JOY_BUTTON_A); await _w(5); await _foto("laden"); ok(await _zu(szene(), "l1"), "Platz 1 waehlbar"); await _knopf(JOY_BUTTON_A)
	ok(await _da("markt"), "Markt aus Spielstand"); await _w(60)
	var nach := State.to_dict(); for k: String in ["gruppe", "gold", "quests", "zustimmung", "grad"]: ok(JSON.stringify(vor[k]) == JSON.stringify(nach[k]), "Gleich nach dem Laden: %s" % k)
	for k: String in ["baum", "belegung", "xp", "attr"]: ok(JSON.stringify(vor.helden.held.get(k)) == JSON.stringify(nach.helden.held.get(k)), "Held gleich nach dem Laden: %s" % k)
	ok(szene().party.members.size() == 4 and szene().party.leader().global_position.distance_to(ort) < 1.5, "Vier Figuren am alten Ort"); ok(get_tree().get_nodes_in_group("benutzbar").filter(func(i: Interact) -> bool: return i.text == "Mit dem Mönch sprechen").size() == 1, "Iven steht genau einmal da"); await _foto("geladen")
	ok(not szene().party.in_fight(), "Nach dem Laden kein Kampf")
	# Niederlage: Tafel, A laedt den letzten Stand
	var stand: String = Save.daten("auto").gebiet; for a: Actor in szene().party.members.duplicate(): a.leide(99999.0, a, "zustand")
	ok(await _bis(func() -> bool: return szene().hud.banner != "", 400), "Tafel nach der Niederlage"); await _foto("niederlage"); await _knopf(JOY_BUTTON_A); await _w(5); ok(await _da(stand), "Letzter Stand geladen"); ok(szene().party.members.all(func(m: Actor) -> bool: return not m.is_dead()), "Alle stehen wieder")
## Versionsverlauf oeffnen, angebotenes Update zeigen, blaettern, schliessen
func _neuigkeiten(u: Ui, id: String) -> void:
	var ne: Neuigkeiten = u._news; ok(await _zu(u, id), "Neuigkeiten waehlbar"); await _knopf(JOY_BUTTON_A); await _w(5); ok(ne.offen and Update.version() in ne._blatt.get_parsed_text(), "Neuigkeiten offen, aktuelle Version steht drin"); await _foto("neuigkeiten_" + id)
	Update.neu = {"version": "9.9.9", "notizen": "## 9.9.9\n- **Probe** [b]", "url": "", "groesse": 118000000, "summe": ""}; Update.zustand = Update.NEUES; await _w(5)
	ok("• Probe [b]" in ne._blatt.get_parsed_text(), "Angebotene Version steht oben"); ok(ne.hots.any(func(h: Dictionary) -> bool: return h.id == "laden") != ne.im_spiel, "Installieren nur im Titelbild"); await _foto("update_" + id)
	Update.zustand = Update.FEHLER; Update.meldung = "Das Herunterladen hat nicht geklappt. Prüfe Verbindung und Speicherplatz und versuch es noch einmal."; await _foto("fehler_" + id); Update.zustand = Update.RUHE; Update.neu = {}
	await _knopf(JOY_BUTTON_B); await _w(3); ok(not ne.offen, "B schliesst die Neuigkeiten")
## Lautstaerke und Tastenbelegung nur mit dem Controller
func _einstellungen() -> void:
	var me: Menu = szene().hud.menu; await _knopf(JOY_BUTTON_START); await _w(5); ok(me.offen and me.reiter == Menu.SYSTEM, "Menuetaste oeffnet System"); await _foto("system"); await _neuigkeiten(me, "news"); ok(me.offen, "Menue bleibt nach den Neuigkeiten offen")
	var v: int = Game.laut.Musik; ok(await _zu(me, "vMusik"), "Musikregler waehlbar"); await _knopf(JOY_BUTTON_X); ok(Game.laut.Musik == v - 1, "Leiser"); await _knopf(JOY_BUTTON_A); ok(Game.laut.Musik == v, "Lauter")
	ok(await _zu(me, "tasten"), "Tasten waehlbar"); await _knopf(JOY_BUTTON_A); await _w(3); ok(me._belegen, "Belegung offen"); await _foto("tasten"); ok(await _zu(me, "bdodge"), "Ausweichen waehlbar"); await _knopf(JOY_BUTTON_A); ok(me._warte == "dodge", "Wartet auf Taste"); await _knopf(JOY_BUTTON_Y); await _w(15)
	ok(Game.belegt("dodge", true) == JOY_BUTTON_Y and Game.belegt("core", true) == JOY_BUTTON_B and Ui.taste("dodge") == "Y", "Ausweichen und Kernfaehigkeit getauscht"); await _foto("tasten_neu"); ok(me.offen and me._belegen, "Neue Taste loest nichts aus")
	await _knopf(JOY_BUTTON_Y); ok(not me._belegen and me.offen, "Neue Zuruecktaste gilt sofort"); Game.tasten_zurueck(); await _w(3); await _knopf(JOY_BUTTON_B); ok(not me.offen, "Menue zu")
## Abgeschlossene Ecke im Magazin: niemand bleibt dort stehen
func _ecke() -> void:
	State.neuer_anfang(1); State.aufnehmen("sefka"); State.gebiet = "archiv"; for f: String in ["archiv_begonnen", "schlag3", "magazin_offen"]: State.flags[f] = 1
	State.flags["pegel"] = 0; State.flags["pegel_folge"] = 1; for i in 40: State.flags["archiv_tot%d" % i] = 1
	Gebiete.lade(); ok(await _da("archiv"), "Archiv geladen"); await _w(60); var l: Actor = szene().party.leader(); var vor := l.global_position
	l.global_position = Vector3(20.8, -2.2, -0.6); await _w(90); ok(l.flach(vor) > 5.0, "Sitzt in der Ecke"); ok(await _bis(func() -> bool: return l.flach(vor) < 2.5, 300), "Kommt wieder heraus"); await _w(120); ok(l.flach(vor) < 2.5, "Und bleibt draussen")
	# Hinter den Faessern am Markt: kein Boden fuer Wege, aber Platz zum Stehen
	State.gebiet = "markt"; Gebiete.lade(); ok(await _da("markt"), "Markt geladen"); for i in 200: if Game.talking: await _rede([]); break
	else: await _w(1)
	l = szene().party.leader(); await _w(60); l.global_position = Vector3(-12.6, 0.2, -10.4); await _w(20); ok(l.flach(Vector3(-12.6, 0, -10.4)) < 1.2, "Steht hinter den Faessern"); _stick(Vector2(0.7, 0.7)); ok(await _bis(func() -> bool: return l.flach(Vector3(-12.2, 0, -10.2)) > 3.0, 500), "Kommt hinter den Faessern hervor, sobald er weiterwill"); _stick(Vector2.ZERO); ok(szene()._ausweg(szene().get_world_3d().navigation_map, l.global_position).distance_to(l.global_position) < 1.0, "Auf freiem Platz gibt es nichts zu retten")
	State.platz = {"x": -12.5, "z": -10.4}; Gebiete.lade(); ok(await _da("markt"), "In der Ecke gespeichert und geladen"); await _w(60); l = szene().party.leader(); ok(l.flach(Vector3(-12.5, 0, -10.4)) < 1.6, "Steht wieder in der Ecke"); _stick(Vector2(0.7, 0.7)); ok(await _bis(func() -> bool: return l.flach(Vector3(-12.2, 0, -10.2)) > 3.0, 500), "Kommt auch dann heraus"); _stick(Vector2.ZERO); State.kapitel = "weite"
## Von der Glocke ueber die Flucht in den Abspann und zurueck zur Entscheidung
func _finale() -> void:
	State.neues_spiel("klingenwacht", 1); State.gebiet = "turm"; for i in 21: State.flags["turm_tot%d" % i] = 1
	for f: String in ["turm_begonnen", "maren_frei", "seite_name", "aldis_ende", "konflikt", "einig"]: State.flags[f] = 1
	State.flags["harro_gab"] = 1; State.flags["marken_da"] = 1; State.flags["jonte_da"] = 1; State.flags["grete_gerettet"] = 1; State.quests["marken"] = 2; State.quests["lichter"] = 1; State.quests["kerze"] = 1; State.loese("kerze", "gehalten"); State.quests["marke"] = 1; State.loese("marke", "gebrochen")
	State.aufnehmen("maren"); Gebiete.lade(); ok(await _da("turm"), "Turm geladen"); ok(Musik.jetzt == "turm" and Musik._pl.playing, "Musik im Turm"); var l: Actor = szene().party.leader(); for a: Actor in szene().party.members: a.global_position = Vector3(-26, 7.4, -1) + Vector3(randf(), 0, randf())
	await _w(20); ok(await _gehe("Vor die Glocke treten"), "Weg zur Glocke"); ok(l == szene().party.leader(), "Gleiche Figur"); Save.schreiben("wende"); await _knopf(JOY_BUTTON_A); await _foto("glocke"); var n := await _rede(["Beide Zeilen", "beide Zeilen", "„"]); ok(n < 80, "Entscheidung endet")
	ok(await _da("flut"), "Flucht geladen"); ok(Musik.jetzt == "flucht", "Musik der Flucht"); ok(State.flags.get("ausgang", 0) == 3 and State.held().name == "Ohne Namen", "Name ist fort"); ok(await _bis(func() -> bool: return Game.talking, 300), "Flucht beginnt"); await _rede([]); szene().welle = szene().party.leader().global_position.x + 5.0; await _foto("welle")
	var hl: Actor = szene().party.leader(); szene().welle = hl.global_position.x - 1.5; await _w(20); ok(hl.hp < hl.max_hp and not hl.is_dead(), "Die Flut trifft, toetet aber nicht sofort"); szene().welle = -204.0
	for a: Actor in szene().party.members: a.global_position = Vector3(-216, szene().hoehe(-216, 0) + 0.6, randf() * 2.0 - 1.0)
	_stick(Vector2(-0.7, -0.7)); ok(await _bis(func() -> bool: return Game.talking, 900), "Oben angekommen"); _stick(Vector2.ZERO); ok(await _bis(func() -> bool: return szene().hud.dialog.d != null and szene().hud.fade < 0.02, 600), "Die Abrechnung beginnt"); ok(szene().party.members.all(func(a: Actor) -> bool: return a.global_position.y > 4.0), "Alle oben auf dem Kai"); await _w(30); await _foto("oben"); await _rede([])
	ok(await _bis(func() -> bool: return szene() != null and szene().name == "Abspann", 600), "Abspann"); var ab: Control = szene(); ok(Musik.jetzt == "abspann", "Musik im Abspann"); await _w(30); var z := 0
	while ab._i < ab._s.size() and z < 20: z += 1; await _w(30); await _foto("abspann%d" % z); await _knopf(JOY_BUTTON_A)
	ok(z == 3, "%d Seiten Abspann" % z); await _w(60); await _foto("abrechnung"); await _knopf(JOY_BUTTON_A); await _w(330); await _foto("abspann_ende"); ok(3 in ab.gesehen(), "Ausgang gemerkt"); ok(Save.neuester() == "auto" and Save.daten("auto").gebiet == "turm", "Fortsetzen fuehrt vor die Glocke"); ok(await _zu(ab, "wende"), "Neu entscheiden waehlbar"); await _knopf(JOY_BUTTON_A); ok(await _da("turm"), "Zurueck vor der Glocke"); ok(not State.flags.has("ausgang") and State.held().name != "Ohne Namen", "Entscheidung wieder offen")
func _da(g: String) -> bool: var r := await _bis(func() -> bool: return szene() is Gebiet and szene().id == g and szene().party != null and szene().hud.fade < 0.05, 900); await _w(20); return r
func _ja(me: Menu) -> void: ok(await _zu(me, "f1"), "Ja waehlbar"); await _knopf(JOY_BUTTON_A)
## Ausruestung: einen Ring gezielt auf den rechten Platz legen, ablegen, wieder direkt anlegen
func _ausruestung(me: Menu) -> void:
	State.beutel.clear(); for id: String in ["salzring", "salzring", "suedwester"]: State.beutel.append(Items.schlicht(id) if Items.Dinge.BASIS.has(id) else Items.wuerfle(State.rng, 1, State.waffentypen(), 0.0))
	var h := State.held(); h.ausr.erase("ring1"); h.ausr.erase("ring2"); h.geaendert(); State.geaendert.emit()
	for i in 2: await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _w(4)
	ok(me.reiter == 2 and me.fokus.begins_with("s"), "Reiter Ausruestung beginnt auf einem Platz (%s)" % me.fokus); await _foto("ausruestung")
	ok(await _zu(me, "sring2"), "Rechter Ring waehlbar"); await _knopf(JOY_BUTTON_A); await _w(3); ok(me._platz == "ring2" and me.fokus == "i0" and me._beutelliste().size() == 2, "Platz gewaehlt, Beutel zeigt nur Ringe"); await _foto("ausruestung_ring")
	await _knopf(JOY_BUTTON_B); await _w(3); ok(me.offen and me._platz == "" and me.fokus == "sring2", "Zurueck hebt nur die Platzwahl auf")
	await _knopf(JOY_BUTTON_A); await _w(3); await _knopf(JOY_BUTTON_A); await _w(3); ok(h.ausr.has("ring2") and not h.ausr.has("ring1") and me._platz == "", "Ring liegt am rechten Platz"); ok(State.beutel.size() == 2, "Beutel ist leerer")
	await _knopf(JOY_BUTTON_X); await _w(3); ok(not h.ausr.has("ring2") and State.beutel.size() == 3, "Ring abgelegt")
	ok(await _zu(me, "i0"), "Beutel erreichbar"); await _knopf(JOY_BUTTON_Y); await _w(3); ok(State.beutel.size() == 3, "Ordnen verliert nichts"); var n: String = State.beutel[int(me.fokus.substr(1))].slot; await _knopf(JOY_BUTTON_A); await _w(3); ok(State.beutel.size() == 2 and h.ausr.values().any(func(it: Dictionary) -> bool: return it.slot == n), "Direkt angelegt: " + n)
	ok(await _zu(me, "f1"), "Filter erreichbar"); await _knopf(JOY_BUTTON_A); await _w(3); ok(me._filter == 1 and me._beutelliste().is_empty(), "Filter Waffen zeigt nur Waffen"); me._filter = 0
## Ausbau: aus der Mitte des Baums oeffnen, einen Knoten lernen, vergessen, zurueck. Danach ist alles wie vorher
func _ausbau(me: Menu) -> void:
	var h := State.held(); var s: String = h.belegung.attack; var frei := h.punkte_frei(); var gold := State.gold; State.gold = 20; ok(frei >= 2, "Punkte fuer den Ausbau da")
	me.baum.zeiger = h.tree().nodes[SkillTree.MITTE].pos; me.baum.ziel = SkillTree.MITTE; await _w(6); await _knopf(JOY_BUTTON_A); await _w(4); ok(me.ausbau.offen and me.ausbau.s == s, "Ausbau des Grundangriffs offen"); await _foto("ausbau")
	await _knopf(JOY_BUTTON_A); await _w(3); ok(h.ausbau_punkte(s) == 2 and h.punkte_frei() == frei - 2, "Knoten gelernt (%d Punkte)" % h.ausbau_punkte(s))
	var f: String = me.ausbau.fokus; await _knopf(DP[Vector2.RIGHT]); await _w(3); ok(me.ausbau.fokus != f, "Steuerkreuz wechselt den Knoten"); ok(await _zu(me.ausbau, f), "Zurueck auf dem Knoten")
	await _knopf(JOY_BUTTON_Y); await _w(3); ok(h.ausbau_punkte(s) == 0 and h.punkte_frei() == frei and State.gold == 15, "Knoten vergessen, 5 Gold bezahlt")
	await _knopf(JOY_BUTTON_B); await _w(4); ok(not me.ausbau.offen and me.offen and me.reiter == 0, "Zurueck fuehrt in den Baum, das Menue bleibt offen"); State.gold = gold
	await _knopf(JOY_BUTTON_RIGHT_SHOULDER); await _w(4); await _knopf(JOY_BUTTON_X); await _w(4); ok(me.reiter == 1 and me.ausbau.offen, "Ausbau aus dem Reiter Faehigkeiten"); await _knopf(JOY_BUTTON_B); await _w(4); await _knopf(JOY_BUTTON_LEFT_SHOULDER); await _w(4); ok(me.reiter == 0 and me.offen, "Wieder im Baum")
