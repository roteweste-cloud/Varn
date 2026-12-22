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

func _ready() -> void:
	var h := CharacterBuilder.harpoon(); h.scale = Vector3.ONE * 0.8
	h.rotation.x = PI * 0.5
	var piv := Node3D.new(); piv.add_child(h); add_child(piv)
	piv.rotation.y = atan2(dir.x, dir.z)
	var t := Trail3D.new(); t.lifetime = 0.18; t.width = 0.05; t.material_mode = 1; t.mesh_alignment = 1
	t.color = Color(0.5, 0.95, 0.85, 0.7) if a.get("pierce", false) else Color(0.9, 0.9, 0.8, 0.35)
	add_child(t)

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
				if e.take_hit(by, a, step) and not a.get("pierce", false): queue_free(); return
	if wall: Fx.burst(get_parent(), wall.position, Color(0.8, 0.75, 0.6), 6); queue_free()
	elif _left <= 0.0: queue_free()
