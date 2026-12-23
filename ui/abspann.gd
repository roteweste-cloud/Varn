extends Ui
## Abspann: was aus allen wurde. Die Seiten entstehen aus den Entscheidungen, am Ende steht, welcher der drei Ausgaenge es war.
const TITEL := ["", "Die Glocke schweigt", "Jemand muss läuten", "Ohne Namen"]
## [Bedingung, Text]. Aufeinanderfolgende Zeilen einer Gruppe bilden eine Seite.
const SEITEN := [
	[["flag:ausgang=1", "Als die Glocke brach, legten sich in ganz Tiefvarn die Ertrunkenen hin. Fischer erzählten später, das Wasser sei in dieser Nacht nicht gestiegen, sondern zugedeckt worden, von unten, wie von jemandem, der endlich schlafen will."],
	["flag:ausgang=1", "Es gab keine Lange Ebbe mehr. Der Kai verlor sein Geschäft, das Amt seinen Zweck und die Stadt ihre Ausrede. Aldis hat man nicht wiedergesehen. Manchmal, bei Windstille, summt es noch."],
	["flag:ausgang=2", "Das Meer kam in dieser Nacht genau so hoch wie immer. Dreiunddreißig Jahre später wird es wieder gehen. Am Kai verkauft man schon Lizenzen."],
	["flag:ausgang=2", "Unten sitzen zwei an der Glocke, eine alte Frau und ihr Kind. Sie reden viel. Es gibt dreihundert Jahre nachzuholen, und dort unten hat man Zeit."],
	["flag:ausgang=3", "Das Meer kam zurück und fragte nach niemandem. Tiefvarn liegt noch da, still und unverpfändet, und alle dreiunddreißig Jahre darf es Luft holen, ohne dass jemand dafür bezahlt."],
	["flag:ausgang=3", "Aldis saß noch bis zum Morgen an der Glocke, die nun nichts mehr war als Metall. Dann stand sie auf und ging hinaus ins Wasser, wie man abends nach Hause geht."]],
	[["flag:ausgang=1", "Du stehst seitdem in keinem Zollbuch und auf keiner Marke, nur noch auf einem Klingelschild am Kai. Es hat eine Weile gedauert, bis dir auffiel, dass nachts nichts mehr schlägt."],
	["flag:ausgang=2", "Dein Name steht jetzt auf der Glocke, und niemand hat ihn ausgeliehen. Bei Nebel zählen die Kinder am Kai die Schläge. Es sind sechs. Dann, sehr leise, einer zum Gruß."],
	["flag:ausgang=3", "Niemand weiß mehr, wie du heißt. Man winkt dir, man ruft „he“, und alle wissen, wer gemeint ist. Nele hat vorgeschlagen, dir jede Woche einen neuen Namen zu geben. Donnerstag war es ein sehr guter."]],
	[["mit:sefka", "Maren zog in das Haus am Steg, das noch ihres war. Sie ist jünger als ihre Tochter, und beide finden das nur an schlechten Tagen komisch. Im Frühjahr sah man sie um die Wette werfen. Sefka gewinnt. Meistens lässt sie es knapp aussehen."],
	["!mit:sefka", "Maren fand das Haus am Steg leer und eine Harpune in der Wand. Sie setzte sich davor und wartete, wie ihre Tochter dreiunddreißig Jahre lang gewartet hatte. Es dauerte nur drei Tage."]],
	[["mit:hedda & flag:marken_hedda", "Hedda hängte vier Marken an den Steg, dort, wo der Wind hinkommt."],
	["mit:hedda & flag:hedda_frei", "Hedda Rauk schuldet niemandem mehr etwas. Sie hat ein halbes Jahr gebraucht, um das zu glauben, und bildet seitdem Bergungsleute aus. Ihre erste Regel ist immer noch dieselbe."],
	["mit:hedda & !flag:hedda_frei", "Heddas Schulden stehen noch in Pells Buch. Sie hat ihm gesagt, wo er es sich hinstellen kann, und ihm dabei zum ersten Mal in die Augen gesehen. Er hat nicht nachgefragt."],
	["!mit:hedda", "Hedda Rauk hat am Morgen am Kai gezählt, wer die Treppe heraufkam. Sie hat bis dahin nicht gewusst, dass sie den Atem anhielt."]],
	[["mit:iven & quest:lichter>=3", "Iven zündet jeden Abend drei Laternen an der Treppe an. Er nennt es Gewohnheit. Er kommt dafür von sehr weit her."],
	["mit:iven & !quest:lichter>=3", "Iven kehrte nicht zum Orden zurück. Er hat eine Stube am Kai, in der man sich verbinden lassen kann und in der niemand fragt, woran man glaubt, auch er nicht."],
	["mit:dorrin & flag:einig", "Dorrin schrieb alles auf, diesmal vollständig, und las es Sefka vor, bevor es jemand anders zu sehen bekam. Sie strich vier Sätze. Er sagt, es sei dadurch besser geworden."],
	["mit:dorrin & !flag:einig", "Dorrin schickte seine Aufzeichnungen dem Kollegium. Man bat ihn, sie zurückzuziehen. Er hat das Schreiben gerahmt."],
	["flag:weg_dorrin & flag:konflikt", "Dorrin hat niemand mehr gesehen. Im Winter lag ein Umschlag am Steg, ohne Absender, darin eine Rechnung: vierzehn Minuten, zurückgegeben mit Dank."]],
	[["flag:kailicht", "Jonte und Nele halten die Kailaterne in Gang. Nele darf jetzt oben drehen."],
	["!flag:kailicht", "Die Kailaterne blieb dunkel. Nele geht trotzdem jeden Abend hin und sieht nach."],
	["flag:tote_frei", "Das Lizenzamt hat alle Toten aus dem Kassenbuch gestrichen. Mutter Harm bekam ein halbes Jahr Beiträge zurück und kaufte davon einen Stuhl, für die Schlange."],
	["flag:marken_hedda & !flag:tote_frei", "Mutter Harm bekam die Marke ihres Sohns zurück. Sie hat aufgehört, zu bezahlen, und niemand hat gewagt, sie zu mahnen."],
	["flag:bente_verschont", "Bente Karsk betreibt ein ehrliches Geschäft. Sie sagt das jedem, auch ungefragt."],
	["flag:bente_tot", "Karsks Leute erzählen eine Geschichte über euch. Sie ist nicht sehr falsch."],
	["flag:grete_verraten", "Grete Molk kam mit nassen Füßen und ohne Marke am Kai an, schwimmend. Sie grüßt nicht."],
	["flag:grete_gerettet & !flag:grete_verraten", "Grete Molk hat ihrem alten Trupp die Meinung gesagt und einen neuen gegründet. Regel eins: Man wartet."]],
]
var _s: Array = []
var _i := 0
var _t := 0.0
var _ab := 0
func _ready() -> void:
	super(); Game.menu_open = false; Game.talking = false; Game.tactical = false; get_tree().paused = false; _ab = Engine.get_process_frames() + 20
	for g: Array in SEITEN:
		var z := PackedStringArray(); for q: Array in g: if Dialog.gilt(q[0]): z.append(q[1])
		if not z.is_empty(): _s.append("\n\n".join(z))
	Musik.spiele("abspann"); merke(int(State.flags.get("ausgang", 1))); Save.kopiere("wende", "auto")

