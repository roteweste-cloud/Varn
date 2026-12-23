class_name CompanionBrain
extends Node
## Gefaehrten-KI. Vorgemerkte Befehle haben Vorrang, danach gilt das eingestellte Verhalten.
var me: Actor
var party: Party
var _think := randf() * 0.2
var _target: Actor
static var flucht := false            # nur noch laufen, nicht mehr kaempfen
static var schutz: Array = []        # sichere Orte vor einem grossen Schlag

func setup(a: Actor, p: Party) -> CompanionBrain: me = a; party = p; return self

func think(delta: float) -> void:
	me.aim = Vector3.ZERO; me.wish = Vector3.ZERO
	if flucht: _follow(); return
	if _in_schutz(): return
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
	elif me.d.range > 5.0 and not me.sieht(_target): me.go_to(_target.global_position, 1.5)   # nicht gegen Mauern werfen
	else:
		me.aim = to.normalized()
		if me.d.range > 5.0 and dist < 4.0: me.wish = -to.normalized() * 0.8   # Fernkaempfer halten Abstand
		if not _kern(dist): me.use("attack", _target)

## Vor dem siebten Schlag laeuft jeder in den naechsten stillen Kreis und kaempft nur von dort.
func _in_schutz() -> bool:
	if schutz.is_empty() or me.state != Actor.S.FREE: return false
	var o: Vector3 = schutz[0]; for q: Vector3 in schutz: if me.flach(q) < me.flach(o): o = q
	if me.flach(o) < 1.5: return false
	me.go_to(o, 1.2); return true

func _skills(dist: float) -> bool:
	if me.hero:
		for r: Dictionary in me.hero.regeln:
			if not Tactics.gilt(r.wenn, me, _target, party): continue
			match r.dann:
				"trank": if me.hp < me.max_hp * 0.7 and party.trinke(me): return true
				"rueckzug":
					var weg := me.global_position - _target.global_position; weg.y = 0.0
					if dist < 6.0: me.wish = weg.normalized(); return true
				_: if _setze_ein(r.dann, dist, true): return true
	var li := ["ult", "skill1", "skill2", "skill3"].filter(func(s: String) -> bool: return me.ready_for(s))
	li.sort_custom(func(x: String, y: String) -> bool: return Tactics.wirkt(me.ability(x), _target) > Tactics.wirkt(me.ability(y), _target))
	for s: String in li:
		if me.hero and s in me.hero.nur_befehl: continue
		# Was am Ziel abprallt, kommt erst dran, wenn auch der Grundangriff nicht besser waere
		if s != "ult" and Tactics.wirkt(me.ability(s), _target) < minf(Tactics.wirkt(me.ability("attack"), _target), 0.9): continue
		if _setze_ein(s, dist, false): return true
	return false

func _setze_ein(s: String, dist: float, regel: bool) -> bool:
	if not me.ready_for(s): return false
	var a := me.ability(s)
	if regel:
		if not a.kind in ["buff", "taunt", "heil"] and dist > maxf(a.reach, a.get("far", 0.0)) + _target.radius(): return false
	elif not Tactics.lohnt(a, me, _target, dist): return false
	if a.kind == "heil": return me.use(s, Tactics.schwaechster(me) if a.get("wen", "") == "einer" else null)
	if a.kind in ["buff", "taunt"]: return me.use(s)
	if a.kind == "zone":
		var hilf: bool = a.has("heil") and a.get("ki", "") == "heil"
		var p := Tactics.schwaechster(me).global_position if hilf else _target.global_position
		return me.use(s, null if hilf else _target, p)
	return me.use(s, _target)

## Kernfaehigkeit nur, wenn sie sich lohnt; sonst Kraft sparen.
func _kern(dist: float) -> bool:
	if me.hero and "core" in me.hero.nur_befehl: return false
	if me.power < 95.0 and Tactics.wirkt(me.ability("core"), _target) < minf(Tactics.wirkt(me.ability("attack"), _target), 0.9): return false
	return me.ready_for("core") and (Tactics.lohnt(me.ability("core"), me, _target, dist) or me.power > 95.0) and _setze_ein("core", dist, true)

func _choose() -> Actor:
	var lead := party.leader()
	var best: Actor = null; var score := INF
	for e: Actor in me.foes():
		if not e.alert or e.global_position.distance_to(lead.global_position) > 15.0: continue
		var s := e.global_position.distance_to(me.global_position)
		if me.d.ai == "unterstützend": s += e.hp * 0.03
		if me.d.ai == "defensiv" and e.brain is EnemyBrain and e.brain.target and e.brain.target != me: s -= 4.0
		if e == party.focus: s -= 5.0
		# Stuetzer zuerst, und lieber Ziele, an denen der eigene Grundangriff etwas ausrichtet
		if e.d.get("eigen", {}).has("stuetzer"): s -= 3.0
		s += (1.0 - Tactics.wirkt(me.ability("attack"), e)) * 3.0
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
	if ab.is_empty() or not a.ready_for(c.slot): a.queue.done(); return true
	var p: Vector3 = c.target.global_position if c.has("target") else c.point
	var self_cast: bool = ab.kind in ["taunt", "burst", "buff", "heil"]
	var reach: float = maxf(ab.get("far", 0.0), ab.reach * (0.85 if ab.kind != "melee" else 0.8)) + (0.4 if c.has("target") else 0.0)
	if ab.kind in ["buff", "heil"]:
		if a.use(c.slot, c.get("freund")): a.queue.done()
		return true
	if a.global_position.distance_to(p) > reach and not (self_cast and not c.has("target")): a.go_to(p, reach * 0.95); return true
	if a.use(c.slot, c.get("target"), Vector3.INF if c.has("target") and ab.kind != "zone" else p): a.queue.done()
	return true
