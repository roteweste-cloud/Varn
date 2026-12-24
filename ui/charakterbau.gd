class_name Charakterbau
extends Ui
## Baut die Hauptfigur vor dem Spielstart. Links die Schritte mit dem bisher Gewaehlten, in der Mitte die Wahl, rechts die Erklaerung.
## Jeder Schritt hat von Anfang an einen gueltigen Vorschlag, deshalb darf man frei springen und verliert beim Zurueckgehen nichts.
signal fertig(bau: Dictionary)
signal abbruch
const SCHRITTE := ["Klasse", "Werte", "Vergangenheit", "Gestalt", "Name", "Übersicht"]
enum {KLASSE, WERTE, HERKUNFT, GESTALT, NAME, BLATT}
const NAMEN := {"": ["Joris", "Keno", "Tamme", "Fokko", "Hauke", "Enno", "Ties", "Bendix"], "w": ["Elin", "Mara", "Wiebke", "Jorid", "Swantje", "Levke", "Inse", "Dörte"]}
const TASTEN := "ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜß-'"
const NAME_MAX := 14
const LINKS := 24.0
const MITTE_X := 276.0
const RECHTS_B := 368.0
var offen := false
var schritt := KLASSE
var klasse := "klingenwacht"
var herkunft := "kueche"
var plus := "kraft"            # wohin der Punkt bei "Von allem etwas" geht
var gestalt := ""
var haar := -1
var stoff := -1
var bildnis := ""
var name_ := "Joris"
var _eigen := false            # Name selbst gewaehlt, wechselt nicht mehr mit der Gestalt
var _werte := {}               # Klasse -> eigene Verteilung
var _held: Hero
var _figur := Figurbild.new()
var _baum := TreeView.new()
var _lesen := false            # der Talentbaum liegt offen
var _tippt := false
var _ab := 0
var _mx := 0.0
var _zeig_klasse := "klingenwacht"
var _zeig_wert := "kraft"
var _zeig_herkunft := "kueche"

func _ready() -> void: super(); visible = false; add_child(_figur); _baum.lesen = true; _baum.visible = false; add_child(_baum)
func oeffne() -> void:
	State.kapitel = "prolog"; offen = true; visible = true; schritt = KLASSE; fokus = "k" + klasse; _ab = Engine.get_process_frames() + 2; _neu()
func schliesse() -> void: offen = false; visible = false; _lesen = false; _baum.visible = false; _tippt = false

# --- Stand ---
func werte() -> Dictionary: return _werte.get_or_add(klasse, (Abilities.KLASSEN[klasse].attr as Dictionary).duplicate())
static func summe(w: Dictionary) -> int:
	var n := 0; for k: String in w: n += int(w[k])
	return n
func frei() -> int: return Werte.START_SUMME - summe(werte())
func bonus() -> String: var a: String = Herkunft.D[herkunft].attr; return a if a != "" else plus
func bau() -> Dictionary: return {"klasse": klasse, "gestalt": gestalt, "name": _rein(), "attr": werte().duplicate(), "herkunft": herkunft, "plus": plus, "haar": haar, "stoff": stoff, "portraet": bildnis}
func _rein() -> String: var s := name_.strip_edges(); return s if s != "" else str(NAMEN[gestalt][0])
## Probefigur fuer Bild, Baum und Bogen
func _neu() -> void:
	_held = Hero.neu("held", klasse); _held.starte_ausruestung(); State.setze_aussehen(_held, bau()); _held.attr = werte().duplicate(); _held.attr[bonus()] += 1; _held.geaendert()
func _setze(tun: Callable, klang := "befehl") -> void: tun.call(); _neu(); Sfx.ui(klang)

func waehle_klasse(k: String) -> void: klasse = k; _zeig_klasse = k; if Herkunft.D[herkunft].attr == "": plus = plus if plus in SkillTree.ATTR else str(Abilities.KLASSEN[k].rat[0])
func gib(k: String, n: int) -> bool:
	var w := werte(); var v := int(w[k]) + n
	if v < Werte.MIN or v > Werte.START_MAX or n > frei(): return false
	w[k] = v; return true
func waehle_gestalt(g: String) -> void:
	if bildnis != "" and bildnis.ends_with("_w") != (g == "w"): bildnis = ""
	gestalt = g; if not _eigen: name_ = NAMEN[g][0]