const DATEI := "ausgaenge.cfg"
static func gesehen() -> Array:
	var c := ConfigFile.new(); return c.get_value("ausgaenge", "gesehen", []) if c.load(Save.ordner + DATEI) == OK else []
static func merke(n: int) -> void:
	var g := gesehen(); if not n in g: g.append(n)
	var c := ConfigFile.new(); c.set_value("ausgaenge", "gesehen", g); c.save(Save.ordner + DATEI)

func _weiter() -> void: _i += 1; _t = 0.0; fokus = ""; Sfx.ui("wahl")
func _process(delta: float) -> void:
	size = get_viewport_rect().size; _t += delta
	if Engine.get_process_frames() > _ab: bediene(delta)
	queue_redraw()
func _knopf(id: String, r: Rect2, s: String, tun: Callable) -> void: var an := feld(id, r, tun); kasten(r, GOLD if an else Color(TEAL, 0.28), 2.0); text(r.position + Vector2(0, r.size.y * 0.5 + 8), s, 22, GOLD if an else BONE, r.size.x)
func _draw() -> void:
	hots.clear(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.03, 0.038)); var hell := clampf(float(_i) / _s.size(), 0.0, 1.0)
	var li := Color(0.95, 0.62, 0.34, hell * 0.26); var aus := Color(li, 0.0); var h0 := size.y * 0.66   # der Morgen am Horizont
	for q: Array in [[size.y * 0.30, h0, aus, li], [h0, size.y, li, aus]]: draw_polygon(PackedVector2Array([Vector2(0, q[0]), Vector2(size.x, q[0]), Vector2(size.x, q[1]), Vector2(0, q[1])]), PackedColorArray([q[2], q[2], q[3], q[3]]))
	for z in 9:
		var pts := PackedVector2Array(); var y0 := size.y * (0.66 + z * 0.045); for k in 41: var x := size.x * k / 40.0; pts.append(Vector2(x, y0 + sin(x * 0.006 + _t * (0.3 + z * 0.04) + z * 1.7) * (5 + z * 2.0)))
		draw_polyline(pts, Color(TEAL.lerp(GOLD, hell * 0.6), 0.06 + z * 0.014), 2.0, true)
	var a := clampf(_t * 1.6, 0.0, 1.0); var br := minf(820.0, size.x - 120.0); var x0 := (size.x - br) * 0.5
	if _i < _s.size():
		var h := schrift.get_multiline_string_size(_s[_i], HORIZONTAL_ALIGNMENT_LEFT, br, 24).y; absatz(Vector2(x0, maxf(size.y * 0.40 - h * 0.5, 50.0)), _s[_i], 24, Color(BONE, a), br)
		_knopf("weiter", Rect2(size.x * 0.5 - 110, size.y - 104, 220, 48), "Weiter", _weiter); return
	var n := int(State.flags.get("ausgang", 1)); var g := gesehen()
	text(Vector2(0, size.y * 0.17), "Ausgang %d von 3" % n, 22, Color(MATT, a), size.x); text(Vector2(0, size.y * 0.17 + 56), TITEL[n], 48, Color(GOLD, a), size.x)
	text(Vector2(0, size.y * 0.17 + 100), "%s, Stufe %d  ·  %s  ·  %d:%02d Stunden" % [State.held().name, State.held().stufe(), State.GRAD[State.grad], int(State.zeit) / 3600, int(State.zeit) / 60 % 60], 20, Color(BONE, a), size.x)
	for k in 3: var da := (k + 1) in g; text(Vector2(0, size.y * 0.17 + 146 + k * 28), TITEL[k + 1] if da else "· · ·", 19, TEAL if da else MATT, size.x)
	var y := size.y * 0.17 + 262; for q: Array in [["VARN: Die Lange Ebbe", 24, BONE], ["Geschichte, Welt, Klänge und Musik sind eigens für dieses Spiel entstanden.", 18, MATT], ["Figuren und Bauteile: Quaternius (CC0)  ·  Oberflächen: Poly Haven (CC0)  ·  Godot Engine (MIT)", 18, MATT], ["Danke fürs Spielen.", 20, GOLD]]: text(Vector2(0, y), q[0], q[1], Color(q[2], a), size.x); y += 34
	if not Save.daten("wende").is_empty(): _knopf("wende", Rect2(size.x * 0.5 - 410, size.y - 104, 400, 48), "Vor der Glocke neu entscheiden", func() -> void: if Save.laden("wende"): Gebiete.lade())
	_knopf("ende", Rect2(size.x * 0.5 + 10, size.y - 104, 330, 48), "Zum Titelbild", func() -> void: get_tree().change_scene_to_file("res://ui/title.tscn"))
