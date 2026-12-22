extends "res://tests/pruefer.gd"
## Ganzer Ablauf nur mit Controller-Eingaben: Titel, Klassenwahl, Gespraech, Beitritt, Baum, Speichern, Titel, Fortsetzen, Laden.
const DP := {Vector2.LEFT: JOY_BUTTON_DPAD_LEFT, Vector2.RIGHT: JOY_BUTTON_DPAD_RIGHT, Vector2.UP: JOY_BUTTON_DPAD_UP, Vector2.DOWN: JOY_BUTTON_DPAD_DOWN}
var foto := ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Save.probe_ordner()
	var a := OS.get_cmdline_user_args(); if a.size() > 0: foto = a[0]; get_window().size = Vector2i(1280, 800)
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
	for i in 900:
		var m := szene(); var p: Party = m.party
		if p.nah != null and p.nah.text == ziel: _stick(Vector2.ZERO); await _w(10); return true
		for q: Interact in get_tree().get_nodes_in_group("benutzbar"):
			if q.text == ziel: var d := (q.global_position - p.leader().global_position).rotated(Vector3.UP, -get_viewport().get_camera_3d().global_rotation.y); _stick(Vector2(d.x, d.z).normalized())
		await _w(1)
	_stick(Vector2.ZERO); return false
## Spricht bis zum Ende. Antworten, deren Text einen der Wuensche enthaelt, werden bevorzugt.
func _rede(wunsch: Array) -> int:
	var b: DialogBox = szene().hud.dialog; var n := 0
	while b.d != null and n < 80:
		n += 1
		if not b._wahl.is_empty() and b._lauf >= str(b._z.text).length():
			for k in b._wahl.size(): if wunsch.any(func(s: String) -> bool: return s in b._wahl[k].text): ok(await _zu(b, "a%d" % k), "Antwort %d waehlbar" % k); break
		await _knopf(JOY_BUTTON_A)
	return n
