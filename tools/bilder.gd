extends Node
## Bildschirmfotos aller Fenster. Aufruf: -- --klasse x --bilder <ordner> [--groesse 1920x1080] [--maus] [--weitere]: zweite Haelfte der Fenster, [--gegner]: Zeichen und Hinweise im Kampf, [--nur beutel]: nur Ausruestung und Laden, [--nur ausbau]: Ausbau der Faehigkeiten
var out := ""
var m: Node3D
var pad := true
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = get_parent(); var a := OS.get_cmdline_user_args(); out = a[a.find("--bilder") + 1]; var g := a.find("--groesse"); get_window().size = Vector2i(1280, 800) if g < 0 else Vector2i(int(a[g + 1].get_slice("x", 0)), int(a[g + 1].get_slice("x", 1))); pad = not "--maus" in a; Game.using_pad = pad; _lauf()
func _w(n: int) -> void: for i in n: await get_tree().process_frame
func _baum(id: String) -> void:
	var b: TreeView = m.hud.menu.baum; b.ziel = id; b.zeiger = b.h.tree().nodes[id].pos; await _w(90); b.ziel = id; b.zeiger = b.h.tree().nodes[id].pos
func _foto(n: String) -> void: Game.using_pad = pad; await _w(6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)
func _lauf() -> void:
	if "erzaehlung" in OS.get_cmdline_user_args(): await _erzaehlung(); Save.probe_weg(); get_tree().quit(); return
	if "prolog" in OS.get_cmdline_user_args(): await _w(90); await _prolog(); Save.probe_weg(); get_tree().quit(); return
	State.kapitel = "weite"; await _w(90); for u: String in ["iven", "dorrin"]: State.aufnehmen(u)
	if "--gegner" in OS.get_cmdline_user_args(): await _gegner(); Save.probe_weg(); get_tree().quit(); return
	State.gib_xp(700); State.quest("lichter", 1); State.stimme("sefka", 12); State.stimme("hedda", -10)
	await _w(400 if not "--weitere" in OS.get_cmdline_user_args() and not "--nur" in OS.get_cmdline_user_args() else 10)
	for i in 17: State.gib_item(Items.wuerfle(State.rng, 1 + i % 5, State.waffentypen(), 60.0))
	State.gib_item(Items.einzel("siebenschlag")); State.anlegen(State.held(), State.beutel.size() - 1); State.gib_item(Items.einzel("taufkleid")); var h := State.held()
	h.nimm("a0_s2"); h.nimm("a1_l5"); State.helden.sefka.regeln = [{"wenn": "ziel_3", "dann": "skill2"}, {"wenn": "ich_50", "dann": "rueckzug"}]; State.geaendert.emit()
	var teil := OS.get_cmdline_user_args(); if "ausbau" in teil: await _ausbau(); Save.probe_weg(); get_tree().quit(); return
	if "--nur" in teil: await _beutel(); Save.probe_weg(); get_tree().quit(); return
	if "--weitere" in teil: await _w(30); await _weitere(); Save.probe_weg(); get_tree().quit(); return
	await _w(60); await _foto("welt"); var me: Menu = m.hud.menu; me.oeffne(0); await _w(4); me.baum.zoom = TreeView.MIN; me.baum.zeiger = h.tree().nodes["mitte"].pos; await _w(60); await _foto("baum_ganz")
	me.baum.zoom = 0.85; await _baum("syn0"); await _foto("baum_synergie"); await _baum("a2_s3"); await _foto("baum_ende")
	me.baum.zoom = 0.42; await _baum("mitte"); await _foto("baum_mitte"); me.baum.filter = "schutz"; await _foto("baum_filter"); me.baum.filter = ""; me.baum.zoom = 1.1; await _baum("a4_rl"); await _foto("baum_nah")
	me.wer = 1; await _w(3); me.baum.zoom = TreeView.MIN; await _w(60); await _foto("baum_hedda"); me.baum.zoom = 0.7; await _baum("a3_s2"); await _foto("baum_hedda_nah")
	me.wer = 3; await _w(3); me.baum.zoom = TreeView.MIN; await _w(60); await _foto("baum_iven"); me.wer = 0
	for q: Array in [[1, "skills", "pcore"], [2, "beutel", "i17"], [3, "taktik", "d0"], [4, "auftraege", ""], [6, "system", ""]]: me.reiter = q[0]; me.fokus = q[2]; if q[0] == 3: me.wer = 2
	me.reiter = 1; me.wer = 0; me.fokus = "pcore"; await _foto("skills"); me.reiter = 2; await _w(4); me.fokus = "i%d" % (State.beutel.size() - 1); await _foto("beutel"); me.reiter = 3; me.wer = 2; await _w(4); me.fokus = "d0"; await _foto("taktik"); me.reiter = 4; await _w(4); me.fokus = "qlichter"; await _foto("auftraege"); _tagebuch(); me.fokus = "qmarkt"; await _foto("auftrag_haupt"); me.fokus = "q" + Menu.JOURNAL; await _foto("journal"); me.reiter = Menu.KARTE; me.fokus = ""; await _w(20); await _foto("karte"); me.reiter = Menu.SYSTEM; me.fokus = ""; await _foto("system"); me.schliesse()
	await _w(10); m._rede("kiste", null); await _w(120); for i in 3: await _w(2); if m.hud.dialog._wahl.is_empty(): m.hud.dialog._weiter()
	for i in 4: if m.hud.dialog._wahl.is_empty(): m.hud.dialog._weiter()
	await _w(60); await _foto("gespraech"); Save.probe_weg(); get_tree().quit()
