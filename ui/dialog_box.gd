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

func _draw() -> void:
	hots.clear(); if d == null: return
	var w := minf(size.x - 120, 1040.0); var x := (size.x - w) * 0.5; var fertig: bool = _lauf >= str(_z.get("text", "")).length()
	var hoehe := 150.0 + (_wahl.size() * 46.0 + 8.0 if fertig else 0.0); var y := size.y - hoehe - 26.0
	draw_rect(Rect2(0, 0, size.x, 58), Color(0.01, 0.02, 0.025, 0.9)); draw_rect(Rect2(x, y, w, hoehe), Color(0.02, 0.042, 0.05, 0.94)); draw_rect(Rect2(x, y, w, 2), GOLD)
	var wer: String = _z.get("wer", ""); var nm: String = Dialog.SPRECHER.get(wer, ""); if wer == "held": nm = State.held().name
	var ty := y + 18
	if nm != "": text(Vector2(x + 28, y + 36), nm, 23, FARBE.get(wer, GOLD)); ty = y + 48
	absatz(Vector2(x + 28, ty), str(_z.get("text", "")).left(int(_lauf)), 22, BONE if wer != "erzaehler" else Color(0.74, 0.82, 0.80), w - 56)
	if not fertig: return
	if _wahl.is_empty(): draw_string(schrift, Vector2(x, y + hoehe - 14), taste("interact") + "  Weiter", HORIZONTAL_ALIGNMENT_RIGHT, w - 24, 17, MATT)
	for i in _wahl.size():
		var r := Rect2(x + 20, y + 142 + i * 46, w - 40, 40); var an := feld("a%d" % i, r, waehle.bind(i)); if an: draw_rect(r, Color(TEAL, 0.16)); draw_rect(Rect2(r.position, Vector2(3, 40)), GOLD)
		kurz(r.position + Vector2(18, 27), Dialog.fuelle(_wahl[i].text), 21, GOLD if an else BONE, w - 80)
