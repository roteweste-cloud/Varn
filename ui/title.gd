extends Ui
## Titelbild, Schwierigkeit und davor der Charakterbau.
var _stufe := 0
var _neu := ""
var _t := 0.0
var _ausg := []
var _news := Neuigkeiten.new()
var bau := Charakterbau.new()
var _grad := 1
func _ready() -> void:
	super(); mouse_filter = MOUSE_FILTER_IGNORE; Game.menu_open = false; Game.talking = false; get_tree().paused = false
	var a := OS.get_cmdline_user_args(); var i := a.find("--klasse") if not get_tree().root.has_node("Bilder") else -1
	if "--bot" in a or "--stand" in a or i >= 0: Save.probe_ordner()
	var gr := int(a[a.find("--grad") + 1]) if "--grad" in a else 1
	if "--kraft" in a: Kapitel.probe = float(a[a.find("--kraft") + 1])
	if "--stand" in a: if State.from_dict(JSON.parse_string(FileAccess.get_file_as_string(a[a.find("--stand") + 1]))): _los.call_deferred(); return   # Bot: ab einem mit --sichere abgelegten Stand
	if "--kampagne" in a:   # Bot: ab dem Morgen nach dem Prolog
		State.neuer_anfang(gr, {"klasse": a[i + 1]} if i >= 0 else {}); State.aufnehmen("sefka"); State.plaetze = 1; State.gib_xp(900)
		for f: String in ("ausgang=1,marke,peilung_x," + (a[a.find("--flag") + 1] if "--flag" in a else "")).split(",", false): State.flags[f.get_slice("=", 0)] = int(f.get_slice("=", 1)) if "=" in f else 1
		State.nach_westen(); _los.call_deferred(); return
	if "--geschichte" in a: State.neuer_anfang(gr, {"klasse": a[i + 1]} if i >= 0 else {}); if "--herkunft" in a: State.herkunft = a[a.find("--herkunft") + 1]
	if "--geschichte" in a: _los.call_deferred()
	elif "--bot" in a or i >= 0:
		State.neues_spiel(a[i + 1] if i >= 0 else "klingenwacht", gr, not "--nackt" in a); var g := a.find("--gebiet"); if g >= 0: State.gebiet = a[g + 1]
		if "--flag" in a: for f: String in a[a.find("--flag") + 1].split(","): State.flags[f.get_slice("=", 0)] = int(f.get_slice("=", 1)) if "=" in f else 1
		_los.call_deferred()
	add_child(bau); bau.fertig.connect(func(b: Dictionary) -> void: State.neuer_anfang(_grad, b); _los()); bau.abbruch.connect(_zu.bind(1)); add_child(_news)
	if State.bau_fehlt: _grad = State.grad; State.bau_fehlt = false; _stufe = 1; bau.oeffne.call_deferred()   # Stand aus 3.0.0, in dem das Lizenzamt noch nicht gefragt hatte
	if "--aktualisiert" in a and not Update.gemeldet: _news.oeffne.call_deferred("Update fertig. Varn ist jetzt auf Version %s." % Update.version())
	elif "--update-fehler" in a and not Update.gemeldet: _news.oeffne.call_deferred("Das Update hat nicht geklappt, die bisherige Version ist unverändert. Läuft Varn vielleicht noch ein zweites Mal?")
	Update.gemeldet = true
	_neu = Save.neuester(); Musik.spiele("titel"); _ausg = (load("res://ui/abspann.gd") as GDScript).gesehen()
func _los() -> void: Gebiete.lade()
func _process(delta: float) -> void:
	_t += delta; size = get_viewport_rect().size
	if _news.offen or bau.offen: return
	if _stufe > 0 and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): _stufe = 0; fokus = ""; Sfx.ui("zurueck")
	else: bediene(delta)
	queue_redraw()
