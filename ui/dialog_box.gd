class_name DialogBox
extends Ui
## Gespraechsfenster aus einem Stueck: links das Portraet, das in die Flaeche auslaeuft, rechts Text und Antworten. Alles steht sofort da.
signal zu_ende
signal gesagt(wer: String)
signal regie(was: PackedStringArray)
const FARBE := {"hedda": Color(0.92, 0.66, 0.45), "sefka": Color(0.45, 0.88, 0.80), "iven": Color(1.0, 0.86, 0.56), "dorrin": Color(0.60, 0.74, 1.0), "grete": Color(0.86, 0.70, 0.78), "pell": Color(0.72, 0.80, 0.84), "ollo": Color(0.98, 0.76, 0.50), "nele": Color(1.0, 0.90, 0.66), "harm": Color(0.78, 0.76, 0.86), "jonte": Color(0.90, 0.82, 0.62), "bente": Color(0.95, 0.50, 0.40), "zoellner": Color(0.62, 0.92, 0.84), "wache": Color(0.70, 0.78, 0.72), "maren": Color(0.55, 0.92, 0.86), "stimme": Color(0.80, 0.96, 0.90), "held": Color(0.93, 0.74, 0.42)}
var d: Dialog
var _teil: Array = []
var _i := 0
var _z := {}
var _wahl: Array = []
var _ab := 0
var _still := 0.0   # Rest einer Stille aus der Regie
func _ready() -> void: super(); visible = false

func starte(n: String) -> void:
	d = Dialog.lade(n); visible = true; Game.talking = true; _ab = Engine.get_process_frames() + 2; _springe("start")
func _springe(m: String) -> void:
	if m == "ende": visible = false; Game.talking = false; d = null; _wahl = []; Journal.gespraech_aus(); zu_ende.emit(); return
	_teil = d.teile[m]; _i = 0; _wahl = []; _weiter()
func _weiter() -> void:
	_still = 0.0
	while _i < _teil.size():
		var x: Dictionary = _teil[_i]; _i += 1
		if x.has("wenn") and not Dialog.gilt(x.wenn): continue
		match x.art:
			"zeile":
				_z = x.duplicate(); _z.text = Dialog.fuelle(x.text); gesagt.emit(x.wer)
				if not _spricht_noch(): _sammle()
				return
			"regie":
				if x.was[0] == "stille": _still = x.was[1].to_float(); _z = {}; _ab = Engine.get_process_frames(); return
				regie.emit(x.was)
			"wirkung": for w: String in x.tun: Dialog.tue(w)
			"sprung": _springe(x.ziel); return
			"antwort": _i -= 1; _sammle(); return
	_springe("ende")
## Folgt auf diese Zeile noch etwas anderes als Antworten?
func _spricht_noch() -> bool:
	for k in range(_i, _teil.size()):
		var x: Dictionary = _teil[k]; if x.has("wenn") and not Dialog.gilt(x.wenn): continue
		return x.art != "antwort"
	return true
func _sammle() -> void:
	_wahl = []; _ab = maxi(_ab, Engine.get_process_frames() + 10)   # wer schnell weiterdrueckt, antwortet nicht aus Versehen
	for k in range(_i, _teil.size()): var x: Dictionary = _teil[k]; if x.art == "antwort" and (not x.has("wenn") or Dialog.gilt(x.wenn)): _wahl.append(x)
	fokus = "a0"

func waehle(k: int) -> void:
	var x: Dictionary = _wahl[k]; _wahl = []; Sfx.ui("befehl"); Journal.antwort(_z.get("wer", ""), Dialog.fuelle(x.text))
	for w: String in x.tun: Dialog.tue(w)
	_springe(x.ziel)

func _process(delta: float) -> void:
	if d == null: return
	size = get_viewport_rect().size; queue_redraw()
	if Engine.get_process_frames() < _ab: return
	var druck := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("dodge") or (not Game.using_pad and Input.is_action_just_pressed("m_klick"))
	if _still > 0.0:
		_still -= delta; if _still <= 0.0 or (druck and Engine.get_process_frames() > _ab + 20): _weiter()   # wer die Szene kennt, darf weiterdruecken
		return
	if not _wahl.is_empty(): bediene(delta)
	elif druck: Sfx.ui("wahl"); _weiter()

## Zifferntasten waehlen die Antwort direkt
func _unhandled_key_input(e: InputEvent) -> void:
	if d == null or not e.pressed or e.echo or Engine.get_process_frames() < _ab: return
	var i: int = e.physical_keycode - KEY_1; if i >= 0 and i < _wahl.size(): waehle(i)

