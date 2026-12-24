class_name Projectile
extends Node3D
var by: Actor
var a: Dictionary
var step: Dictionary
var dir := Vector3.FORWARD
var _left := 12.0
var _seen := []
var _piv: Node3D
var _spruenge := 0
var _zurueck := false

func setup(who: Actor, ab: Dictionary, st: Dictionary, direction: Vector3) -> void:
	by = who; a = ab; step = st; dir = direction; _left = ab.reach; _spruenge = ab.get("abprall", 0)
	position = who.global_position + Vector3.UP * 1.25 + direction * 0.6

const WESEN := {"glut": "feuer", "licht": "licht", "wasser": "wasser", "eis": "frost", "tinte": "schatten", "klang": "klang"}
const ORB := {"glut": Color(1.0, 0.5, 0.18), "licht": Color(1.0, 0.88, 0.55), "wasser": Color(0.35, 0.72, 1.0), "eis": Color(0.7, 0.85, 1.0), "tinte": Color(0.45, 0.32, 1.0), "klang": Color(0.42, 0.95, 0.88)}
func _ready() -> void:
	var look: String = a.get("look", "harpune"); var piv := Node3D.new(); add_child(piv); _piv = piv; piv.rotation.y = atan2(dir.x, dir.z)
	var t := Trail3D.new(); t.material_mode = 1; t.mesh_alignment = 1
	if ORB.has(look):
		var r := 0.22 if a.has("platzt") else (0.09 if look == "eis" else 0.13)
		piv.add_child(Fx.geschoss(WESEN[look], r)); t.lifetime = 0.16; t.width = r * 0.7; t.color = Color(ORB[look], 0.45)
	else:
		var h := CharacterBuilder.harpoon() if look == "harpune" else CharacterBuilder.knife()
		h.scale = Vector3.ONE * 0.8; h.rotation.x = PI * 0.5; piv.add_child(h)
		t.lifetime = 0.18; t.width = 0.04; t.color = Color(0.72, 0.86, 0.84, 0.45) if a.get("pierce", false) else Color(0.92, 0.90, 0.84, 0.25)
	add_child(t)

## Aufprall: Zugaben des Ausbaus und die Explosion
func _treffer(at: Vector3) -> void:
	var boden := Vector3(at.x, by.global_position.y, at.z); if a.has("zieht"): Effects.ziehe(by, boden, a.zieht)
	by._gaben(a); by._nachhall(a, step, boden)
	if a.has("platzt"):
		Fx.ring(get_parent(), Vector3(at.x, by.global_position.y, at.z), a.platzt, step.get("color", ORB.glut), Fx.wesen(a)); Sfx.play("wucht", at)
		for e: Actor in by.foes(): if e.flach(at) <= float(a.platzt) + e.radius(): e.take_hit(by, a, step)

func _physics_process(delta: float) -> void:
	var mv := dir * float(step.vel) * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + mv, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	global_position += mv; _left -= mv.length()
	if _zurueck and is_instance_valid(by): var heim := by.global_position - global_position; heim.y = 0.0; _lenke(heim); if heim.length() < 0.9: queue_free(); return
	if is_instance_valid(by):
		for e: Actor in by.foes():
			if e in _seen: continue
			var to := e.global_position - global_position; to.y = 0.0
			if to.length() < 0.55 + float(e.d.get("radius", 0.36)):
				_seen.append(e)
				if a.has("platzt"): _treffer(global_position); queue_free(); return
				if e.take_hit(by, a, step):
					if ORB.has(a.get("look", "")): var w: String = WESEN[a.look]; Fx.wolke(get_parent(), global_position, w, Fx.PALETTE[w][2], {"n": 7, "gr": 0.5, "v": 1.8, "leben": 0.4, "breit": 180.0}); Fx.licht(get_parent(), global_position, w, 1.6, 4.0, 0.3)
					_treffer(e.global_position)
					if _spruenge > 0 and _springe(e): return
					if not a.get("pierce", false): queue_free(); return
	if (wall or _left <= 0.0) and a.has("kehrt") and not _zurueck and is_instance_valid(by): _zurueck = true; _seen.clear(); _left = float(a.reach) * 1.5 + 4.0; global_position -= mv; return
	if wall and a.has("platzt") and is_instance_valid(by): _treffer(global_position)
	if wall: Fx.burst(get_parent(), wall.position, Color(0.8, 0.75, 0.6), 6); queue_free()
	elif _left <= 0.0: queue_free()

func _lenke(v: Vector3) -> void: if v.length() > 0.05: dir = v.normalized(); _piv.rotation.y = atan2(dir.x, dir.z)
## Weiter zum naechsten Gegner, der noch nicht getroffen ist
func _springe(von: Actor) -> bool:
	var b: Actor = null; var bd := 7.0
	for e: Actor in by.foes(): if not e in _seen and e.flach(von.global_position) < bd: bd = e.flach(von.global_position); b = e
	if b == null: return false
	_spruenge -= 1; step = step.duplicate(); step.dmg *= 0.75; _left = 8.0; var v := b.global_position - global_position; v.y = 0.0; _lenke(v); return true