## Vorschlag der Klasse uebernehmen und gleich zur Uebersicht
func fertige_figur() -> void:
	_werte.erase(klasse); var r: String = Abilities.KLASSEN[klasse].rat[0]; for h: String in Herkunft.D: if Herkunft.D[h].attr == r: herkunft = h
	_neu(); zu(BLATT)
func zu(s: int) -> void:
	schritt = clampi(s, 0, BLATT); _tippt = false; Sfx.ui("befehl")
	fokus = ["k" + klasse, "+" + _zeig_wert, "h" + herkunft, "g" + gestalt, "n_feld", "los"][schritt]
func weiter() -> void:
	if schritt < BLATT: zu(schritt + 1)
	elif frei() > 0: Sfx.ui("nein"); zu(WERTE)
	else: Sfx.ui("befehl"); schliesse(); fertig.emit(bau())
func zurueck() -> void:
	Sfx.ui("zurueck")
	if schritt == KLASSE: schliesse(); abbruch.emit()
	else: zu(schritt - 1)
func lies_baum(k: String) -> void:
	waehle_klasse(k); _neu(); _baum.h = null; _baum.ziel = SkillTree.MITTE; _baum.zeige(_held); _baum.zoom = TreeView.MIN; _baum.filter = ""; _lesen = true; _ab = Engine.get_process_frames() + 2; Sfx.ui("befehl")

func _process(delta: float) -> void:
	if not offen: return
	_spalte(); _baum.visible = _lesen; _baum.position = Vector2(0, 58); _baum.size = size - Vector2(0, 108); queue_redraw()
	if Engine.get_process_frames() < _ab: return
	var raus := Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu")
	if _lesen:
		if raus: _lesen = false; _baum.visible = false; fokus = "k" + klasse; Sfx.ui("zurueck")
		else: _baum.bediene_baum(delta); _baum.queue_redraw()
		return
	if _tippt:   # getippte Buchstaben sollen nicht zugleich das Menue steuern
		if Input.is_action_just_pressed("m_klick") or Game.using_pad: _tippt = false
		else: return
	if raus: zurueck(); return
	for q: Array in [["tab_l", -1], ["tab_r", 1]]: if Input.is_action_just_pressed(q[0]): zu(posmod(schritt + int(q[1]), SCHRITTE.size())); return
	if schritt in [GESTALT, BLATT]:
		var m := get_local_mouse_position(); if Input.is_action_pressed("m_klick") and _bildfeld().has_point(m): _figur.dreh += (m.x - _mx) * 0.6
		_mx = m.x; _figur.dreh += Input.get_axis("aim_left", "aim_right") * delta * 170.0
	bediene(delta)

func _input(e: InputEvent) -> void:
	if not offen or not _tippt or not e is InputEventKey or not e.pressed: return
	var t := e as InputEventKey; get_viewport().set_input_as_handled(); _ab = Engine.get_process_frames() + 2
	if t.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB]: _tippt = false; fokus = "weiter"
	elif t.keycode == KEY_BACKSPACE: loesche()
	elif t.unicode >= 32: tippe(String.chr(t.unicode))
func tippe(z: String) -> void:
	if not _eigen: name_ = ""; _eigen = true
	var erlaubt := z == " " and name_ != "" and not name_.ends_with(" ") or z.to_upper() != z.to_lower() or z in ["ß", "-", "'"]
	if name_.length() >= NAME_MAX or not erlaubt: Sfx.ui("nein"); return
	name_ += z; Sfx.ui("wahl")
func loesche() -> void: _eigen = true; name_ = name_.left(-1); Sfx.ui("zurueck")