func _zu(s: int) -> void: _stufe = s; fokus = ""; Sfx.ui("befehl")
func _draw() -> void:
	hots.clear(); if bau.offen: return
	var m := size.x * 0.5; var atem := 1.03 + 0.02 * sin(_t * 0.13); Stil.fuellend(self, "gemaelde/titel", Rect2(size * 0.5 - size * atem * 0.5, size * atem), Color.WHITE if _stufe == 0 else Color(0.55, 0.55, 0.58))
	if _stufe == 0:   # links bleibt Platz fuer das Menue, die Reisegruppe steht rechts davon
		m = clampf(size.x * 0.20, 250.0, 420.0); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(m * 2.3, 0), Vector2(m * 2.3, size.y), Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.72)]))
	else:
		draw_polygon(PackedVector2Array([Vector2(m - 420, 0), Vector2(m, 0), Vector2(m, size.y), Vector2(m - 420, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0)]))
		draw_polygon(PackedVector2Array([Vector2(m, 0), Vector2(m + 420, 0), Vector2(m + 420, size.y), Vector2(m, size.y)]), PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62)]))
	if _stufe == 0:
		titel_(Vector2(0, size.y * 0.26), "VARN", 124, Color(1.0, 0.82, 0.50), m * 2.0); trenner(Vector2(m - 200, size.y * 0.26 + 22), 400); text(Vector2(0, size.y * 0.26 + 56), "Die Lange Ebbe", 28, BONE, m * 2.0, kursiv); var y := size.y * 0.42
		var li := []
		if _neu != "": li.append(["Fortsetzen", func() -> void: if Save.laden(_neu): _los()])
		li.append(["Neues Spiel", _zu.bind(1)]); if Save.PLAETZE.any(func(p: String) -> bool: return not Save.daten(p).is_empty()): li.append(["Laden", _zu.bind(2)])
		li.append(["Einstellungen", _zu.bind(3)])
		li.append([Neuigkeiten.aufschrift(), _news.oeffne])
		li.append(["Beenden", func() -> void: get_tree().quit()])
		for i in li.size(): knopf("t%d" % i, Rect2(m - 170, y + i * 62, 340, 52), li[i][0], li[i][1])
	elif _stufe == 1:
		titel_(Vector2(0, size.y * 0.25), "Wie tief?", 42, GOLD, size.x); var tx := ["Die Geschichte zählt. Hier kommt man auch ohne viel Planung durch, nur zäher.", "So ist Varn gedacht. Verlangt verteilte Punkte, angelegte Ausrüstung und den Blick auf Schwächen.", "Für Kenner. Nur eine abgestimmte Gruppe, die jede Schwäche ausnutzt, kommt hier hinunter."]
		for i in 3: knopf("g%d" % i, Rect2(m - 230, size.y * 0.34 + i * 108, 460, 54), State.GRAD[i], func() -> void: _grad = i; Sfx.ui("befehl"); bau.oeffne()); text(Vector2(0, size.y * 0.34 + i * 108 + 78), tx[i], 19, BONE, size.x)
		if fokus == "": fokus = "g1"
	elif _stufe == 3:
		titel_(Vector2(0, size.y * 0.25), "Einstellungen", 42, GOLD, size.x); var y := size.y * 0.34
		regler("Musik", "Musik", Rect2(m - 230, y, 460, 52)); regler("Klang", "Klänge", Rect2(m - 230, y + 66, 460, 52))
		knopf("fps", Rect2(m - 230, y + 132, 460, 52), "Bilder pro Sekunde: " + ("40, spart Akku" if Engine.max_fps == 40 else "60"), func() -> void: Game.einstellen(Game.grafik, 0 if Engine.max_fps == 40 else 40, Game.zeige_leistung))
		knopf("grafik", Rect2(m - 230, y + 198, 460, 52), "Grafik: " + Game.GRAFIK[Game.grafik], func() -> void: Game.einstellen((Game.grafik + 1) % 3, Engine.max_fps, Game.zeige_leistung))
		var fe := Game.fenster_waehlbar()
		if fe: knopf("vollbild", Rect2(m - 230, y + 264, 460, 52), "Vollbild: " + ("an" if Game.vollbild else "aus"), func() -> void: Game.stelle_vollbild(not Game.vollbild))
		knopf("zurueck", Rect2(m - 230, y + (330 if fe else 264), 460, 52), "Zurück", _zu.bind(0))
	else:
		titel_(Vector2(0, size.y * 0.2), "Spielstände", 42, GOLD, size.x); var n := 0
		for p: String in Save.PLAETZE:
			var s: String = _zeile.get_or_add(p, Save.zeile(p)); if s.ends_with("leer"): continue
			knopf("l" + p, Rect2(m - 430, size.y * 0.28 + n * 66, 860, 56), s, func() -> void: if Save.laden(p): _los() 
			else: Sfx.ui("nein")); n += 1
	if _stufe == 0:
		var g: Array = _ausg; if not g.is_empty(): text(Vector2(0, size.y - 82), "Ausgänge gesehen: %d von 3" % g.size(), 18, BONE, m * 2.0)
		rechts(Vector2(size.x - 62, size.y - 52), "Version " + Update.version(), 17, BONE)
	bildrahmen(); hinweise(Vector2(62, size.y - 52), [["interact", "Lauter"], ["m_x", "Leiser"]] + [["dodge" if Game.using_pad else "menu", "Zurück"]] if fokus in ["vMusik", "vKlang"] else [["interact", "Wählen"]] + ([["dodge" if Game.using_pad else "menu", "Zurück"]] if _stufe > 0 else []))
var _zeile := {}
