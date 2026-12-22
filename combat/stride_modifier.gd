class_name StrideModifier
extends SkeletonModifier3D
## Dreht die Huefte in Laufrichtung, haelt den Oberkoerper im Ziel und neigt die Figur in Kurven.
var twist := 0.0
var lean := 0.0
var pitch := 0.0
var _t := 0.0
var _l := 0.0
var _p := 0.0

func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton()
	if s == null: return
	_t = lerp_angle(_t, twist, 1.0 - exp(-14.0 * delta))
	_l = lerpf(_l, lean, 1.0 - exp(-8.0 * delta))
	_p = lerpf(_p, pitch, 1.0 - exp(-10.0 * delta))
	if absf(_t) + absf(_l) + absf(_p) < 0.004: return
	var hip := s.find_bone("pelvis"); var sp := s.find_bone("spine_01")
	var spine_keep := s.get_bone_global_pose(sp)
	var g := s.get_bone_global_pose(hip)
	g.basis = Basis(Vector3.FORWARD, -_l) * Basis(Vector3.RIGHT, _p * 0.5) * Basis(Vector3.UP, _t) * g.basis
	s.set_bone_global_pose(hip, g)
	var now := s.get_bone_global_pose(sp)
	now.basis = Basis(Vector3.FORWARD, -_l * 0.6) * Basis(Vector3.RIGHT, _p) * spine_keep.basis
	s.set_bone_global_pose(sp, now)
