class_name Party
extends Node
## Gruppe: Fuehrungswechsel, Formation, taktische Pause mit Befehlen, Zielauswahl, Kamera.
const MAX_SIZE := 6
signal leader_changed(a: Actor)
var members: Array[Actor] = []
var active := 0
var formation := 0
var focus: Actor
var cursor := Vector3.ZERO
var hover: Actor
var cam: Camera3D
var _cam_at := Vector3.ZERO
var _zoom := Game.NAH             # Abstand der Kamera
var _beide := false
var _slow_revive := 0.0
var freund: Actor                 # Mitstreiter unter dem Zeiger in der Pause
var nah: Interact                 # naechstes Ding zum Benutzen
var redet_mit: Node3D             # Kamera rueckt im Gespraech heran

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	State.geaendert.connect(auffrischen)
	Game.tactical_changed.connect(func(on: bool) -> void: if on: cursor = leader().global_position + leader().forward() * 3.0)

func add(a: Actor) -> void:
	if members.size() >= MAX_SIZE: return
	members.append(a)
	a.died.connect(_on_died)
	if cam: _brains(); auffrischen()

## Dieselbe Figur mit neuer Klasse: gleicher Platz in der Gruppe.
func tausche(i: int, a: Actor) -> void:
	var alt := members[i]; members[i] = a; a.died.connect(_on_died); alt.queue_free(); alt.remove_from_group("team0")
	if redet_mit == alt: redet_mit = null
	_brains(); auffrischen()

func entferne(u: String) -> void:
	for m in members:
		if m.unit != u: continue
		var l := leader(); members.erase(m); m.queue_free(); active = maxi(members.find(l), 0); _brains(); auffrischen(); return

## Werte aller Figuren neu rechnen, danach Gruppenboni verteilen.
func auffrischen() -> void:
	var a := {"schaden": 0.0, "schutz": 0.0}
	for m in members:
		m.auffrischen(); a.schaden += m.hero.mod("aura_schaden"); a.schutz += m.hero.mod("aura_schutz")
	for m in members: m.aura = a

func trinke(a: Actor) -> bool:
	if State.traenke <= 0 or a.is_dead() or a.hp >= a.max_hp * 0.98 or a.buffs.has("trank"): Sfx.ui("nein"); return false
	State.traenke -= 1; var f := maxf(1.0 + a.mod("trank") / 100.0, 0.2)
	for w: Actor in (a.friends() if a.hero and a.hero.extra().regel.has("trank_gruppe") else [a]):
		var t := f if w == a else f * 0.5; w.heile(w.max_hp * 0.35 * t, null); w.staerke("trank", {"regen": 5.0 * t}, 4.0); Fx.ring(w.get_parent(), w.global_position, 1.3, Color(1.0, 0.45, 0.35))
	Effects.fire(a, "trank"); Sfx.play("sog", a.global_position); return true

func start(camera: Camera3D) -> void:
	cam = camera; _cam_at = leader().global_position; _zoom = Game.kamera; _brains(); auffrischen(); _camera(1.0)

func leader() -> Actor: return members[active]
func follow_index(a: Actor) -> int:
	var i := members.find(a)
	return i - 1 if i > active else i

func _brains() -> void:
	for i in members.size():
		var m := members[i]
		if m.brain: m.brain.queue_free()
		m.brain = PlayerBrain.new().setup(m, self) if i == active else CompanionBrain.new().setup(m, self)
		m.add_child(m.brain)

func select(i: int) -> void:
	if i >= members.size() or i == active or members[i].is_dead(): return
	active = i; _brains(); leader_changed.emit(leader()); Sfx.ui("wahl")

func _on_died(a: Actor) -> void:
	if members.all(func(m: Actor) -> bool: return m.is_dead()): Game.party_wiped.emit(); return
	Game.message.emit("%s ist gefallen" % a.d.name, Color(0.95, 0.4, 0.3))
	if a == leader():
		for i in members.size():
			if not members[i].is_dead(): active = -1; select(i); break

