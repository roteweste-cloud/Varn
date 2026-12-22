class_name Zone
extends Node3D
## Flaechenwirkung am Boden: Schaden je Takt, Zustand, Sog, Heilung. Kurze Zonen wirken genau einmal.
var by: Actor
var a: Dictionary
var step: Dictionary
var _life := 0.0
var _tick := 0.0

func setup(who: Actor, ab: Dictionary, st: Dictionary, at: Vector3) -> void:
	by = who; a = ab; step = st; position = Vector3(at.x, who.global_position.y, at.z)
	_life = a.get("t", 0.4); _tick = a.get("erst", 0.0)

func _ready() -> void:
	var nur_kurz: bool = _life < 0.5
	Fx.zone(get_parent(), position, a.radius, step.color, (3.0 if a.has("status") and a.status[0] == "netz" else 0.8) if nur_kurz else _life, a.has("erst"))
	Sfx.play("netz" if nur_kurz and "falle" in a.tags else ("sog" if a.has("sog") or _life > 2.0 else "wucht"), position)

func _inside() -> Array:
	return by.foes().filter(func(e: Actor) -> bool: return e.flach(position) < float(a.radius) + 0.3)

func _physics_process(delta: float) -> void:
	_life -= delta; _tick -= delta
	if not is_instance_valid(by): queue_free(); return
	if a.has("sog"):
		for e: Actor in _inside():
			var to := position - e.global_position; to.y = 0.0
			if not e.d.get("boss", false) and to.length() > 0.5: e._push += to.normalized() * delta * float(a.sog)
	if _tick <= 0.0:
		_tick = a.get("takt", 0.5)
		if a.has("erst") or step.dmg > 1.0: Fx.ring(get_parent(), position, float(a.radius) * (1.0 if a.has("erst") else randf_range(0.4, 0.9)), step.color)
		for e: Actor in _inside():
			if a.has("halt"): e.setze("netz", a.halt, by)
			e.take_hit(by, a, step)
		if a.has("heil"):
			for f: Actor in by.friends(): if f.flach(position) < float(a.radius) + 0.3: f.heile(float(by.d.base) * float(a.heil), by)
	if _life <= 0.0: queue_free()