# --- Zeichnen ---
func _rechtsfeld() -> Rect2: return Rect2(size.x - RECHTS_B - 24, 82, RECHTS_B, size.y - 146)
func _mitte() -> Rect2: return Rect2(MITTE_X, 82, size.x - MITTE_X - RECHTS_B - 40, size.y - 146)
func _bildfeld() -> Rect2: return Rect2(_mitte().get_center().x - 20, 84, _mitte().end.x - _mitte().get_center().x + 20, _mitte().size.y - 64) if schritt == GESTALT else _rechtsfeld()
func _draw() -> void:
	hots.clear(); if not offen: return
	grund(0.10); Stil.fuellend(self, "gemaelde/kai", Rect2(0, 0, size.x, 60), Color(0.42, 0.42, 0.46), 0.42)
	titel_(Vector2(LINKS + 4, 40), "Talentbaum: " + _held.titel() if _lesen else "Wer geht hinunter?", 27, GOLD); ranke(59.0)
	draw_rect(Rect2(0, size.y - 48, size.x, 48), Color(0, 0, 0, 0.35)); ranke(size.y - 50.0)
	var raus := "dodge" if Game.using_pad else "menu"
	if _lesen: hinweise(Vector2(24, size.y - 18), [["RS" if Game.using_pad else "Rad", "Zoom"], ["target_next", "Hervorheben"], [raus, "Zurück zur Wahl"]]); return
	_schritte()
	match schritt:
		KLASSE: _klassen()
		WERTE: _wertefeld()
		HERKUNFT: _vergangenheit()
		GESTALT: _aussehen()
		NAME: _namensfeld()
		BLATT: _uebersicht()
	var hin := [["interact", "Wählen"]]; if schritt == KLASSE: hin.append(["m_x", "Talentbaum"])
	hinweise(Vector2(24, size.y - 18), hin + [["tab_l", ""], ["tab_r", "Schritt"], [raus, "Zurück"]] if not _tippt else [["Eingabe", "Fertig"]])

func _schritte() -> void:
	var wahl := [_held.titel(), "  ".join(SkillTree.ATTR.map(func(k: String) -> String: return str(_held.attr[k]))), Herkunft.D[herkunft].name, "Frau" if gestalt == "w" else "Mann", _rein(), "Hinab" if frei() == 0 else "Noch nicht fertig"]
	for i in SCHRITTE.size():
		var r := Rect2(LINKS, 84 + i * 62, 236, 56); var an := feld("s%d" % i, r, zu.bind(i)); reihe(r, an, i == schritt)
		text(r.position + Vector2(20, 25), SCHRITTE[i], 15, Color(1.0, 0.90, 0.66) if i == schritt or an else MATT); kurz(r.position + Vector2(20, 45), wahl[i], 18, BONE, 184)
		if i == WERTE and frei() > 0: symbol("punkt", r.position + Vector2(212, 28), 22)
	var p := Rect2(LINKS + 28, 470, 180, minf(size.y - 470 - 72, 232)); portraet(p, _held.bild())

## Fuss der mittleren Spalte: weitere Knoepfe links, Weiter rechts
func _fuss(liste: Array, weiter_ := "Weiter") -> void:
	var m := _mitte(); var y := m.end.y - 50; var n := liste.size() + 1; var b := (m.size.x - (n - 1) * 10.0) / n
	for i in liste.size(): knopf(liste[i][0], Rect2(m.position.x + i * (b + 10), y, b, 48), liste[i][1], liste[i][2])
	knopf("weiter", Rect2(m.end.x - b, y, b, 48), weiter_, weiter)

func _klassen() -> void:
	var m := _mitte(); var kl: Array = Abilities.KLASSEN.keys(); var z := ceili(kl.size() / 2.0); var b := (m.size.x - 12) * 0.5; var h := (m.size.y - 62.0) / z
	for i in kl.size():
		var k: String = kl[i]; var q: Dictionary = Abilities.KLASSEN[k]; var r := Rect2(m.position.x + (i % 2) * (b + 12), m.position.y + (i / 2) * h, b, h - 10)
		var an := feld("k" + k, r, func() -> void: _setze(waehle_klasse.bind(k)), lies_baum.bind(k)); if an: _zeig_klasse = k; schein(r)
		kasten(r, GOLD if k == klasse else Color(TEAL, 0.28)); var bild := str(q.look) + ("_w" if gestalt == "w" else ""); if not Stil.gibt("portraet/" + bild): bild = Gestalt.ersatz(k, gestalt)
		var hell := Color.WHITE if an or k == klasse else Color(0.66, 0.66, 0.70); var pr := Rect2(r.position + Vector2(8, 8), Vector2((r.size.y - 16) * 0.80, r.size.y - 16)); Stil.gesicht(self, bild, pr, 0.92, hell)
		var x := pr.end.x + 14; var w := r.end.x - x - 12; var y := r.position.y + 32; var nm := Abilities.klassenname(k, gestalt); var g := 20; while g > 13 and titelschrift.get_string_size(nm, 0, -1, g).x > w: g -= 1
		titel_(Vector2(x, y), nm, g, GOLD if an or k == klasse else BONE); y += 6; y += absatz(Vector2(x, y), q.kurz, 17, BONE * hell, w) + 6
		if k == klasse: symbol("haken", Vector2(r.end.x - 20, r.end.y - 20), 26)
		text(Vector2(x, r.end.y - 14), ["", "leicht zu führen", "braucht Übung", "anspruchsvoll"][int(q.stufe)], 15, [MATT, TEAL, STAHL, GOLD][int(q.stufe)])
	_fuss([["baum", "Talentbaum ansehen", func() -> void: lies_baum(klasse)], ["schnell", "Fertige Figur", fertige_figur]]); if not fokus.begins_with("k"): _zeig_klasse = klasse
	_klassenblatt(_rechtsfeld(), _zeig_klasse)

