extends Node
## Spielt die Probe selbst: laeuft zu Gegnern, kaempft, weicht aus, nutzt die Pause. -- --bot <ordner> [bilder] [sekunden]
var m: Node3D
var out := ""
var limit := 70.0
var t := 0.0
var _shots := []
var _frames := PackedFloat32Array()
var _draws := 0
var _n := 0
var _last := 0
var _paused := false
var _done := false
var _taken := 0
var _slow := PackedStringArray()
static var _vorbereitet := false
var _teile := [[], [], [], []]   # Grafik, Zeichenaufbau, Spiellogik, Physik je Bild in ms
func _teiltext() -> String:
	var o := []
	for i in 4:
		var x: Array = _teile[i].duplicate(); x.sort(); if x.is_empty(): return ""
		o.append("%s %.1f/%.1f" % [["Grafik", "Zeichenaufbau", "Logik", "Physik"][i], x[x.size() / 2], x[int(x.size() * 0.95)]])
	return "Median/95 % in ms: " + ", ".join(o) + ", Bildschärfe %d %%" % roundi(get_window().scaling_3d_scale * 100.0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = get_parent()
	var a := OS.get_cmdline_user_args(); var i := a.find("--bot")
	if a.size() > i + 1: out = a[i + 1]
	if a.size() > i + 2 and a[i + 2] != "-": _shots = Array(a[i + 2].split(",")).map(func(s: String) -> float: return float(s))
	if a.size() > i + 3: limit = float(a[i + 3])
	Game.area_cleared.connect(_geraeumt)
	if _vorbereitet: a = PackedStringArray()   # nur im ersten Gebiet
	_vorbereitet = true
	if "--alle" in a:
		for u: String in ["iven", "dorrin"]: State.aufnehmen(u); var g: Actor = m.party.members[-1]; g.global_position = m.party.leader().global_position + Vector3(-1.0, 0.1, 1.4 if u == "iven" else 0.4)
	if "--ohne" in a: for u: String in a[a.find("--ohne") + 1].split(","): State.entlassen(u)
	# Fertiger Aufbau zum Pruefen spaeter Stufen: --stufe 6 verteilt alle Punkte Richtung Endfaehigkeit eines Pfads.
	var si := a.find("--stufe")
	if si >= 0:
		State.gib_xp(Hero.schwellen()[mini(int(a[si + 1]), Hero.schwellen().size()) - 1])
		for h: Hero in State.helden.values() if not "--nackt" in a else []:
			var pf := hash(h.unit) % h.tree().pfade.size() if not "--pfad" in a else int(a[a.find("--pfad") + 1]) % h.tree().pfade.size()
			h.vergiss_alles(); h.nimm("a%d_s3" % pf)
			for id: String in h.tree().nodes: if h.tree().nodes[id].art in ["gross", "skill"] and h.punkte_frei() > 0: h.nimm(id)
		m.party.auffrischen()
	# So viele Funde aus der erreichten Stufe liegen im Beutel, der Geschichtenbot legt davon das Beste an
	if "--funde" in a: State.rng.seed = 11; for k in int(a[a.find("--funde") + 1]): State.beutel.append(Items.wuerfle(State.rng, State.held().stufe(), State.waffentypen()))
	Game.party_wiped.connect(func() -> void: _finish("VERLOREN"))
	Game.damage_shown.connect(func(_p: Vector3, n: int, k: String) -> void: if k == "gruppe": _taken += n)
	_last = Time.get_ticks_usec()

## Haken fuer den Geschichtenbot
func _davor(_p: Party, _l: Actor) -> bool: return false
func _gegner(l: Actor) -> Array: return l.foes()
func _geraeumt() -> void: _finish("GEWONNEN")

func _press(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)

func _process(d: float) -> void:
	Game.using_pad = not "--maus" in OS.get_cmdline_user_args()   # wie auf dem Deck, sonst zielt er auf den ruhenden Mauszeiger
	if _done: return
	var now := Time.get_ticks_usec(); if t > 2.0: _frames.append((now - _last) / 1000.0)
	if t > 2.0 and now - _last > 25000: _slow.append("%.1fs:%dms(%dG)" % [t, (now - _last) / 1000, get_tree().get_nodes_in_group("team1").size()])
	if t > 2.0:
		var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
		_teile[0].append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); _teile[1].append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		_teile[2].append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0); _teile[3].append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_last = now; t += d; _draws = maxi(_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if not _shots.is_empty() and t >= _shots[0]: _shots.pop_front(); _shot("bild_%02d" % _n); _n += 1
	if t > limit: _finish("ZEIT UM"); return
	var p: Party = m.party; var l := p.leader()
	if l.is_dead(): return
	for a: String in ["move_left", "move_right", "move_up", "move_down", "attack", "core", "skill1", "skill2", "skill3", "ult", "dodge"]: _press(a, false)
	if t < 1.2 or _davor(p, l): return
	if p.in_fight() and not _paused and t > 5.0:
		_paused = true; _tactic(p); return
	if Game.tactical: return
	var es := _gegner(l); if es.is_empty(): return
	# Wer versiegelt ist, kommt zuletzt dran: erst die Buettel, wie es die Meldung sagt
	var weit := func(x: Actor) -> float: return x.global_position.distance_to(l.global_position) + (30.0 if x.buffs.has("siegel") else 0.0)
	es.sort_custom(func(x: Actor, y: Actor) -> bool: return weit.call(x) < weit.call(y))
	var e: Actor = es[0]
	var to := e.global_position - l.global_position; to.y = 0.0
	for x: Actor in es:
		if x.state == Actor.S.ACT and x._hit_i == 0 and x.global_position.distance_to(l.global_position) < float(x._act.reach) and x._t > float(x._step.hits[0]) - 0.16 and l.dodges >= 1.0 and randf() < 0.5: _steer(-to); _press("dodge", true); return
	l._nav.target_position = e.global_position
	var n := l._nav.get_next_path_position() - l.global_position; n.y = 0.0
	if to.length() > float(l.d.range) * 0.9 or (float(l.d.range) > 5.0 and to.length() > 2.0 and not l.sieht(e)): _steer(n if n.length() > 0.1 else to)
	for s: String in ["ult", "skill1", "skill2", "skill3", "core"]:
		if l.ready_for(s) and Tactics.lohnt(l.ability(s), l, e, to.length()): _press(s, true); return
	if to.length() < float(l.d.range) + e.radius(): _press("attack", true)

func _steer(w: Vector3) -> void:
	var v := Basis(Vector3.UP, -deg_to_rad(45.0)) * w.normalized()
	if v.x < -0.2: Input.action_press("move_left", -v.x)
	if v.x > 0.2: Input.action_press("move_right", v.x)
	if v.z < -0.2: Input.action_press("move_up", -v.z)
	if v.z > 0.2: Input.action_press("move_down", v.z)

func _tactic(p: Party) -> void:
	Game.tactical = true
	var es := p.leader().foes(); es.sort_custom(func(x: Actor, y: Actor) -> bool: return x.global_position.distance_to(p.leader().global_position) < y.global_position.distance_to(p.leader().global_position))
	for i in range(1, p.members.size()): for sl: String in ["skill1", "core"]: p.order(p.members[i], sl, es[0], es[0].global_position)
	p.cursor = es[0].global_position; p.hover = es[0]
	for i in 25: await get_tree().process_frame
	_shot("pause"); await get_tree().process_frame; Game.tactical = false

func _shot(n: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.88)

func _finish(r: String) -> void:
	if _done: return
	_done = true
	for a: String in Game.ACTIONS: _press(a, false)
	var f := Array(_frames); f.sort()
	var hp: Array = m.party.members.map(func(x: Actor) -> String: return "%s %d/%d" % [x.d.name, x.hp, x.max_hp])
	print("BOT %s nach %.0f s | %s | Gegner uebrig %d | erlittener Schaden %d | Stufe %d, Beutel %d, Gold %d" % [r, t, ", ".join(hp), m.party.leader().foes().size(), _taken, State.held().stufe(), State.beutel.size(), State.gold])
	for e: Actor in m.party.leader().foes(): print("REST %s hp %d/%d bei %s, Abstand %.1f, wach %s, Zustand %d" % [e.unit, e.hp, e.max_hp, e.global_position.snapped(Vector3.ONE * 0.1), e.global_position.distance_to(m.party.leader().global_position), e.alert, e.state])
	print("LANGSAM %d Bilder: %s" % [_slow.size(), " ".join(_slow)])
	if f.size() > 50: print("LEISTUNG Median %.1f ms | 95 %% %.1f ms | 99 %% %.1f ms | max. Zeichenaufrufe %d" % [f[f.size() / 2], f[int(f.size() * 0.95)], f[int(f.size() * 0.99)], _draws]); print("LEISTUNG ", _teiltext())
	var fl := FileAccess.open("user://leistung.txt", FileAccess.WRITE)
	if fl and f.size() > 50: fl.store_string("Varn %s | %s | %s\nMedian %.1f ms, 95 %% %.1f ms, 99 %% %.1f ms, Zeichenaufrufe %d, Ergebnis %s nach %.0f s\n" % [ProjectSettings.get_setting("application/config/version"), OS.get_name(), RenderingServer.get_video_adapter_name(), f[f.size() / 2], f[int(f.size() * 0.95)], f[int(f.size() * 0.99)], _draws, r, t] + _teiltext() + "\n")
	await get_tree().create_timer(2.6).timeout
	await _shot("ende"); Save.probe_weg(); get_tree().quit()
