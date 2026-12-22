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

func setup(who: Actor, ab: Dictionary, st: Dictionary, erst: Actor) -> void:
	by = who; a = ab; step = st.duplicate(); _rest = int(ab.spruenge) + 1; _von = who.global_position + Vector3.UP * 1.3; _next = erst

func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0: return
	if _rest <= 0 or not is_instance_valid(by) or _next == null or not is_instance_valid(_next): queue_free(); return
	_t = 0.07; _rest -= 1
	var at := _next.global_position + Vector3.UP * 1.1
	Fx.bolt(get_parent(), _von, at, step.color); _seen.append(_next)
	_next.take_hit(by, a, step); step.dmg *= 0.93; _von = at
	var best: Actor = null; var bd := 7.0
	for e: Actor in by.foes():
		if e == _next or (e in _seen and not a.get("wieder", false)): continue
		var dd := e.global_position.distance_to(_next.global_position) + (_seen.count(e) * 1.5)
		if dd < bd: bd = dd; best = e
	if best == null and a.get("wieder", false) and not _next.is_dead(): best = _next
	_next = best