func _punktliste(x: float, y: float, w: float, l: Array, z: String, c: Color) -> float:
	var h := 0.0
	for s: String in l: text(Vector2(x + 2, y + h + 17), z, 20, c, 0.0, Stil.schrift("fett")); h += absatz(Vector2(x + 22, y + h), s, 17, BONE, w - 22) + 1
	return h
func _wesenszug(x: float, y: float, w: float, e: Array, art: String, c: Color) -> float:
	text(Vector2(x, y + 15), e[0], 18, c, 0.0, Stil.schrift("fett")); rechts(Vector2(x + w, y + 15), art, 15, MATT); return 21 + absatz(Vector2(x, y + 21), e[1], 17, BONE, w) + 7
func _klassenblatt(r: Rect2, k: String) -> void:
	var q: Dictionary = Abilities.KLASSEN[k]; kasten(r); var x := r.position.x + 20; var w := r.size.x - 40; var y := r.position.y + 14; var nm := Abilities.klassenname(k, gestalt)
	titel_(Vector2(x, y + 24), nm, 24 if titelschrift.get_string_size(nm, 0, -1, 24).x < w else 19, GOLD); y += 34; y += absatz(Vector2(x, y), SkillTree.quelle(k).text, 17, BONE, w, kursiv) + 6
	y += _punktliste(x, y, w, q.stark, "+", TEAL); y += _punktliste(x, y, w, q.schwach, "−", WERTFARBE.buerde) + 8; trenner(Vector2(x, y), w, 0.6); y += 12
	y += _wesenszug(x, y, w, q.eigenheit, "Eigenheit", TEAL); y += _wesenszug(x, y, w, q.kehrseite, "Kehrseite", WERTFARBE.buerde); trenner(Vector2(x, y + 2), w, 0.6); y += 14
	text(Vector2(x, y + 14), "Sechs Pfade im Baum", 15, MATT); y += 19; y += absatz(Vector2(x, y), Texts.und(SkillTree.quelle(k).pfade.map(func(p: Dictionary) -> String: return p.name)), 17, STAHL, w) + 8
	var eng := r.end.y - y < 62; var gr := 0.62 if eng else 0.86; var iw := 36.0 if eng else 48.0; y = minf(y, r.end.y - iw - 8.0)   # lange Beschreibungen: kleinere Zeichen
	for s: String in ["attack", "core"]: Icons.zeichne(self, Vector2(x + iw * 0.46, y + iw * 0.5), Abilities.D[q.slots[s]], Color.WHITE, gr); kurz(Vector2(x + iw, y + iw * 0.5 + 5), Abilities.D[q.slots[s]].name, 15, BONE, w * 0.55 - iw); x += w * 0.45