func _process(delta: float) -> void:
	if members.is_empty() or cam == null or Game.menu_open: return
	if focus and (not is_instance_valid(focus) or focus.is_dead()): focus = null
	if Game.talking: _camera(delta); return
	if not Game.menu_open:
		if Input.is_action_just_pressed("tactical"): Game.tactical = not Game.tactical; Sfx.ui("pause")
		for i in MAX_SIZE: if Input.is_action_just_pressed("member%d" % (i + 1)): select(i)
		for r: Array in [["member_prev", -1], ["member_next", 1]]:
			if Input.is_action_just_pressed(r[0]):
				for k in range(1, members.size()):
					var j := posmod(active + int(r[1]) * k, members.size())
					if not members[j].is_dead(): select(j); break
		if Input.is_action_just_pressed("trank"): trinke(leader())
		_benutzen()
		if Input.is_action_just_pressed("formation"):
			formation = (formation + 1) % 4
			Game.message.emit("Formation: " + ["Keil", "Kette", "Linie", "Vorhut"][formation], Color(0.8, 0.85, 0.8))
		if Input.is_action_just_pressed("target_next"): _next_focus()
		# Stick loslassen zaehlt, damit beide Sticks zugleich weiter die Ultimative bleiben
		if Input.is_action_pressed("ult"): _beide = true
		if Input.is_action_just_released("zoom"):
			if not _beide: var i := (Game.stufe_von(Game.KAMERA, Game.kamera) + 1) % 3; Game.stelle_kamera(Game.KAMERA[i][1]); Sfx.ui("wahl")
		elif not Input.is_action_pressed("zoom"): _beide = false
		if Game.tactical: _tactics(delta)
	# Gefallene stehen nach dem Kampf wieder auf.
	if not Game.tactical and not in_fight():
		_slow_revive += delta
		if _slow_revive > 2.5:
			for m in members:
				if m.is_dead(): m.revive(0.35)
				elif m != leader() and m.flach(leader().global_position) > 17.0: _hole_nach(m)
				else: m.hp = minf(m.hp + m.max_hp * delta * 0.06, m.max_hp)
	else: _slow_revive = 0.0
	_camera(delta)

## Wer irgendwo haengen bleibt, taucht ausserhalb des Bildes ab und schliesst auf.
func _hole_nach(m: Actor) -> void:
	var l := leader(); var p := NavigationServer3D.map_get_closest_point(l.get_world_3d().navigation_map, l.global_position - l.forward() * 1.6)
	if l.flach(p) < 3.0: m.global_position = Vector3(p.x, l.global_position.y + 0.2, p.z); m.velocity = Vector3.ZERO

## Naechstes Ding zum Benutzen suchen. Im Kampf ist nichts benutzbar.
func _benutzen() -> void:
	nah = null
	if in_fight() or Game.tactical: return
	var bd := 2.4
	for i: Interact in get_tree().get_nodes_in_group("benutzbar"):
		if not i.bereit(): continue
		var ds := leader().flach(i.global_position)
		if ds < bd + i.weite: bd = ds; nah = i
	if nah and Input.is_action_just_pressed("interact"): nah.tun.call()

func in_fight() -> bool:
	return get_tree().get_nodes_in_group("team1").any(func(e: Actor) -> bool: return e.alert and not e.is_dead())

func _next_focus() -> void:
	var l := leader()
	var es: Array = l.foes().filter(func(e: Actor) -> bool: return e.global_position.distance_to(l.global_position) < 16.0)
	if es.is_empty(): focus = null; return
	es.sort_custom(func(a: Actor, b: Actor) -> bool: return a.global_position.distance_to(l.global_position) < b.global_position.distance_to(l.global_position))
	focus = es[(es.find(focus) + 1) % es.size()]
	if Game.tactical: cursor = focus.global_position

func mouse_point() -> Vector3:
	if cam == null: return Vector3.INF
	var m := get_viewport().get_mouse_position()
	var hit: Variant = Plane(Vector3.UP, leader().global_position.y).intersects_ray(cam.project_ray_origin(m), cam.project_ray_normal(m))
	return hit if hit != null else Vector3.INF