## Titelkarte, Ziele, Versprechen, Wortwechsel und Gespraech. Aufruf mit --stand <Datei> aus dem Geschichtenbot
func _erzaehlung() -> void:
	await _w(20); await _foto("e_karte"); await _w(300)
	for i in 200: if Game.talking: m.hud.dialog._weiter() if m.hud.dialog._wahl.is_empty() else m.hud.dialog.waehle(0); await _w(2)
	for q: String in ["kerze", "marken", "lichter", "marke"]: if not State.quests.has(q): State.quest(q, 1)
	State.loese("lichter", "anders"); await _w(400); await _foto("e_ziele"); m.hud.murmle(Unterwegs.D[0][5]); await _w(30); await _foto("e_murmel")
	var me: Menu = m.hud.menu; me.oeffne(4); await _w(6)
	for q: String in ["marken", "kerze", "lichter", "abstieg"]: me.fokus = "q" + q; await _foto("e_seite_" + q)
	me.schliesse(); await _w(10); m._rede("feuer", null); await _w(20); for i in 2: m.hud.dialog._weiter()
	await _foto("e_gespraech"); m._ereignis("schlag4") if m.id == "archiv" else null; m.hud.dialog._springe("ende")
## Baum im Nebel, verschlossene Plaetze, feste Funde und Waren. Nur Hauptfigur und Sefka, wie am Ende des Prologs
func _prolog() -> void:
	State.kapitel = "prolog"; State.entlassen("hedda"); for h: Hero in State.helden.values(): h.xp = 0; h.vergiss_alles()
	var me: Menu = m.hud.menu; var x := State.held(); State.geaendert.emit(); await _w(120); await _foto("p_welt"); me.oeffne(0); await _w(60); await _foto("p_baum_leer"); me.baum.zoom = 0.36; await _baum("mitte"); await _foto("p_baum_nebel"); me.baum.zoom = 0.7; await _baum("a0_l6"); await _foto("p_baum_nebel2"); me.baum.zoom = 0.85; me.reiter = 1; me.fokus = "pskill2"; await _foto("p_plaetze_zu")
	State.oeffne_platz(1); x.nimm("a0_s1"); State.oeffne_platz(2); State.gib_xp(500); x.nimm("a1_s1"); me.reiter = 0; await _w(4); await _baum("a2_s1"); await _foto("p_baum_platz"); await _baum("a0_l6"); await _foto("p_baum_rand"); me.baum.zoom = 1.0; await _baum("a0_s1"); await _foto("p_baum_nah")
	me.reiter = 1; me.fokus = "pskill1"; await _foto("p_plaetze_offen"); me.fokus = "pult"; await _foto("p_platz_ult")
	for id: String in Items.Dinge.FUNDE: if Items.Dinge.FUNDE[id][1] != "waffe": State.gib_item(Items.einzel(id))
	State.gib_stueck("zoll"); me.reiter = 2; await _w(6); for i in State.beutel.size(): if State.beutel[i].get("einzel", "") == "siebenklang": me.fokus = "i%d" % i
	await _foto("p_siebenklang"); me.fokus = "i%d" % (State.beutel.size() - 1); await _foto("p_fund"); me.schliesse(); State.beutel.clear(); State.gold = 60; State.waren = {}; m.hud.handel.oeffne("ollo", m.party); await _w(6); m.hud.handel.fokus = "k0"; await _foto("p_laden")

## Ein Tagebuch, wie es nach dem Kai und dem halben Markt aussieht
func _tagebuch() -> void:
	State.quests = {"abstieg": 5, "kerze": 3, "sechs": 2, "vater": 2, "markt": 1, "lichter": 1, "marke": 1}; Journal.nachtragen(); Journal.antwort("grete", "Die Marke gehört dir. Geh hinauf, solange du kannst."); State.stimme("hedda", 3); State.stimme("iven", 4); State.stimme("sefka", -2); Journal.gespraech_aus(); Journal.gefaehrte("iven", true); Journal.sieg("schlickfresser")
