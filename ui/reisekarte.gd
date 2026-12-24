class_name Reisekarte
extends Ui
## Gemalte Karte zum Reisen zwischen Orten. Zeigt nur, wovon du weisst. Unterwegs geschieht nur etwas, wenn es dafuer eine eigene Geschichte gibt.
## Gebiete.D[..].karte = [Karte, Vector2 (0..1), Tor], hafen = Vector2 auf der Seekarte, dauer = Stunden, wenn = Bedingung statt Flagge kennt_<id>
var g: Ort
var blatt := ""
var _ab := 0
var _t := 0.0
var _von := Vector2.ZERO
var _nach := Vector2.ZERO
var _fahrt := -1.0
var _ziel := ""
static func oeffne(ort: Ort) -> void:
	if ort.party.in_fight(): Game.message.emit("Nicht mitten im Kampf", Hud.GOLD); return
	var k := Reisekarte.new(); k.g = ort; ort.hud.get_parent().add_child(k); k.get_parent().move_child(k, ort.hud.get_index() + 1)
func _ready() -> void:
	super(); Game.menu_open = true; get_tree().paused = false; _ab = Engine.get_process_frames() + 3; var d: Dictionary = Gebiete.D[g.id]; blatt = "meer" if d.has("see") else d.karte[0]; _von = _lage(g.id); Sfx.ui("pause")
static func blatt_von(id: String) -> String: return "meer" if Gebiete.D[id].has("see") else Gebiete.D[id].get("karte", [""])[0]
func _lage(id: String) -> Vector2:
	var d: Dictionary = Gebiete.D[id]
	if blatt == "meer": return d.hafen if d.has("hafen") else (Gebiete.D[State.anker].hafen if Gebiete.D.has(State.anker) else Vector2(0.5, 0.4))
	return d.karte[1] if d.has("karte") else Vector2(0.5, 0.5)
static func bekannt(id: String) -> bool: return Dialog.gilt(Gebiete.D[id].wenn) if Gebiete.D[id].has("wenn") else State.flags.has("kennt_" + id)
## Alle Ziele auf dem Blatt, ohne den Ort, an dem man steht
static func ziele(b: String, hier: String) -> Array:
	return Gebiete.D.keys().filter(func(id: String) -> bool: var d: Dictionary = Gebiete.D[id]; return id != hier and bekannt(id) and (d.has("hafen") if b == "meer" else d.has("karte") and d.karte[0] == b))
func _zu() -> void: Game.menu_open = false; Sfx.ui("zurueck"); queue_free()

func waehle(id: String) -> void:
	if _fahrt >= 0.0: return
	_ziel = id; _nach = _lage(id); _fahrt = 0.0; Sfx.ui("befehl")
## Eigene Ereignisse: hoechstens eines je Reise, und nie zwei Reisen hintereinander
static func ereignis(b: String, ziel: String) -> Array:
	if int(State.flags.get("reise_ruhe", 0)) > 0: State.flags["reise_ruhe"] = 0; return []
	for q: Array in Kampagne.REISEN: if q[1] == b and not State.flags.has("r_" + q[0]) and (q[4] == "" or ziel.begins_with(q[4])) and Dialog.gilt(q[2]): State.flags["r_" + q[0]] = 1; State.flags["reise_ruhe"] = 1; return q
	return []
func _ankunft() -> void:
	var d: Dictionary = Gebiete.D[_ziel]; State.stunden += int(d.get("dauer", 8 if blatt == "meer" else 2)); if blatt == "meer": State.anker = _ziel
	State.reiseziel = "%s:%s" % [_ziel, d.karte[2] if d.has("karte") and d.karte.size() > 2 and blatt != "meer" else ""]; var q := ereignis(blatt, _ziel)
	if not q.is_empty():
		State.weg = ""; State.folge = ""; await g._rede(q[3], null)
		if g._over: Game.menu_open = false; return   # das Ereignis hat ein eigenes Gebiet
	Game.menu_open = false; var z := State.reiseziel; State.reiseziel = ""; g.reise(z.get_slice(":", 0), z.get_slice(":", 1)); queue_free()

func _process(delta: float) -> void:
	size = get_viewport_rect().size; _t += delta; queue_redraw()
	if _fahrt >= 0.0:
		if _fahrt < 1.0: _fahrt = minf(_fahrt + delta / 1.6, 1.0); if _fahrt >= 1.0: _ankunft()
		return
	if Engine.get_process_frames() < _ab: return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): _zu(); return
	bediene(delta)
