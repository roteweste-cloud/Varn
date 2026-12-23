extends Ui
## Titelbild und Schwierigkeit. Die Figur entsteht erst im Lizenzamt am Kai.
var _stufe := 0
var _neu := ""
var _t := 0.0
var _ausg := []
var _news := Neuigkeiten.new()
func _ready() -> void:
	super(); mouse_filter = MOUSE_FILTER_IGNORE; Game.menu_open = false; Game.talking = false; get_tree().paused = false
	var a := OS.get_cmdline_user_args(); var i := a.find("--klasse")
	if "--bot" in a or i >= 0: Save.probe_ordner()
	var gr := int(a[a.find("--grad") + 1]) if "--grad" in a else 1
	if "--geschichte" in a: State.neuer_anfang(gr); _los.call_deferred()
	elif "--bot" in a or i >= 0:
		State.neues_spiel(a[i + 1] if i >= 0 else "klingenwacht", gr, true); var g := a.find("--gebiet"); if g >= 0: State.gebiet = a[g + 1]
		if "--flag" in a: for f: String in a[a.find("--flag") + 1].split(","): State.flags[f.get_slice("=", 0)] = int(f.get_slice("=", 1)) if "=" in f else 1
		_los.call_deferred()
	add_child(_news)
	if "--aktualisiert" in a and not Update.gemeldet: _news.oeffne.call_deferred("Update fertig. Varn ist jetzt auf Version %s." % Update.version())
	elif "--update-fehler" in a and not Update.gemeldet: _news.oeffne.call_deferred("Das Update hat nicht geklappt, die bisherige Version ist unverändert. Läuft Varn vielleicht noch ein zweites Mal?")
	Update.gemeldet = true
	_neu = Save.neuester(); Musik.spiele("titel"); _ausg = (load("res://ui/abspann.gd") as GDScript).gesehen()
func _los() -> void: Gebiete.lade()
func _process(delta: float) -> void:
	_t += delta; size = get_viewport_rect().size
	if _news.offen: return
	if _stufe > 0 and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): _stufe = 0; fokus = ""; Sfx.ui("zurueck")
	else: bediene(delta)
	queue_redraw()
func _knopf(id: String, r: Rect2, s: String, tun: Callable) -> bool:
	var an := feld(id, r, tun); kasten(r, GOLD if an else Color(TEAL, 0.28), 2.0); text(r.position + Vector2(0, r.size.y * 0.5 + 8), s, 23, GOLD if an else BONE, r.size.x); return an
func _zu(s: int) -> void: _stufe = s; fokus = ""; Sfx.ui("befehl")
func _draw() -> void:
	hots.clear(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.03, 0.038)); var m := size.x * 0.5
	# Ruhige Wellenlinien: das Meer kommt zurueck
	for z in 9:
		var pts := PackedVector2Array(); var y0 := size.y * (0.60 + z * 0.05)
		for k in 41: var x := size.x * k / 40.0; pts.append(Vector2(x, y0 + sin(x * 0.006 + _t * (0.35 + z * 0.04) + z * 1.7) * (6 + z * 2.2)))
		draw_polyline(pts, Color(TEAL, 0.05 + z * 0.014), 2.0, true)
	if _stufe == 0:
		text(Vector2(0, size.y * 0.27), "VARN", 104, GOLD, size.x); text(Vector2(0, size.y * 0.27 + 42), "Die Lange Ebbe", 26, BONE, size.x); var y := size.y * 0.42
		var li := []
		if _neu != "": li.append(["Fortsetzen", func() -> void: if Save.laden(_neu): _los()])
		li.append(["Neues Spiel", _zu.bind(1)]); if _neu != "": li.append(["Laden", _zu.bind(2)])
		li.append(["Einstellungen", _zu.bind(3)])
		li.append([Neuigkeiten.aufschrift(), _news.oeffne])
		li.append(["Beenden", func() -> void: get_tree().quit()])
		for i in li.size(): _knopf("t%d" % i, Rect2(m - 170, y + i * 62, 340, 52), li[i][0], li[i][1])
	elif _stufe == 1:
		text(Vector2(0, size.y * 0.25), "Wie tief?", 38, GOLD, size.x); var tx := ["Die Geschichte zählt. Gegner sind schwächer.", "So ist Varn gedacht.", "Gegner halten mehr aus und schlagen härter."]
		for i in 3: _knopf("g%d" % i, Rect2(m - 230, size.y * 0.34 + i * 108, 460, 54), State.GRAD[i], func() -> void: State.neuer_anfang(i); Sfx.ui("befehl"); _los()); text(Vector2(0, size.y * 0.34 + i * 108 + 78), tx[i], 18, MATT, size.x)
		if fokus == "": fokus = "g1"
	elif _stufe == 3:
		text(Vector2(0, size.y * 0.25), "Einstellungen", 38, GOLD, size.x); var y := size.y * 0.34
		regler("Musik", "Musik", Rect2(m - 230, y, 460, 52)); regler("Klang", "Klänge", Rect2(m - 230, y + 66, 460, 52))
		_knopf("fps", Rect2(m - 230, y + 132, 460, 52), "Bilder pro Sekunde: " + ("40, spart Akku" if Engine.max_fps == 40 else "60"), func() -> void: Game.einstellen(Game.grafik, 0 if Engine.max_fps == 40 else 40, Game.zeige_leistung))
		_knopf("grafik", Rect2(m - 230, y + 198, 460, 52), "Grafik: " + Game.GRAFIK[Game.grafik], func() -> void: Game.einstellen((Game.grafik + 1) % 3, Engine.max_fps, Game.zeige_leistung))
		var fe := Game.fenster_waehlbar()
		if fe: _knopf("vollbild", Rect2(m - 230, y + 264, 460, 52), "Vollbild: " + ("an" if Game.vollbild else "aus"), func() -> void: Game.stelle_vollbild(not Game.vollbild))
		_knopf("zurueck", Rect2(m - 230, y + (330 if fe else 264), 460, 52), "Zurück", _zu.bind(0))
	else:
		text(Vector2(0, size.y * 0.2), "Spielstände", 38, GOLD, size.x); var n := 0
		for p: String in Save.PLAETZE:
			var s: String = _zeile.get_or_add(p, Save.zeile(p)); if s.ends_with("leer"): continue
			_knopf("l" + p, Rect2(m - 430, size.y * 0.28 + n * 66, 860, 56), s, func() -> void: if Save.laden(p): _los()); n += 1
	if _stufe == 0:
		var g: Array = _ausg; if not g.is_empty(): text(Vector2(0, size.y - 62), "Ausgänge gesehen: %d von 3" % g.size(), 18, MATT, size.x)
		draw_string(schrift, Vector2(size.x - 224, size.y - 22), "Version " + Update.version(), HORIZONTAL_ALIGNMENT_RIGHT, 200, 18, MATT)
	hinweise(Vector2(24, size.y - 22), [["interact", "Lauter"], ["m_x", "Leiser"]] + [["dodge" if Game.using_pad else "menu", "Zurück"]] if fokus in ["vMusik", "vKlang"] else [["interact", "Wählen"]] + ([["dodge" if Game.using_pad else "menu", "Zurück"]] if _stufe > 0 else []))
var _zeile := {}
