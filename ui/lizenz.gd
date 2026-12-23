class_name Lizenz
extends Ui
## Lizenzmarke: Pell schlaegt nach den Antworten eine Eintragung vor, entscheiden darf man selbst.
signal gewaehlt(klasse: String)
var offen := false
var vorschlag := ""
var _ab := 0
func _ready() -> void: super(); visible = false
func oeffne() -> void: vorschlag = State.neigung(); offen = true; visible = true; Game.menu_open = true; fokus = "k%d" % Abilities.KLASSEN.keys().find(vorschlag); _ab = Engine.get_process_frames() + 2; Sfx.ui("pause")
func _nimm(k: String) -> void: offen = false; visible = false; Game.menu_open = false; Sfx.ui("befehl"); gewaehlt.emit(k)
func _process(delta: float) -> void:
	if not offen: return
	size = get_viewport_rect().size; queue_redraw(); if Engine.get_process_frames() >= _ab: bediene(delta)
const LOOK := {"klingenwacht": "held", "schattengaenger": "schatten", "glutweber": "glut"}
func _draw() -> void:
	hots.clear(); if not offen: return
	Stil.fuellend(self, "gemaelde/kai", Rect2(Vector2.ZERO, size), Color(0.34, 0.34, 0.37)); titel_(Vector2(0, 52), "Bergungslizenz", 38, GOLD, size.x); text(Vector2(0, 82), "ausgestellt auf %s, gültig für eine Nacht" % State.held().name, 20, BONE, size.x, kursiv)
	var kl: Array = Abilities.KLASSEN.keys(); var br := minf(420.0, (size.x - 60) / 3.0); var m := size.x * 0.5
	for i in kl.size():
		var k: String = kl[i]; var q: Dictionary = PathsHero.D[k]; var r := Rect2(m + (i - 1.5) * br + 8, 100, br - 16, size.y - 156); var x := r.position.x + 24; var w := r.size.x - 48
		var an := feld("k%d" % i, r, _nimm.bind(k)); if an: schein(r)
		kasten(r, GOLD if an else Color(TEAL, 0.28)); var b := Rect2(r.position + Vector2(7, 7), Vector2(r.size.x - 14, 206)); var f := Color.WHITE if an else Color(0.5, 0.5, 0.54); var gb := b.size.y * 1.25; var g := Rect2(b.get_center().x - gb * 0.5, b.position.y, gb, b.size.y); var dkl := Color(0.03, 0.035, 0.035); draw_rect(b, dkl); Stil.gesicht(self, LOOK.get(k, "held") + ("_w" if State.held().gestalt == "w" else ""), g, 0.96, f)
		for q2: Array in [[g.position.x, 1.0], [g.end.x, -1.0]]: var gx: float = q2[0]; var gi: float = gx + 70.0 * q2[1]; draw_polygon(PackedVector2Array([Vector2(gx, g.position.y), Vector2(gi, g.position.y), Vector2(gi, g.end.y), Vector2(gx, g.end.y)]), PackedColorArray([dkl, Color(dkl, 0), Color(dkl, 0), dkl]))
		draw_polygon(PackedVector2Array([b.position + Vector2(0, b.size.y - 74), b.position + Vector2(b.size.x, b.size.y - 74), b.end, Vector2(b.position.x, b.end.y)]), PackedColorArray([Color(dkl, 0), Color(dkl, 0), Color(dkl, 0.96), Color(dkl, 0.96)])); Stil.neun(self, "leiste", r, 16.0, Color(1.25, 1.18, 1.0) if an else Color(0.82, 0.82, 0.82), false)
		titel_(Vector2(r.position.x, b.end.y - 8), q.name, 27, GOLD if an else BONE, r.size.x); trenner(Vector2(x, b.end.y + 8), w); var y := b.end.y + 16
		if k == vorschlag: text(Vector2(r.position.x, y + 15), "Pells Eintrag nach deinen Antworten", 16, TEAL, r.size.x, kursiv); y += 22
		y += absatz(Vector2(x, y), q.text, 18, BONE, w) + 6; var schritt: float = (r.end.y - 12 - y) / q.pfade.size()
		for p: Dictionary in q.pfade: draw_texture_rect(Stil.bild("fuellschein"), Rect2(x - 7, y - 3, 30, 30), false, p.farbe); draw_circle(Vector2(x + 8, y + 12), 4.5, (p.farbe as Color).lightened(0.3), true, -1.0, true); text(Vector2(x + 28, y + 18), p.name, 19, (p.farbe as Color).lightened(0.12)); absatz(Vector2(x + 28, y + 22), p.text, 16, MATT, w - 28); y += schritt
	hinweise(Vector2(24, size.y - 18), [["interact", "Unterschreiben"]])
