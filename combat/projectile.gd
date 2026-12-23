class_name Projectile
extends Node3D
var by: Actor
var a: Dictionary
var step: Dictionary
var dir := Vector3.FORWARD
var _left := 12.0
var _seen := []

func setup(who: Actor, ab: Dictionary, st: Dictionary, direction: Vector3) -> void:
	by = who; a = ab; step = st; dir = direction; _left = ab.reach
	position = who.global_position + Vector3.UP * 1.25 + direction * 0.6

const ORB := {"glut": Color(1.0, 0.5, 0.18), "licht": Color(1.0, 0.88, 0.55), "wasser": Color(0.35, 0.72, 1.0), "eis": Color(0.7, 0.85, 1.0), "tinte": Color(0.45, 0.32, 1.0), "klang": Color(0.42, 0.95, 0.88)}
func _ready() -> void:
	var look: String = a.get("look", "harpune"); var piv := Node3D.new(); add_child(piv); piv.rotation.y = atan2(dir.x, dir.z)
	var t := Trail3D.new(); t.material_mode = 1; t.mesh_alignment = 1
	if ORB.has(look):
		var r := 0.22 if a.has("platzt") else (0.09 if look == "eis" else 0.13)
		piv.add_child(Fx.orb(ORB[look], r)); t.lifetime = 0.22; t.width = r * 1.3; t.color = Color(ORB[look], 0.7)
	else:
		var h := CharacterBuilder.harpoon() if look == "harpune" else CharacterBuilder.knife()
		h.scale = Vector3.ONE * 0.8; h.rotation.x = PI * 0.5; piv.add_child(h)
		t.lifetime = 0.18; t.width = 0.05; t.color = Color(0.5, 0.95, 0.85, 0.7) if a.get("pierce", false) else Color(0.9, 0.9, 0.8, 0.35)
	add_child(t)

func _treffer(at: Vector3) -> void:
	if a.has("platzt"):
		Fx.ring(get_parent(), Vector3(at.x, by.global_position.y, at.z), a.platzt, step.get("color", ORB.glut)); Sfx.play("wucht", at)
		for e: Actor in by.foes(): if e.flach(at) <= float(a.platzt) + e.radius(): e.take_hit(by, a, step)

func _physics_process(delta: float) -> void:
	var mv := dir * float(step.vel) * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + mv, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	global_position += mv; _left -= mv.length()
	if is_instance_valid(by):
		for e: Actor in by.foes():
			if e in _seen: continue
			var to := e.global_position - global_position; to.y = 0.0
			if to.length() < 0.55 + float(e.d.get("radius", 0.36)):
				_seen.append(e)
				if a.has("platzt"): _treffer(global_position); queue_free(); return
				if e.take_hit(by, a, step) and not a.get("pierce", false): queue_free(); return
	if wall and a.has("platzt") and is_instance_valid(by): _treffer(global_position)
	if wall: Fx.burst(get_parent(), wall.position, Color(0.8, 0.75, 0.6), 6); queue_free()
	elif _left <= 0.0: queue_free()
