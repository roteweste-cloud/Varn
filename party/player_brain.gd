class_name PlayerBrain
extends Node
## Direkte Steuerung der gewaehlten Figur.
var me: Actor
var party: Party

func setup(a: Actor, p: Party) -> PlayerBrain: me = a; party = p; return self

func think(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var yaw := Basis(Vector3.UP, cam.global_rotation.y)
	var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.18)
	if mv.length() > 0.1 or Input.is_action_pressed("attack"): me.queue.clear()
	elif CompanionBrain.run_queue(me): return
	me.wish = yaw * Vector3(mv.x, 0, mv.y)
	me.aim = Vector3.ZERO
	var ax := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	var point := Vector3.INF
	if ax.length() > 0.3: me.aim = (yaw * Vector3(ax.x, 0, ax.y)).normalized()
	elif not Game.using_pad: point = party.mouse_point()
	if Input.is_action_just_pressed("dodge"): me.dodge(me.wish.normalized()); return
	for s: String in ["ult", "skill1", "skill2", "skill3", "core", "attack"]:
		if Input.is_action_just_pressed(s) or (s == "attack" and Input.is_action_pressed(s)):
			var t := assist(s, point)
			var ab := me.ability(s)
			if ab.is_empty(): Game.leer.emit(s); continue
			if s != "attack" and not me.ready_for(s) and me.cd_left(s) > 0.4: Sfx.ui("nein")
			if ab.kind == "zone": me.use(s, t, t.global_position if t else (point if point != Vector3.INF else me.global_position + me.forward() * 5.0))
			else:
				if t == null and point != Vector3.INF:
					var q := point - me.global_position; q.y = 0.0; me.aim = q.normalized()
				me.use(s, t)
			return

## Zielhilfe: waehlt den Gegner, der am besten zu Richtung und Entfernung passt.
func assist(slot: String, point: Vector3) -> Actor:
	var ab := me.ability(slot)
	if ab.is_empty() or ab.kind in ["taunt", "burst", "buff", "heil"]: return null
	var reach := maxf(ab.reach, ab.get("far", 0.0)) + 1.6
	var dir := me.aim if me.aim.length() > 0.1 else (me.wish.normalized() if me.wish.length() > 0.2 else me.forward())
	var best: Actor = null; var score := INF
	for e: Actor in me.foes():
		var to := e.global_position - me.global_position; to.y = 0.0
		if to.length() > reach: continue
		var s := to.length() * 0.5 + rad_to_deg(dir.angle_to(to.normalized())) * 0.06
		if point != Vector3.INF: s = e.global_position.distance_to(point); if s > 2.2 and to.length() > 3.0: continue
		if e == party.focus: s -= 2.5
		if s < score and (score == INF or s < score): score = s; best = e
	return best if score < 9.0 else null
