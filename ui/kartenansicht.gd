class_name Kartenansicht
extends Ui
## Zeichnet die Karte: rund als Minimap oder rechteckig als Gebietskarte. Oben auf der Karte ist oben auf dem Bildschirm.
## Kurze Namen fuer die Karte, wo die Aufforderung im Spiel ein ganzer Satz ist
const NAME := {"Rasten": "Lager", "Am Lizenzamt vorsprechen": "Lizenzamt", "Mit der alten Frau sprechen": "Alte Frau", "Mit dem Händler sprechen": "Händler", "Mit der Treppenwache sprechen": "Treppenwache", "Mit dem Kind sprechen": "Kind", "Mit der Bergungsmeisterin sprechen": "Bergungsmeisterin", "Mit der Frau am Steg sprechen": "Frau am Steg", "Mit Bente Karsk sprechen": "Bente Karsk", "Mit dem Mönch sprechen": "Mönch", "Den Fremden ansprechen": "Fremder", "Mit der Bergerin sprechen": "Bergerin", "Dem Mann aufhelfen": "Verletzter", "Mit Sefka sprechen": "Sefka", "Mit Dorrin sprechen": "Dorrin", "Laterne anzünden": "Totenlaterne"}
var karte: Karte
var rund := 0.0                  # Halbmesser der Minimap, 0 = Rechteck
var je_meter := 6.2
var mitte := Vector2.ZERO
var namen := false
var _belegt: Array[Rect2] = []   # schon beschriftete Stellen
var _f := ColorRect.new()
var _m := ShaderMaterial.new()
func _ready() -> void:
	super(); set_anchors_preset(PRESET_TOP_LEFT); _m.shader = load("res://art/shaders/karte.gdshader"); _m.set_shader_parameter("grund", Stil.bild("dunkel")); _f.material = _m; _f.show_behind_parent = true; _f.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_f)
func zeige(k: Karte, r: Rect2) -> void:
	karte = k; position = r.position; size = r.size; _f.size = r.size
	for q: Array in [["ursprung", k.g.feld.position], ["masse", Vector2(k._feld)], ["mitte", mitte], ["groesse", r.size], ["je_meter", je_meter], ["rund", rund], ["da", k.bild != null], ["karte", k.bild], ["nebel", k.nebel]]: _m.set_shader_parameter(q[0], q[1])
	queue_redraw()
func auf(p: Vector3) -> Vector2: var d := Vector2(p.x, p.z) - mitte; return size * 0.5 + Vector2(d.dot(Karte.RECHTS), d.dot(Karte.UNTEN)) * je_meter
static func symbolname(z: String) -> String: return "punkt" if z == "punkt" else "m_" + z
static func welt(v: Vector2) -> Vector2: return Karte.RECHTS * v.x + Karte.UNTEN * v.y
func _drin(p: Vector2, rand := 8.0) -> bool: return p.distance_to(size * 0.5) < rund - rand if rund > 0.0 else Rect2(Vector2.ZERO, size).grow(-rand).has_point(p)
func _namen(p: Vector2, s: String, c := BONE) -> void:
	if not namen or s == "": return
	var w := breite(s, 17)
	for v: float in [0.0, 18.0, -46.0, 36.0]:
		var r := Rect2(p + Vector2(-w * 0.5, v - 15), Vector2(w, 19)); if _belegt.any(func(q: Rect2) -> bool: return q.intersects(r)): continue
		p.y += v; _belegt.append(r); break
	draw_string_outline(schrift, p + Vector2(-w * 0.5, 0), s, 0, -1, Stil.px(17), 6, Color(0.03, 0.02, 0.01, 0.9)); text(p + Vector2(-w * 0.5, 0), s, 17, c)
func _draw() -> void:
	if karte == null or karte.g.party == null: return
	_belegt.clear(); var namen_ := []; var p := karte.g.party; var gr := 26.0 if namen else 19.0; var wittert := p.members.any(func(a: Actor) -> bool: return a.regel("witterung"))   # Gespuer ab 5: Benutzbares und Beute auch im Unerkundeten
	for i: Interact in get_tree().get_nodes_in_group("benutzbar"):
		if i.zeichen == "" or i.text == "" or not i.bereit() or not (wittert or karte.bekannt(i.global_position)): continue
		var q := auf(i.global_position)
		if rund > 0.0 and i.zeichen == "ausgang" and not _drin(q): q = size * 0.5 + (q - size * 0.5).limit_length(rund - 10.0)
		if _drin(q): symbol(symbolname(i.zeichen), q, gr * (1.15 if i.zeichen == "ausgang" else 1.0)); namen_.append([q + Vector2(0, gr * 0.5 + 15), Gebiete.D[i.ziel].name if Gebiete.D.has(i.ziel) else NAME.get(i.text, i.text), GOLD if i.ziel != "" else BONE])
	for l: Loot in get_tree().get_nodes_in_group("beute"): var q := auf(l.global_position); if _drin(q) and (wittert or karte.bekannt(l.global_position)): symbol("m_beute", q, gr * 0.8)
	for e: Actor in get_tree().get_nodes_in_group("team1"):
		if e.is_dead() or not e.alert or not karte.bekannt(e.global_position): continue
		var q := auf(e.global_position); if _drin(q): symbol("m_boss" if e.d.get("boss", false) else "m_gegner", q, gr * (1.35 if e.d.get("boss", false) else 0.85))
	for i in range(p.members.size() - 1, -1, -1):
		var a := p.members[i]; var q := auf(a.global_position); if i == p.active or not _drin(q): continue
		if a.is_dead(): symbol("m_gefallen", q, gr * 0.8)
		else: draw_circle(q, 5.4 if not namen else 7.0, Color(0.03, 0.03, 0.03), true, -1.0, true); draw_circle(q, 3.9 if not namen else 5.2, TEAL, true, -1.0, true)
	var l := p.leader(); var v := l.forward(); var r := Vector2(Vector2(v.x, v.z).dot(Karte.RECHTS), Vector2(v.x, v.z).dot(Karte.UNTEN)).normalized(); var o := auf(l.global_position); var s := 1.0 if not namen else 1.35
	for q: Array in [[11.5, Color(0.03, 0.03, 0.03)], [8.6, Color(1.0, 0.84, 0.46)]]: var w: float = q[0] * s; draw_colored_polygon(PackedVector2Array([o + r * w * 1.15, o - r * w * 0.8 + r.orthogonal() * w * 0.82, o - r * w * 0.30, o - r * w * 0.8 - r.orthogonal() * w * 0.82]), q[1])
	for n: Array in namen_: _namen(n[0], n[1], n[2])
	if rund <= 0.0: Stil.neun(self, "tafel", Rect2(Vector2.ZERO, size).grow(11), 34.0, Color.WHITE, false, 0.5, true); return
	draw_texture_rect(Stil.bild("ring"), Rect2(size * 0.5 - Vector2(1.124, 1.124) * rund, Vector2(2.248, 2.248) * rund), false)
	# Norden liegt oben rechts, weil die Kamera schraeg steht
	var n := size * 0.5 + Vector2(0.70711, -0.70711) * rund * 1.05; draw_texture_rect(Stil.bild("knauf"), Rect2(n - Vector2(11, 11), Vector2(22, 22)), false); draw_string(titelschrift, n + Vector2(-11, 5), "N", HORIZONTAL_ALIGNMENT_CENTER, 22, 13, GOLD)
