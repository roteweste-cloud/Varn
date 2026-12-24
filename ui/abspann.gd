extends Ui
## Ende des Prologs. Nichts wird aufgeloest: Was du entschieden hast, was du versprochen hast, und eine Seekarte mit sieben Lichtern.
## Gemaelde hinter den Seiten
const BILDER := ["flut", "kai", "nebel", "seekarte"]
const TITEL := ["", "Die Glocke ist zerschlagen", "Die Glocke hält", "Ohne Namen"]
## [Bedingung, Text]. Aufeinanderfolgende Zeilen einer Gruppe bilden eine Seite.
const SEITEN := [
	[["flag:ausgang=1", "Unten in Tiefvarn schläft jetzt alles, was dreihundert Jahre lang herumlaufen musste. Mit der Glocke ist auch der Handel zerbrochen, und in sechs anderen Städten hat man es gehört."],
	["flag:ausgang=1", "In deiner Tasche liegt eine Scherbe. Sie klingt nicht mehr. Sie zeigt nach Westen, egal, wie du sie hinlegst."],
	["flag:ausgang=2", "Unten sitzt eine Frau an der Glocke und läutet, bis du wiederkommst. Varn bleibt, wo es ist."],
	["flag:ausgang=2", "Seit heute hörst du nicht mehr eine Glocke, sondern sieben. Wenn du nachts aufwachst, stehst du am Wasser, und deine Füße zeigen jedes Mal in dieselbe Richtung."],
	["flag:ausgang=3", "In keinem Buch von Varn steht dein Name. Pell hat nachgesehen, dreimal. An der Stelle ist das Papier nur etwas heller."],
	["flag:ausgang=3", "Das Meer hat keinen Anspruch mehr auf dich. Es hat auch sonst niemand einen Anspruch auf dich, und das ist kälter, als du gedacht hattest."]],
	[["flag:einig", "Am Abend geht Sefka neben dir den Kai hinunter. Auf deiner Straßenseite. Keiner von euch sagt etwas dazu."],
	["flag:sefka_voraus", "Am Abend geht Sefka den Kai hinunter, drüben auf der anderen Seite. Auf halber Höhe bleibt sie stehen, wartet einen Wagen ab und kommt herüber."],
	["flag:konflikt", "Am Steg brennt Licht. Jemand schimpft über angebrannte Milch und lacht dabei an der falschen Stelle."]],
	[["flag:sechs_glocken", "Dorrin hat seine Schuhe nicht abgeholt. In einem davon steckt ein Zettel mit sechs Peilungen. Darunter, in Schönschrift: „Bitte nicht alle auf einmal.“"],
	["flag:dorrin_ertappt", "Dorrin hat seine Schuhe nicht abgeholt. Du hast gesehen, auf welchem Schiff er steht."],
	["flag:konflikt & !flag:sechs_glocken & !flag:dorrin_ertappt", "Dorrin hat seine Schuhe nicht abgeholt. Sie stehen wohl noch neben dem Taufbecken, ordentlich, unter vierzig Metern Wasser."],
	["flag:salzling_gelegt", "Am Morgen liegen auf der untersten trockenen Stufe drei Kristalle. Ein großer, zwei kleine. Daneben ist Platz."],
	["flag:salzling_zertreten", "Am Morgen liegen auf der untersten trockenen Stufe Splitter, sorgfältig zu einem Kreis gelegt. In der Mitte ist ein Schuhabdruck. Es ist deiner."]],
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
	Musik.spiele("abspann"); merke(int(State.flags.get("ausgang", 1))); State.nach_westen(); Save.schreiben("prolog")   # Figur, Entscheidung und Versprechen fuer Kapitel 1
	Save.kopiere("wende", "auto")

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
func _draw() -> void:
	hots.clear(); var hell := clampf(float(_i) / _s.size(), 0.0, 1.0); var alt: String = BILDER[clampi(_i - 1, 0, BILDER.size() - 1)]; var neu: String = BILDER[mini(_i, BILDER.size() - 1)]; var u := clampf(_t * 0.8, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK); var ton := Color(0.36, 0.37, 0.42).lerp(Color(0.56, 0.47, 0.38), hell); var gross := Rect2(-size * 0.02, size * 1.04); Stil.fuellend(self, "gemaelde/" + alt, gross, ton); if u > 0.0 and neu != alt: Stil.fuellend(self, "gemaelde/" + neu, gross, Color(ton, u))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.30))
	var a := clampf(_t * 1.6, 0.0, 1.0); var br := minf(820.0, size.x - 120.0); var x0 := (size.x - br) * 0.5
	if _i < _s.size():
		var h := absatzhoehe(_s[_i], 24, br); tafel(Rect2(x0 - 60, maxf(size.y * 0.40 - h * 0.5, 50.0) - 52, br + 120, h + 108)); absatz(Vector2(x0, maxf(size.y * 0.40 - h * 0.5, 50.0)), _s[_i], 24, Color(BONE, a), br)
		knopf("weiter", Rect2(size.x * 0.5 - 110, size.y - 104, 220, 48), "Weiter", _weiter); return
	if _i == _s.size(): _abrechnung(a); knopf("weiter", Rect2(size.x * 0.5 - 110, size.y - 104, 220, 48), "Weiter", _weiter); return
	_schluss(a)
	if not Save.daten("wende").is_empty(): knopf("wende", Rect2(size.x * 0.5 - 560, size.y - 104, 380, 48), "Vor der Glocke neu entscheiden", func() -> void: if Save.laden("wende"): Gebiete.lade())
	knopf("weiter", Rect2(size.x * 0.5 - 165, size.y - 104, 330, 48), "Weiter: Kapitel 1", func() -> void: Gebiete.lade())
	knopf("ende", Rect2(size.x * 0.5 + 180, size.y - 104, 330, 48), "Zum Titelbild", func() -> void: get_tree().change_scene_to_file("res://ui/title.tscn"))

