class_name Klangring
extends Node3D
## Ring aus Klang, der von der Stimmgeberin nach aussen laeuft. Trifft jeden einmal, wer hindurchrollt, bleibt heil.
var by: Actor
var r := 1.0
var weit := 15.0
var tempo := 6.4
var luecke := -10.0               # Winkel einer Luecke im Ring, unter -9 = geschlossen
const LUECKE := 0.62
var farbe := Color(0.42, 0.95, 0.88)
var _hat := {}
var _will := {}
var _band: MeshInstance3D
var _m: StandardMaterial3D
const ST := {"dmg": 1.05, "poise": 26.0, "push": 4.0, "heavy": true}
const AB := {"tags": ["ruf"], "name": "Klangring"}

static func neu(who: Actor, w := 15.0, v := 6.4, l := -10.0, f := Color(0.42, 0.95, 0.88)) -> Klangring:
	var k := Klangring.new(); k.by = who; k.weit = w; k.tempo = v; k.luecke = l; k.farbe = f; k.position = who.global_position; return k

func _ready() -> void:
	_m = Fx._glow(farbe, 1.5); _m.albedo_color.a = 0.55; _band = MeshInstance3D.new(); _band.material_override = _m; _band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_band)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 72
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n
		if luecke > -9.0 and absf(wrapf((a + b) * 0.5 - luecke, -PI, PI)) < LUECKE * 0.5: continue
		var p := Vector3(sin(a), 0.05, cos(a)); var q := Vector3(sin(b), 0.05, cos(b)); var h := Vector3.UP * 0.42
		for v: Vector3 in [p, q, p + h, q, q + h, p + h]: st.add_vertex(v)
	_band.mesh = st.commit(); _band.scale = Vector3(r, 1, r); Sfx.play("ton", global_position)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(by) or by.is_dead(): queue_free(); return
	r += tempo * delta; _band.scale = Vector3(r, 1.0, r); _m.albedo_color.a = 0.55 * clampf((weit - r) / 3.0, 0.0, 1.0)
	for f: Actor in by.foes():
		if _hat.has(f): continue
		var q := f.global_position - global_position; q.y = 0.0; var d := q.length()
		if luecke > -9.0 and absf(wrapf(atan2(q.x, q.z) - luecke, -PI, PI)) < LUECKE * 0.42: continue
		# Gefaehrten rollen meistens rechtzeitig hindurch
		if f.brain is CompanionBrain and d - r < 1.0 and d > r and not _will.has(f):
			_will[f] = randf() < 0.72; if _will[f]: f.dodge(-q.normalized())
		if absf(d - r) < 0.35: _hat[f] = true; f.take_hit(by, AB, ST)
	if r >= weit: queue_free()
