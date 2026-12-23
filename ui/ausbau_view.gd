class_name AusbauView
extends Ui
## Der kleine Baum einer Faehigkeit. Links die Faehigkeit mit ihren Zahlen, rechts drei Ebenen von unten nach oben, darunter der gewaehlte Knoten.
const GOLD_JE := 5
var offen := false
var am_lager := false
var h: Hero
var s := ""
var _ab := 0                          # ab diesem Bild zaehlen Eingaben
var _sicher := 0.0                    # Zeit fuer den zweiten Druck auf "Alles vergessen"
var _meldung := ""
var _meldung_t := 0.0

func _ready() -> void: super(); visible = false; mouse_filter = MOUSE_FILTER_IGNORE
func oeffne(held: Hero, faehigkeit: String, lager := false) -> void:
	if not Ausbau.hat(faehigkeit) or not faehigkeit in held.bekannt(): Sfx.ui("nein"); return
	h = held; s = faehigkeit; am_lager = lager; offen = true; visible = true; _ab = Engine.get_process_frames() + 1; _sicher = 0.0; _meldung_t = 0.0; Sfx.ui("pause")
	var da := h.ausbau_von(s); var k := Ausbau.naechster(s, da, 99); fokus = k if k != "" else "a0"; queue_redraw()
func schliesse() -> void: offen = false; visible = false; Sfx.ui("zurueck")

func _process(delta: float) -> void:
	if not offen: return
	var ueber: Ui = get_parent() as Ui; if ueber: saum = ueber.saum; position = Vector2.ZERO; size = ueber.size   # liegt im Menue, das schon eingerueckt ist
	_sicher -= delta; _meldung_t -= delta; queue_redraw()
	if Engine.get_process_frames() < _ab: return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): schliesse(); return
	bediene(delta)

func _sag(t: String) -> void: _meldung = t; _meldung_t = 2.5
func nimm(k: String) -> void:
	if h.baue_aus(s, k): Sfx.ui("befehl"); State.geaendert.emit()
	else: Sfx.ui("nein")
func vergiss(k: String) -> void:
	if not k in h.ausbau_von(s): Sfx.ui("nein"); return
	if not h.darf_abbauen(s, k): Sfx.ui("nein"); _sag("Höhere Ebenen brauchen diese Punkte."); return
	if not am_lager and State.gold < GOLD_JE: Sfx.ui("nein"); _sag("Zu wenig Gold."); return
	if not am_lager: State.gold -= GOLD_JE
	h.baue_ab(s, k); Sfx.ui("zurueck"); State.geaendert.emit()
func alles() -> void:
	var n := h.ausbau_von(s).size(); var preis := 0 if am_lager else n * GOLD_JE
	if n == 0: Sfx.ui("nein"); return
	if State.gold < preis: Sfx.ui("nein"); _sag("Dafür fehlen %d Gold." % (preis - State.gold)); return
	if _sicher <= 0.0: _sicher = 2.5; _sag("Noch einmal drücken: alles vergessen" + (", %d Gold" % preis if preis > 0 else "")); Sfx.ui("wahl"); return
	State.gold -= preis; h.baue_alles_ab(s); _sicher = 0.0; _meldung_t = 0.0; Sfx.ui("zurueck"); State.geaendert.emit()

## Faehigkeit ohne und mit dem gewaehlten Knoten. Eine andere Umwandlung weicht dafuer
func vergleich(k: String) -> Array:
	var da := h.ausbau_von(s); var ohne: Array = da.filter(func(x: String) -> bool: return x != k); var mit: Array = ohne.filter(func(x: String) -> bool: return not (k.begins_with("um_") and x.begins_with("um_"))) + [k]
	return [h.wirksam(s, ohne if k in da else da), h.wirksam(s, mit)]

