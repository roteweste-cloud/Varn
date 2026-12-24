extends "res://tools/geschichte.gd"
## Misst jeden Kampf der genannten Gebiete einzeln, mit voller Gruppe und voller Kraft: -- --klasse x --stand datei --eichen a,b,c --ziele <art> --bot "" - <sekunden> [--kraft f] [--grad n]
static var _liste: PackedStringArray = []
static var _bereit := false
var _zeit := 0.0
var _such := 0.0
var _leer := 0.0
func _ready() -> void:
	super()
	if not _bereit:
		_bereit = true; _liste = _wert("--eichen", "").split(","); var g: Array = State.gruppe
		for u: String in State.reserve(): if g.size() < 5: g.append(u)
		State.gruppe = g; for i in 3: _hat.clear(); _pflege()
		print("EICHEN Gruppe %s, Stufe %d" % [State.gruppe, State.held().stufe()]); get_tree().create_timer(1.0).timeout.connect(_weiter); _such = -9.0; return
	for f: Dictionary in Kampagne.PLAN[m.id].get("feinde", []): for b: String in str(f.get("wenn", "")).split("&", false):
		var q := Dialog.zerlege(b.strip_edges()); if q.get("art") == "flag" and not q.nicht: State.flags[q.was] = maxi(int(State.flags.get(q.was, 0)), maxi(q.zahl, 1))
		elif q.get("art") == "flag": State.flags.erase(q.was)
		elif q.get("art") == "quest" and not q.nicht: State.quests[q.was] = q.zahl
	for k: String in State.flags.keys(): if k.begins_with(m.id + "_"): State.flags.erase(k)
	m._alt = true
func _weiter() -> void:
	if _liste.is_empty(): _aus("GESCHAFFT"); return
	State.gebiet = _liste[0]; _liste.remove_at(0); State.platz = {"tor": ""}; _done = true; Gebiete.lade()
func _davor(p: Party, l: Actor) -> bool:
	State.traenke = 3
	if Game.tactical: Game.tactical = false
	for c: Node in m.hud.get_children(): if c is Werkbank: c.queue_free()
	if m.hud.menu.offen: m.hud.menu.schliesse(); return true
	if Game.talking: m.hud.dialog._springe("ende") if m.hud.dialog.d != null else null; return true
	var d := get_process_delta_time()
	if p.in_fight():
		_zeit += d; _leer = 0.0
		if _zeit > 150.0: print("ABBRUCH nach 150 s in %s" % m.id); for e: Actor in l.foes(): if e.alert: e.invuln = 0.0; e.leide(e.max_hp * 9.0, l, "zustand")
		return super(p, l)
	_zeit = 0.0; _such += d; if _such < 1.5: return true
	_such = 0.0; for x: Actor in p.members: if x.is_dead(): x.revive(1.0)
	for x: Actor in p.members: x.hp = x.max_hp; x.power = 40.0; x.zust.clear(); for k: String in x.cds: x.cds[k] = 0.0
	var e: Actor = null; for f: Actor in l.foes(): if f.invuln < 100.0 and (e == null or l.flach(f.global_position) < l.flach(e.global_position)): e = f
	if e == null:
		_leer += 1.5; if _leer > 4.0: _weiter()
	else:
		var n := 0; var ri := (l.global_position - e.global_position) * Vector3(1, 0, 1); ri = ri.normalized() if ri.length() > 0.5 else Vector3.BACK
		for x: Actor in p.members: var w := NavigationServer3D.map_get_closest_point(m.get_world_3d().navigation_map, e.global_position + ri * (5.0 + n / 2) + ri.rotated(Vector3.UP, PI / 2) * (n % 2) * 1.2); x.global_position = w + Vector3.UP * 0.2; x.velocity = Vector3.ZERO; n += 1
		p._cam_at = l.global_position; e.alert = true
	return true
