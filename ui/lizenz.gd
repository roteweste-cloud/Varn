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
const NEBEL := {"klingenwacht": Color(0.62, 0.86, 1.0), "schattengaenger": Color(0.78, 0.60, 1.0), "glutweber": Color(1.0, 0.42, 0.26)}
const LOOK := {"klingenwacht": "held", "schattengaenger": "schatten", "glutweber": "glut"}
func _draw() -> void:
	hots.clear(); if not offen: return
	Stil.fuellend(self, "gemaelde/kai", Rect2(Vector2.ZERO, size), Color(0.34, 0.34, 0.37)); titel_(Vector2(0, 52), "Bergungslizenz", 38, GOLD, size.x); text(Vector2(0, 82), "ausgestellt auf %s, gültig für eine Nacht" % State.held().name, 20, BONE, size.x, kursiv)
	var kl: Array = Abilities.KLASSEN.keys(); var br := minf(420.0, (size.x - 60) / 3.0); var m := size.x * 0.5
	for i in kl.size():
		var k: String = kl[i]; var q: Dictionary = PathsHero.D[k]; var r := Rect2(m + (i - 1.5) * br + 8, 100, br - 16, size.y - 156); var x := r.position.x + 24; var w := r.size.x - 48
		var an := feld("k%d" % i, r, _nimm.bind(k)); if an: schein(r)
		kasten(r, GOLD if an else Color(TEAL, 0.28)); var b := Rect2(r.position + Vector2(7, 7), Vector2(r.size.x - 14, 206)); var f := Color.WHITE if an else Color(0.5, 0.5, 0.54); var gb := b.size.y * 0.95; var g := Rect2(b.get_center().x - gb * 0.5, b.position.y, gb, b.size.y); var dkl := Color(0.03, 0.035, 0.035); Stil.fuellend(self, "gemaelde/nebel", b, NEBEL.get(k, Color.WHITE) * f, 0.45); var gn: String = LOOK.get(k, "held") + ("_w" if State.held().gestalt == "w" else "")
		# Kopf mit weichen Seiten im Nebel: drei Streifen, aussen durchsichtig
		var bg := Stil.bild("portraet/" + gn); var gg := bg.get_size(); var u0 := Vector2(0.0, 0.03); var ub := Vector2(1.0, gg.x * g.size.y / g.size.x / gg.y); var fx := [0.0, 0.26, 0.76, 1.0]; var fa := [0.0, 1.0, 1.0, 0.0]
		for j in 3:
			var p := PackedVector2Array(); var uv := PackedVector2Array()
			for e: Vector2 in [Vector2(fx[j], 0), Vector2(fx[j + 1], 0), Vector2(fx[j + 1], 1), Vector2(fx[j], 1)]: p.append(g.position + g.size * e); uv.append(u0 + ub * e)
			draw_polygon(p, PackedColorArray([Color(f, fa[j]), Color(f, fa[j + 1]), Color(f, fa[j + 1]), Color(f, fa[j])]), uv, bg)
		draw_polygon(PackedVector2Array([b.position + Vector2(0, b.size.y - 74), b.position + Vector2(b.size.x, b.size.y - 74), b.end, Vector2(b.position.x, b.end.y)]), PackedColorArray([Color(dkl, 0), Color(dkl, 0), Color(dkl, 0.96), Color(dkl, 0.96)])); Stil.leiste(self, r, Color(1.12, 1.04, 0.90) if an else Color(0.82, 0.82, 0.82))
		titel_(Vector2(r.position.x, b.end.y - 8), q.name, 27, GOLD if an else BONE, r.size.x); trenner(Vector2(x, b.end.y + 8), w); var y := b.end.y + 16
		if k == vorschlag: text(Vector2(r.position.x, y + 15), "Pells Eintrag nach deinen Antworten", 16, TEAL, r.size.x, kursiv); y += 22
		y += absatz(Vector2(x, y), q.text, 18, BONE, w) + 6; var schritt: float = (r.end.y - 12 - y) / q.pfade.size()
		for p: Dictionary in q.pfade: draw_texture_rect(Stil.bild("fuellschein"), Rect2(x - 7, y - 3, 30, 30), false, p.farbe); draw_circle(Vector2(x + 8, y + 12), 4.5, (p.farbe as Color).lightened(0.3), true, -1.0, true); text(Vector2(x + 28, y + 18), p.name, 19, (p.farbe as Color).lightened(0.12)); absatz(Vector2(x + 28, y + 22), p.text, 16, MATT, w - 28); y += schritt
	hinweise(Vector2(24, size.y - 18), [["interact", "Unterschreiben"]])