# --- Zeichnen ---
func _draw() -> void:
	if not offen or h == null: return
	hots.clear(); grund(0.10); var frei := h.punkte_frei(); var a := h.wirksam(s)
	titel_(Vector2(28, 36), "Ausbau", 24); text(Vector2(40 + titelschrift.get_string_size("Ausbau", 0, -1, 24).x, 35), "%s, Stufe %d" % [h.name, h.stufe()], 18, MATT)
	rechts(Vector2(size.x - 28, 37), "Punkte frei" if frei != 1 else "Punkt frei", 18, MATT); rechts(Vector2(size.x - 38 - breite("Punkte frei" if frei != 1 else "Punkt frei", 18), 39), str(frei), 32, TEAL if frei > 0 else MATT, Stil.schrift("fett")); ranke(51.0)
	var unten := size.y - 60.0; var x0 := 428.0; var w := size.x - x0 - 24.0; var hs := clampf((size.y - 720.0) * 0.2 + 112.0, 112.0, 130.0)
	var r := Rect2(x0, 68, w, unten - 68.0 - hs - 10.0); _baum(r)   # setzt auch die Felder, deshalb vor den Texten
	if not Ausbau.knoten(s).has(fokus): fokus = "a0"
	_tafel(Rect2(24, 68, 388, unten - 68.0), a); _streifen(Rect2(x0, unten - hs, w, hs))
	draw_rect(Rect2(0, size.y - 48, size.x, 48), Color(0, 0, 0, 0.35)); ranke(size.y - 50.0)
	hinweise(Vector2(24, size.y - 18), [["interact", "Lernen"], ["m_y", "Vergessen" + ("" if am_lager else " (%d Gold)" % GOLD_JE)], ["m_x", "Alles vergessen"], ["dodge" if Game.using_pad else "menu", "Zurück"]])
	if _meldung_t > 0.0: rechts(Vector2(size.x - 28, size.y - 18), _meldung, 19, GOLD)
	else: symbol("gold", Vector2(size.x - 40, size.y - 24), 28); rechts(Vector2(size.x - 60, size.y - 18), str(State.gold), 19, GOLD)

func _tafel(r: Rect2, a: Dictionary) -> void:
	kasten(r); var x := r.position.x + 20; var w := r.size.x - 40; var y := r.position.y + 20; var u := Rect2(x, y, 136, 136); var ult := a.has("ult")
	schein(u.grow(-4), Color(1.0, 0.76, 0.36), 0.35 + 0.05 * h.ausbau_punkte(s)); platz(u, 2 if ult else -1); Icons.zeichne(self, u.get_center(), a, Color.WHITE, 2.42)
	var tx := u.end.x + 16; var tw := r.end.x - 14 - tx; var gr := 23; var lang := 0.0; for wort: String in str(a.name).split(" "): lang = maxf(lang, titelschrift.get_string_size(wort, 0, -1, 23).x)
	if lang > tw: gr = maxi(int(23.0 * tw / lang), 14)
	draw_multiline_string(titelschrift, Vector2(tx, y + 24), a.name, HORIZONTAL_ALIGNMENT_LEFT, tw, gr, 3, GOLD); var yy := y + titelschrift.get_multiline_string_size(a.name, HORIZONTAL_ALIGNMENT_LEFT, tw, gr).y + 6
	yy += absatz(Vector2(tx, yy), {"grund": "Grundangriff", "kern": "Kernfähigkeit", "fertig": "Fähigkeit", "ult": "Endfähigkeit"}[Abilities.typ(a)], 16, MATT, tw, kursiv); var p := h.ausbau_punkte(s)
	yy += absatz(Vector2(tx, yy), "%d Punkte im Ausbau" % p if p != 1 else "1 Punkt im Ausbau", 16, TEAL if p > 0 else MATT, tw); y = maxf(u.end.y, yy) + 12
	y += absatz(Vector2(x, y), a.desc, 17, BONE, w) + 8; trenner(Vector2(x - 6, y + 2), w + 12); y += 18
	# Zahlen: was der Knoten aendert, steht vorher und nachher da
	var v := vergleich(fokus); var b: float = h.blatt().base; var alt := {}; for q: Array in Texts.werte(v[0], b): alt[q[0]] = q
	var li := []; for q: Array in Texts.werte(v[1], b): li.append([q[0], alt.get(q[0], []), q]); alt.erase(q[0])
	for k: String in alt: li.append([k, alt[k], []])
	var anders := func(q: Array) -> bool: return q[1].is_empty() or q[2].is_empty() or q[1][1] != q[2][1]
	var platz_ := r.end.y - 14.0 - y; var viele := floori(platz_ / 21.0); var i := li.size() - 1
	while li.size() > viele and i > 0:   # reicht der Platz nicht, entfallen von unten Zeilen ohne Aenderung
		if not anders.call(li[i]): li.remove_at(i)
		i -= 1
	var hz := minf(platz_ / maxf(li.size(), 1.0), 27.0); var pfeil := " → "
	for q: Array in li:
		var neu: bool = anders.call(q); if neu: draw_rect(Rect2(x - 8, y, w + 16, hz - 1.0), Color(0.93, 0.74, 0.42, 0.10))
		var gut := 1.0 if q[1].is_empty() else -1.0 if q[2].is_empty() else signf(float(q[2][2]) - float(q[1][2])) * float(q[2][3]); var f := BONE if not neu else TEAL.lightened(0.2) if gut > 0.0 else RED.lightened(0.15) if gut < 0.0 else GOLD
		var gl := y + hz * 0.5 + 6.0; var rx := x + w
		var neu_t: String = "–" if q[2].is_empty() else q[2][1]; rechts(Vector2(rx, gl), neu_t, 16, f); rx -= breite(neu_t, 16)
		if neu: var at: String = ("–" if q[1].is_empty() else str(q[1][1])) + pfeil; rechts(Vector2(rx, gl), at, 16, MATT); rx -= breite(at, 16)
		kurz(Vector2(x, gl), q[0], 16, BONE if neu else MATT, rx - x - 8.0); y += hz