func _beutel() -> void:
	var me: Menu = m.hud.menu; for e: String in ["panzer", "deichkanone", "siebenschlag"]: if Items.EINZEL.has(e): State.gib_item(Items.einzel(e))
	me.oeffne(2); await _w(20); await _foto("ausr_figur"); var arten := {}
	for i in State.beutel.size(): if Items.passt(State.beutel[i], State.held()) and State.beutel[i].werte.size() > 1: arten[State.beutel[i].slot] = i
	for s: String in arten: me.fokus = "i%d" % arten[s]; await _foto("ausr_" + s)
	for i in State.beutel.size(): if not Items.passt(State.beutel[i], State.held()): me.fokus = "i%d" % i; await _foto("ausr_unpassend"); break
	me.fokus = "sring2"; me._waehle_platz("ring2"); await _foto("ausr_ring2"); me._platz = ""; me.wer = 1; me.fokus = "shaupthand"; await _w(10); await _foto("ausr_hedda"); me.fokus = "akraft"; await _foto("ausr_attribut"); me.schliesse()
	State.gold = 90; m.hud.handel.oeffne("ollo", m.party); m.hud.handel.fokus = "k1"; await _foto("laden"); m.hud.handel.fokus = "k4"; await _foto("laden2"); m.hud.handel.fokus = "v2"; await _foto("laden_beutel"); m.hud.handel.fokus = "t"; await _foto("laden_trank"); m.hud.handel.schliesse()
func _ausbau() -> void:
	var me: Menu = m.hud.menu; var h: Hero = State.held(); h.vergiss_alles(); h.xp = 99999; h.bonus_punkte = 2; h.nimm("a0_s2"); var kern: String = h.belegung.core; var g: String = h.belegung.attack
	me.oeffne(1); await _w(5); me._baue_aus(kern); await _w(4); await _foto("ausbau_leer")
	for k: String in ["a0", "a1", "b0"]: h.baue_aus(kern, k)
	me.ausbau.fokus = "b1"; await _foto("ausbau_ebene2"); me.ausbau.fokus = "a2"; await _foto("ausbau_ebene1"); h.baue_aus(kern, "b1"); var um := Ausbau.ebene(kern, 3); me.ausbau.fokus = um[0].id; await _foto("ausbau_offen"); h.baue_aus(kern, um[0].id); await _foto("ausbau_um"); me.ausbau.fokus = um[1].id; await _foto("ausbau_andere")
	me.ausbau.schliesse(); for k: String in ["a0", "a1", "b0"]: h.baue_aus(g, k)
	me.reiter = 1; me.fokus = "pcore"; await _foto("ausbau_reiter"); me.reiter = 0; await _w(3); me.baum.zoom = 0.85; await _baum("a0_s1"); await _foto("ausbau_baum"); await _baum("mitte"); await _foto("ausbau_mitte")
	# die laengsten Namen und die meisten Zahlen
	var viel := ["", 0]; var name_ := ["", 0]; var dreier := ""; h.ausbau = {}
	for s: String in h.tree().nodes.values().map(func(k: Dictionary) -> String: return k.skill).filter(func(s: String) -> bool: return s != ""):
		var n := Texts.werte(h.wirksam(s), 13.0).size(); if n > viel[1]: viel = [s, n]
		if Abilities.D[s].name.length() > name_[1]: name_ = [s, Abilities.D[s].name.length()]
		if Ausbau.ebene(s, 3).size() == 3: dreier = s
	for s: String in [viel[0], name_[0], dreier]:
		for id: String in h.tree().nodes: if h.tree().nodes[id].skill == s: h.vergiss_alles(); h.nimm(id)
		var u := Ausbau.ebene(s, 3); h.ausbau[s] = ["a0", "a1", "a2", "b0", "b1", u[-1].id]; me._baue_aus(s); me.ausbau.fokus = u[-1].id; await _foto("ausbau_" + s); me.ausbau.schliesse()
	me.wer = 1; await _w(3); var x: Hero = me.h(); me._baue_aus(x.belegung.skill1 if x.belegung.get("skill1", "") != "" else x.belegung.core); await _foto("ausbau_hedda")
