class_name Pergament
extends Ui
## Scrollbarer Text auf einer Pergamentseite. bloecke: [Text, Groesse, Farbe, Schrift, Abstand danach, Einzug, Symbol oder ding/Bild]
var bloecke: Array = []
var y := 0.0                 # Verschiebung nach unten
var hoch := 0.0              # Hoehe des ganzen Inhalts
var _ziel := 0.0
var _was := ""
func _ready() -> void: super(); set_anchors_preset(PRESET_TOP_LEFT); clip_contents = true
## was = Schluessel des Inhalts. Bei neuem Inhalt beginnt die Seite oben, mit ans_ende unten
func zeige(r: Rect2, was: String, b: Array, ans_ende := false) -> void:
	position = r.position; size = r.size; bloecke = b; hoch = 0.0; visible = true
	for q: Array in b: hoch += _h(q)
	if was != _was: _was = was; _ziel = _max() if ans_ende else 0.0; y = _ziel
	_ziel = clampf(_ziel, 0.0, _max()); queue_redraw()
func _max() -> float: return maxf(hoch - size.y, 0.0)
func blaettert() -> bool: return _max() > 1.0
func _breite(q: Array) -> float: return size.x - 16.0 - float(q[5] if q.size() > 5 else 0.0)
func _h(q: Array) -> float: return float(q[4]) + (0.0 if q[0] == "" else absatzhoehe(q[0], q[1], _breite(q), q[3]))
func bewege(d: float) -> void: _ziel = clampf(_ziel + d, 0.0, _max())
func _process(delta: float) -> void:
	if not visible: return
	var v := Input.get_axis("aim_up", "aim_down"); if absf(v) > 0.2: bewege(v * delta * 900.0)
	y = lerpf(y, _ziel, 1.0 - exp(-16.0 * delta)); if absf(y - _ziel) > 0.1: queue_redraw()
func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventMouseButton or not e.pressed: return
	var d: int = {MOUSE_BUTTON_WHEEL_UP: -1, MOUSE_BUTTON_WHEEL_DOWN: 1}.get(e.button_index, 0)
	if d != 0: bewege(d * 90.0); get_viewport().set_input_as_handled()
func _draw() -> void:
	var o := -y
	for q: Array in bloecke:
		var h := _h(q)
		if o + h > 0.0 and o < size.y and q[0] != "":
			var x := float(q[5] if q.size() > 5 else 0.0); if q.size() > 6 and str(q[6]).begins_with("ding/"): var bi := Stil.bild(q[6]); if bi: draw_texture_rect(bi, Rect2(4, o - 6.0, 76, 76), false)
			if q.size() > 6 and q[6] != "" and not str(q[6]).begins_with("ding/"): symbol(q[6], Vector2(x - 17.0, o + Stil.px(q[1]) * 0.62), 24)
			absatz(Vector2(x, o), q[0], q[1], q[2], _breite(q), q[3])
		if q.size() > 7: draw_line(Vector2(0, o + h - float(q[4]) * 0.5), Vector2(size.x - 16, o + h - float(q[4]) * 0.5), Color(TINTE_MATT, 0.5), 1.2)
		o += h
	if blaettert():
		var l := size.y * size.y / hoch; draw_rect(Rect2(size.x - 4, 0, 3, size.y), Color(TINTE_MATT, 0.22)); draw_rect(Rect2(size.x - 5, y / _max() * (size.y - l), 5, l), Color(TINTE_ROT, 0.65))
