class_name CompanionBrain
extends Node
## Gefaehrten-KI. Vorgemerkte Befehle haben Vorrang, danach gilt das eingestellte Verhalten.
var me: Actor
var party: Party
var _think := randf() * 0.2
var _target: Actor

func setup(a: Actor, p: Party) -> CompanionBrain: me = a; party = p; return self

func think(delta: float) -> void:
	me.aim = Vector3.ZERO; me.wish = Vector3.ZERO
	if run_queue(me): return
	_think -= delta
	if _think <= 0.0: _think = 0.18; _target = _choose()
	if _evade(): return
	if _target == null or not is_instance_valid(_target) or _target.is_dead(): _follow(); return
	var to := _target.global_position - me.global_position; to.y = 0.0
	var dist := to.length()
	if me.state != Actor.S.FREE: return
	if _skills(dist): return
	var reach: float = me.d.range + float(_target.d.get("radius", 0.36))
	if dist > reach: me.go_to(_target.global_position, reach * 0.85)
	else:
		me.aim = to.normalized()
		if me.d.range > 5.0 and dist < 4.0: me.wish = -to.normalized() * 0.8   # Fernkaempfer halten Abstand
		if me.ready_for("core"): me.use("core", _target)
		else: me.use("attack", _target)

func _skills(dist: float) -> bool:
	var near := 0
	for e: Actor in me.foes():
		if e.alert and e.global_position.distance_to(_target.global_position) < 3.2: near += 1
	match me.unit:
		"hedda":
			if me.ready_for("skill2") and _threats() >= 2: return me.use("skill2")
			if me.ready_for("skill1") and dist > 3.0 and dist < 6.5: return me.use("skill1", _target)
		"sefka":
			if me.ready_for("skill1") and dist < 10.0 and (near >= 2 or _target.d.get("boss", false)): return me.use("skill1", _target, _target.global_position)
			if me.ready_for("skill2") and dist < 9.0 and near >= 3: return me.use("skill2", _target, _target.global_position)
		"held":
			var netted := me.foes().filter(func(e: Actor) -> bool: return e.netted > 0.0 and e.global_position.distance_to(me.global_position) < 4.0).size()
			if me.ready_for("skill2") and (netted >= 1 or (near >= 3 and dist < 3.0)): return me.use("skill2", _target)
			if me.ready_for("skill1") and dist > 3.0 and dist < 7.0: return me.use("skill1", _target)
	return false

func _threats() -> int:
	return me.foes().filter(func(e: Actor) -> bool: return e.alert and e.global_position.distance_to(me.global_position) < 8.0).size()

func _choose() -> Actor:
	var lead := party.leader()
	var best: Actor = null; var score := INF
	for e: Actor in me.foes():
		if not e.alert or e.global_position.distance_to(lead.global_position) > 15.0: continue
		var s := e.global_position.distance_to(me.global_position)
		if me.d.ai == "unterstützend": s += e.hp * 0.03
		if me.d.ai == "defensiv" and e.brain is EnemyBrain and e.brain.target and e.brain.target != me: s -= 4.0
		if e == party.focus: s -= 5.0
		if s < score: score = s; best = e
	return best

## Angekuendigten Flaechenangriffen ausweichen.
func _evade() -> bool:
	for e: Actor in me.foes():
		if e.state == Actor.S.ACT and e._step.get("warn", false) and e._hit_i == 0:
			var q := me.global_position - e.global_position; q.y = 0.0
			if q.length() < float(e._act.reach) + 0.4 and me.guard <= 0.0:
				if e._t > 0.42 and me.state != Actor.S.DODGE and me.dodge(q.normalized()): return true
				if me.state == Actor.S.FREE: me.wish = q.normalized(); return true
	return false

func _follow() -> void:
	var lead := party.leader()
	if lead == me: return
	var i := party.follow_index(me)
	var off := Rules.formation(party.formation, i).rotated(Vector3.UP, lead.facing)
	var spot := lead.global_position + off
	var far := me.global_position.distance_to(spot)
	me.go_to(spot, 0.5, 1.0 if far > 2.5 else 0.7)

## Arbeitet die in der Pause vorgemerkten Befehle ab. true = Figur ist damit beschaeftigt
static func run_queue(a: Actor) -> bool:
	var c := a.queue.current()
	if c.is_empty(): return false
	if a.state != Actor.S.FREE: return true
	if c.kind == "move":
		if a.go_to(c.point, 0.45): a.queue.done()
		return true
	var ab := a.ability(c.slot)
	if not Rules.can_use(ab, a.power, a.cd_left(c.slot)): a.queue.done(); return true
	var p: Vector3 = c.target.global_position if c.has("target") else c.point
	var self_cast: bool = ab.kind in ["taunt", "burst"]
	var reach: float = maxf(ab.get("far", 0.0), ab.reach * (0.85 if ab.kind != "melee" else 0.8)) + (0.4 if c.has("target") else 0.0)
	if a.global_position.distance_to(p) > reach and not (self_cast and not c.has("target")): a.go_to(p, reach * 0.95); return true
	if a.use(c.slot, c.get("target"), Vector3.INF if c.has("target") and ab.kind != "zone" else p): a.queue.done()
	return true