func _wertefeld() -> void:
	var m := _mitte(); var w := werte(); var rat: Array = Abilities.KLASSEN[klasse].rat; var h := (m.size.y - 62.0 - 40.0) / 5.0; var y := m.position.y + 40; var mp := get_local_mouse_position()
	var n := frei(); titel_(Vector2(m.position.x + 4, m.position.y + 22), "Verteile deine Punkte", 20); rechts(Vector2(m.end.x - 4, m.position.y + 24), "%d frei" % n if n > 0 else "alle verteilt", 20, GOLD if n > 0 else TEAL, Stil.schrift("fett"))
	for k: String in SkillTree.ATTR:
		var r := Rect2(m.position.x, y, m.size.x, h - 8); var v := int(w[k]); var mit := v + (1 if bonus() == k else 0); var mi := Rect2(r.end.x - 116, r.position.y + 12, 46, 46); var pl := Rect2(r.end.x - 58, r.position.y + 12, 46, 46); kasten(r, GOLD if _zeig_wert == k else Color(TEAL, 0.28))
		var a := feld("-" + k, mi, func() -> void: _setze(func() -> void: pass, "zurueck" if gib(k, -1) else "nein")); var b := feld("+" + k, pl, func() -> void: _setze(func() -> void: pass, "befehl" if gib(k, 1) else "nein")); if a or b or (not Game.using_pad and r.has_point(mp)): _zeig_wert = k
		for q: Array in [[mi, a, "−", v > Werte.MIN], [pl, b, "+", v < Werte.START_MAX and n > 0]]: platz(q[0], -1, q[1]); text(q[0].position + Vector2(0, 33), q[2], 28, BONE if q[3] else Color(MATT, 0.35), 46, Stil.schrift("fett"))
		symbol(k, r.position + Vector2(36, 38), 46); titel_(r.position + Vector2(70, 31), Texts.ATTR[k], 20, Color(1.0, 0.90, 0.66) if _zeig_wert == k else BONE)
		if k in rat: text(r.position + Vector2(78 + titelschrift.get_string_size(Texts.ATTR[k], 0, -1, 20).x, 30), "wichtig für dich", 15, TEAL, 0.0, kursiv)
		# Perlen: gesetzt, Vorschlag der Klasse als Ring, Vergangenheit in Gold. Bei 5 und 8 beginnt eine neue Stufe
		for i in 6:
			var c := r.position + Vector2(80 + i * 26, 53); if i == 5 and mit < 6: continue
			draw_circle(c, 8.5, Color(0.02, 0.02, 0.02, 0.9), true, -1.0, true); if i < mit: draw_circle(c, 7.0, GOLD if i >= v else TEAL, true, -1.0, true)
			if i == int(Abilities.KLASSEN[klasse].attr[k]) - 1: draw_circle(c, 11.0, Color(BONE, 0.7), false, 1.5, true)
			if i == 4: draw_line(c + Vector2(-13, -11), c + Vector2(-13, 11), Color(GOLD, 0.6), 1.5)
		rechts(Vector2(mi.position.x - 16, r.position.y + 47), str(mit), 30, BONE, Stil.schrift("fett"))
		var st := ""; var sc := TEAL; for s: int in Werte.SCHWELLEN: if Werte.gilt(s, mit): st = Werte.D[k].stufen[s][0]; sc = WERTFARBE.buerde if s == 1 else TEAL
		var je := {}; for q: String in Werte.D[k].je: if mit > 1: je[q] = float(Werte.D[k].je[q]) * (mit - 1)
		var zeile := ", ".join(Texts.mods(je)).replace("Dauer von Zuständen", "Dauer").replace("Wirkungsbereich", "Fläche") if not je.is_empty() else "Keine Boni"; var x := r.position.x + 20
		if r.size.y > 84: if st != "": text(Vector2(x, r.end.y - 14), st + ".", 16, sc, 0.0, Stil.schrift("fett")); x += breite(st + ". ", 16, Stil.schrift("fett")) + 4
		if r.size.y > 84: kurz(Vector2(x, r.end.y - 14), zeile, 16, MATT if je.is_empty() else BONE, r.end.x - x - 14)
		y += h
	_fuss([["rat", "Vorschlag der Klasse", func() -> void: _setze(func() -> void: _werte.erase(klasse), "zurueck")]]); wertkarte(_rechtsfeld(), _zeig_wert, int(w[_zeig_wert]) + (1 if bonus() == _zeig_wert else 0))

