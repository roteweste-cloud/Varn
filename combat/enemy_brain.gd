class_name EnemyBrain
extends Node
## Gegner-KI: Anruecken, Angriffsplaetze teilen, zuschlagen, kurz loesen.
var me: Actor
var target: Actor
var _retarget := 0.0
var _wait := randf_range(0.2, 0.9)
var _side := 1.0 if randf() < 0.5 else -1.0

func setup(a: Actor) -> EnemyBrain: me = a; return self

func think(delta: float) -> void:
	_wait -= delta; _retarget -= delta
	me.wish = Vector3.ZERO; me.aim = Vector3.ZERO
	if me.taunted_by and not is_instance_valid(me.taunted_by): me.taunted_by = null
	if me.taunted_by and (me.taunted_by.is_dead() or me.taunted_by.guard <= 0.0): me.taunted_by = null
	if target == null or not is_instance_valid(target) or target.is_dead() or _retarget <= 0.0: _pick()
	if target == null: return
	var to := target.global_position - me.global_position; to.y = 0.0
	var dist := to.length()
	if not me.alert:
		if dist < me.sicht:
			for o: Actor in get_tree().get_nodes_in_group("team1"):
				if o.global_position.distance_to(me.global_position) < 7.0: o.alert = true
		else: return
	if me.state != Actor.S.FREE: return
	var reach: float = me.d.range + float(target.d.get("radius", 0.36))
	if me.d.slots.has("skill1") and me.ready_for("skill1") and dist > 4.0 and dist < 8.0:
		me.use("skill1", target); return
	if dist <= reach:
		me.aim = to.normalized()
		if _wait <= 0.0 and me.ready_for("attack") and _slots_free():
			me.use("attack", target); _wait = randf_range(0.3, 1.0)
		elif me.d.speed > 4.0: me.wish = to.normalized().cross(Vector3.UP) * _side * 0.35
	else: me.go_to(target.global_position, reach * 0.8, 1.0)

## Hoechstens drei Gegner schlagen gleichzeitig zu, sonst wird der Kampf unlesbar.
func _slots_free() -> bool:
	var n := 0
	for o: Actor in get_tree().get_nodes_in_group("team1"):
		if o != me and o.state == Actor.S.ACT: n += 1
	return n < 3

func _pick() -> void:
	_retarget = randf_range(1.2, 2.2)
	if me.taunted_by: target = me.taunted_by; return
	target = null
	var best := INF
	for p: Actor in me.foes():
		var s := p.global_position.distance_to(me.global_position) + (0.0 if p.unit != "hedda" else -1.0)
		if s < best: best = s; target = p
