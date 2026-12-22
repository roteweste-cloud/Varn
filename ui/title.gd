extends Ui
## Titelbild, Klassenwahl und Schwierigkeit. Die Figurenwahl zieht in Etappe 3 ins Lizenzamt um.
var _stufe := 0
var _klasse := ""
var _neu := ""
var _t := 0.0
func _ready() -> void:
	super(); mouse_filter = MOUSE_FILTER_IGNORE; Game.menu_open = false; Game.talking = false; get_tree().paused = false
	var a := OS.get_cmdline_user_args(); var i := a.find("--klasse")
	if "--bot" in a or i >= 0: Save.probe_ordner()
	if "--bot" in a: State.neues_spiel(a[i + 1] if i >= 0 else "klingenwacht", 1, true); _los.call_deferred()
	elif i >= 0: State.neues_spiel(a[i + 1], 1, true); _los.call_deferred()
	_neu = Save.neuester()
func _los() -> void: get_tree().change_scene_to_file("res://world/market.tscn")
func _process(delta: float) -> void:
	_t += delta; size = get_viewport_rect().size
	if _stufe > 0 and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): _stufe = 0 if _stufe == 3 else _stufe - 1; fokus = ""; Sfx.ui("zurueck")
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
		li.append(["Neues Spiel", _zu.bind(1)]); if _neu != "": li.append(["Laden", _zu.bind(3)])
		li.append(["Beenden", func() -> void: get_tree().quit()])
		for i in li.size(): _knopf("t%d" % i, Rect2(m - 170, y + i * 62, 340, 52), li[i][0], li[i][1])
	elif _stufe == 1:
		text(Vector2(0, 92), "Wer steigt hinab?", 38, GOLD, size.x); var kl: Array = Abilities.KLASSEN.keys(); var br := minf(400.0, (size.x - 80) / 3.0)
		for i in kl.size():
			var k: String = kl[i]; var q: Dictionary = PathsHero.D[k]; var r := Rect2(m + (i - 1.5) * br + 10, 130, br - 20, size.y - 210)
			var an := feld("k%d" % i, r, func() -> void: _klasse = k; _zu(2)); kasten(r, GOLD if an else Color(TEAL, 0.28), 2.5); var y := 148.0
			y += absatz(Vector2(r.position.x + 20, y), q.name, 29, GOLD if an else BONE, br - 60) + 6; y += absatz(Vector2(r.position.x + 20, y), q.text, 19, BONE, br - 60) + 16
			for p: Dictionary in q.pfade: draw_circle(Vector2(r.position.x + 28, y + 13), 6, p.farbe); text(Vector2(r.position.x + 46, y + 19), p.name, 20, p.farbe); y += 24; y += absatz(Vector2(r.position.x + 46, y), p.text, 16, MATT, br - 86) + 8
	elif _stufe == 2:
		text(Vector2(0, size.y * 0.25), "Wie tief?", 38, GOLD, size.x); var tx := ["Die Geschichte zählt. Gegner sind schwächer.", "So ist Varn gedacht.", "Gegner halten mehr aus und schlagen härter."]
		for i in 3: _knopf("g%d" % i, Rect2(m - 230, size.y * 0.34 + i * 108, 460, 54), State.GRAD[i], func() -> void: State.neues_spiel(_klasse, i); Sfx.ui("befehl"); _los()); text(Vector2(0, size.y * 0.34 + i * 108 + 78), tx[i], 18, MATT, size.x)
		if fokus == "": fokus = "g1"
	else:
		text(Vector2(0, size.y * 0.2), "Spielstände", 38, GOLD, size.x); var n := 0
		for p: String in Save.PLAETZE:
			var s: String = _zeile.get_or_add(p, Save.zeile(p)); if s.ends_with("leer"): continue
			_knopf("l" + p, Rect2(m - 430, size.y * 0.28 + n * 66, 860, 56), s, func() -> void: if Save.laden(p): _los()); n += 1
	hinweise(Vector2(24, size.y - 22), [["interact", "Wählen"]] + ([["dodge" if Game.using_pad else "menu", "Zurück"]] if _stufe > 0 else []))
var _zeile := {}