func _lauf() -> void:
	get_tree().change_scene_to_file("res://ui/title.tscn"); await _w(10)
	ok(szene() is Ui and szene().hots.size() == 2, "Titel ohne Spielstand: Neues Spiel, Beenden"); await _foto("titel")
	await _knopf(JOY_BUTTON_A); ok(szene()._stufe == 1, "Klassenwahl offen"); await _w(3); ok(await _zu(szene(), "k1"), "Zweite Klasse waehlbar"); await _foto("klassen")
	await _knopf(JOY_BUTTON_A); await _foto("grad"); ok(szene()._stufe == 2 and szene().fokus == "g1", "Schwierigkeit offen, Mitte gewaehlt"); await _knopf(JOY_BUTTON_A)
	ok(await _bis(func() -> bool: return szene() != null and "party" in szene() and szene().party != null, 600), "Markt geladen"); await _w(150)
	ok(State.held().klasse == "schattengaenger" and State.gruppe == ["held", "hedda", "sefka"], "Start als Schattengaenger zu dritt"); await _foto("start")
	# Baum: ersten Weg lernen
	await _knopf(JOY_BUTTON_BACK); var me: Menu = szene().hud.menu; ok(me.offen and me.reiter == 0 and get_tree().paused, "Gruppenmenue offen, Spiel steht"); await _w(10)
	var frei := State.held().punkte_frei(); var gross := State.held().baum.size()
	for i in 3: await _knopf(JOY_BUTTON_DPAD_UP); await _w(4)
	await _knopf(JOY_BUTTON_A); var kosten := frei - State.held().punkte_frei()
	ok(kosten > 0 and State.held().baum.size() == gross + kosten, "Weg im Baum gelernt (%d Punkte)" % kosten)
	print("   gelernt: ", me.baum.ziel, " Kosten ", kosten, ", frei ", State.held().punkte_frei(), ", Belegung ", State.held().belegung); await _foto("baum_neu")
	await _knopf(JOY_BUTTON_B); ok(not me.offen and not get_tree().paused, "Menue zu, Spiel laeuft")
	# Gespraech und Beitritt
	ok(await _gehe("Mit dem Mönch sprechen"), "Weg zu Iven"); ok(not szene().party.in_fight() and not State.flags.has("tot0"), "Bis zu Iven bleibt es ruhig"); await _knopf(JOY_BUTTON_A); ok(Game.talking, "Gespraech laeuft"); await _foto("iven")
	var n := await _rede(["Wunden", "Einverstanden"]); await _w(20)
	ok(n < 80 and not Game.talking, "Gespraech endet (%d Tastendruecke)" % n); ok("iven" in State.gruppe and szene().party.members.size() == 4, "Iven kaempft mit"); ok(State.quests.get("lichter", 0) == 1, "Auftrag Laternen")
	ok(get_tree().get_nodes_in_group("team1").all(func(e: Actor) -> bool: return is_equal_approx(e.staerke_f, 1.55) and is_equal_approx(e.max_hp, roundf(Abilities.UNITS[e.unit].hp * 1.55)) and e.hp == e.max_hp), "Gegner ziehen beim Beitritt nach")
	ok(Save.neuester() == "auto", "Automatisch gespeichert")
	# Rasten oeffnet das Lager
	ok(await _gehe("Rasten"), "Weg zum Lager"); await _knopf(JOY_BUTTON_A); await _w(5); n = await _rede(["ausruhen"]); await _w(10); ok(n < 80 and me.offen and me.am_lager, "Nach der Rast geht das Lagermenue auf")
	# Speichern auf Platz 1
	for i in 5: await _knopf(JOY_BUTTON_RIGHT_SHOULDER)
	ok(me.reiter == 5, "Reiter System"); await _w(5); ok(await _zu(me, "sp1"), "Speichern waehlbar"); await _knopf(JOY_BUTTON_A); await _foto("gespeichert")
	ok(not Save.daten("1").is_empty(), "Platz 1 geschrieben"); await _knopf(JOY_BUTTON_A); ok(me._frage != "", "Ueberschreiben fragt nach"); await _foto("frage"); await _knopf(JOY_BUTTON_B); ok(me._frage == "" and me.offen, "B bricht die Frage ab")
	var vor := State.to_dict(); var ort: Vector3 = szene().party.leader().global_position
	await _w(3); ok(await _zu(me, "y5"), "Zum Titelbild waehlbar"); await _knopf(JOY_BUTTON_A); await _w(3); await _ja(me)
	ok(await _bis(func() -> bool: return szene() is Ui, 300), "Zurueck am Titel"); await _w(10); ok(szene().hots.size() == 4, "Titel mit Fortsetzen und Laden"); await _foto("titel2")
	State.neues_spiel("glutweber"); ok(await _zu(szene(), "t2"), "Laden waehlbar"); await _knopf(JOY_BUTTON_A); await _w(5); await _foto("laden"); ok(await _zu(szene(), "l1"), "Platz 1 waehlbar"); await _knopf(JOY_BUTTON_A)
	ok(await _bis(func() -> bool: return szene() != null and "party" in szene() and szene().party != null, 600), "Markt aus Spielstand"); await _w(60)
	var nach := State.to_dict(); for k: String in ["gruppe", "gold", "quests", "zustimmung", "grad"]: ok(JSON.stringify(vor[k]) == JSON.stringify(nach[k]), "Gleich nach dem Laden: %s" % k)
	for k: String in ["baum", "belegung", "xp", "attr"]: ok(JSON.stringify(vor.helden.held.get(k)) == JSON.stringify(nach.helden.held.get(k)), "Held gleich nach dem Laden: %s" % k)
	ok(szene().party.members.size() == 4 and szene().party.leader().global_position.distance_to(ort) < 1.5, "Vier Figuren am alten Ort"); ok(get_tree().get_nodes_in_group("benutzbar").all(func(i: Interact) -> bool: return i.text != "Mit dem Mönch sprechen"), "Iven steht nicht doppelt da"); await _foto("geladen")
	ok(not szene().party.in_fight(), "Nach dem Laden kein Kampf")
	Save.probe_weg(); fertig("ABLAUF")
func _ja(me: Menu) -> void: ok(await _zu(me, "f1"), "Ja waehlbar"); await _knopf(JOY_BUTTON_A)
