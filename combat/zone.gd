class_name Zone
extends Node3D
## Flaechenwirkung am Boden: Fangnetz haelt fest, Sogfalle zieht zusammen.
var by: Actor
var a: Dictionary
var step: Dictionary
var _life := 0.0
var _tick := 0.0

func setup(who: Actor, ab: Dictionary, st: Dictionary, at: Vector3) -> void:
	by = who; a = ab; step = st; position = Vector3(at.x, who.global_position.y, at.z)
	_life = 0.4 if ab.effect == "netz" else 3.2

func _ready() -> void:
	Fx.zone(get_parent(), position, a.radius, step.color, 3.0 if a.effect == "netz" else _life, false)
	Sfx.play("netz" if a.effect == "netz" else "sog", position)
	if a.effect == "netz": for e in _inside(): e.netted = 3.0; e.take_hit(by, a, step)

func _inside() -> Array:
	if not is_instance_valid(by): return []
	return by.foes().filter(func(e: Actor) -> bool: return Vector2(e.global_position.x - position.x, e.global_position.z - position.z).length() < float(a.radius) + 0.3)

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0: queue_free(); return
	if a.effect != "sog": return
	_tick -= delta
	for e: Actor in _inside():
		var to := position - e.global_position; to.y = 0.0
		if not e.d.get("boss", false) and to.length() > 0.5: e._push += to.normalized() * delta * 40.0
		if _tick <= 0.0: e.take_hit(by, a, step)
	if _tick <= 0.0: _tick = 0.5
