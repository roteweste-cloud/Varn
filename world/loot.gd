class_name Loot
extends Node3D
## Beute am Boden mit Lichtsaeule in der Farbe der Seltenheit. Drueberlaufen genuegt.
var it := {}
var gold := 0
var party: Party
var _t := 0.0
var _k: Node3D
static func neu(at: Vector3, p: Party, was: Dictionary, g := 0) -> Loot:
	var l := Loot.new(); l.position = at; l.party = p; l.it = was; l.gold = g; return l
func _ready() -> void:
	add_to_group("beute")
	var f: Color = Items.RAR_FARBE[int(it.rar)] if not it.is_empty() else Color(1.0, 0.78, 0.35)
	_k = (load("res://art/models/props/%s.gltf" % ("Pouch_Large" if not it.is_empty() else "Coin_Pile")) as PackedScene).instantiate(); Materials.apply(_k, {"wetness": 0.5, "rim": 0.6, "character": true}); add_child(_k)
	if not it.is_empty():
		var h := 1.2 + 0.7 * int(it.rar); var mi := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.02; c.bottom_radius = 0.07; c.height = h; c.radial_segments = 8; c.rings = 0; mi.mesh = c; mi.position.y = h * 0.5
		var m := Fx._glow(f, 1.3); m.albedo_color.a = 0.5; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
func _physics_process(delta: float) -> void:
	_t += delta; _k.position.y = maxf(0.0, 0.7 * (1.0 - pow(_t * 2.6 - 1.0, 2.0))) if _t < 0.77 else 0.0
	if _t < 0.6: return
	for m in party.members:
		if m.is_dead() or m.flach(global_position) > (1.1 if m == party.leader() else 0.6): continue
		if gold > 0: State.gold += gold; Game.damage_shown.emit(global_position + Vector3.UP, gold, "gold")
		else: State.gib_item(it)
		Sfx.ui("befehl"); queue_free(); return