## Hoehen der drei Ebenen und der beiden Schwellen, von oben: Umwandlungen, Schwelle, Ebene 2, Schwelle, Ebene 1
func _baum(r: Rect2) -> void:
	kasten(r); var da := h.ausbau_von(s); var p := h.ausbau_punkte(s); var frei := h.punkte_frei(); var luft := (r.size.y - 124.0 - 2.0 * 108.0 - 2.0 * 34.0 - 20.0) / 6.0
	var y3 := r.position.y + 10.0 + luft; var s2 := y3 + 124.0 + luft; var y2 := s2 + 34.0 + luft; var s1 := y2 + 108.0 + luft; var y1 := s1 + 34.0 + luft
	for q: Array in [[r.position.y + 9.0, s2, 3], [s2 + 34.0, s1, 2], [s1 + 34.0, r.end.y - 9.0, 1]]:   # offene Ebenen sind warm hinterlegt
		var auf_: bool = p >= Ausbau.AB[q[2]]; draw_rect(Rect2(r.position.x + 9, q[0], r.size.x - 18, q[1] - q[0]), Color(0.60, 0.42, 0.20, 0.13) if auf_ else Color(0.0, 0.0, 0.02, 0.34))
		var m: float = (q[0] + q[1]) * 0.5; titel_(Vector2(r.position.x + 18, m - 6), "Ebene %d" % q[2], 14, STAHL if auf_ else MATT.darkened(0.25)); text(Vector2(r.position.x + 18, m + 14), "je %d Punkte" % Ausbau.KOSTEN[q[2]], 16, MATT if auf_ else MATT.darkened(0.3))
	var orte := {}; var gr := 70.0; var li := r.position.x + 118.0; var br := r.size.x - 130.0
	for e: int in [1, 2]:
		var kn := Ausbau.ebene(s, e); for i in kn.size(): orte[kn[i].id] = Vector2(li + br * (i + 0.5 + (0.5 if e == 2 else 0.0)) / 5.0, (y1 if e == 1 else y2) + 36.0)
	var um := Ausbau.ebene(s, 3); var kw := minf((br - (um.size() - 1) * 12.0) / um.size(), 330.0); var links := li + (br - um.size() * kw - (um.size() - 1) * 12.0) * 0.5
	for i in um.size(): orte[um[i].id] = Vector2(links + i * (kw + 12.0) + kw * 0.5, y3 + 62.0)
	for y: float in [s2, s1]: draw_rect(Rect2(r.position.x + 9, y, r.size.x - 18, 34), Color(0, 0, 0, 0.42)); for z: float in [y, y + 34.0]: draw_line(Vector2(r.position.x + 9, z), Vector2(r.end.x - 9, z), Color(0.50, 0.42, 0.31, 0.7), 1.5)
	# Linien: jeder Knoten fuehrt zu seinen Nachbarn darueber. Gelernte Wege leuchten
	var linie := func(v: String, n: String, oben: float, un: float) -> void:
		var a: Vector2 = orte[v] - Vector2(0, un); var b: Vector2 = orte[n] + Vector2(0, oben); var pts := PackedVector2Array(); var hell: bool = v in da and n in da; var halb: bool = v in da
		for j in 13: var f := j / 12.0; pts.append(Vector2(lerpf(a.x, b.x, smoothstep(0.0, 1.0, f)), lerpf(a.y, b.y, f)))
		draw_polyline(pts, Color(0.01, 0.012, 0.015, 0.8), 6.0, true); draw_polyline(pts, GOLD if hell else Color(0.62, 0.47, 0.27, 0.9) if halb else Color(0.34, 0.31, 0.28, 0.75), 3.0 if hell else 2.0, true)
	for i in 4: for j in 2: linie.call("a%d" % (i + j), "b%d" % i, 74.0, gr * 0.5)
	for i in 4: for j in um.size(): if absf((i + 0.5) / 4.0 - (j + 0.5) / um.size()) < 0.30: linie.call("b%d" % i, um[j].id, 62.0, gr * 0.5)
	_schwelle(Rect2(r.position.x + 9, s2, r.size.x - 18, 34), 3, p); _schwelle(Rect2(r.position.x + 9, s1, r.size.x - 18, 34), 2, p)
	for e: int in [1, 2]: for k: Dictionary in Ausbau.ebene(s, e): _knoten(k, orte[k.id], gr, br / 5.0, da, p, frei)
	for k: Dictionary in um: _umwandlung(k, Rect2(orte[k.id] - Vector2(kw * 0.5, 62), Vector2(kw, 124)), da, p, frei)

