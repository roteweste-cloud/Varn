class_name Npc
extends Node3D
## Figur ohne Kampfwerte: steht, atmet, dreht sich im Gespraech zur Gruppe.
var clip := "Idle"
var _ap: AnimationPlayer
var ziel: Node3D
static func neu(look: String, at: Vector3, yaw: float, ruhe := "Idle") -> Npc:
	var n := Npc.new(); n.position = at; n.rotation.y = deg_to_rad(yaw); n.clip = ruhe
	var m := CharacterBuilder.build(look); n.add_child(m); n._ap = m.get_node("Anim"); return n
func _ready() -> void:
	_ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR; _ap.play(clip)
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.35; s.height = 1.7; c.shape = s; c.position.y = 0.85; b.add_child(c); add_child(b)
func rede(an: bool, zu: Node3D = null) -> void: ziel = zu if an else null; _ap.play("Idle_Talking" if an else clip, 0.3)
## Reglos: gleiche Haltung, kein Atem
func still() -> void: _ap.pause(); set_process(false)
func _process(delta: float) -> void:
	if ziel: var q := ziel.global_position - global_position; rotation.y = lerp_angle(rotation.y, atan2(q.x, q.z), 1.0 - exp(-6.0 * delta))