func _weitere() -> void:
	await _w(5); Game.tactical = true; await _w(20); await _foto("taktikpause"); Game.tactical = false
	for e: Actor in m.party.leader().foes(): if e.d.get("boss", false):
		var wo: Vector3 = m.party.leader().global_position; for a: Actor in m.party.members: a.global_position = e.global_position + Vector3(4, 0.2, 2)
		await _w(70); await _foto("boss"); for a: Actor in m.party.members: a.global_position = wo
		await _w(5); break
	State.gold = 90; m.hud.handel.oeffne("ollo", m.party); m.hud.handel.fokus = "k1"; await _foto("laden"); m.hud.handel.fokus = "v2"; await _foto("laden_beutel"); m.hud.handel.schliesse()
	var l := Lizenz.new(); m.hud.add_child(l); l.oeffne(); await _foto("lizenz"); l.queue_free(); Game.menu_open = false
	var me: Menu = m.hud.menu; me.oeffne(Menu.SYSTEM); await _w(3); me._belegen = true; await _foto("tasten"); me._belegen = false; me.frage("Wirklich zum Titelbild? Nicht Gespeichertes geht verloren.", func() -> void: pass); await _foto("frage"); me._frage = ""; me.schliesse()
	m.hud.banner = "Die Flut holt euch"; m.hud.hint = "Drücke eine Taste, um am letzten Lager weiterzumachen."; await _foto("niederlage"); m.hud.banner = ""
	m.hud.titel = "Laternenkai"; m.hud.untertitel = "Varn, am Abend vor der Langen Ebbe"; m.hud.gemaelde = "kai"; m.hud.set_process(false); m.hud.fade = 1.0; m.hud.queue_redraw(); await _foto("uebergang")
	name = "Bilder"; reparent(get_tree().root); State.flags["ausgang"] = 3; Save.schreiben("1"); get_tree().change_scene_to_file("res://ui/title.tscn"); await _w(30); var t: Node = get_tree().current_scene; await _foto("titel")
	for i in [1, 3, 2]: t._stufe = i; t.fokus = ""; await _foto("titel%d" % i)
	t._news.oeffne(); await _w(10); await _foto("neuigkeiten"); get_tree().change_scene_to_file("res://ui/abspann.tscn"); await _w(90); await _foto("abspann"); t = get_tree().current_scene; t._i = t._s.size(); t._t = 0.0; await _w(90); await _foto("abspann_ende")
## Eigenschaften der Gegner am Balken, in der Pause und beim Boss, dazu Hinweise, Niederlage und Schwierigkeitswahl
func _stelle(p: Vector3) -> void: var i := 0; for a: Actor in m.party.members: a.global_position = p + Vector3(-(i % 2) * 1.2, 0.2, (i / 2) * 1.1); i += 1; m.party._cam_at = p
func _zeige(e: Actor, n: String) -> void: if is_instance_valid(e) and not e.is_dead(): m.party.cursor = e.global_position; await _w(25); await _foto(n)
func _gegner() -> void:
	State.gib_xp(560); var p: Party = m.party; _stelle(Vector3(21.4, 0.4, 2.4)); m._schar(["wattling", 22.6, 5.6], ["wattling", 23.4, 5.4], false, -1); await _w(70)
	for k in 3: await _foto("kampf%d" % k); await _w(28)
	Game.tactical = true; await _w(20); var da := {}; for e: Actor in p.leader().foes(): if e.alert: da[e.unit] = e
	await _foto("pause_leer"); for u: String in da: await _zeige(da[u], "pause_" + u)
	m.hud.lehre = ""; await _zeige(da.values()[0], "pause_ohne_hinweis"); Game.tactical = false
	for e: Actor in p.leader().foes(): if e.unit != "zoellner": e.leide(99999.0, p.leader(), "zustand")
	for a: Actor in p.members: a.revive(1.0)
	var z: Actor = m.zoellner; _stelle(z.global_position + Vector3(-3.0, 0.2, 2.0)); m._angesprochen = true; await _w(60); z.invuln = 0.0; z.alert = true; z.setze("brand", 9.0, p.leader()); z.setze("nass", 9.0, p.leader()); await _w(80); await _foto("boss"); Game.tactical = true; await _zeige(z, "pause_boss"); Game.tactical = false
	z.brich(); await _w(20); await _foto("boss_gebrochen"); m.hud.lehre = Lehre._punkte(); await _w(5); await _foto("hinweis_punkte"); m.hud.lehre = ""
	m.hud.banner = "Die Flut nimmt euch"; m.hud.hint = "Letzten Stand laden: " + m.hud.glyph("interact"); m.hud.rat = Lehre.rat(); await _foto("niederlage"); m.hud.banner = ""
	name = "Bilder"; reparent(get_tree().root); get_tree().change_scene_to_file("res://ui/title.tscn"); await _w(30); var t: Node = get_tree().current_scene
	for i in 3: t._stufe = 1; t.fokus = "g%d" % i; await _foto("stufe%d" % i)
