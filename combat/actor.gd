class_name Actor
extends CharacterBody3D
## Eine Figur im Kampf. Gruppe und Gegner nutzen dieselbe Klasse, nur die Steuerung (Hirn) unterscheidet sich.
signal died(a: Actor)
enum S { FREE, ACT, DODGE, STAGGER, DEAD }
const ACCEL := 42.0

var unit := ""
var d: Dictionary
var team := 0
var hp := 1.0
var max_hp := 1.0
var power := 50.0
var poise := 1.0
var state := S.FREE
var cds := {}
var queue := CommandQueue.new()
var wish := Vector3.ZERO          # gewuenschte Bewegung, Laenge 0..1
var aim := Vector3.ZERO           # Blickziel als Richtung, leer = Laufrichtung
var facing := 0.0
var brain: Node
var model: Node3D
var guard := 0.0                  # Rest von Heddas Schadensschutz
var netted := 0.0
var taunted_by: Actor
var dodges := 2.0
var invuln := 0.0
var alert := false
var spawn_rise := false

var _tree: AnimationTree
var _bt: AnimationNodeBlendTree
var _slot := 0
var _act: Dictionary
var _step: Dictionary
var _t := 0.0
var _hit_i := 0
var _chain := 0
var _chain_until := 0.0
var _buffer := ""
var _buffer_t := 0.0
var _act_target: Node3D
var _act_point := Vector3.ZERO
var _lunge := Vector3.ZERO
var _push := Vector3.ZERO
var _speed_blend := 0.0
var _back := 1.0
var _flash := 0.0
var _meshes: Array[MeshInstance3D] = []
var _stride: StrideModifier
var _nav: NavigationAgent3D
var _step_sound := 0.0

static func create(u: String) -> Actor:
	var a := Actor.new()
	a.unit = u; a.d = Abilities.UNITS[u]; a.name = u
	return a

func _ready() -> void:
	team = d.team; max_hp = d.hp; hp = max_hp; poise = d.poise
	collision_layer = 2 if team == 0 else 4
	collision_mask = 1 | (4 if team == 1 else 0)
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new()
	cap.radius = d.get("radius", 0.36); cap.height = 1.7; cs.shape = cap; cs.position.y = 0.87
	add_child(cs)
	_nav = NavigationAgent3D.new(); _nav.path_desired_distance = 0.5; _nav.target_desired_distance = 0.3; _nav.radius = 0.5
	add_child(_nav)
	model = CharacterBuilder.build(d.look); add_child(model)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): _meshes.append(m)
	_build_tree()
	_stride = StrideModifier.new(); model.get_node("Skeleton3D").add_child(_stride)
	if spawn_rise: play("LayToIdle", 0.8, 0.0, 0.0); state = S.ACT; _act = {"kind": "none", "reach": 0.0}; _step = {"hits": [9.0], "end": 1.45, "speed": 0.8}; alert = true

func _build_tree() -> void:
	var ap: AnimationPlayer = model.get_node("Anim")
	_bt = AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0; bs.max_space = 8.0; bs.sync = true
	var pts := {0.0: d.idle}
	if d.has("walk"): pts[1.0] = d.walk; pts[8.0] = d.walk
	else: pts[1.04] = "Walk"; pts[5.0] = "Jog_Fwd"; pts[8.0] = "Sprint"
	for p: float in pts:
		var n := AnimationNodeAnimation.new(); n.animation = pts[p]
		bs.add_blend_point(n, p, -1, str(pts[p]).to_snake_case() + str(int(p)))
	_bt.add_node("loco", bs)
	_bt.add_node("loco_ts", AnimationNodeTimeScale.new()); _bt.connect_node("loco_ts", 0, "loco")
	var sel := AnimationNodeTransition.new(); sel.input_count = 3; sel.xfade_time = 0.1
	_bt.add_node("sel", sel); _bt.connect_node("sel", 0, "loco_ts")
	for i in 2:
		var s := "ab"[i]
		var an := AnimationNodeAnimation.new(); an.animation = d.idle
		_bt.add_node(s, an)
		_bt.add_node(s + "_seek", AnimationNodeTimeSeek.new()); _bt.connect_node(s + "_seek", 0, s)
		_bt.add_node(s + "_ts", AnimationNodeTimeScale.new()); _bt.connect_node(s + "_ts", 0, s + "_seek")
		_bt.connect_node("sel", i + 1, s + "_ts")
	# Trefferreaktion nur auf Oberkoerper, Beine laufen weiter.
	var hit := AnimationNodeOneShot.new(); hit.fadein_time = 0.04; hit.fadeout_time = 0.18; hit.filter_enabled = true
	var sk: Skeleton3D = model.get_node("Skeleton3D")
	for b in sk.get_bone_count():
		var bn := sk.get_bone_name(b)
		if not (bn in ["root", "pelvis"] or bn.begins_with("thigh") or bn.begins_with("calf") or bn.begins_with("foot") or bn.begins_with("ball")):
			hit.set_filter_path(NodePath("Skeleton3D:" + bn), true)
	var ha := AnimationNodeAnimation.new(); ha.animation = "Hit_Chest"
	_bt.add_node("hit_a", ha); _bt.add_node("hit", hit)
	_bt.connect_node("hit", 0, "sel"); _bt.connect_node("hit", 1, "hit_a")
	_bt.connect_node("output", 0, "hit")
	_tree = AnimationTree.new(); _tree.tree_root = _bt
	model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(ap)
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_tree.active = true