func _vergangenheit() -> void:
	var m := _mitte(); titel_(Vector2(m.position.x + 4, m.position.y + 22), "Was hast du vor heute Nacht gemacht?", 20); var h := minf((m.size.y - 62.0 - 40.0 - 74.0) / 6.0, 84.0); var y := m.position.y + 40
	for k: String in Herkunft.D:
		var r := Rect2(m.position.x, y, m.size.x, h - 8); var q: Dictionary = Herkunft.D[k]; var an := feld("h" + k, r, func() -> void: _setze(func() -> void: herkunft = k; if q.attr == "" and not plus in SkillTree.ATTR: plus = "kraft")); if an: _zeig_herkunft = k
		reihe(r, an, k == herkunft); var a: String = q.attr if q.attr != "" else plus; symbol(a if q.attr != "" else "punkt", r.position + Vector2(38, r.size.y * 0.5), 34); text(r.position + Vector2(72, r.size.y * 0.5 + 7), q.name, 21, Color(1.0, 0.90, 0.66) if an or k == herkunft else BONE)
		rechts(Vector2(r.end.x - 44, r.get_center().y + 7), "+1 " + (Texts.ATTR[a] if q.attr != "" else "nach Wahl"), 18, TEAL); if k == herkunft: symbol("haken", Vector2(r.end.x - 24, r.get_center().y), 24)
		y += h
	if not fokus.begins_with("h"): _zeig_herkunft = herkunft
	if Herkunft.D[herkunft].attr == "":
		text(Vector2(m.position.x + 4, y + 20), "Der freie Punkt geht auf", 17, MATT); var b := (m.size.x + 8) / 5.0; var i := 0
		for k: String in SkillTree.ATTR: var kw := k; knopf("p" + k, Rect2(m.position.x + i * b, y + 28, b - 8, 40), Texts.ATTR[k], func() -> void: _setze(func() -> void: plus = kw), Callable(), Callable(), 17, GOLD if plus == k else BONE); i += 1
	_fuss([])
	var r := _rechtsfeld(); kasten(r); var q: Dictionary = Herkunft.D[_zeig_herkunft]; var x := r.position.x + 22; var w := r.size.x - 44; var yy := r.position.y + 16
	yy += absatz(Vector2(x, yy), q.name, 24, GOLD, w, titelschrift) + 8; yy += absatz(Vector2(x, yy), q.text, 20, BONE, w) + 12; trenner(Vector2(x, yy), w); yy += 16; yy += absatz(Vector2(x, yy), q.folge, 19, TEAL, w) + 10
	if q.marke != "": yy += absatz(Vector2(x, yy), "Eigene Antworten in Gesprächen, gekennzeichnet mit [%s]." % q.marke, 17, MATT, w) + 12
	var a: String = q.attr if q.attr != "" else plus; var v := int(werte()[a]); text(Vector2(x, yy + 18), Texts.ATTR[a], 20, BONE); rechts(Vector2(x + w, yy + 18), "%d → %d" % [v, v + 1], 21, TEAL, Stil.schrift("fett")); yy += 32
	for s: int in Werte.SCHWELLEN:
		var st: Array = Werte.D[a].stufen[s]
		if Werte.gilt(s, v) and not Werte.gilt(s, v + 1): yy += absatz(Vector2(x, yy), "Damit verlierst du die Schwäche „%s“." % st[0], 18, TEAL, w) + 4
		if s > 1 and Werte.gilt(s, v + 1) and not Werte.gilt(s, v): yy += absatz(Vector2(x, yy), "Damit erreichst du „%s“: %s" % [st[0], st[1]], 18, TEAL, w) + 4