func _schwelle(r: Rect2, e: int, p: int) -> void:
	var soll: int = Ausbau.AB[e]; var offen_ := p >= soll; var fehlt := soll - p
	var t := "Ebene %d ist offen" % e if offen_ else "noch %d %s bis Ebene %d" % [fehlt, "Punkt" if fehlt == 1 else "Punkte", e]; var tw := breite(t, 17); var bw := 200.0; var x := r.position.x + (r.size.x - tw - bw - 44.0) * 0.5; var m := r.get_center().y; var sch := Rect2(x - 14, r.position.y + 1, tw + bw + 74.0, r.size.y - 2); Stil.flaeche(self, "leder", sch); draw_rect(sch, Color(0, 0, 0, 0.35 if offen_ else 0.55)); draw_rect(sch, Color(0.50, 0.42, 0.31, 0.8), false, 1.5)
	symbol("haken" if offen_ else "schloss", Vector2(x + 10, m), 22, Color.WHITE if offen_ else Color(0.75, 0.75, 0.75)); text(Vector2(x + 28, m + 6), t, 17, GOLD if offen_ else BONE); balken(Rect2(x + 44 + tw, m - 4, bw, 8), minf(float(p) / soll, 1.0), GOLD if offen_ else TEAL)

## 0 = gelernt, 1 = jetzt moeglich, 2 = zu wenig freie Punkte, 3 = Ebene gesperrt, 4 = andere Umwandlung aktiv
func stand(k: Dictionary, da: Array, p: int, frei: int) -> int:
	if k.id in da: return 0
	if k.ebene == 3 and not Ausbau.umwandlung(s, da).is_empty(): return 4
	if p < Ausbau.AB[k.ebene]: return 3
	return 1 if frei >= Ausbau.KOSTEN[k.ebene] else 2

func _marke(c: Vector2, n: int, st: int) -> void:
	if st == 0: symbol("haken", c, 26); return
	draw_circle(c, 12.5, Color(0.03, 0.025, 0.02), true, -1.0, true); draw_circle(c, 12.5, GOLD if st == 1 else Color(0.45, 0.40, 0.33), false, 1.8, true); draw_string(Stil.schrift("fett"), c + Vector2(-12, 6), str(n), HORIZONTAL_ALIGNMENT_CENTER, 24, 17, GOLD if st == 1 else MATT)

func _knoten(k: Dictionary, c: Vector2, gr: float, br: float, da: Array, p: int, frei: int) -> void:
	var id: String = k.id; var st := stand(k, da, p, frei); var an := feld(id, Rect2(c - Vector2(br * 0.5 - 3.0, 36), Vector2(br - 6.0, 108)), nimm.bind(id), alles, vergiss.bind(id)); var hat := st == 0; var g := Vector2(gr, gr)
	var ton: Color = [Color.WHITE, Color(0.92, 0.92, 0.92), Color(0.72, 0.72, 0.72), Color(0.46, 0.46, 0.50), Color(0.5, 0.5, 0.5)][st]
	if hat: draw_texture_rect(Stil.bild("fuellschein"), Rect2(c - g * 1.1, g * 2.2), false, Color(1.0, 0.72, 0.30, 0.8))
	draw_circle(c, gr * 0.38, Color(0.055, 0.042, 0.036).lerp(GOLD, 0.26 if hat else 0.08) * Color(ton, 1.0), true, -1.0, true); draw_texture_rect(Stil.bild("k_gross_an" if hat else "k_gross"), Rect2(c - g * 0.5, g), false, ton)
	symbol(k.zeichen, c, gr * 0.56, ton); if an: draw_arc(c, gr * 0.56 + sin(Time.get_ticks_msec() * 0.005) * 1.5, 0, TAU, 40, BONE, 2.5, true)
	_marke(c + Vector2(gr * 0.40, gr * 0.34), Ausbau.KOSTEN[k.ebene], st)
	draw_multiline_string(schrift, c + Vector2(-br * 0.5 + 2.0, gr * 0.5 + 17.0), k.name, HORIZONTAL_ALIGNMENT_CENTER, br - 4.0, 17, 2, Color(1.0, 0.90, 0.66) if hat or an else BONE * Color(ton, 1.0))