func _verlauf(r: Rect2, o: float, u: float) -> void: draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([Color(0, 0, 0, o), Color(0, 0, 0, o), Color(0, 0, 0, u), Color(0, 0, 0, u)]))
## Antworten: ein warmer Ton, damit sie sich vom Gesprochenen abheben. Die gewaehlte leuchtet, eine Flaeche bekommt sie nicht
const ANTWORT := Color(0.86, 0.68, 0.42)
const ANTWORT_AN := Color(1.0, 0.92, 0.66)
const KOPFBREITE := 214.0
func _draw() -> void:
	hots.clear(); if d == null: return
	if _still > 0.0: _verlauf(Rect2(0, 0, size.x, 110), 0.75, 0.0); _verlauf(Rect2(0, size.y - 110, size.x, 110), 0.0, 0.75); return
	var wer: String = _z.get("wer", ""); var nm: String = Dialog.SPRECHER.get(wer, ""); if wer == "held": nm = State.held().name
	var kopf := Stil.sprecher(wer); var mit := nm != "" and Stil.gibt("portraet/" + kopf); var gr := 22; var s: String = _z.get("text", "")
	var w := minf(size.x - 80, 1160.0); var x := (size.x - w) * 0.5; var tx := x + (KOPFBREITE + 22.0 if mit else 48.0); var tw := x + w - 44.0 - tx
	var th := absatzhoehe(s, gr, tw, kursiv if wer == "erzaehler" else null); var hoch: Array[float] = []; var ah := 0.0
	for i in _wahl.size(): hoch.append(absatzhoehe(Dialog.fuelle(_wahl[i].text), 20, tw - 44) + 9.0); ah += hoch[i]
	var hoehe := maxf((60.0 if nm != "" else 28.0) + th + (ah + 40.0 if ah > 0.0 else 52.0), 252.0 if mit else 0.0); var y := size.y - hoehe - 20.0; var r := Rect2(x, y, w, hoehe)
	_verlauf(Rect2(0, 0, size.x, 110), 0.75, 0.0); _verlauf(Rect2(0, y - 110, size.x, 110), 0.0, 0.55); draw_rect(Rect2(0, y, size.x, size.y - y), Color(0, 0, 0, 0.55)); Stil.flaeche(self, "dunkel", r.grow(-2))
	if mit:   # Ausschnitt im Seitenverhaeltnis der Spalte, Gesicht im oberen Drittel
		var t := Stil.bild("portraet/" + kopf); var g := t.get_size(); var pb := KOPFBREITE + 34.0; var q := Vector2(g.x, g.x * (hoehe - 6.0) / pb); if q.y > g.y: q *= g.y / q.y
		Stil.weich(self, t, Rect2(x + 3, y + 3, pb, hoehe - 6.0), Rect2(Vector2(clampf(g.x * 0.47 - q.x * 0.47, 0.0, g.x - q.x), clampf(g.y * 0.40 - q.y * 0.46, 0.0, g.y - q.y)), q), Vector4(0.0, 0.0, 0.36, 0.0))
	tafelrand(r); var ty := y + 22.0
	if nm != "": titel_(Vector2(tx, y + 40), nm, 24, FARBE.get(wer, GOLD)); ty = y + 54.0
	absatz(Vector2(tx, ty), s, gr, BONE if wer != "erzaehler" else Color(0.80, 0.84, 0.78), tw, kursiv if wer == "erzaehler" else null)
	if _wahl.is_empty(): var bw := breite("Weiter", 18); text(Vector2(x + w - 36 - bw, y + hoehe - 20), "Weiter", 18, MATT); taste_(Vector2(x + w - 76 - bw, y + hoehe - 40), taste("interact")); return
	var ay := maxf(ty + th + 16.0, y + hoehe - ah - 22.0) if not mit else ty + th + 16.0
	for i in _wahl.size():
		var z := Rect2(tx - 8, ay, tw + 16, hoch[i]); var an := feld("a%d" % i, z, waehle.bind(i)); var f := ANTWORT_AN if an else ANTWORT
		if an: juwel(Vector2(tx - 6, ay + 17), 17.0)
		text(Vector2(tx + 10, ay + 23), "%d." % (i + 1), 20, f, 0.0, Stil.schrift("fett" if an else "text")); absatz(Vector2(tx + 40, ay + 2), Dialog.fuelle(_wahl[i].text), 20, f, tw - 44); ay += hoch[i]
