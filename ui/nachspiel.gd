extends Ui
## Ende der Kampagne: was aus den Orten und den Leuten geworden ist, dann alle Versprechen, dann der Dank. Die Texte stehen in kampagne/nachspiel.gd
const BUCH := preload("res://kampagne/nachspiel.gd")
const HOECHSTENS := 4   # Absaetze je Seite, sonst wird sie zu lang
const ENDE := ["", "Nasse Füße", "Bezahlt", "Der Turm", "Ein schöner Morgen", "Die Rechnung"]
var _s: Array = []
var _i := 0
var _t := 0.0
var _ab := 0
var _alt_bild := "flut"
static func seiten() -> Array:
	var aus := []
	for g: Array in BUCH.SEITEN:
		var z := []
		for q: Array in g[2]: if q[0] == "" or Dialog.gilt(q[0]): z.append(str(q[1]).replace("%name%", State.held().name))
		for a in range(0, z.size(), HOECHSTENS): aus.append([g[0], g[1], "\n\n".join(PackedStringArray(z.slice(a, a + HOECHSTENS)))])
	return aus
func _ready() -> void:
	super(); Game.menu_open = false; Game.talking = false; Game.tactical = false; get_tree().paused = false; _ab = Engine.get_process_frames() + 20
	_s = seiten(); Musik.spiele("abspann"); merke(int(State.flags.get("ende", 0)))

const DATEI := "enden.cfg"
static func gesehen() -> Array:
	var c := ConfigFile.new(); return c.get_value("enden", "gesehen", []) if c.load(Save.ordner + DATEI) == OK else []
static func merke(n: int) -> void:
	var g := gesehen(); if not n in g: g.append(n)
	var c := ConfigFile.new(); c.set_value("enden", "gesehen", g); c.save(Save.ordner + DATEI)

func _weiter() -> void: _alt_bild = _bild(); _i += 1; _t = 0.0; fokus = ""; Sfx.ui("wahl")
func _bild() -> String: return str(_s[_i][1]) if _i < _s.size() else "seekarte"
func _process(delta: float) -> void:
	size = get_viewport_rect().size; _t += delta
	if Engine.get_process_frames() > _ab: bediene(delta)
	queue_redraw()
func _draw() -> void:
	hots.clear(); var ton := Color(0.50, 0.46, 0.40); var gross := Rect2(-size * 0.02, size * 1.04); var u := clampf(_t * 0.8, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK); Stil.fuellend(self, "gemaelde/" + _alt_bild, gross, ton); if _bild() != _alt_bild: Stil.fuellend(self, "gemaelde/" + _bild(), gross, Color(ton, u))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.34)); var a := clampf(_t * 1.6, 0.0, 1.0); var weiter := Rect2(size.x * 0.5 - 110, size.y - 104, 220, 48)
	if _i < _s.size():
		var br := minf(860.0, size.x - 120.0); var x0 := (size.x - br) * 0.5; var gr := 22; var h := absatzhoehe(_s[_i][2], gr, br)
		while h > size.y - 330.0 and gr > 16: gr -= 1; h = absatzhoehe(_s[_i][2], gr, br)
		var y0 := maxf(size.y * 0.46 - h * 0.5, 140.0); tafel(Rect2(x0 - 60, y0 - 98, br + 120, h + 150)); titel_(Vector2(0, y0 - 34), _s[_i][0], 32, Color(GOLD, a), size.x); absatz(Vector2(x0, y0), _s[_i][2], gr, Color(BONE, a), br)
		knopf("weiter", weiter, "Weiter", _weiter); return
	if _i == _s.size(): _abrechnung(a); knopf("weiter", weiter, "Weiter", _weiter); return
	_schluss(a); knopf("weiter", Rect2(size.x * 0.5 - 165, size.y - 104, 330, 48), "Zum Titelbild", func() -> void: get_tree().change_scene_to_file("res://ui/title.tscn"))

## Alle Versprechen der ganzen Reise auf einen Blick, in drei Spalten
static func versprechen() -> Array: return Quests.D.keys().filter(func(q: String) -> bool: return Quests.versprechen(q) and int(State.quests.get(q, 0)) > 0)
func _abrechnung(a: float) -> void:
	var li := versprechen(); var br := minf(1240.0, size.x - 100.0); var x := (size.x - br) * 0.5; var sp := 3; var je := maxi(ceili(li.size() / float(sp)), 1); var h := minf(52.0, (size.y - 300.0) / je); var y := maxf(size.y * 0.46 - je * h * 0.5, 140.0); var b1 := br / sp
	tafel(Rect2(x - 30, y - 92, br + 60, je * h + 120)); var gut := li.filter(func(q: String) -> bool: return Quests.ausgang(q) in ["gehalten", "anders"]).size()
	titel_(Vector2(0, y - 40), "Was du versprochen hast", 30, Color(GOLD, a), size.x); text(Vector2(0, y - 14), "%d von %d eingelöst" % [gut, li.size()], 18, Color(BONE, a), size.x, kursiv)
	for i in li.size():
		var d: Dictionary = Quests.D[li[i]]; var wie := Quests.ausgang(li[i]); var p := Vector2(x + (i / je) * b1, y + (i % je) * h); var g := h - 8.0; var b := Stil.bild("ding/" + str(d.pfand[1])); if b: draw_texture_rect(b, Rect2(p.x, p.y, g, g), false, Color(1, 1, 1, a))
		text(p + Vector2(g + 10, h * 0.5), Dialog.SPRECHER[d.von].get_slice(",", 0), 18, Color(BONE, a), 0.0, Stil.schrift("fett")); rechts(p + Vector2(b1 - 22, h * 0.5), Quests.WORT.get(wie, "offen geblieben"), 16, Color(RED if wie == "gebrochen" else (MATT if wie == "" else TEAL), a))

func _schluss(a: float) -> void:
	draw_rect(Rect2(0, size.y * 0.30, size.x, size.y * 0.44), Color(0, 0, 0, 0.62)); var y := size.y * 0.30
	titel_(Vector2(0, y + 74), "Ende", 58, Color(GOLD, a), size.x); text(Vector2(0, y + 112), ENDE[clampi(int(State.flags.get("ende", 0)), 0, 5)], 24, Color(BONE, a), size.x, kursiv)
	text(Vector2(0, y + 160), "%s, Stufe %d  ·  %s  ·  %d:%02d Stunden" % [State.held().name, State.held().stufe(), State.GRAD[State.grad], int(State.zeit) / 3600, int(State.zeit) / 60 % 60], 19, Color(BONE, a), size.x)
	text(Vector2(0, y + 196), "%d von 5 Enden gesehen" % gesehen().filter(func(n: int) -> bool: return n > 0).size(), 17, Color(MATT, a), size.x)
	text(Vector2(0, y + 246), "Danke, dass du gefragt hast.", 22, Color(BONE, a), size.x, kursiv)
	draw_rect(Rect2(0, 0, size.x, 58), Color(0, 0, 0, 0.5)); text(Vector2(0, 40), "Porträts und Gemälde: Google Gemini  ·  Schriften: Alegreya, Cinzel (OFL)  ·  Figuren: Quaternius (CC0)  ·  Oberflächen: Poly Haven (CC0)  ·  Godot Engine (MIT)", 15, Color(BONE, a * 0.8), size.x)
