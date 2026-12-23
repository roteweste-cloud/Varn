class_name Neuigkeiten
extends Ui
## Fenster mit Versionsverlauf und Update. Aus dem Titelbild und aus Menue, System. Installiert wird nur im Titelbild.
var offen := false
var im_spiel := false
var _ab := 0
var _blatt: RichTextLabel
var _stand := ""
var _hinweis := ""
func _ready() -> void:
	super(); visible = false; _blatt = RichTextLabel.new(); _blatt.bbcode_enabled = true; _blatt.focus_mode = FOCUS_NONE; _blatt.add_theme_font_size_override("normal_font_size", 19); _blatt.add_theme_color_override("default_color", BONE); _blatt.add_theme_constant_override("line_separation", 4); add_child(_blatt)
func oeffne(hinweis := "") -> void:
	_hinweis = hinweis; _stand = ""; offen = true; visible = true; fokus = "laden" if Update.zustand == Update.NEUES and not im_spiel else "zurueck"; _ab = Engine.get_process_frames() + 2; Sfx.ui("befehl")
func schliesse() -> void: offen = false; visible = false; Sfx.ui("zurueck")
## Aufschrift fuer den Menuepunkt
static func aufschrift() -> String: return "Update auf %s verfügbar" % Update.neu.version if Update.zustand == Update.NEUES else "Neuigkeiten"
## Aus der Textdatei wird der Versionsverlauf: Ueberschriften gold, Hervorhebungen tuerkis
static func gestalte(s: String) -> String:
	var z := PackedStringArray(); var fett := RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	for l: String in s.replace("\r", "").replace("[", "[lb]").split("\n"):
		l = fett.sub(l, "[color=#%s]$1[/color]" % TEAL.to_html(false), true)
		if l.begins_with("# "): continue
		if l.begins_with("## "): z.append("[font_size=26][color=#%s]%s[/color][/font_size]" % [GOLD.to_html(false), l.substr(3)])
		elif l.begins_with("- "): z.append("[indent]• %s[/indent]" % l.substr(2))
		else: z.append(l)
	return "\n".join(z).strip_edges()
static func verlauf() -> String: return FileAccess.get_file_as_string("res://CHANGELOG.md")
func _process(delta: float) -> void:
	if not offen: return
	size = get_viewport_rect().size; _blatt.position = Vector2(540, 124); _blatt.size = size - Vector2(600, 204); queue_redraw()
	var s: String = Update.neu.get("version", "-"); if s != _stand: _stand = s; _blatt.text = gestalte((Update.neu.notizen + "\n\n" if not Update.neu.is_empty() else "") + verlauf())
	if Engine.get_process_frames() < _ab: return
	var bar := _blatt.get_v_scroll_bar(); bar.value += Input.get_axis("aim_up", "aim_down") * 900.0 * delta
	for q: Array in [["fig_l", -1.0], ["fig_r", 1.0]]: if Input.is_action_just_pressed(q[0]): bar.value += q[1] * _blatt.size.y * 0.8
	if Update.zustand != Update.ENTPACKT and (Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")): schliesse(); return
	bediene(delta)
func _knopf(id: String, y: float, s: String, tun: Callable) -> void:
	var r := Rect2(60, y, 420, 52); var an := feld(id, r, tun); kasten(r, GOLD if an else Color(TEAL, 0.28), 2.0); text(r.position + Vector2(0, 34), s, 21, GOLD if an else BONE, r.size.x)
func _draw() -> void:
	hots.clear(); if not offen: return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.03, 0.037)); text(Vector2(60, 76), "Neuigkeiten", 38, GOLD); kasten(Rect2(520, 104, size.x - 560, size.y - 164))
	text(Vector2(60, 128), "Installiert: Version " + Update.version(), 20, BONE); var y := 146.0; var u := Update; var mb: float = u.neu.get("groesse", 0) / 1048576.0; var s := ""; var c := MATT
	match u.zustand:
		u.RUHE: s = _hinweis if _hinweis != "" else "" if u.moeglich() else "Updates gibt es nur im fertigen Spielpaket."
		u.SUCHT: s = "Suche nach Updates …"
		u.AKTUELL: s = _hinweis if _hinweis != "" else "Das ist die neueste Version."
		u.NEUES: s = "Version %s ist da (%d MB). " % [u.neu.version, ceili(mb)] + ("Installieren kannst du sie im Titelbild." if im_spiel else "Das Spiel startet danach neu. Spielstände bleiben erhalten."); c = TEAL
		u.LAEDT: s = "Lade Version %s: %d von %d MB" % [u.neu.version, int(u.anteil() * mb), ceili(mb)]; c = TEAL
		u.ENTPACKT: s = "Prüfe und entpacke. Gleich startet das Spiel neu, das Bild wird kurz schwarz."; c = TEAL
		u.FEHLER: s = u.meldung; c = RED
	if s != "": absatz(Vector2(60, y), s, 19, c, 420)
	y = 262.0
	if u.zustand == u.LAEDT: balken(Rect2(60, y - 22, 420, 8), u.anteil(), GOLD)
	if u.zustand != u.ENTPACKT:
		if u.zustand == u.LAEDT: _knopf("abbrechen", y, "Abbrechen", func() -> void: u.brich_ab(); fokus = "laden"; Sfx.ui("zurueck"))
		elif not u.neu.is_empty() and not im_spiel: _knopf("laden", y, "Jetzt aktualisieren", func() -> void: u.lade(); fokus = "abbrechen"; Sfx.ui("befehl"))
		elif u.moeglich(): _knopf("suchen", y, "Nach Updates suchen", func() -> void: _hinweis = ""; u.suche(); Sfx.ui("befehl"))
		if u.moeglich(): _knopf("auto", y + 66, "Beim Start suchen: " + ("an" if Game.update_suchen else "aus"), func() -> void: Game.update_suchen = not Game.update_suchen; Game.sichere(); Sfx.ui("wahl"))
		if u.zustand == u.FEHLER: _knopf("seite", y + 132, "Downloadseite öffnen", func() -> void: OS.shell_open(u.SEITE))
		_knopf("zurueck", y + 198, "Zurück", schliesse)
	hinweise(Vector2(24, size.y - 22), [["interact", "Wählen"], ["RS" if Game.using_pad else "Rad", "Blättern"]] + ([["dodge" if Game.using_pad else "menu", "Zurück"]] if u.zustand != u.ENTPACKT else []))