func play(clip: String, speed := 1.0, from := 0.0, fade := 0.08) -> void:
	_slot = 1 - _slot
	var s := "ab"[_slot]
	(_bt.get_node(s) as AnimationNodeAnimation).animation = clip
	(_bt.get_node("sel") as AnimationNodeTransition).xfade_time = fade
	_tree.set("parameters/%s_ts/scale" % s, speed)
	_tree.set("parameters/%s_seek/seek_request" % s, from)
	_tree.set("parameters/sel/transition_request", "state_%d" % (_slot + 1))

func _to_loco(fade := 0.18) -> void:
	(_bt.get_node("sel") as AnimationNodeTransition).xfade_time = fade
	_tree.set("parameters/sel/transition_request", "state_0")

func is_dead() -> bool: return state == S.DEAD
func is_broken() -> bool: return state == S.STAGGER
func forward() -> Vector3: return Vector3(sin(facing), 0, cos(facing))
func ability(slot: String) -> Dictionary: return Abilities.D.get(d.slots.get(slot, ""), {})
func cd_left(slot: String) -> float: return cds.get(slot, 0.0)
func ready_for(slot: String) -> bool:
	var a := ability(slot)
	return not a.is_empty() and Rules.can_use(a, power, cd_left(slot))

## Faehigkeit ausloesen. Eingaben kurz vor Ende einer Aktion werden gepuffert.
func use(slot: String, target: Node3D = null, point := Vector3.INF) -> bool:
	if state in [S.STAGGER, S.DEAD]: return false
	if state != S.FREE and not (state == S.ACT and _can_cancel()):
		_buffer = slot; _buffer_t = 0.28; _act_target = target if target else _act_target
		if point != Vector3.INF: _act_point = point
		return false
	if not ready_for(slot): return false
	var a := ability(slot)
	power -= a.get("cost", 0.0)
	if a.has("cd"): cds[slot] = float(a.cd) * (1.0 if team == 0 else randf_range(0.85, 1.35))
	if slot != "attack" or _act.is_empty() or _act != a or _chain_until <= 0.0: _chain = 0
	_act = a; _act_target = target
	_step = a.chain[_chain % a.chain.size()]
	_chain = (_chain + 1) % a.chain.size()
	_act_point = point if point != Vector3.INF else (target.global_position if target else global_position + forward() * minf(a.reach, 6.0))
	state = S.ACT; _t = _step.get("from", 0.0); _hit_i = 0
	var to := (_act_point if point != Vector3.INF or target else global_position + (aim if aim.length() > 0.1 else (wish if wish.length() > 0.1 else forward()))) - global_position
	to.y = 0.0
	if to.length() > 0.1: facing = atan2(to.x, to.z)
	var dist := float(_step.lunge)
	if target and a.kind == "melee": dist = clampf(to.length() - 1.25 - float((target as Actor).d.get("radius", 0.36)) * 0.6, 0.0, maxf(dist, 1.2))
	var dur := maxf((float(_step.hits[0]) - _t) / float(_step.speed), 0.08)
	_lunge = forward() * dist / dur
	play(_step.clip, _step.speed, _t, 0.06 if team == 0 else 0.12)
	if _step.get("warn", false): Fx.zone(get_parent(), global_position, a.reach, _step.color, dur, true)
	if team == 0 or _step.get("heavy", false): Sfx.play("schwung_schwer" if _step.get("heavy", false) else "schwung", global_position)
	return true

