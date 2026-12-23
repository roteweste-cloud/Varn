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
	_wait -= delta; _retarget -= delta; if me.alert: _stuetzt(delta)
	me.wish = Vector3.ZERO; me.aim = Vector3.ZERO
	if me.taunted_by and not is_instance_valid(me.taunted_by): me.taunted_by = null
	if me.taunted_by and (me.taunted_by.is_dead() or me.taunted_by.guard <= 0.0): me.taunted_by = null
	if target == null or not is_instance_valid(target) or target.is_dead() or _retarget <= 0.0: _pick()
	if target == null: return
	var to := target.global_position - me.global_position; to.y = 0.0
	var dist := to.length()
	if not me.alert:
		if dist < me.sicht and _sieht():
			for o: Actor in get_tree().get_nodes_in_group("team1"):
				if o.sicht > 0.0 and o.global_position.distance_to(me.global_position) < 7.0: o.alert = true   # sicht 0 = wartet auf ein Gespraech
		else: return
	var reach: float = me.d.range + float(target.d.get("radius", 0.36))
	if _verloren(delta, dist, reach): return
	if me.state != Actor.S.FREE: return
	if me.d.slots.has("skill1") and me.ready_for("skill1") and dist > 4.0 and dist < 8.0:
		me.use("skill1", target); return
	var fern: bool = me.d.range > 5.0
	if fern and dist < 4.2 and me.d.speed > 2.5:   # Schuetzen weichen zurueck, aber nicht schneller als die Gruppe
		me.aim = to.normalized(); me.wish = -to.normalized() * 0.7
		if _wait > 0.0: return
	if dist <= reach and (not fern or _sicht):
		me.aim = to.normalized()
		if _wait <= 0.0 and me.ready_for("attack") and _slots_free():
			me.use("attack", target); _wait = randf_range(0.3, 1.0)
		elif me.d.speed > 4.0: me.wish = to.normalized().cross(Vector3.UP) * _side * 0.35
	else: me.go_to(target.global_position, reach * 0.8, 1.0)

## Stuetzer: Wer in der Naehe kaempft, ist zaeher und schlaegt haerter. Endet kurz nach ihrem Tod oder solange ihre Haltung gebrochen ist.
var _stuetze := 0.0
func _stuetzt(delta: float) -> void:
	_stuetze -= delta; if _stuetze > 0.0 or not me.d.get("eigen", {}).has("stuetzer"): return
	_stuetze = 0.35
	for o: Actor in me.friends(): if o != me and o.alert and not o.d.get("eigen", {}).has("stuetzer") and o.flach(me.global_position) < Rules.STUETZE_WEIT: o.staerke("stuetze", Rules.STUETZE, 0.8)

## Freie Sicht zum Ziel? Mauern und Bretter dazwischen zaehlen, Figuren nicht. Hoechstens fuenfmal je Sekunde geprueft.
var _sicht := true
var _sicht_ab := 0.0
func _sieht() -> bool:
	if State.zeit < _sicht_ab and State.zeit > _sicht_ab - 1.0: return _sicht
	_sicht_ab = State.zeit + randf_range(0.15, 0.25); var q := PhysicsRayQueryParameters3D.create(me.global_position + Vector3.UP * 1.1, target.global_position + Vector3.UP * 1.1, 1)
	_sicht = me.get_world_3d().direct_space_state.intersect_ray(q).is_empty(); return _sicht

## Wer neun Sekunden lang nicht herankommt und auf der Stelle steht, gibt auf. Sonst endete ein Kampf durch eine Mauer nie.
var _ohne := 0.0
var _ort := Vector3.INF
func _verloren(delta: float, dist: float, reach: float) -> bool:
	if me.d.get("boss", false): return false
	if me.flach(_ort) > 1.5 or (dist <= reach and (me.d.range <= 5.0 or _sieht())): _ort = me.global_position; _ohne = 0.0
	_ohne += delta; if _ohne < 9.0: return false
	_ohne = 0.0; me.alert = false; me.sicht = minf(me.sicht, 4.0); return true

## Hoechstens drei Gegner schlagen gleichzeitig zu, sonst wird der Kampf unlesbar. Gegen grosse Gruppen vier.
func _slots_free() -> bool:
	var n := 0
	for o: Actor in get_tree().get_nodes_in_group("team1"):
		if o != me and o.state == Actor.S.ACT: n += 1
	return n < (3 if me.foes().size() < 4 else 4)

func _pick() -> void:
	_retarget = randf_range(1.2, 2.2)
	if me.taunted_by: target = me.taunted_by; return
	target = null
	var best := INF
	for p: Actor in me.foes():
		var s := p.global_position.distance_to(me.global_position) + (0.0 if p.unit != "hedda" else -1.0)
		if s < best: best = s; target = p
