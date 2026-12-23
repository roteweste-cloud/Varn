class_name Beidhand
extends SkeletonModifier3D
## Fuehrt beide Haende an den Schaft einer schweren Waffe. Die Bewegungen des Pakets sind einhaendig:
## RUHE legt die Waffe schraeg vor den Koerper, HIEB folgt der Bewegung und zieht die Waffe so weit heran, dass die linke Hand hinkommt, FREI laesst links los.
enum {FREI, RUHE, HIEB}
var art := RUHE
var griff := Transform3D.IDENTITY     # Waffe im Raum der rechten Hand
var links := Transform3D.IDENTITY     # Griff der linken Hand
var ort := -0.2                       # Stelle am Schaft
var ruhe := true                      # Stangenwaffen stehen in Ruhe einhaendig
var _f := 0.0
var _r := 0.0
const LAGE := Vector3(-0.13, -0.13, 0.33)      # rechte Faust vor der Brust, vom Brustwirbel aus
const RICHTUNG := Vector3(-0.42, 0.86, 0.10)   # Klinge ueber der rechten Schulter
func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton(); if s == null: return
	delta = maxf(delta, 0.008); _r = move_toward(_r, 1.0 if art == RUHE and ruhe else 0.0, delta * 6.0); _f = move_toward(_f, 0.0 if art == FREI or (art == RUHE and not ruhe) else 1.0, delta * 7.0); if _f <= 0.001: return
	var hr := s.get_bone_global_pose(s.find_bone("hand_r")); var w := hr * griff; var sl := s.get_bone_global_pose(s.find_bone("upperarm_l")).origin; var sr := s.get_bone_global_pose(s.find_bone("upperarm_r")).origin
	if _r > 0.0:
		var b := s.find_bone("spine_03"); var br := s.get_bone_global_pose(b) * s.get_bone_global_rest(b).affine_inverse(); var o := br * (s.get_bone_global_rest(b).origin + LAGE)
		w = w.interpolate_with(_an(o, (br.basis * RICHTUNG).normalized(), o - sr), smoothstep(0.0, 1.0, _r))
	# Zu weit fuer die linke Hand: Waffe heranziehen
	var reich := _laenge(s, "l") * 0.97; var p := w * Vector3(0, ort, 0); var fehlt := p - sl; var zug := Vector3.ZERO; if fehlt.length() > reich: zug = -fehlt.normalized() * (fehlt.length() - reich)
	w.origin += zug * _f; p += zug * _f
	_arm(s, "r", w * griff.affine_inverse(), 1.0 if _r > 0.0 or zug != Vector3.ZERO else 0.0); _arm(s, "l", _an(p, w.basis.y.normalized(), p - sl) * links.affine_inverse(), _f)
## Lage eines Griffs: y entlang des Schafts, x (Finger) in Richtung des Unterarms
static func _an(o: Vector3, y: Vector3, hin: Vector3) -> Transform3D:
	var x := hin - y * hin.dot(y); x = x.normalized() if x.length() > 0.01 else y.cross(Vector3.RIGHT).normalized(); return Transform3D(Basis(x, y, x.cross(y)), o)
static func _laenge(s: Skeleton3D, e: String) -> float:
	var o := PackedVector3Array(); for n: String in ["upperarm_", "lowerarm_", "hand_"]: o.append(s.get_bone_global_pose(s.find_bone(n + e)).origin)
	return o[0].distance_to(o[1]) + o[1].distance_to(o[2])
## Zweigelenkarm: Oberarm und Unterarm drehen, bis die Hand am Ziel liegt
static func _arm(s: Skeleton3D, e: String, ziel: Transform3D, f: float) -> void:
	if f <= 0.001: return
	var ob := s.find_bone("upperarm_" + e); var un := s.find_bone("lowerarm_" + e); var ha := s.find_bone("hand_" + e); var a := s.get_bone_global_pose(ob); var b := s.get_bone_global_pose(un); var c := s.get_bone_global_pose(ha)
	var l1 := a.origin.distance_to(b.origin); var l2 := b.origin.distance_to(c.origin); var v := c.origin.lerp(ziel.origin, f) - a.origin; var d := clampf(v.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995); v = v.normalized()
	# Ellbogen nach unten und aussen, mit einem Rest der gespielten Haltung
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var pol := (b.origin - a.origin).normalized() * 0.5 + Vector3(0.35 if e == "l" else -0.35, -0.8, -0.1); pol -= v * pol.dot(v); if pol.length() < 0.01: pol = Vector3.DOWN - v * Vector3.DOWN.dot(v)
	var knick := a.origin + v * x + pol.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0)); var ende := a.origin + v * d
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (knick - a.origin).normalized())) * a.basis; b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (ende - knick).normalized())) * b.basis; b.origin = knick
	c = Transform3D(Basis(c.basis.get_rotation_quaternion().slerp(ziel.basis.get_rotation_quaternion(), f)), ende); s.set_bone_global_pose(ob, a); s.set_bone_global_pose(un, b); s.set_bone_global_pose(ha, c)
