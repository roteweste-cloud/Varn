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
func _draw() -> void:
	hots.clear(); if not offen: return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.03, 0.037, 0.97)); text(Vector2(0, 52), "Bergungslizenz", 34, GOLD, size.x); text(Vector2(0, 82), "ausgestellt auf %s, gültig für eine Nacht" % State.held().name, 19, MATT, size.x)
	var kl: Array = Abilities.KLASSEN.keys(); var br := minf(400.0, (size.x - 80) / 3.0); var m := size.x * 0.5
	for i in kl.size():
		var k: String = kl[i]; var q: Dictionary = PathsHero.D[k]; var r := Rect2(m + (i - 1.5) * br + 10, 104, br - 20, size.y - 164)
		var an := feld("k%d" % i, r, _nimm.bind(k)); kasten(r, GOLD if an else Color(TEAL, 0.28), 2.5); var y := 116.0
		if k == vorschlag: text(Vector2(r.position.x + 20, y + 16), "Pells Eintrag nach deinen Antworten", 16, TEAL)
		y += 24; y += absatz(Vector2(r.position.x + 20, y), q.name, 29, GOLD if an else BONE, br - 60) + 4; y += absatz(Vector2(r.position.x + 20, y), q.text, 18, BONE, br - 60) + 12
		for p: Dictionary in q.pfade: draw_circle(Vector2(r.position.x + 28, y + 13), 6, p.farbe); text(Vector2(r.position.x + 46, y + 19), p.name, 20, p.farbe); y += 24; y += absatz(Vector2(r.position.x + 46, y), p.text, 16, MATT, br - 86) + 6
	hinweise(Vector2(24, size.y - 22), [["interact", "Unterschreiben"]])
