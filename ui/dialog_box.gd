class_name DialogBox
extends Ui
## Gespraechsfenster. Text laeuft ein, Antworten erscheinen darunter.
signal zu_ende
signal gesagt(wer: String)
const FARBE := {"hedda": Color(0.92, 0.66, 0.45), "sefka": Color(0.45, 0.88, 0.80), "iven": Color(1.0, 0.86, 0.56), "dorrin": Color(0.60, 0.74, 1.0), "grete": Color(0.86, 0.70, 0.78), "pell": Color(0.72, 0.80, 0.84), "ollo": Color(0.98, 0.76, 0.50), "nele": Color(1.0, 0.90, 0.66), "harm": Color(0.78, 0.76, 0.86), "jonte": Color(0.90, 0.82, 0.62), "bente": Color(0.95, 0.50, 0.40), "zoellner": Color(0.62, 0.92, 0.84), "wache": Color(0.70, 0.78, 0.72), "maren": Color(0.55, 0.92, 0.86), "stimme": Color(0.80, 0.96, 0.90), "held": Color(0.93, 0.74, 0.42)}
var d: Dialog
var _teil: Array = []
var _i := 0
var _z := {}
var _wahl: Array = []
var _lauf := 0.0
var _ab := 0
func _ready() -> void: super(); visible = false

func starte(n: String) -> void:
	d = Dialog.lade(n); visible = true; Game.talking = true; _ab = Engine.get_process_frames() + 2; _springe("start")
func _springe(m: String) -> void:
	if m == "ende": visible = false; Game.talking = false; d = null; _wahl = []; zu_ende.emit(); return
	_teil = d.teile[m]; _i = 0; _wahl = []; _weiter()
func _weiter() -> void:
	while _i < _teil.size():
		var x: Dictionary = _teil[_i]; _i += 1
		if x.has("wenn") and not Dialog.gilt(x.wenn): continue
		match x.art:
			"zeile":
				_z = x.duplicate(); _z.text = Dialog.fuelle(x.text); _lauf = 0.0; gesagt.emit(x.wer)
				if not _spricht_noch(): _sammle()
				return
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
	_wahl = []
	for k in range(_i, _teil.size()): var x: Dictionary = _teil[k]; if x.art == "antwort" and (not x.has("wenn") or Dialog.gilt(x.wenn)): _wahl.append(x)
	fokus = "a0"

func waehle(k: int) -> void:
	var x: Dictionary = _wahl[k]; _wahl = []; Sfx.ui("befehl")
	for w: String in x.tun: Dialog.tue(w)
	_springe(x.ziel)

func _process(delta: float) -> void:
	if d == null: return
	size = get_viewport_rect().size; _lauf += delta * 62.0; queue_redraw()
	if Engine.get_process_frames() < _ab: return
	var fertig: bool = _lauf >= str(_z.get("text", "")).length()
	var druck := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("dodge") or (not Game.using_pad and Input.is_action_just_pressed("m_klick"))
	if not fertig:
		if druck: _lauf = 9999.0
	elif not _wahl.is_empty(): bediene(delta)
	elif druck: Sfx.ui("wahl"); _weiter()

## Zifferntasten waehlen die Antwort direkt
func _unhandled_key_input(e: InputEvent) -> void:
	if d == null or not e.pressed or e.echo or Engine.get_process_frames() < _ab or _lauf < str(_z.get("text", "")).length(): return
	var i: int = e.physical_keycode - KEY_1; if i >= 0 and i < _wahl.size(): waehle(i)

func _verlauf(r: Rect2, o: float, u: float) -> void: draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([Color(0, 0, 0, o), Color(0, 0, 0, o), Color(0, 0, 0, u), Color(0, 0, 0, u)]))
func _draw() -> void:
	hots.clear(); if d == null: return
	var wer: String = _z.get("wer", ""); var nm: String = Dialog.SPRECHER.get(wer, ""); if wer == "held": nm = State.held().name
	var kopf := Stil.sprecher(wer); var mit := nm != "" and Stil.gibt("portraet/" + kopf); var fertig: bool = _lauf >= str(_z.get("text", "")).length(); var gr := 22
	var w := minf(size.x - 80, 1160.0); var x := (size.x - w) * 0.5; var tx := x + (246.0 if mit else 44.0); var tw := x + w - 40.0 - tx
	var th := maxf(absatzhoehe(str(_z.get("text", "")), gr, tw), 62.0); var hoch: Array[float] = []; var ah := 0.0
	if fertig: for i in _wahl.size(): hoch.append(maxf(absatzhoehe(Dialog.fuelle(_wahl[i].text), 20, tw - 60) + 12.0, 40.0)); ah += hoch[i] + 6.0
	var hoehe := (62.0 if nm != "" else 34.0) + th + (ah + 26.0 if ah > 0.0 else 46.0); var y := size.y - hoehe - 22.0
	_verlauf(Rect2(0, 0, size.x, 110), 0.75, 0.0); _verlauf(Rect2(0, y - 90, size.x, 90), 0.0, 0.6); draw_rect(Rect2(0, y, size.x, size.y - y), Color(0, 0, 0, 0.6)); kasten(Rect2(x, y, w, hoehe), GOLD)
	if mit: portraet(Rect2(x + 20, size.y - 22.0 - 20.0 - 256.0, 196, 256), kopf, false)
	var ty := y + 22
	if nm != "": titel_(Vector2(tx, y + 38), nm, 24, FARBE.get(wer, GOLD)); ty = y + 54
	absatz(Vector2(tx, ty), str(_z.get("text", "")).left(int(_lauf)), gr, BONE if wer != "erzaehler" else Color(0.80, 0.84, 0.78), tw, kursiv if wer == "erzaehler" else null)
	if not fertig: return
	if _wahl.is_empty(): var bw := breite("Weiter", 18); text(Vector2(x + w - 34 - bw, y + hoehe - 18), "Weiter", 18, MATT); taste_(Vector2(x + w - 74 - bw, y + hoehe - 38), taste("interact")); return
	var ay := ty + th + 10.0; trenner(Vector2(tx - 10, ay - 2), tw + 20, 0.7); ay += 6.0
	for i in _wahl.size():
		var r := Rect2(tx - 12, ay, tw + 24, hoch[i]); var an := feld("a%d" % i, r, waehle.bind(i)); if an: reihe(r, true)
		var f := Color(1.0, 0.90, 0.66) if an else BONE; text(r.position + Vector2(16, 27), "%d." % (i + 1), 20, GOLD, 0.0, Stil.schrift("fett")); absatz(r.position + Vector2(46, 6), Dialog.fuelle(_wahl[i].text), 20, f, tw - 60); ay += hoch[i] + 6.0