func _can_cancel() -> bool: return _hit_i >= _step.hits.size() and _t > float(_step.hits[-1]) + 0.12

func dodge(dir: Vector3) -> bool:
	if state in [S.STAGGER, S.DEAD, S.DODGE] or dodges < 1.0: return false
	dodges -= 1.0
	if dir.length() < 0.1: dir = -forward()
	facing = atan2(dir.x, dir.z)
	state = S.DODGE; _t = 0.0; invuln = 0.36
	_lunge = dir.normalized() * 9.2
	play("Roll", 2.1, 0.08, 0.05)
	Sfx.play("rolle", global_position)
	Fx.dust(get_parent(), global_position)
	return true

func _physics_process(delta: float) -> void:
	for k: String in cds: cds[k] = maxf(cds[k] - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0); guard = maxf(guard - delta, 0.0); netted = maxf(netted - delta, 0.0)
	dodges = minf(dodges + delta / 2.4, 2.0)
	_chain_until = maxf(_chain_until - delta, 0.0); _buffer_t = maxf(_buffer_t - delta, 0.0)
	if state != S.STAGGER and state != S.DEAD: poise = minf(poise + delta * d.poise * 0.12, d.poise)
	_flash = move_toward(_flash, 0.0, delta * 7.0)
	var fc := Color(1.0, 0.95, 0.85, _flash)
	for m in _meshes: m.set_instance_shader_parameter("flash", fc)
	if state == S.DEAD:
		velocity = Vector3(0, velocity.y - 20.0 * delta, 0) if not is_on_floor() else Vector3.ZERO
		move_and_slide(); return
	if brain and state != S.STAGGER: brain.think(delta)
	var move := Vector3.ZERO
	match state:
		S.FREE:
			var sp := float(d.speed) * (0.0 if netted > 0.0 else 1.0)
			move = wish * sp
			var look := aim if aim.length() > 0.1 else wish
			if look.length() > 0.1: facing = rotate_toward(facing, atan2(look.x, look.z), delta * (13.0 if team == 0 else 7.0))
			if _buffer != "" and _buffer_t > 0.0:
				var b := _buffer; _buffer = ""
				use(b, _act_target if is_instance_valid(_act_target) else null)
		S.ACT: move = _run_act(delta)
		S.DODGE:
			_t += delta
			move = _lunge * clampf(1.25 - _t * 2.0, 0.15, 1.0)
			if _t > 0.42: state = S.FREE; _to_loco(0.14)
		S.STAGGER:
			_t -= delta
			if _t <= 0.0: state = S.FREE; poise = d.poise; _to_loco(0.25)
	_push = _push.move_toward(Vector3.ZERO, delta * 22.0)
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = move if state != S.FREE else hv.move_toward(move, ACCEL * delta)
	velocity = Vector3(hv.x + _push.x, velocity.y - 24.0 * delta if not is_on_floor() else -0.5, hv.z + _push.z)
	move_and_slide()
	velocity.x -= _push.x; velocity.z -= _push.z
	_animate(delta, hv)

func _run_act(delta: float) -> Vector3:
	_t += delta * float(_step.speed)
	var hits: Array = _step.hits
	var move := _lunge if _hit_i == 0 else Vector3.ZERO
	if _hit_i < hits.size() and _t >= float(hits[_hit_i]):
		_hit_i += 1; _strike()
	# Ausweichen und Bewegen brechen die Ausholphase nach dem Treffer sofort ab.
	if _can_cancel():
		if _buffer != "" and _buffer_t > 0.0:
			var b := _buffer; _buffer = ""
			_chain_until = 0.6
			if use(b, _act_target if is_instance_valid(_act_target) else null): return Vector3.ZERO
		if team == 0 and wish.length() > 0.3 and _t > float(hits[-1]) + 0.2:
			_finish(0.14); return Vector3.ZERO
	if _t >= float(_step.end):
		if _step.has("rec") and wish.length() < 0.1 and _step.clip != _step.rec:
			_step = {"clip": _step.rec, "rec": _step.rec, "speed": 1.2, "hits": [-1.0], "end": 0.55}
			_t = 0.0; play(_step.clip, 1.2, 0.0, 0.03)
			_chain_until = 0.6
		else: _finish(0.2)
	return move

