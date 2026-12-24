class_name Werkbank
extends Ui
## Werkliste und Werkbank: Grosse Stuecke aus drei Teilen. Sind alle da, waehlst du zwischen zwei Fassungen.
## Kampagne.WERKE[id] = {"name", "bild", "teile": [[Name, Satz, Geruecht] x 3], "fassungen": [[Einzelstueck, Satz] x 2]}
var g: Gebiet
var _ab := 0
var _roll := 0
static func neu(ort: Gebiet) -> Werkbank: var w := Werkbank.new(); w.g = ort; return w
func _ready() -> void: super(); Game.menu_open = true; _ab = Engine.get_process_frames() + 3; Sfx.ui("pause")
func _zu() -> void: Game.menu_open = false; Sfx.ui("zurueck"); Game.speichere("auto"); queue_free()
static func liste() -> Array: return Kampagne.WERKE.keys().filter(func(w: String) -> bool: return State.teile_von(w) > 0 or State.flags.has("werk_" + w))
func baue(w: String, n: int) -> void:
	if State.teile_von(w) < 3 or State.flags.has("fertig_" + w): Sfx.ui("nein"); return
	State.flags["fertig_" + w] = n + 1; State.gib_stueck(Kampagne.WERKE[w].fassungen[n][0]); Sfx.play("ton", g.party.leader().global_position)
func _process(delta: float) -> void:
	_spalte(); queue_redraw(); if Engine.get_process_frames() < _ab: return
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("menu"): _zu(); return
	bediene(delta); if fokus.begins_with("w"): var i := int(fokus.substr(1)); _roll = clampi(_roll, maxi(i - 7, 0), i)
var _w := ""
func _draw() -> void:
	hots.clear(); grund(0.15); titel_(Vector2(34, 60), "Werkbank", 34); text(Vector2(34, 92), "Drei Teile, ein Stück. Welches, entscheidest du.", 20, BONE, 0.0, kursiv); ranke(112.0); var li := liste()
	if li.is_empty(): text(Vector2(0, size.y * 0.45), "Noch nichts, das zusammengehört.", 24, MATT, size.x, kursiv); hinweise(Vector2(34, size.y - 20), [["dodge" if Game.using_pad else "menu", "Zurück"]]); return
	if not _w in li: _w = li[0]
	for k in mini(li.size() - _roll, 9):
		var i := k + _roll; var id: String = li[i]; var r := Rect2(28, 132 + k * 58, 360, 52); var an := feld("w%d" % i, r, func() -> void: _w = id); if an: _w = id
		reihe(r, an, id == _w); kurz(r.position + Vector2(18, 33), Kampagne.WERKE[id].name, 20, Color(1.0, 0.90, 0.66) if an else BONE, 260); rechts(r.end + Vector2(-20, -19), "fertig" if State.flags.has("fertig_" + id) else "%d / 3" % State.teile_von(id), 18, GOLD if State.teile_von(id) == 3 else MATT)
	if li.size() > _roll + 9: feld("w%d" % (_roll + 9), Rect2(28, 132 + 9 * 58, 360, 14))
	var d: Dictionary = Kampagne.WERKE[_w]; var x := 410.0; var r2 := Rect2(x, 132, size.x - x - 28, size.y - 132 - 56); kasten(r2); var y := r2.position.y + 46; titel_(Vector2(x + 26, y), d.name, 26, GOLD); y += 18
	for n in 3: var hat: bool = State.hat_teil(_w, n + 1); text(Vector2(x + 26, y + 24), ("◆ " if hat else "◇ ") + (d.teile[n][0] if hat else "Fehlt"), 20, BONE if hat else MATT); y += 30 + absatz(Vector2(x + 50, y + 28), d.teile[n][1] if hat else d.teile[n][2], 17, Color(BONE, 0.82) if hat else MATT, r2.size.x - 80, null if hat else kursiv)
	y += 12; trenner(Vector2(x + 26, y), r2.size.x - 52); y += 14; var fertig := int(State.flags.get("fertig_" + _w, 0)); var br := (r2.size.x - 66) * 0.5
	for n in 2:
		var it := Items.einzel(d.fassungen[n][0]); var bx := x + 26 + n * (br + 14); platz(Rect2(bx, y, 60, 60)); ding(Rect2(bx, y, 60, 60), it, false, fertig > 0 and fertig != n + 1); absatz(Vector2(bx + 70, y), it.name, 19, Items.RAR_FARBE[int(it.rar)], br - 72); absatz(Vector2(bx, y + 68), d.fassungen[n][1], 17, BONE, br)
		if State.teile_von(_w) == 3 and fertig == 0: knopf("b%d" % n, Rect2(bx, r2.end.y - 60, br, 44), "So zusammensetzen", baue.bind(_w, n))
		elif fertig == n + 1: text(Vector2(bx, r2.end.y - 30), "Von dir gebaut", 18, GOLD)
	hinweise(Vector2(34, size.y - 20), [["interact", "Wählen"], ["dodge" if Game.using_pad else "menu", "Zurück"]])