## Was du versprochen hast: das Pfand, wer dich gebeten hat und wie es ausging
static func versprechen() -> Array: return Quests.D.keys().filter(func(q: String) -> bool: return Quests.versprechen(q) and int(State.quests.get(q, 0)) > 0)
func _abrechnung(a: float) -> void:
	var li := versprechen(); var br := minf(900.0, size.x - 120.0); var x := (size.x - br) * 0.5; var h := 96.0; var y := maxf(size.y * 0.42 - li.size() * h * 0.5, 130.0)
	tafel(Rect2(x - 40, y - 86, br + 80, maxf(li.size(), 1) * h + 116)); titel_(Vector2(0, y - 30), "Was du versprochen hast", 30, Color(GOLD, a), size.x)
	if li.is_empty(): text(Vector2(0, y + 40), "Niemandem etwas. Man hat dich gefragt.", 22, Color(BONE, a), size.x, kursiv); return
	for q: String in li:
		var d: Dictionary = Quests.D[q]; var wie := Quests.ausgang(q); var b := Stil.bild("ding/" + str(d.pfand[1])); if b: draw_texture_rect(b, Rect2(x, y, 76, 76), false, Color(1, 1, 1, a))
		text(Vector2(x + 96, y + 26), Dialog.SPRECHER[d.von].get_slice(",", 0), 21, Color(BONE, a), 0.0, Stil.schrift("fett")); rechts(Vector2(x + br, y + 26), Quests.WORT.get(wie, "offen geblieben"), 19, Color(RED if wie == "gebrochen" else (MATT if wie == "" else GOLD), a))
		absatz(Vector2(x + 96, y + 34), d.ausgang[wie] if wie != "" else "Das Pfand steckt noch in deiner Tasche.", 18, Color(BONE, a * 0.85), br - 96); y += h

## Die Seekarte: sieben Glocken, eine davon Varn. Wie Varns Licht aussieht, haengt an der Entscheidung
const LICHTER := [Vector2(0.50, 0.40), Vector2(0.17, 0.33), Vector2(0.36, 0.13), Vector2(0.71, 0.15), Vector2(0.86, 0.38), Vector2(0.73, 0.60), Vector2(0.27, 0.58)]
func _schluss(a: float) -> void:
	var n := int(State.flags.get("ausgang", 1))
	Stil.fuellend(self, "gemaelde/seekarte", Rect2(-size * 0.02, size * 1.04), Color(0.78, 0.74, 0.66, a), 0.5)
	for i in 7:
		var p: Vector2 = LICHTER[i] * size; var an := clampf(_t * 0.7 - 0.45 * i, 0.0, 1.0); var f: Color = Color(1.0, 0.78, 0.42) if i > 0 else [GOLD, Color(0.95, 0.42, 0.30), Color(1.0, 0.92, 0.70), Color(0.62, 0.72, 0.78)][n]; var puls := 0.82 + 0.18 * sin(_t * 2.0 + i * 1.7)
		if i == 0 and n == 1: puls *= 0.5
		draw_circle(p, 40.0, Color(0.02, 0.03, 0.05, 0.35 * an)); for k in 6: draw_circle(p, 34.0 - k * 5.4, Color(f, 0.13 * an * puls))
		draw_circle(p, 3.6, Color(f, an)); if i == 0: text(p + Vector2(-60, 40), "Varn", 17, Color(BONE, an * a), 120.0, kursiv)
	draw_rect(Rect2(0, size.y * 0.66, size.x, size.y * 0.34), Color(0, 0, 0, 0.62))
	titel_(Vector2(0, size.y * 0.66 + 50), "Ende des Prologs", 44, Color(GOLD, a), size.x); text(Vector2(0, size.y * 0.66 + 84), TITEL[n], 21, Color(BONE, a), size.x, kursiv)
	text(Vector2(0, size.y * 0.66 + 114), "%s, Stufe %d  ·  %s  ·  %d:%02d Stunden" % [State.held().name, State.held().stufe(), State.GRAD[State.grad], int(State.zeit) / 3600, int(State.zeit) / 60 % 60], 18, Color(BONE, a), size.x)
	draw_rect(Rect2(0, 0, size.x, 58), Color(0, 0, 0, 0.5)); text(Vector2(0, 40), "Porträts und Gemälde: Google Gemini  ·  Schriften: Alegreya, Cinzel (OFL)  ·  Figuren: Quaternius (CC0)  ·  Oberflächen: Poly Haven (CC0)  ·  Godot Engine (MIT)", 15, Color(MATT, a), size.x)
