class_name Zone
extends Node3D
## Flaechenwirkung am Boden: Schaden je Takt, Zustand, Sog, Heilung. Kurze Zonen wirken genau einmal.
var by: Actor
var a: Dictionary
var step: Dictionary
var _life := 0.0
var _tick := 0.0
var ziel: Actor                    # woran die Zone haengt, wenn sie wandert
var _bild: Node3D
var _erst := true

func setup(who: Actor, ab: Dictionary, st: Dictionary, at: Vector3) -> void:
	by = who; a = ab; step = st; position = Vector3(at.x, who.global_position.y, at.z)
	_life = a.get("t", 0.4); _tick = a.get("erst", 0.0)

func _ready() -> void:
	var nur_kurz: bool = _life < 0.5
	_bild = Fx.zone(get_parent(), position, a.radius, step.color, (3.0 if a.has("status") and a.status[0] == "netz" else 0.8) if nur_kurz else _life, a.has("erst"), Fx.wesen(a))
	Sfx.play("netz" if nur_kurz and "falle" in a.tags else ("sog" if a.has("sog") or _life > 2.0 else "wucht"), position)

func _inside() -> Array:
	return by.foes().filter(func(e: Actor) -> bool: return e.flach(position) < float(a.radius) + 0.3)

func _physics_process(delta: float) -> void:
	_life -= delta; _tick -= delta
	if not is_instance_valid(by): queue_free(); return
	if a.has("folgt"):
		var w: Variant = by if a.folgt == "ich" else ziel
		if is_instance_valid(w) and not w.is_dead(): position = position.move_toward(Vector3(w.global_position.x, by.global_position.y, w.global_position.z), delta * 9.0); if is_instance_valid(_bild): _bild.global_position = position + Vector3.UP * 0.07
	if a.has("sog"):
		for e: Actor in _inside():
			var to := position - e.global_position; to.y = 0.0
			if not e.d.get("boss", false) and to.length() > 0.5: e._push += to.normalized() * delta * float(a.sog)
	if _tick <= 0.0:
		_tick = a.get("takt", 0.5)
		if a.has("erst") or (step.dmg > 1.0 and float(a.get("t", 0.4)) < 1.2): Fx.ring(get_parent(), position, float(a.radius), step.color, Fx.wesen(a))
		var n := 0
		for e: Actor in _inside():
			if a.has("halt"): e.setze("netz", a.halt, by)
			if e.take_hit(by, a, step): n += 1
		if n > 0 and _erst: _erst = false; by._gaben(a, n)
		if a.has("heil"):
			for f: Actor in by.friends(): if f.flach(position) < float(a.radius) + 0.3: f.heile(float(by.d.base) * float(a.heil), by)
	if _life <= 0.0: by._nachhall(a, step, position); queue_free()