func _finish(fade: float) -> void:
	state = S.FREE; _chain_until = 0.45; _to_loco(fade)

func _strike() -> void:
	var a := _act
	var col: Color = _step.get("color", Color(1.0, 0.78, 0.45))
	match a.kind:
		"melee", "burst":
			var n := 0
			for e: Actor in foes():
				if Rules.in_arc(global_position, forward(), e.global_position, a.reach, a.arc, e.d.get("radius", 0.36)):
					if e.take_hit(self, a, _step): n += 1
			if str(_step.clip).begins_with("Shield"): Fx.ring(get_parent(), global_position + forward() * 1.1, 1.5, Color(0.95, 0.8, 0.55)); Sfx.play("schild", global_position)
			elif a.kind == "melee": Fx.slash(get_parent(), self, a.reach, deg_to_rad(a.arc), _step.get("side", 1), col if team == 0 else Color(0.55, 0.8, 0.8))
			else:
				Fx.ring(get_parent(), global_position, a.reach, col); Sfx.play("glocke" if team == 0 else "wucht", global_position)
				Game.shake = maxf(Game.shake, 0.5)
			if n > 0 and team == 0: power = minf(power + a.get("gain", 0.0), 100.0)
			if n > 0 and (brain is PlayerBrain): Game.hit_stop(75 if _step.get("heavy", false) else 38); Game.shake = maxf(Game.shake, 0.45 if _step.get("heavy", false) else 0.2)
		"shot":
			var p := Projectile.new(); p.setup(self, a, _step, forward()); get_parent().add_child(p)
			power = minf(power + a.get("gain", 0.0), 100.0)
		"zone":
			var z := Zone.new(); z.setup(self, a, _step, _act_point); get_parent().add_child(z)
		"taunt":
			guard = 6.0; Fx.ring(get_parent(), global_position, a.reach, col); Sfx.play("schild", global_position)
			for e: Actor in foes():
				if e.global_position.distance_to(global_position) < a.reach: e.taunted_by = self; e.alert = true

func foes() -> Array:
	return get_tree().get_nodes_in_group("team%d" % (1 - team)).filter(func(e: Actor) -> bool: return not e.is_dead())

func take_hit(by: Actor, a: Dictionary, step: Dictionary) -> bool:
	if is_dead(): return false
	if invuln > 0.0:
		Game.damage_shown.emit(global_position + Vector3.UP * 1.9, 0, "ausgewichen"); return false
	alert = true
	var combo: bool = a.get("combo", "") == "netz" and netted > 0.0
	var crit := by.team == 0 and randf() < 0.12
	var dmg := Rules.damage(by.d.base, step.dmg, float(d.armor) + (120.0 if guard > 0.0 else 0.0), is_broken(), combo, crit) if step.dmg > 0.0 else 0
	if combo: netted = 0.0; Fx.burst(get_parent(), global_position + Vector3.UP, Color(0.45, 0.95, 0.8), 26)
	hp = maxf(hp - dmg, 0.0); _flash = 0.9
	var dir := global_position - by.global_position; dir.y = 0.0; dir = dir.normalized()
	_push += dir * float(step.get("push", 3.2 if step.get("heavy", false) else 1.3)) * (0.25 if d.get("boss", false) else 1.0)
	Fx.burst(get_parent(), global_position + Vector3.UP * 1.1 - dir * 0.3, Color(0.5, 0.85, 0.85) if team == 1 else Color(0.85, 0.3, 0.2), 14 if step.get("heavy", false) else 8, dir)
	Sfx.play("treffer_schwer" if step.get("heavy", false) else "treffer", global_position)
	Game.damage_shown.emit(global_position + Vector3.UP * 1.9, dmg, "kombo" if combo else ("krit" if crit else ("gruppe" if team == 0 else "normal")))
	if hp <= 0.0: _die(dir); return true
	if state != S.STAGGER:
		var r := Rules.poise_hit(poise, step.poise); poise = r[0]
		if r[1]:
			state = S.STAGGER; _t = 2.6 if team == 1 else 0.9
			play("Hit_Knockback" if team == 0 else "Idle_Shield_Break", 1.0 if team == 0 else 0.55, 0.0, 0.06)
			Game.damage_shown.emit(global_position + Vector3.UP * 2.3, 0, "gebrochen"); Sfx.play("bruch", global_position)
		else:
			(_bt.get_node("hit_a") as AnimationNodeAnimation).animation = "Hit_Head" if forward().dot(dir) < -0.3 and step.get("heavy", false) else "Hit_Chest"
			_tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	return true

