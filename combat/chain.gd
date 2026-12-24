class_name ChainBolt
extends Node3D
## Springt mit kleinem Abstand von Gegner zu Gegner.
var by: Actor
var a: Dictionary
var step: Dictionary
var _von := Vector3.ZERO
var _rest := 0
var _t := 0.0
var _seen := []
var _next: Actor
var _heim: Array = []               # Rueckweg der Kette
var _zurueck := false
var _erst := true

func setup(who: Actor, ab: Dictionary, st: Dictionary, erst: Actor) -> void:
	by = who; a = ab; step = st.duplicate(); _rest = int(ab.spruenge) + 1; _von = who.global_position + Vector3.UP * 1.3; _next = erst

func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0: return
	if _rest <= 0 or not is_instance_valid(by) or _next == null or not is_instance_valid(_next): _ende(); queue_free(); return
	_t = 0.07; _rest -= 1
	var at := _next.global_position + Vector3.UP * 1.1
	Fx.bolt(get_parent(), _von, at, step.color, "blitz" if Fx.wesen(a) == "blitz" else ("stahl" if "wurf" in a.get("tags", []) else Fx.wesen(a))); _seen.append(_next)
	if _next.take_hit(by, a, step) and _erst: _erst = false; by._gaben(a)
	step.dmg *= 0.93; _von = at
	if _zurueck: _next = _daheim(); return
	var best: Actor = null; var bd := 7.0
	for e: Actor in by.foes():
		if e == _next or (e in _seen and not a.get("wieder", false)): continue
		var dd := e.global_position.distance_to(_next.global_position) + (_seen.count(e) * 1.5)
		if dd < bd: bd = dd; best = e
	if best == null and a.get("wieder", false) and not _next.is_dead(): best = _next
	_next = best
	if a.has("kehrt") and (_next == null or _rest <= 0): _zurueck = true; _heim = _seen.slice(0, -1); _heim.reverse(); _next = _daheim()
## Naechster Lebender auf dem Rueckweg
func _daheim() -> Actor:
	while not _heim.is_empty(): var e: Variant = _heim.pop_front(); if is_instance_valid(e) and not e.is_dead(): _rest = 1; return e
	return null
func _ende() -> void:
	if is_instance_valid(by) and not _erst: by._nachhall(a, step, Vector3(_von.x, by.global_position.y, _von.z))
