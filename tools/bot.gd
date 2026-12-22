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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = get_parent()
	var a := OS.get_cmdline_user_args(); var i := a.find("--bot")
	if a.size() > i + 1: out = a[i + 1]
	if a.size() > i + 2 and a[i + 2] != "-": _shots = Array(a[i + 2].split(",")).map(func(s: String) -> float: return float(s))
	if a.size() > i + 3: limit = float(a[i + 3])
	Game.area_cleared.connect(func() -> void: _finish("GEWONNEN"))
	Game.party_wiped.connect(func() -> void: _finish("VERLOREN"))
	Game.damage_shown.connect(func(_p: Vector3, n: int, k: String) -> void: if k == "gruppe": _taken += n)
	_last = Time.get_ticks_usec()

func _press(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)

func _process(d: float) -> void:
	if "--pad" in OS.get_cmdline_user_args(): Game.using_pad = true
	if _done: return
	var now := Time.get_ticks_usec(); if t > 2.0: _frames.append((now - _last) / 1000.0)
	if t > 2.0 and now - _last > 25000: _slow.append("%.1fs:%dms(%dG)" % [t, (now - _last) / 1000, get_tree().get_nodes_in_group("team1").size()])
	_last = now; t += d; _draws = maxi(_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if not _shots.is_empty() and t >= _shots[0]: _shots.pop_front(); _shot("bild_%02d" % _n); _n += 1
	if t > limit: _finish("ZEIT UM"); return
	var p: Party = m.party; var l := p.leader()
	if l.is_dead(): return
	for a: String in ["move_left", "move_right", "move_up", "move_down", "attack", "core", "skill1", "skill2", "dodge"]: _press(a, false)
	if t < 1.2: return
	if p.in_fight() and not _paused and t > 5.0:
		_paused = true; _tactic(p); return
	if Game.tactical: return
	var es := l.foes(); if es.is_empty(): return
	es.sort_custom(func(x: Actor, y: Actor) -> bool: return x.global_position.distance_to(l.global_position) < y.global_position.distance_to(l.global_position))
	var e: Actor = es[0]
	var to := e.global_position - l.global_position; to.y = 0.0
	for x: Actor in es:
		if x.state == Actor.S.ACT and x._hit_i == 0 and x.global_position.distance_to(l.global_position) < float(x._act.reach) and x._t > float(x._step.hits[0]) - 0.16 and l.dodges >= 1.0 and randf() < 0.5: _steer(-to); _press("dodge", true); return
	l._nav.target_position = e.global_position
	var n := l._nav.get_next_path_position() - l.global_position; n.y = 0.0
	if to.length() > 2.2: _steer(n if n.length() > 0.1 else to)
	if to.length() < 6.0 and to.length() > 3.0 and l.ready_for("skill1"): _press("skill1", true)
	elif to.length() < 3.0:
		if l.ready_for("skill2") and (e.netted > 0.0 or e.d.get("boss", false)): _press("skill2", true)
		elif l.ready_for("core"): _press("core", true)
		else: _press("attack", true)

func _steer(w: Vector3) -> void:
	var v := Basis(Vector3.UP, -deg_to_rad(45.0)) * w.normalized()
	if v.x < -0.2: Input.action_press("move_left", -v.x)
	if v.x > 0.2: Input.action_press("move_right", v.x)
	if v.z < -0.2: Input.action_press("move_up", -v.z)
	if v.z > 0.2: Input.action_press("move_down", v.z)

func _tactic(p: Party) -> void:
	Game.tactical = true
	var es := p.leader().foes(); es.sort_custom(func(x: Actor, y: Actor) -> bool: return x.global_position.distance_to(p.leader().global_position) < y.global_position.distance_to(p.leader().global_position))
	p.order(p.members[1], "skill1", es[0], es[0].global_position); p.order(p.members[1], "skill2", null, p.members[1].global_position)
	p.order(p.members[2], "skill1", es[0], es[0].global_position); p.order(p.members[2], "core", es[0], es[0].global_position)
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
	print("BOT %s nach %.0f s | %s | Gegner uebrig %d | erlittener Schaden %d" % [r, t, ", ".join(hp), m.party.leader().foes().size(), _taken])
	for e: Actor in m.party.leader().foes(): print("REST %s hp %d/%d bei %s, Abstand %.1f, wach %s, Zustand %d" % [e.unit, e.hp, e.max_hp, e.global_position.snapped(Vector3.ONE * 0.1), e.global_position.distance_to(m.party.leader().global_position), e.alert, e.state])
	print("LANGSAM %d Bilder: %s" % [_slow.size(), " ".join(_slow)])
	if f.size() > 50: print("LEISTUNG Median %.1f ms | 95 %% %.1f ms | 99 %% %.1f ms | max. Zeichenaufrufe %d" % [f[f.size() / 2], f[int(f.size() * 0.95)], f[int(f.size() * 0.99)], _draws])
	var fl := FileAccess.open("user://leistung.txt", FileAccess.WRITE)
	if fl and f.size() > 50: fl.store_string("Varn %s | %s | %s\nMedian %.1f ms, 95 %% %.1f ms, 99 %% %.1f ms, Zeichenaufrufe %d, Ergebnis %s nach %.0f s\n" % [ProjectSettings.get_setting("application/config/version"), OS.get_name(), RenderingServer.get_video_adapter_name(), f[f.size() / 2], f[int(f.size() * 0.95)], f[int(f.size() * 0.99)], _draws, r, t])
	await get_tree().create_timer(2.6).timeout
	await _shot("ende"); get_tree().quit()