## Landkarten: Punkt genau auf der gemalten Stelle (gleicher Ausschnitt wie Stil.fuellend), aber nie unter den Balken
func _ort(p: Vector2) -> Vector2:
	var n: String = "gemaelde/" + Kampagne.KARTEN.get(blatt, {"bild": ""}).bild
	if blatt == "meer" or not Stil.gibt(n): return Vector2(size.x * (0.04 + 0.92 * p.x), 92 + (size.y - 190) * p.y)
	var g_ := Stil.bild(n).get_size(); var s := maxf(size.x / g_.x, size.y / g_.y); var o := size * 0.5 + (p - Vector2(0.5, 0.5)) * g_ * s
	return Vector2(clampf(o.x, 60.0, size.x - 60.0), clampf(o.y, 110.0, size.y - 140.0))
func _draw() -> void:
	hots.clear(); var k: Dictionary = Kampagne.KARTEN.get(blatt, {"name": "Karte", "bild": "seekarte"}); draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK); Stil.fuellend(self, "gemaelde/" + (k.bild if Stil.gibt("gemaelde/" + k.bild) else "seekarte"), Rect2(Vector2.ZERO, size), Color(0.80, 0.78, 0.74), 0.5)
	draw_rect(Rect2(0, 0, size.x, 74), Color(0, 0, 0, 0.55)); draw_rect(Rect2(0, size.y - 84, size.x, 84), Color(0, 0, 0, 0.6)); titel_(Vector2(0, 50), k.name, 32, GOLD, size.x); rechts(Vector2(size.x - 34, 48), "Tag %d" % (State.stunden / 24 + 1), 20, BONE)
	var hier := _ort(_von); var p := hier; var wahl := ""
	if _fahrt >= 0.0: var z := _ort(_nach); p = hier.lerp(z, smoothstep(0.0, 1.0, _fahrt)) + Vector2(0, -sin(_fahrt * PI) * 24.0); draw_dashed_line(hier, p, Color(1.0, 0.86, 0.56, 0.9), 3.0, 9.0)
	for id: String in ziele(blatt, g.id):
		var o := _ort(_lage(id)); var an := feld("o" + id, Rect2(o - Vector2(26, 26), Vector2(52, 52)), waehle.bind(id)); var neu := not State.flags.has("war_" + id); if an: wahl = id
		for i in 5: draw_circle(o, (30.0 if an else 22.0) - i * 4.0, Color(Color(1.0, 0.72, 0.34) if neu else Color(0.55, 0.86, 0.82), 0.10 + (0.05 if an else 0.0) + 0.02 * sin(_t * 2.6 + o.x)))
		draw_circle(o, 6.0, Color(1.0, 0.92, 0.74)); draw_arc(o, 11.0, 0, TAU, 24, Color(1.0, 0.86, 0.56), 2.0, true); var n: String = Gebiete.D[id].get("stadt", Gebiete.D[id].name) if blatt == "meer" else Gebiete.D[id].name; var w := breite(n, 19) + 20; draw_rect(Rect2(o + Vector2(-w * 0.5, 17), Vector2(w, 27)), Color(0, 0, 0, 0.62)); text(o + Vector2(-w * 0.5, 37), n, 19, Color(1.0, 0.90, 0.66) if an else BONE, w)
	draw_circle(p, 9.0, Color(0.10, 0.07, 0.05)); draw_circle(p, 6.5, Color(0.95, 0.42, 0.24)); if _fahrt < 0.0: draw_arc(p, 15.0 + 2.0 * sin(_t * 3.0), 0, TAU, 28, Color(0.95, 0.42, 0.24, 0.9), 2.0, true)
	if wahl != "": text(Vector2(0, size.y - 48), Gebiete.D[wahl].unter, 21, BONE, size.x, kursiv)
	elif hots.is_empty(): text(Vector2(0, size.y - 48), "Von hier aus kennst du noch kein anderes Ziel.", 21, BONE, size.x, kursiv)
	bildrahmen(); hinweise(Vector2(34, size.y - 20), [["interact", "Aufbrechen"], ["dodge" if Game.using_pad else "menu", "Hierbleiben"]])