func _umwandlung(k: Dictionary, r: Rect2, da: Array, p: int, frei: int) -> void:
	var id: String = k.id; var st := stand(k, da, p, frei); var an := feld(id, r, nimm.bind(id), alles, vergiss.bind(id)); var hat := st == 0; var ton: Color = [Color.WHITE, Color(0.95, 0.95, 0.95), Color(0.75, 0.75, 0.75), Color(0.48, 0.48, 0.52), Color(0.42, 0.42, 0.45)][st]
	if hat: schein(r, Color(1.0, 0.70, 0.28), 1.0)
	Stil.flaeche(self, "leder", r.grow(-2), Color(0.85, 0.72, 0.55) if hat else Color(0.5, 0.5, 0.5) * Color(ton, 1.0)); Stil.leiste(self, r, Color(1.25, 1.08, 0.80) if hat else ton)
	if an: draw_rect(r.grow(5), Color(BONE, 0.75 + 0.2 * sin(Time.get_ticks_msec() * 0.005)), false, 2.5)
	var b := 80.0 if r.size.x < 260.0 else 94.0; var u := Rect2(r.position + Vector2(12, (r.size.y - b) * 0.5), Vector2(b, b)); platz(u, 3 if hat else 1, false, ton); if not Stil.kachel(self, id, u.get_center(), b * 0.81, ton): symbol(k.zeichen, u.get_center(), b * 0.69, ton)
	var x := u.end.x + 9; var w := r.end.x - 9 - x; var fett := Stil.schrift("fett"); var gr := 19   # das laengste Wort muss in die Zeile passen
	for wort: String in str(k.name).split(" "): while gr > 13 and breite(wort, gr, fett) > w: gr -= 1
	var f := Color(1.0, 0.90, 0.66) if hat or an else BONE * Color(ton, 1.0); var hn := absatzhoehe(k.name, gr, w, fett); var y := r.get_center().y - (hn + 22.0) * 0.5
	absatz(Vector2(x, y), k.name, gr, f, w, fett); absatz(Vector2(x, y + hn), Ausbau.UM_ART[k.um], 16, (GOLD if hat else MATT) * Color(ton, 1.0), w, kursiv); _marke(u.end - Vector2(10, 3), Ausbau.KOSTEN[3], st)

func _streifen(r: Rect2) -> void:
	kasten(r); var k: Dictionary = Ausbau.knoten(s)[fokus]; var da := h.ausbau_von(s); var p := h.ausbau_punkte(s); var st := stand(k, da, p, h.punkte_frei()); var x := r.position.x + 22; var w := r.size.x - 44; var preis: int = Ausbau.KOSTEN[k.ebene]
	var sagt: String = ["Gelernt" if h.darf_abbauen(s, fokus) else "Gelernt, trägt höhere Ebenen", "Kostet %d Punkte" % preis, "Kostet %d Punkte, frei sind %d" % [preis, h.punkte_frei()], "Noch %d Punkte in dieser Fähigkeit nötig" % (Ausbau.AB[k.ebene] - p), "Nur eine Umwandlung ist möglich"][st]
	rechts(Vector2(x + w, r.position.y + 34), sagt, 17, [TEAL, GOLD, RED, RED, RED][st]); titel_(Vector2(x, r.position.y + 35), k.name, 20, GOLD if k.ebene == 3 else STAHL)
	absatz(Vector2(x, r.position.y + 43), Ausbau.text(k, h.wirksam(s, da.filter(func(q: String) -> bool: return not q.begins_with("um_") and q != fokus))) + ("" if k.ebene == 3 else "."), 18, BONE, w)