func _aussehen() -> void:
	var m := _mitte(); var x := m.position.x; var b := _bildfeld(); var w := b.position.x - x - 16; var y := m.position.y
	titel_(Vector2(x + 4, y + 22), "Gestalt", 20); y += 36
	for i in 2: var g: String = ["", "w"][i]; knopf("g" + g, Rect2(x + i * (w * 0.5 + 4), y, w * 0.5 - 4, 48), ["Mann", "Frau"][i], func() -> void: _setze(waehle_gestalt.bind(g)), Callable(), Callable(), 20, GOLD if gestalt == g else BONE)
	y += 72; y = _farben(x, y, w, "Haar", "f", Gestalt.HAAR, haar, func(i: int) -> void: haar = i); y = _farben(x, y + 14, w, "Kleidung", "c", Gestalt.STOFF, stoff, func(i: int) -> void: stoff = i)
	absatz(Vector2(x + 4, y + 16), "Ziehen dreht die Figur." if not Game.using_pad else "Der rechte Stick dreht die Figur.", 16, MATT, w, kursiv); _modell(b); _fuss([["zufall", "Zufall", func() -> void: _setze(func() -> void: haar = randi() % Gestalt.HAAR.size(); stoff = randi() % Gestalt.STOFF.size())]])
	# Portraets: frei waehlbar, das der Klasse zuerst
	var r := _rechtsfeld(); kasten(r); titel_(r.position + Vector2(20, 34), "Porträt", 20); absatz(r.position + Vector2(20, 44), "Unabhängig von Klasse und Gestalt.", 16, MATT, r.size.x - 40, kursiv)
	var alle := Gestalt.portraets(); var sp := 3 if alle.size() < 10 else 4; var kb := (r.size.x - 40 - (sp - 1) * 12) / sp; var kh := minf(kb * 1.28, (r.size.y - 90) / ceilf(alle.size() / float(sp)) - 12)
	for i in alle.size(): var p: String = alle[i]; var q := Rect2(r.position + Vector2(20 + (i % sp) * (kb + 12), 78 + (i / sp) * (kh + 12)), Vector2(kb, kh)); var an := feld("b" + p, q, func() -> void: _setze(func() -> void: bildnis = p)); portraet(q, p, an); if _held.bild() == p: symbol("haken", q.end - Vector2(14, 14), 26)
func _farben(x: float, y: float, w: float, s: String, id: String, liste: Array, jetzt: int, tun: Callable) -> float:
	titel_(Vector2(x + 4, y + 16), s, 17); text(Vector2(x + 4 + titelschrift.get_string_size(s, 0, -1, 17).x + 12, y + 16), "wie bei der Klasse üblich" if jetzt < 0 else str(liste[jetzt][0]), 17, BONE); y += 28; var g := 44.0; var je := maxi(int((w + 8) / (g + 8)), 1)
	for i in range(-1, liste.size()):
		var j := i + 1; var r := Rect2(x + 4 + (j % je) * (g + 8), y + (j / je) * (g + 8), g, g); var an := feld("%s%d" % [id, i], r, func() -> void: _setze(tun.bind(i))); platz(r, -1, an)
		if i < 0: symbol("r_system", r.get_center(), 26, Color(0.8, 0.8, 0.8))
		else: var c: Color = liste[i][1]; draw_rect(r.grow(-7), (c * 1.35 if id == "c" else c).clamp())
		if i == jetzt: draw_rect(r.grow(-3), GOLD, false, 2.5)
	return y + ceilf((liste.size() + 1) / float(je)) * (g + 8)
func _modell(r: Rect2) -> void:
	kasten(r); Stil.fuellend(self, "gemaelde/kai", r.grow(-6), Color(0.36, 0.36, 0.40), 0.7); var h := minf(r.size.y - 20, (r.size.x - 12) * 1.8); var g := Vector2(h / 1.8, h); var d := _held.blatt()
	draw_texture_rect(_figur.zeige(d.look, _held.tracht(), d.idle, g), Rect2(r.position + Vector2((r.size.x - g.x) * 0.5, r.size.y - h - 8), g), false); Stil.leiste(self, r)

func _namensfeld() -> void:
	var m := _mitte(); var x := m.position.x; titel_(Vector2(x + 4, m.position.y + 22), "Wie heißt du?", 20); var r := Rect2(x, m.position.y + 38, m.size.x, 58)
	var an := feld("n_feld", r, func() -> void: _tippt = not Game.using_pad; Sfx.ui("wahl"), loesche); reihe(r, an or _tippt, false); var s := name_ + ("|" if _tippt and fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5 else ""); text(r.position + Vector2(24, 38), s, 26, GOLD)
	rechts(r.position + Vector2(r.size.x - 22, 36), "%d von %d" % [name_.length(), NAME_MAX] if _tippt else ("Unten Buchstaben wählen" if Game.using_pad else "Anklicken und tippen"), 16, MATT)
	var y := r.end.y + 18; text(Vector2(x + 4, y + 12), "Namen, die man in Varn hört", 16, MATT); y += 24; var li: Array = NAMEN[gestalt]; var b := (m.size.x + 8) / 4.0
	for i in li.size(): var n: String = li[i]; knopf("v" + n, Rect2(x + (i % 4) * b, y + (i / 4) * 52, b - 8, 44), n, func() -> void: name_ = n; _eigen = true; _neu(); Sfx.ui("befehl"), Callable(), Callable(), 19, GOLD if name_ == n else BONE)
	y += 122; var je := 11; var tb := (m.size.x + 6) / je
	for i in TASTEN.length(): var z := TASTEN[i]; var gross := name_ == "" or name_.ends_with(" ") or name_.ends_with("-") or not _eigen; var zz := z if gross or z == "ß" else z.to_lower(); knopf("z%d" % i, Rect2(x + (i % je) * tb, y + (i / je) * 50, tb - 6, 44), zz, tippe.bind(zz), loesche)
	y += 3 * 50; knopf("z_leer", Rect2(x, y, m.size.x * 0.5 - 4, 44), "Leerzeichen", tippe.bind(" ")); knopf("z_weg", Rect2(x + m.size.x * 0.5 + 4, y, m.size.x * 0.5 - 4, 44), "Löschen", loesche); _fuss([]); _modell(_rechtsfeld())