func _tactics(delta: float) -> void:
	var yaw := Basis(Vector3.UP, cam.global_rotation.y)
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.18) + Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.18)
	if v.length() > 0.05: cursor += yaw * Vector3(v.x, 0, v.y) * delta * 11.0
	elif not Game.using_pad: var p := mouse_point(); if p != Vector3.INF: cursor = p
	var off := cursor - leader().global_position
	if off.length() > 16.0: cursor = leader().global_position + off.normalized() * 16.0
	hover = null
	var best := 1.5
	for e: Actor in leader().foes():
		var ds := e.global_position.distance_to(cursor)
		if ds < best: best = ds; hover = e
	freund = null; best = 1.3
	for f: Actor in leader().friends(): if hover == null and f.flach(cursor) < best: best = f.flach(cursor); freund = f
	for s: String in ["attack", "core", "skill1", "skill2", "skill3", "ult"]:
		if Input.is_action_just_pressed(s): order(leader(), s, hover, cursor)
	if Input.is_action_just_pressed("interact"): _push(leader(), {"kind": "move", "point": cursor})
	if Input.is_action_just_pressed("dodge"): leader().queue.undo(); Sfx.ui("zurueck")

func order(a: Actor, slot: String, t: Actor, p: Vector3) -> bool:
	var ab := a.ability(slot)
	if ab.is_empty() or a.cd_left(slot) > 0.0: Sfx.ui("nein"); return false
	var c := {"kind": "use", "slot": slot, "point": p}
	if t: c["target"] = t
	elif ab.kind == "heil" and freund: c["freund"] = freund
	elif ab.kind in ["melee", "shot", "blink", "kette"]: Sfx.ui("nein"); return false
	return _push(a, c)

func _push(a: Actor, c: Dictionary) -> bool:
	var ok := a.queue.add(c)
	Sfx.ui("befehl" if ok else "nein")
	return ok

## Sichtbare Hoehe in Metern vor gemalter Kulisse, aus der Zoomstellung. Naeher als das Bild scharf ist geht es nicht
const FERN := 40.0
static func sicht(k: float) -> float: return remap(k, Game.NAH, Game.WEIT, 10.0, 18.0)
func _camera(delta: float) -> void:
	var l := leader()
	var weit := 1.0; var goal := l.global_position + Vector3(l.velocity.x, 0, l.velocity.z) * 0.16
	if Game.talking and is_instance_valid(redet_mit): goal = l.global_position.lerp(redet_mit.global_position, 0.5) + Vector3(0.35, 0, 0.35)
	elif Game.tactical: goal = l.global_position.lerp(cursor, 0.45)
	elif in_fight():
		var near := l.foes().filter(func(e: Actor) -> bool: return e.alert and e.global_position.distance_to(l.global_position) < 9.0)
		var c := Vector3.ZERO
		for e: Actor in near: c += e.global_position
		if near.size() > 0: goal = goal.lerp(c / near.size(), 0.25)
		var gross := l.foes().filter(func(e: Actor) -> bool: return e.alert and e.d.get("boss", false) and e.global_position.distance_to(l.global_position) < 18.0)
		if not gross.is_empty(): weit = 1.16; goal = l.global_position.lerp((gross[0] as Actor).global_position, 0.42)
	_cam_at = _cam_at.lerp(goal, 1.0 - exp(-5.5 * delta))
	_zoom = lerpf(_zoom, Game.NAH * 0.62 if Game.talking else Game.kamera * (1.18 if Game.tactical else weit), 1.0 - exp((-5.0 if Game.talking or Game.tactical else -4.5) * delta))
	var z := _zoom
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL:   # gemalte Kulisse: kein Fluchtpunkt, in Gespraechen nur leicht naeher
		z = FERN; cam.size = sicht(lerpf(Game.kamera, Game.NAH, 0.55) if Game.talking else Game.kamera) * (1.12 if Game.tactical else lerpf(1.0, weit, 0.7)) if delta >= 1.0 else lerpf(cam.size, sicht(lerpf(Game.kamera, Game.NAH, 0.55) if Game.talking else Game.kamera) * (1.12 if Game.tactical else lerpf(1.0, weit, 0.7)), 1.0 - exp(-4.5 * delta))
	else: cam.size = z
	var rot := Basis.from_euler(Vector3(deg_to_rad(-50.0), deg_to_rad(45.0), 0))
	var tgt := _cam_at + Vector3.UP * 0.9 + rot * Vector3(0, 0, z)
	cam.global_transform = Transform3D(rot, tgt if delta >= 1.0 else cam.global_position.lerp(tgt, 1.0 - exp(-18.0 * delta)))
	if Game.shake > 0.0 and not Game.tactical:
		var s := Game.shake * Game.shake * 0.35
		cam.h_offset = randf_range(-s, s); cam.v_offset = randf_range(-s, s)
	else: cam.h_offset = 0.0; cam.v_offset = 0.0