func _die(dir: Vector3) -> void:
	state = S.DEAD; wish = Vector3.ZERO; queue.clear()
	if dir.length() > 0.1: facing = atan2(-dir.x, -dir.z); model.rotation.y = facing
	collision_layer = 0
	_stride.twist = 0.0; _stride.lean = 0.0; _stride.pitch = 0.0
	play("Death01", 1.25, 0.0, 0.08)
	died.emit(self)
	if team == 1:
		Sfx.play("zerfall", global_position)
		var tw := create_tween(); tw.tween_interval(1.7)
		tw.tween_method(func(v: float) -> void: for m in _meshes: m.set_instance_shader_parameter("dissolve", v), 0.0, 1.0, 1.4)
		tw.tween_callback(queue_free)

func revive(part: float) -> void:
	hp = max_hp * part; poise = d.poise; state = S.FREE; collision_layer = 2
	_to_loco(0.4)

func _animate(delta: float, hv: Vector3) -> void:
	var prev := model.rotation.y
	model.rotation.y = lerp_angle(prev, facing, 1.0 - exp(-22.0 * delta))
	var sp := hv.length() if state == S.FREE else 0.0
	_speed_blend = lerpf(_speed_blend, sp, 1.0 - exp(-12.0 * delta))
	_tree.set("parameters/loco/blend_position", _speed_blend)
	var rate := 1.0
	if d.has("walk"): rate = maxf(_speed_blend / float(d.walk_speed), 1.0) * 0.85 if _speed_blend > 0.2 else 1.0
	var tw := 0.0; _back = 1.0
	if sp > 0.4:
		var rel := wrapf(atan2(hv.x, hv.z) - facing, -PI, PI)
		if absf(rel) > PI * 0.62: _back = -0.85; rel = wrapf(rel + PI, -PI, PI)
		tw = clampf(rel, -1.35, 1.35)
	_stride.twist = tw
	_stride.lean = clampf(wrapf(model.rotation.y - prev, -PI, PI) / maxf(delta, 0.001) * 0.035, -0.22, 0.22) if sp > 2.0 else 0.0
	_stride.pitch = 0.07 if sp > 3.0 and _back > 0.0 else 0.0
	_tree.set("parameters/loco_ts/scale", rate * _back)
	if sp > 1.0:
		_step_sound -= delta * sp
		if _step_sound <= 0.0: _step_sound = 2.1; Sfx.play("schritt", global_position)

## Wegpunkt-Bewegung fuer KI und Befehle. true = angekommen
func go_to(p: Vector3, stop := 0.4, speed := 1.0) -> bool:
	var to := p - global_position; to.y = 0.0
	if to.length() <= stop: wish = Vector3.ZERO; return true
	if _nav.target_position.distance_to(p) > 0.4: _nav.target_position = p
	var n := _nav.get_next_path_position() - global_position; n.y = 0.0
	if n.length() < 0.05: n = to
	# Sanftes Abstandhalten zu Mitstreitern
	var sep := Vector3.ZERO
	for o: Actor in get_tree().get_nodes_in_group("team%d" % team):
		if o == self or o.is_dead(): continue
		var q := global_position - o.global_position; q.y = 0.0
		if q.length() < 1.15 and q.length() > 0.01: sep += q.normalized() * (1.15 - q.length())
	wish = (n.normalized() + sep * 0.9).limit_length(1.0) * speed * clampf(to.length() / 0.9, 0.35, 1.0)
	return false