func _uebersicht() -> void:
	var m := _mitte(); var q: Dictionary = Abilities.KLASSEN[klasse]; var d := _held.blatt(); var r := Rect2(m.position, m.size - Vector2(0, 60)); seite(r); var x := r.position.x + 34; var w := r.size.x - 68; var y := r.position.y + 28
	draw_string(titelschrift, Vector2(x, y + 28), _rein(), 0, -1, 32, TINTE); text(Vector2(x, y + 54), "%s, %s" % [_held.titel(), Herkunft.D[herkunft].name], 20, TINTE_MATT, 0.0, kursiv); y += 72; draw_line(Vector2(x, y), Vector2(x + w, y), Color(TINTE_MATT, 0.5), 1.5); y += 12
	var i := 0; var hz := 29.0
	for k: String in SkillTree.ATTR: var v := int(_held.attr[k]); var yy := y + i * hz; symbol(k, Vector2(x + 13, yy + 13), 25, Color(0.75, 0.62, 0.5)); text(Vector2(x + 34, yy + 20), Texts.ATTR[k], 19, TINTE); rechts(Vector2(x + w * 0.44, yy + 20), str(v), 21, TINTE_ROT if v <= 1 else TINTE, Stil.schrift("fett")); i += 1
	i = 0
	for z: Array in [["Leben", Texts.zahl(d.hp)], ["Schaden", "%d–%d" % [roundi(d.base_min), roundi(d.base_max)]], ["Rüstung", Texts.zahl(d.armor)], ["Haltung", Texts.zahl(d.poise)], ["Kritisch", Texts.zahl(8.0 + _held.mod("krit")) + " %"]]: var yy := y + i * hz; text(Vector2(x + w * 0.56, yy + 20), z[0], 19, TINTE_MATT); rechts(Vector2(x + w, yy + 20), z[1], 20, TINTE, Stil.schrift("fett")); i += 1
	y += 5 * hz + 10; draw_line(Vector2(x, y), Vector2(x + w, y), Color(TINTE_MATT, 0.5), 1.5); y += 10
	var liste := [[q.eigenheit[0], q.eigenheit[1], TINTE], [q.kehrseite[0], q.kehrseite[1], TINTE_ROT]]
	for k: String in SkillTree.ATTR: for s: int in Werte.SCHWELLEN: if Werte.gilt(s, int(_held.attr[k])): liste.append([Werte.D[k].stufen[s][0], Werte.D[k].stufen[s][1], TINTE_ROT if s == 1 else TINTE])
	for e: Array in liste:
		var h := absatzhoehe(e[1], 17, w) + 20.0; if y + h > r.end.y - 26: break
		text(Vector2(x, y + 15), e[0], 18, e[2], 0.0, Stil.schrift("fett")); absatz(Vector2(x, y + 18), e[1], 17, TINTE, w); y += h + 3
	var y2 := m.end.y - 50; var ok := frei() == 0
	if knopf("los", Rect2(m.position.x + m.size.x * 0.25, y2, m.size.x * 0.5, 50), "Hinab" if ok else "Noch %d %s zu verteilen" % [frei(), "Punkt" if frei() == 1 else "Punkte"], weiter, Callable(), Callable(), 22, GOLD): pass
	_modell(_rechtsfeld())
