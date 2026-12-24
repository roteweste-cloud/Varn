class_name Actor
extends CharacterBody3D
## Eine Figur im Kampf. Gruppe und Gegner nutzen dieselbe Klasse, nur die Steuerung (Hirn) unterscheidet sich.
signal died(a: Actor)
enum S { FREE, ACT, DODGE, STAGGER, DEAD }
const ACCEL := 42.0
const GEZEIT := 8.0               # Sekunden je Flut und Ebbe

var unit := ""
var d: Dictionary
var team := 0
var hp := 1.0
var max_hp := 1.0
var power := 50.0
var poise := 1.0
var state := S.FREE
var cds := {}
var queue := CommandQueue.new()
var wish := Vector3.ZERO          # gewuenschte Bewegung, Laenge 0..1
var aim := Vector3.ZERO           # Blickziel als Richtung, leer = Laufrichtung
var facing := 0.0
var brain: Node
var model: Node3D
var guard := 0.0                  # Rest von Heddas Schadensschutz
var netted := 0.0
var taunted_by: Actor
var dodges := 2.0
var invuln := 0.0
var alert := false
var sicht := 8.0                 # ab dieser Naehe bemerkt ein Gegner die Gruppe
var spawn_rise := false
var hero: Hero                    # nur Gruppe
var zust := {}                    # Zustaende: name -> {t, by, n, dps}
var buffs := {}                   # name -> {t, mods}
var absorb := 0.0                 # Schild, der Schaden schluckt
var icd := {}                     # innere Abklingzeiten der Ausloeser
var aura := {}                    # Boni aus der Gruppe
var staerke_f := 1.0              # Gegnerstaerke
var boden := 0.0                  # Lebensanteil, unter den ein Treffer nicht fuehrt (Phasen, Aufgeben)
var _abil := {}
var _flink := false               # der naechste Treffer ist kritisch
var _liegt := false               # umgeworfen, aber die Haltung ist nicht gebrochen
var _gerettet := false            # hat in diesem Kampf schon einen toedlichen Treffer ueberlebt
var _nachhall_n := 0
var _folge := 0
var _folge_t := 0.0
var _tide := 0.0
var _dot := 0.5
var _netz_ruhe := 0.0
var _spaeter: Array = []          # [Sekunden, Aufruf]: Echo und Druckwelle aus dem Ausbau
var _rate := 1.0

var _tree: AnimationTree
var _bt: AnimationNodeBlendTree
var _slot := 0
var _act: Dictionary
var _step: Dictionary
var _t := 0.0
var _hit_i := 0
var _chain := 0
var _chain_until := 0.0
var _buffer := ""
var _buffer_t := 0.0
var _act_target: Node3D
var _act_point := Vector3.ZERO
var _lunge := Vector3.ZERO
var _push := Vector3.ZERO
var _speed_blend := 0.0
var _back := 1.0
var _flash := 0.0
var _meshes: Array[MeshInstance3D] = []
var _tracht := ""
var _zwei: Beidhand
var _stand: Gewand.Stand
var _waffe := ""
var _haltung_da := false
var _gezogen := true
var _geworfen: Node3D             # fliegt gerade, die Hand ist leer
var _eigen := false               # laeuft gerade eine eigene Bewegung aus Zuege
var _kampf := 0.0                 # 0 Frieden, 1 Kampf
var _ernst := false
var _nach_t := 0.0
var _lage_t := 0.0
var _stride: StrideModifier
var _nav: NavigationAgent3D
var _step_sound := 0.0

static func create(u: String) -> Actor:
	var a := Actor.new()
	a.unit = u; a.d = Abilities.UNITS[u]; a.name = u
	return a

static func aus_held(h: Hero) -> Actor:
	var a := create(h.unit); a.hero = h; a.d = h.blatt(); a._faehigkeiten(); return a

static func gegner(u: String, f: float) -> Actor:
	var a := create(u); a.setze_staerke(f); return a

## Staerke eines Gegners, auch nachtraeglich: Der Lebensanteil bleibt erhalten.
func setze_staerke(f: float) -> void:
	var teil := hp / max_hp; staerke_f = f; d = Abilities.UNITS[unit].duplicate()
	d.hp = roundf(d.hp * f * float(Kapitel.wert("boss").get(unit, 1.0)) * float(Kapitel.zaeh[int(d.has("meister"))])); d.base = d.base * (1.0 + (f - 1.0) * 0.55); d.poise = d.poise * (1.0 + (f - 1.0) * 0.4)
	if is_inside_tree(): max_hp = d.hp; hp = maxf(max_hp * teil, 1.0); poise = minf(poise, d.poise)

func _faehigkeiten() -> void:
	_abil = {}
	for s: String in d.slots: _abil[s] = hero.wirksam(d.slots[s])

## Nach Baum-, Ausruestungs- oder Stufenwechsel: Werte neu, Lebensanteil bleibt.
func auffrischen() -> void:
	if hero == null: return
	var part := hp / max_hp; var look: Variant = d.look
	d = hero.blatt(); max_hp = d.hp; hp = 0.0 if is_dead() else maxf(max_hp * part, 1.0); poise = minf(poise, d.poise)
	_faehigkeiten(); _act = {} if state == S.FREE else _act
	for k: String in cds.keys(): if not d.slots.has(k): cds.erase(k)
	assert(look == d.look)
	if is_inside_tree() and not is_dead(): _kleide()

func mod(k: String) -> float:
	var v: float = (hero.mod(k) if hero else 0.0) + bmod(k)
	return v
func bmod(k: String) -> float:
	var v: float = aura.get(k, 0.0)
	for b: String in buffs: v += float(buffs[b].mods.get(k, 0.0))
	return v
## Sonderregel aus Werten, Klasse, Baum oder Ausruestung
func regel(n: String) -> bool: return hero != null and hero.extra().regel.has(n)
func dauer() -> float: return maxf(1.0 + (hero.mod("dauer") if hero else 0.0) / 100.0, 0.2)
func radius() -> float: return d.get("radius", 0.36)
func flach(p: Vector3) -> float: return Vector2(global_position.x - p.x, global_position.z - p.z).length()
func friends() -> Array: return get_tree().get_nodes_in_group("team%d" % team).filter(func(e: Actor) -> bool: return not e.is_dead())
## Grundschaden eines Treffers: jede Hand hat ihre Spanne, Glueck wuerfelt zweimal und nimmt den besseren Wurf, Pech den schlechteren.
func wurf() -> float:
	if hero == null: return d.base
	var q: Array = d.wuerfe[randi() % d.wuerfe.size()]; var r := randf(); var g := mod("glueck")
	if g > 0.0: r = maxf(r, randf())
	elif g < 0.0: r = minf(r, randf())
	return lerpf(q[0], q[1], r)
func rollen_max() -> float: return maxf(2.0 + mod("rollen"), 1.0)

## Freie Sicht zu einer Figur: Mauern und Bretter zaehlen, Figuren nicht. Hoechstens fuenfmal je Sekunde geprueft.
var _sicht := true
var _sicht_ab := -9.0
func sieht(e: Actor) -> bool:
	if State.zeit < _sicht_ab and State.zeit > _sicht_ab - 1.0: return _sicht
	_sicht_ab = State.zeit + randf_range(0.15, 0.25); _sicht = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, e.global_position + Vector3.UP * 1.1, 1)).is_empty(); return _sicht

## Menschen, die unten geblieben sind. Salzlinge und Getier zaehlen nicht
const ERTRUNKEN := ["ertrunkener", "buettel", "schreiber", "chor", "echo", "glockenwaechter", "zoellner", "stimme"]
func hat(n: String) -> bool:
	match n:
		"netz": return netted > 0.0
		"gebrochen": return is_broken()
		"wund": return hp < max_hp * 0.35
		"voll": return hp > max_hp * 0.9
		"boss": return d.get("boss", false)
		"ertrunken": return str(d.look) in ERTRUNKEN
	return zust.has(n)

## fest = gehoert zur Klasse und wird von der Schwaeche "Zerstreut" nicht verkuerzt
func staerke(n: String, m: Dictionary, t: float, fest := false) -> void:
	if not fest and regel("zerstreut") and m.values().any(func(v: float) -> bool: return v > 0.0): t *= 2.0 / 3.0
	buffs[n] = {"t": t, "mods": m, "ganz": t}
func schild_auf(v: float) -> void: absorb = minf(maxf(absorb, 0.0) + v, max_hp * 1.2)
func lade(tag: String, sek: float) -> void:
	for s: String in cds: if s != "ult" and (tag == "" or tag in ability(s).get("tags", [])): cds[s] = maxf(cds[s] - sek, 0.0)

func heile(v: float, von: Actor) -> void:
	if is_dead(): return
	v *= maxf(1.0 + mod("heilung_selbst") / 100.0, 0.0)
	var echt := minf(v, max_hp - hp); hp += echt
	if echt >= 3.0: Game.damage_shown.emit(global_position + Vector3.UP * 1.9, roundi(echt), "heilung")
	if von and von.regel("geteiltes_licht") and v > echt: schild_auf(maxf(minf((v - echt) * 0.5, max_hp * 0.3 - absorb), 0.0))
	if von and echt >= 1.0: Effects.fire(von, "heilung", ["licht"], self)

const DOT := {"brand": [0.36, "feuer"], "gift": [0.20, "gift"], "blutung": [0.32, "blut"]}
func setze(n: String, t: float, by: Actor) -> void:
	if is_dead() or t <= 0.0: return
	if hero: t *= clampf(1.0 - mod("abwehr") / 100.0, 0.2, 2.0)
	if n in ["brand", "gift", "blutung", "kaelte"] and regel("duennhaeutig"): t *= 2.0
	if n == "netz":
		if _netz_ruhe > 0.0 and netted <= 0.0: return
		netted = maxf(netted, t * (0.6 if d.get("boss", false) else 1.0)); _netz_ruhe = netted + (5.0 if d.get("boss", false) else 1.5); return
	var z: Dictionary = zust.get(n, {"n": 0, "t": 0.0})
	z.n = mini(z.n + 1, 5) if n == "gift" else 1
	z.t = maxf(z.t, t); z["by"] = by
	if DOT.has(n):
		var f := 1.0 + (by.mod("zustand_schaden") + by.mod("s_" + str(DOT[n][1])) + by.mod("schaden")) / 100.0 if by.hero else 1.0
		z["dps"] = maxf(z.get("dps", 0.0), float(by.d.base) * float(DOT[n][0]) * maxf(f, 0.1))
	zust[n] = z

## Schaden ohne Treffer (Zustand, Dornen): keine Haltung, keine Treffer-Ausloeser.
func leide(v: float, by: Actor, art: String) -> void:
	if is_dead() or v < 0.5: return
	alert = true
	if absorb > 0.0: var ab := minf(absorb, v); absorb -= ab; v -= ab
	hp = maxf(hp - v, max_hp * boden); _rettung(); Game.damage_shown.emit(global_position + Vector3.UP * 1.7, roundi(v), art)
	if hp <= 0.0: _gestorben(by, Vector3.ZERO)

## Sonderregel: ein toedlicher Treffer laesst einen Rest Leben
func _rettung() -> void:
	if hp > 0.0 or hero == null: return
	if regel("totgesagt") and not _gerettet: _gerettet = true
	elif regel("zaehes_leben") and icd.get("rettung", 0.0) <= 0.0: icd["rettung"] = 90.0
	else: return
	hp = max_hp * 0.1; invuln = maxf(invuln, 1.0); Fx.ring(get_parent(), global_position, 2.0, Color(1.0, 0.85, 0.5)); Sfx.play("glocke", global_position)

## Ausloeser beim Tod laufen vor _die, weil sie die Zustaende noch brauchen. Ihre Druckwellen duerfen denselben Tod nicht noch einmal melden.
var _stirbt := false
func _gestorben(by: Actor, dir: Vector3) -> void:
	if _stirbt: return
	_stirbt = true
	if by and is_instance_valid(by) and by.hero: Effects.fire(by, "toetung", [], self)
	_die(dir); _stirbt = false

func _zustaende(delta: float) -> void:
	for k: Variant in icd: icd[k] = maxf(icd[k] - delta, 0.0)
	for n: String in buffs.keys(): buffs[n].t -= delta; if buffs[n].t <= 0.0: buffs.erase(n)
	_netz_ruhe = maxf(_netz_ruhe - delta, 0.0)
	for q: Array in _spaeter.duplicate(): q[0] -= delta; if q[0] <= 0.0: _spaeter.erase(q); if not is_dead(): (q[1] as Callable).call()
	if absorb > 0.0: absorb = maxf(absorb - max_hp * 0.012 * delta, 0.0)
	if hero and not is_dead(): power = clampf(power + mod("kraftfluss") * delta, 0.0, 100.0)
	_folge_t -= delta; if _folge_t <= 0.0: _folge = 0
	if regel("gezeiten") and not is_dead():
		_tide = fmod(_tide + delta, GEZEIT * 2.0); var flut := _tide < GEZEIT; buffs["flut" if flut else "ebbe"] = {"t": 0.15, "mods": {"schaden": 15.0} if flut else {}, "ganz": GEZEIT}
		if not flut: for k: String in cds: cds[k] = maxf(cds[k] - delta * 0.35, 0.0)
	var rg := mod("regen"); if rg > 0.0 and not is_dead(): hp = minf(hp + max_hp * rg / 100.0 * delta, max_hp)
	_dot -= delta; var tick := _dot <= 0.0
	if tick: _dot = 0.5
	for n: String in zust.keys():
		if not zust.has(n): continue   # ein Todesfall raeumt mitten im Durchgang auf
		var z: Dictionary = zust[n]; z.t -= delta
		if tick and z.has("dps") and not is_dead():
			var by: Actor = z.by if is_instance_valid(z.by) else null
			Fx.burst(get_parent(), global_position + Vector3.UP * 1.0, Texts.STATUS_FARBE[n], 3)
			leide(float(z.dps) * float(z.n) * 0.5 * (1.5 if n == "blutung" and velocity.length() > 1.0 else 1.0) * Rules.eigen(d.get("eigen", {}), [DOT[n][1]], false, is_broken(), true), by, "zustand")
		if z.t <= 0.0: zust.erase(n)

func _ready() -> void:
	team = d.team; max_hp = d.hp; hp = max_hp; poise = d.poise
	collision_layer = 2 if team == 0 else 4
	collision_mask = 1 | (4 if team == 1 else 0)
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new()
	cap.radius = d.get("radius", 0.36); cap.height = 1.7; cs.shape = cap; cs.position.y = 0.87
	add_child(cs)
	_nav = NavigationAgent3D.new(); _nav.path_desired_distance = 0.6; _nav.path_height_offset = 0.35; _nav.target_desired_distance = 0.3; _nav.radius = 0.5
	add_child(_nav)
	_kleide()
	if spawn_rise: play("LayToIdle", 0.8, 0.0, 0.0); state = S.ACT; _act = {"kind": "none", "reach": 0.0}; _step = {"hits": [9.0], "end": 1.45, "speed": 0.8}; alert = true

## Modell zur sichtbaren Ausruestung. Umgezogen wird nur, wenn sich etwas Sichtbares geaendert hat
func _kleide() -> void:
	var t: Dictionary = hero.tracht() if hero else {}; var k: String = d.look + str(t); if k == _tracht: return
	_tracht = k; var alt := model; model = CharacterBuilder.build(d.look, t); add_child(model); _meshes.clear()
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): _meshes.append(m)
	_zwei = model.get_node_or_null("Skeleton3D/Beidhand"); _build_tree(); _stride = StrideModifier.new(); var sk := model.get_node("Skeleton3D"); sk.add_child(_stride); if _zwei: sk.move_child(_zwei, -1)
	if alt: model.rotation = alt.rotation; remove_child(alt); alt.queue_free()

func _build_tree() -> void:
	var ap: AnimationPlayer = model.get_node("Anim")
	_bt = AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0; bs.max_space = 8.0; bs.sync = true
	var pts := {0.0: d.idle}
	if d.has("walk"): pts[1.0] = d.walk; pts[8.0] = d.walk
	else: pts[1.04] = "Walk"; pts[5.0] = "Jog_Fwd"; pts[8.0] = "Sprint"
	# Im Frieden steht die Figur entspannt, im Kampf in der Haltung ihrer Waffe
	_waffe = CharacterBuilder.waffe(model); _haltung_da = _zwei == null and d.idle in ["Idle", "Sword_Idle"] and Zuege.bibliothek().has_animation("steht_" + _waffe); _gezogen = true
	for p: float in pts:
		if p == 0.0 and _haltung_da:
			var bt := AnimationNodeBlendTree.new(); var mix := AnimationNodeBlend2.new(); bt.add_node("mix", mix); bt.connect_node("output", 0, "mix"); mix.sync = true
			for q: Array in [["ruhe", 0, "z/steht_wache" if _waffe in ["stab", "speer"] else "Idle"], ["kampf", 1, "z/steht_" + _waffe]]: var an := AnimationNodeAnimation.new(); an.animation = q[2]; bt.add_node(q[0], an); bt.connect_node("mix", q[1], q[0])
			bs.add_blend_point(bt, 0.0, -1, "steht"); continue
		var n := AnimationNodeAnimation.new(); n.animation = pts[p]
		bs.add_blend_point(n, p, -1, str(pts[p]).to_snake_case() + str(int(p)))
	_bt.add_node("loco", bs)
	_bt.add_node("loco_ts", AnimationNodeTimeScale.new()); _bt.connect_node("loco_ts", 0, "loco")
	var sel := AnimationNodeTransition.new(); sel.input_count = 3; sel.xfade_time = 0.1
	_bt.add_node("sel", sel); _bt.connect_node("sel", 0, "loco_ts")
	for i in 2:
		var s := "ab"[i]
		var an := AnimationNodeAnimation.new(); an.animation = d.idle
		_bt.add_node(s, an)
		_bt.add_node(s + "_seek", AnimationNodeTimeSeek.new()); _bt.connect_node(s + "_seek", 0, s)
		_bt.add_node(s + "_ts", AnimationNodeTimeScale.new()); _bt.connect_node(s + "_ts", 0, s + "_seek")
		_bt.connect_node("sel", i + 1, s + "_ts")
	# Trefferreaktion nur auf Oberkoerper, Beine laufen weiter.
	var hit := AnimationNodeOneShot.new(); hit.fadein_time = 0.04; hit.fadeout_time = 0.18; hit.filter_enabled = true
	var sk: Skeleton3D = model.get_node("Skeleton3D")
	for b in sk.get_bone_count():
		var bn := sk.get_bone_name(b)
		if not (bn in ["root", "pelvis"] or bn.begins_with("thigh") or bn.begins_with("calf") or bn.begins_with("foot") or bn.begins_with("ball")):
			hit.set_filter_path(NodePath("Skeleton3D:" + bn), true)
	var ha := AnimationNodeAnimation.new(); ha.animation = "Hit_Chest"
	_bt.add_node("hit_a", ha); _bt.add_node("hit", hit)
	_bt.connect_node("hit", 0, "sel"); _bt.connect_node("hit", 1, "hit_a")
	_bt.connect_node("output", 0, "hit")
	_tree = AnimationTree.new(); _tree.tree_root = _bt
	model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(ap)
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_tree.active = true; _stand = model.get_node_or_null("Skeleton3D/Stand")

## Kampf oder Frieden: Haltung, gezogene Waffe
func _lage(delta: float) -> void:
	_lage_t -= delta
	if _lage_t <= 0.0:
		_lage_t = 0.25; _ernst = state == S.ACT or (alert and team == 1) or (team == 0 and get_tree().get_nodes_in_group("team1").any(func(e: Actor) -> bool: return e.alert and not e.is_dead() and e.flach(global_position) < 18.0)); if _ernst: _nach_t = 2.5
	_nach_t = maxf(_nach_t - delta, 0.0); var ernst := _ernst or _nach_t > 0.0; if not ernst: _gerettet = false
	_kampf = move_toward(_kampf, 1.0 if ernst else 0.0, delta * (5.0 if ernst else 1.6))
	if not _haltung_da: return
	_tree.set("parameters/loco/steht/mix/blend_amount", smoothstep(0.0, 1.0, _kampf)); var ziehen := _kampf > 0.3
	if ziehen != _gezogen and not is_dead(): _gezogen = ziehen; CharacterBuilder.ziehen(model, ziehen)
	if _stand: _stand.will = (1.0 - _kampf) * clampf(1.0 - _speed_blend, 0.0, 1.0) if state == S.FREE and not _waffe in ["stab", "speer"] else 0.0

func play(clip: String, speed := 1.0, from := 0.0, fade := 0.08) -> void:
	if is_instance_valid(_geworfen): _geworfen.visible = true
	_slot = 1 - _slot; if _zwei: _zwei.art = Beidhand.HIEB if clip.begins_with("Sword") or clip == "TreeChopping" else Beidhand.FREI
	var s := "ab"[_slot]
	(_bt.get_node(s) as AnimationNodeAnimation).animation = clip
	(_bt.get_node("sel") as AnimationNodeTransition).xfade_time = fade
	_tree.set("parameters/%s_ts/scale" % s, speed)
	_tree.set("parameters/%s_seek/seek_request" % s, from)
	_tree.set("parameters/sel/transition_request", "state_%d" % (_slot + 1))

func _to_loco(fade := 0.18) -> void:
	if is_instance_valid(_geworfen): _geworfen.visible = true
	if _zwei: _zwei.art = Beidhand.RUHE
	(_bt.get_node("sel") as AnimationNodeTransition).xfade_time = fade
	_tree.set("parameters/sel/transition_request", "state_0")

func is_dead() -> bool: return state == S.DEAD
func is_broken() -> bool: return state == S.STAGGER and not _liegt
func forward() -> Vector3: return Vector3(sin(facing), 0, cos(facing))
func ability(slot: String) -> Dictionary: return _abil.get(slot, {}) if hero else Abilities.D.get(d.slots.get(slot, ""), {})
func cd_left(slot: String) -> float: return cds.get(slot, 0.0)
func ready_for(slot: String) -> bool:
	var a := ability(slot)
	if a.is_empty(): return false
	if a.has("cost") and _blut(): return cd_left(slot) <= 0.0 and hp > _blutpreis(a) + 1.0
	return Rules.can_use(a, power, cd_left(slot))
func _blut() -> bool: return hero != null and hero.extra().regel.has("blut_statt_kraft")
func _blutpreis(a: Dictionary) -> float: return max_hp * float(a.cost) / 300.0

## Faehigkeit ausloesen. Eingaben kurz vor Ende einer Aktion werden gepuffert.
func use(slot: String, target: Node3D = null, point := Vector3.INF) -> bool:
	if state in [S.STAGGER, S.DEAD]: return false
	if state != S.FREE and not (state == S.ACT and _can_cancel()):
		_buffer = slot; _buffer_t = 0.28; _act_target = target if target else _act_target
		if point != Vector3.INF: _act_point = point
		return false
	if not ready_for(slot): return false
	var a := ability(slot)
	if a.has("cost"):
		if _blut(): hp -= _blutpreis(a)
		else: power -= a.cost
	if a.has("opfer"): hp = maxf(hp - max_hp * float(a.opfer) / 100.0, 1.0)
	if a.has("cd"): cds[slot] = float(a.cd) * (1.0 if team == 0 else randf_range(0.85, 1.35)) * (2.0 / 3.0 if slot == "ult" and regel("klar") else 1.0)
	if regel("ueberhitzt"): _erhitze(a)
	if regel("nachhall") and not a.get("grund", false) and (a.chain[0].dmg > 0.0 or a.has("heil") or a.has("schild")):
		_nachhall_n = (_nachhall_n + 1) % 5
		if _nachhall_n == 0 and not a.has("echo"): a = a.duplicate(); a["echo"] = {"f": 0.5, "nach": 0.45}; Fx.ring(get_parent(), global_position, 1.0, Color(0.75, 0.82, 1.0))
	if slot != "attack" or _act.is_empty() or _act != a or _chain_until <= 0.0: _chain = 0
	_act = a; _act_target = target
	_step = a.chain[_chain % a.chain.size()]
	_chain = (_chain + 1) % a.chain.size()
	_act_point = point if point != Vector3.INF else (target.global_position if target else global_position + forward() * minf(a.reach, 6.0))
	state = S.ACT; _t = _step.get("from", 0.0); _hit_i = 0
	var to := (_act_point if point != Vector3.INF or target else global_position + (aim if aim.length() > 0.1 else (wish if wish.length() > 0.1 else forward()))) - global_position
	to.y = 0.0
	if to.length() > 0.1: facing = atan2(to.x, to.z)
	var dist := float(_step.lunge)
	if a.kind == "blink": dist = clampf(to.length() + (0.9 if "schatten" in a.tags and target else -1.1), 0.0, a.far); invuln = maxf(invuln, 0.3)
	elif target and a.kind == "melee": dist = clampf(to.length() - 1.25 - float((target as Actor).d.get("radius", 0.36)) * 0.6, 0.0, maxf(dist, 1.2))
	_rate = maxf(1.0 + bmod("angriff_tempo") / 100.0, 0.4) * (0.7 if hat("kaelte") else 1.0)
	var dur := maxf((float(_step.hits[0]) - _t) / (float(_step.speed) * _rate), 0.08 if a.kind != "blink" else 0.1)
	_lunge = forward() * dist / dur
	var nr: int = a.chain.find(_step); _eigen = a.has("id") and Zuege.gibt(a.id, nr); _kampf = 1.0; _ernst = true; _nach_t = 2.5; if not _gezogen: _gezogen = true; CharacterBuilder.ziehen(model, true)
	play("z/" + Zuege.name_von(a.id, nr) if _eigen else str(_step.clip), float(_step.speed) * _rate, _t, 0.05 if team == 0 else 0.10)
	if _eigen and _zwei and Zuege.schwingt(a.id, nr): _zwei.art = Beidhand.HIEB
	if a.kind == "blink": Fx.dust(get_parent(), global_position); Fx.beam(get_parent(), global_position + Vector3.UP * 0.9, global_position + forward() * dist + Vector3.UP * 0.9, 0.35, Color.WHITE, 0.4, "schatten" if "schatten" in a.tags else "staub"); Sfx.play("rolle", global_position)
	if hero and not a.get("grund", false): Effects.fire(self, "einsatz", a.tags)
	if _step.get("warn", false):
		if a.kind == "linie": Fx.streifen(get_parent(), global_position, facing, a.reach, a.breite, _step.color, dur)
		else: Fx.zone(get_parent(), global_position, a.reach, _step.color, dur, true)
	if team == 0 or _step.get("heavy", false): Sfx.play("schwung_schwer" if _step.get("heavy", false) else "schwung", global_position)
	return true

## Glutweber: jeder Zauber macht den naechsten staerker. Bei voller Hitze kosten Faehigkeiten Leben
const HITZE := 6
func _erhitze(a: Dictionary) -> void:
	var n := mini(roundi(float(buffs.get("hitze", {"mods": {"schaden": 0.0}}).mods.schaden) / 5.0) + 1, HITZE + 1)
	if n > HITZE and not a.get("grund", false): hp = maxf(hp - max_hp * 0.03, 1.0)
	staerke("hitze", {"schaden": 5.0 * mini(n, HITZE)}, 4.0, true)
## Klingenwacht: jeder dritte Treffer in Folge gibt Haltung und einen kleinen Schild
func _im_takt() -> void:
	_folge += 1; _folge_t = 3.0; if _folge < 3: return
	_folge = 0; poise = minf(poise + float(d.poise) * 0.3, d.poise); if absorb < max_hp * 0.12: schild_auf(max_hp * 0.02)
func _unterbrich() -> void: if state == S.ACT and not regel("unaufhaltsam"): _buffer = ""; _finish(0.12)

func _can_cancel() -> bool: return _hit_i >= _step.hits.size() and _t > float(_step.hits[-1]) + 0.12

func dodge(dir: Vector3) -> bool:
	if state in [S.STAGGER, S.DEAD, S.DODGE] or dodges < 1.0: return false
	dodges -= 1.0
	if dir.length() < 0.1: dir = -forward()
	facing = atan2(dir.x, dir.z)
	state = S.DODGE; _t = 0.0; invuln = 0.36
	_lunge = dir.normalized() * 9.2
	play("Roll", 2.1, 0.08, 0.05)
	Sfx.play("rolle", global_position)
	Fx.dust(get_parent(), global_position)
	if regel("flink"): _flink = true
	Effects.fire(self, "rolle")
	return true

func _physics_process(delta: float) -> void:
	for k: String in cds: cds[k] = maxf(cds[k] - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0); guard = maxf(guard - delta, 0.0); netted = maxf(netted - delta, 0.0)
	dodges = minf(dodges + delta / 2.4 * (0.6 if regel("schwerfaellig") else 1.0) * (0.75 if regel("schwere_schritte") else 1.0), rollen_max())
	_zustaende(delta)
	_chain_until = maxf(_chain_until - delta, 0.0); _buffer_t = maxf(_buffer_t - delta, 0.0)
	if state != S.STAGGER and state != S.DEAD: poise = minf(poise + delta * d.poise * 0.12, d.poise)
	_flash = move_toward(_flash, 0.0, delta * 7.0)
	var fc := Color(1.0, 0.95, 0.85, _flash)
	for m in _meshes: m.set_instance_shader_parameter("flash", fc)
	if state == S.DEAD:
		velocity = Vector3(0, velocity.y - 20.0 * delta, 0) if not is_on_floor() else Vector3.ZERO
		move_and_slide(); return
	if Game.talking: wish = Vector3.ZERO; aim = Vector3.ZERO
	elif brain and state != S.STAGGER: brain.think(delta)
	var move := Vector3.ZERO
	match state:
		S.FREE:
			var sp := float(d.speed) * (0.0 if netted > 0.0 else 1.0) * maxf(1.0 + bmod("tempo") / 100.0, 0.3) * (0.55 if hat("kaelte") else 1.0)
			move = wish * sp
			var look := aim if aim.length() > 0.1 else wish
			if look.length() > 0.1: facing = rotate_toward(facing, atan2(look.x, look.z), delta * (13.0 if team == 0 else 7.0))
			if _buffer != "" and _buffer_t > 0.0:
				var b := _buffer; _buffer = ""
				use(b, _act_target if is_instance_valid(_act_target) else null)
		S.ACT: move = _run_act(delta)
		S.DODGE:
			_t += delta
			move = _lunge * clampf(1.25 - _t * 2.0, 0.15, 1.0)
			if _t > 0.42: state = S.FREE; _to_loco(0.14)
		S.STAGGER:
			_t -= delta
			if _t <= 0.0:
				state = S.FREE; if not _liegt: poise = d.poise
				_liegt = false; _to_loco(0.25)
	_push = _push.move_toward(Vector3.ZERO, delta * 22.0)
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = move if state != S.FREE else hv.move_toward(move, ACCEL * delta)
	velocity = Vector3(hv.x + _push.x, velocity.y - 24.0 * delta if not is_on_floor() else -0.5, hv.z + _push.z)
	move_and_slide()
	velocity.x -= _push.x; velocity.z -= _push.z
	_animate(delta, hv)

func _run_act(delta: float) -> Vector3:
	_t += delta * float(_step.speed) * _rate
	var hits: Array = _step.hits
	var move := _lunge if _hit_i == 0 else Vector3.ZERO
	if _hit_i < hits.size() and _t >= float(hits[_hit_i]):
		_hit_i += 1; _strike()
	# Ausweichen und Bewegen brechen die Ausholphase nach dem Treffer sofort ab.
	if _can_cancel():
		if _buffer != "" and _buffer_t > 0.0:
			var b := _buffer; _buffer = ""
			_chain_until = 0.6
			if use(b, _act_target if is_instance_valid(_act_target) else null): return Vector3.ZERO
		if team == 0 and wish.length() > 0.3 and _t > float(hits[-1]) + 0.2:
			_finish(0.14); return Vector3.ZERO
	if _t >= float(_step.end):
		if _step.has("rec") and wish.length() < 0.1 and _step.clip != _step.rec:
			_step = {"clip": _step.rec, "rec": _step.rec, "speed": 1.2, "hits": [-1.0], "end": 0.55}
			_t = 0.0; if not _eigen: play(_step.clip, 1.2, 0.0, 0.03)
			_chain_until = 0.6
		else: _finish(0.28 if _eigen else 0.2)
	return move

func _finish(fade: float) -> void:
	state = S.FREE; _chain_until = 0.45; _to_loco(fade)

func _strike() -> void:
	if _eigen and _waffe == "speer" and Zuege.wirft(_act.id): var w := model.get_node_or_null("Skeleton3D/Halt_hand_r/Waffe"); if w: w.visible = false; _geworfen = w
	_wirke(_act, _step, _act_target if is_instance_valid(_act_target) and _act_target is Actor else null, _act_point, _hit_i, _hit_i >= _step.hits.size())
## Ein Treffer der Faehigkeit a. schluss = letzter Treffer der Bewegung, erst dann kommen die Zusaetze aus dem Ausbau
func _wirke(a: Dictionary, _step: Dictionary, ziel: Actor, _act_point: Vector3, _hit_i := 1, schluss := true) -> void:
	var eltern := get_parent()
	var col: Color = _step.get("color", Color(1.0, 0.78, 0.45))
	var art := Fx.wesen(a); var ich := brain is PlayerBrain; var ort := global_position; var getroffen := 0
	match a.kind:
		"melee", "burst", "blink":
			if a.kind == "blink" and ziel:
				var zu := ziel.global_position - global_position; zu.y = 0.0
				if zu.length() > 0.1: facing = atan2(zu.x, zu.z)
			var n := 0; if a.kind != "burst": ort += forward() * 1.4
			if a.has("zieht") and _hit_i <= 1: Effects.ziehe(self, ort, a.zieht)
			for e: Actor in foes():
				if Rules.in_arc(global_position, forward(), e.global_position, a.reach, a.arc, e.radius()):
					if e.take_hit(self, a, _step): n += 1
			getroffen = n
			if str(_step.clip).begins_with("Shield"): Fx.ring(eltern, global_position + forward() * 1.1, 1.5, col, "klang"); Sfx.play("schild", global_position)
			elif a.kind == "burst" or (a.arc >= 360 and _step.clip == "NinjaJump_Land"):
				if "klinge" in a.get("tags", []): Fx.slash(eltern, self, a.reach, 6.2, 1 if _hit_i % 2 == 1 else -1, col, art); Fx.ring(eltern, global_position, a.reach * 0.7, col, "staub")
				else: Fx.ring(eltern, global_position, a.reach, col, art)
				Sfx.play("glocke" if "wucht" in a.get("tags", []) and team == 0 else "wucht", global_position)
				Game.shake = maxf(Game.shake, 0.5 if ich or team == 1 else 0.18)
			elif _step.clip == "Spell_Simple_Shoot": Fx.cone(eltern, self, a.reach, a.arc, col, art)
			else: Fx.slash(eltern, self, a.reach, deg_to_rad(minf(a.arc, 300.0)), _step.get("side", 1) * (1 if _hit_i % 2 == 1 else -1), col, art if team == 0 else "stahl")
			if n > 0 and team == 0: power = minf(power + a.get("gain", 0.0), 100.0)
			if n > 0 and ich: Game.hit_stop(75 if _step.get("heavy", false) and _step.hits.size() < 3 else 38); Game.shake = maxf(Game.shake, 0.45 if _step.get("heavy", false) else 0.2)
			if a.has("raub") and n > 0: heile(max_hp * float(a.raub) / 100.0 / _step.hits.size() * minf(n, 3) / 3.0, null)
			if a.has("heil"): for f: Actor in friends(): if f.flach(global_position) < a.reach: f.heile(float(d.base) * float(a.heil), self)
			var letzter: bool = (a.get("grund", false) and a.chain.size() > 1 and _step == a.chain[-1]) or (_step.hits.size() == 3 and _hit_i == 3)
			if n > 0 and letzter: Effects.fire(self, "kombo_ende", a.get("tags", []))
		"shot":
			var n := int(a.get("n", 1))
			for i in n:
				var w := deg_to_rad(float(a.get("streu", 0.0))) * ((i + 0.5) / n - 0.5) if n > 1 else 0.0
				var p := Projectile.new(); p.setup(self, a, _step, forward().rotated(Vector3.UP, w)); eltern.add_child(p)
			power = minf(power + a.get("gain", 0.0), 100.0)
		"zone":
			var quer := forward().cross(Vector3.UP) * float(a.radius) * 2.0
			for i in (3 if a.has("drei") else 1): var z := Zone.new(); z.ziel = ziel; z.setup(self, a, _step, (global_position if a.get("folgt", "") == "ich" else _act_point) + quer * [0.0, 1.0, -1.0][i]); eltern.add_child(z)
		"linie":
			Sfx.play("sog", global_position); var schon := {}; var bahnen := int(a.get("strahlen", 1)); ort += forward() * minf(float(a.reach) * 0.5, 4.0)
			if a.has("zieht"): Effects.ziehe(self, ort, a.zieht)
			for i in bahnen:
				var v := forward().rotated(Vector3.UP, deg_to_rad((i - bahnen / 2) * float(a.get("winkel", 0.0)))); var ende := global_position + v * float(a.reach)
				Fx.beam(eltern, global_position + Vector3.UP * 0.8 + v * 0.6, ende + Vector3.UP * 0.8, a.breite, col, 0.45, art)
				for e: Actor in foes():
					var q := e.global_position - global_position; q.y = 0.0; var vor := q.dot(v)
					if not schon.has(e) and vor > -0.3 and vor < float(a.reach) + e.radius() and (q - v * vor).length() < float(a.breite) + e.radius(): schon[e] = 1; if e.take_hit(self, a, _step): getroffen += 1
			if ich: Game.shake = maxf(Game.shake, 0.3)
		"kette":
			var erst := ziel if ziel and not ziel.is_dead() and ziel.team != team else _naechster(a.reach)
			if erst: var c := ChainBolt.new(); c.setup(self, a, _step, erst); eltern.add_child(c)
			if erst and a.has("ketten"): var zwei := _naechster(a.reach, erst); if zwei: var c := ChainBolt.new(); c.setup(self, a, _step, zwei); eltern.add_child(c)
		"taunt":
			guard = maxf(guard, a.get("wehr", 6.0)); Fx.ring(eltern, global_position, minf(a.reach, 6.0), col, "klang"); Sfx.play("schild", global_position)
			for e: Actor in foes():
				if e.global_position.distance_to(global_position) < a.reach: e.taunted_by = self; e.alert = true
			_segnen(a, [self], col)
		"buff": _segnen(a, friends() if a.get("wen", "") == "gruppe" else [self], col); Sfx.play("glocke" if a.has("ult") else "schild", global_position)
		"heil":
			var wer: Array = friends()
			if a.has("wecken"):
				for m: Actor in get_tree().get_nodes_in_group("team%d" % team): if m.is_dead(): m.revive(float(a.wecken) / 100.0); wer.append(m)
			if a.get("wen", "") == "einer":
				if ziel == null or ziel.team != team or ziel.is_dead(): wer.sort_custom(func(x: Actor, y: Actor) -> bool: return x.hp / x.max_hp < y.hp / y.max_hp); ziel = wer[0]
				wer = [ziel]
			_segnen(a, wer, col); Sfx.play("sog", global_position)
	if a.kind in Ausbau.STILL:
		if a.has("zieht"): Effects.ziehe(self, ort, a.zieht)
		if a.has("bann"): for e: Actor in foes(): if e.flach(ort) < float(a.bann[0]) + e.radius(): e.setze("netz", a.bann[1], self)
		getroffen = 1
	if getroffen > 0: _gaben(a, getroffen)
	if schluss and (getroffen > 0 or a.kind == "linie"): _nachhall(a, _step, ort)
	if schluss and a.has("echo"):
		# Das Echo ist ein schwaecherer zweiter Durchgang ohne eigene Zugaben. Das Ziel wird ueber seine Nummer gemerkt, es kann bis dahin fort sein
		var b := a.duplicate(); for k: String in ["gain", "raub", "echo", "feld", "knall", "segen", "panzer", "menge", "nach", "buff", "wecken", "frisch", "laedt", "zieht"]: b.erase(k)
		var s := _step.duplicate(); var fak := float(a.echo.f); s.dmg *= fak * _step.hits.size(); s.poise *= fak; s["hits"] = [0.0]; if a.echo.has("push"): s["push"] = a.echo.push
		b["proc"] = true; if b.kind == "blink": b.kind = "melee"
		for k: String in ["heil", "schild", "kraft"]: if b.has(k): b[k] = float(b[k]) * fak
		var nr := ziel.get_instance_id() if ziel else 0; _spaeter.append([float(a.echo.nach), func() -> void: _wirke(b, s, instance_from_id(nr) as Actor if nr != 0 and is_instance_id_valid(nr) else null, _act_point)])

## Was ein erfolgreicher Einsatz der eigenen Seite bringt. Mehrere Geschosse zaehlen als einer
func _gaben(a: Dictionary, n := 1) -> void:
	if hero == null or not a.has("id") or icd.get("g_" + a.id, 0.0) > 0.0: return
	icd["g_" + a.id] = 0.25
	if a.has("panzer") and absorb < max_hp * 0.3: schild_auf(max_hp * float(a.panzer) / 100.0)
	if a.has("nach"): staerke("n_" + a.id, a.nach.mods, float(a.nach.t))
	if a.has("menge") and n >= 3: _beute(a, a.menge)
	if a.has("segen"):
		for f: Actor in friends():
			if f.flach(global_position) > 14.0 or (f == self and a.kind == "taunt"): continue
			if f.absorb < f.max_hp * 0.3: f.schild_auf(f.max_hp * float(a.segen.schild) / 100.0)
			if a.segen.has("heil"): f.heile(float(d.base) * float(a.segen.heil), self)
## Was am Ort des Treffers zurueckbleibt: Feld und Druckwelle
func _nachhall(a: Dictionary, st: Dictionary, ort: Vector3) -> void:
	if hero == null or not a.has("id") or icd.get("n_" + a.id, 0.0) > 0.0 or not (a.has("feld") or a.has("knall")): return
	icd["n_" + a.id] = 1.0 if a.has("grund") else 0.3; var col: Color = st.get("color", Color(1.0, 0.78, 0.45))
	if a.has("feld"): Effects.feld(self, ort, a, col)
	if a.has("knall"):
		if float(a.knall.nach) <= 0.0: Effects.knall(self, ort, a, col)
		else: _spaeter.append([float(a.knall.nach), func() -> void: Effects.knall(self, global_position if a.kind in Ausbau.STILL else ort, a, col)])
func _beute(a: Dictionary, b: Dictionary) -> void:
	if b.has("kraft"): power = minf(power + float(b.kraft), 100.0)
	if b.has("heil"): heile(max_hp * float(b.heil) / 100.0, null)
	if b.has("cd"): for s: String in d.slots: if d.slots[s] == a.id and cds.has(s): cds[s] = maxf(cds[s] - float(b.cd), 0.0)

func _segnen(a: Dictionary, wer: Array, col: Color) -> void:
	for f: Actor in wer:
		if a.has("schild"): f.schild_auf(f.max_hp * float(a.schild) / 100.0)
		if a.has("buff"): f.staerke(a.id, a.buff.mods, a.buff.t)
		if a.has("heil"): f.heile(float(d.base) * float(a.heil), self)
		if a.has("kraft"): f.power = minf(f.power + float(a.kraft), 100.0)
		if a.has("frisch"): for k: String in f.cds: if k != "ult": f.cds[k] = 0.0
		if a.has("laedt"): f.lade("", float(a.laedt))
		if a.has("rein"): f.zust.clear(); f.netted = 0.0
		Fx.ring(get_parent(), f.global_position, 1.3, col, Fx.wesen(a))

func _naechster(r: float, ausser: Actor = null) -> Actor:
	var b: Actor = null; var bd := r
	for e: Actor in foes(): if e != ausser and e.flach(global_position) < bd: bd = e.flach(global_position); b = e
	return b

func foes() -> Array:
	return get_tree().get_nodes_in_group("team%d" % (1 - team)).filter(func(e: Actor) -> bool: return not e.is_dead())

func take_hit(by: Actor, a: Dictionary, step: Dictionary) -> bool:
	if is_dead(): return false
	if invuln > 0.0:
		Game.damage_shown.emit(global_position + Vector3.UP * 1.9, 0, "ausgewichen"); return false
	if step.dmg > 0.0 and regel("vorahnung") and icd.get("vorahnung", 0.0) <= 0.0: icd["vorahnung"] = 12.0; Game.damage_shown.emit(global_position + Vector3.UP * 1.9, 0, "ausgewichen"); return false
	if hero and step.dmg > 0.0 and randf() * 100.0 < minf(mod("entgehen"), 50.0): Game.damage_shown.emit(global_position + Vector3.UP * 1.9, 0, "ausgewichen"); return false
	var block: bool = hero != null and step.dmg > 0.0 and state != S.STAGGER and randf() * 100.0 < minf(mod("block"), 60.0)
	alert = true
	var cb: String = a.get("combo", ""); var proc: bool = a.get("proc", false); var tags: Array = a.get("tags", [])
	var combo := cb != "" and hat(cb)
	var crit := by.team == 0 and not proc and randf() * 100.0 < 8.0 + by.mod("krit") + float(a.get("kritplus", 0.0))
	if by._flink and not proc and step.dmg > 0.0: crit = true; by._flink = false
	var erster: bool = not proc and step.dmg > 0.0 and hp >= max_hp * 0.999 and by.regel("erster_wurf"); if erster: crit = true
	var dmg := 0; var eg := Rules.eigen(d.get("eigen", {}), tags, Rules.flaechig(a), is_broken())
	if step.dmg > 0.0:
		var f := maxf(1.0 + by.bmod("schaden") / 100.0, 0.1) * (0.75 if by.hat("schwach") else 1.0) * (1.2 if hat("mark") else 1.0) * clampf(1.0 - mod("schutz") / 100.0, 0.25, 1.5)
		if hat("nass") and ("blitz" in tags or "frost" in tags): f *= 1.2
		for q: Array in a.get("gegen", []): if (flach(by.global_position) > 6.0 if q[0] == "fern" else hat(q[0])): f *= 1.0 + float(q[1]) / 100.0
		if a.has("hinrichten") and hat("wund"): f *= 1.0 + float(a.hinrichten) / 100.0
		if by.hero:
			var g := 0.0; var weit := flach(by.global_position)
			for q: Array in by.hero.extra().gegen: if (weit > 6.0 if q[0] == "fern" else (weit < 3.5 if q[0] == "nah" else hat(q[0]))): g += float(q[1])
			f *= maxf(1.0 + g / 100.0, 0.1)
		if block: f *= 0.4
		if by.regel("ruecken") and von_hinten(by): f *= 1.3
		if by.regel("witterung") and (netted > 0.0 or not zust.is_empty()): f *= 1.15
		if regel("ahnungslos") and von_hinten(by): f *= 1.25
		if regel("standfest") and hp < max_hp * 0.3: f *= 0.8
		f *= eg
		dmg = Rules.damage(by.wurf(), step.dmg, float(d.armor) + (120.0 if guard > 0.0 else 0.0), is_broken(), combo, crit, f, by.mod("kritschaden") / 100.0)
	if combo:
		Fx.burst(get_parent(), global_position + Vector3.UP, Texts.STATUS_FARBE[cb], 26)
		if cb == "netz": netted = 0.0
		else: zust.erase(cb)
	var rest := float(dmg); if hero and rest > 0.0: rest = _dazwischen(rest)
	if absorb > 0.0: var ab := minf(absorb, rest); absorb -= ab; rest -= ab
	hp = maxf(hp - rest, max_hp * boden); _rettung(); _flash = 0.9
	if a.has("status") and not block: setze(a.status[0], a.status[1], by)
	if a.has("status2"): setze(a.status2[0], a.status2[1], by)
	if erster: setze("mark", 5.0, by)
	if a.has("starre"): setze("netz", a.starre, by)
	if a.has("tod") and hp <= 0.0 and by.hero: by._beute(a, a.tod)
	if by.hero and dmg > 0:
		var lr := by.mod("lebensraub") + float(a.get("saugt", 0.0)); if lr > 0.0: by.heile(dmg * lr / 100.0, null)
	if by.hero and not proc:
		if by.regel("im_takt") and dmg > 0: by._im_takt()
		Effects.fire(by, "treffer", tags, self)
		if crit: Effects.fire(by, "krit", tags, self)
		if combo: Effects.fire(by, "kombo", tags, self)
	if is_dead(): return true
	var schwer: bool = step.get("heavy", false) and dmg > 0 and not block
	var dir := global_position - by.global_position; dir.y = 0.0; dir = dir.normalized()
	_push += dir * float(step.get("push", 3.2 if step.get("heavy", false) else 1.3)) * (0.25 if d.get("boss", false) else 1.0) * (2.4 if schwer and regel("schwach") else 1.0)
	Fx.burst(get_parent(), global_position + Vector3.UP * 1.1 - dir * 0.3, Color(0.95, 0.88, 0.76) if team == 1 else Color(0.85, 0.3, 0.2), 14 if step.get("heavy", false) else 8, dir)
	Sfx.play("treffer_schwer" if step.get("heavy", false) else "treffer", global_position)
	Game.damage_shown.emit(global_position + Vector3.UP * 1.9, dmg, "kombo" if combo else ("krit" if crit else ("gruppe" if team == 0 else "normal")) + ("" if eg == 1.0 else ("+anfällig" if eg > 1.0 else ("+gepanzert" if eg == Rules.PANZER else "+widersteht"))))
	if hp <= 0.0: _gestorben(by, dir); return true
	if hero:
		Effects.fire(self, "getroffen", [], by)
		if block: Game.damage_shown.emit(global_position + Vector3.UP * 2.3, 0, "geblockt"); Sfx.play("schild", global_position); Effects.fire(self, "block", [], by)
		var dorn := mod("dornen"); if dorn > 0.0 and by.flach(global_position) < 4.5: by.leide(float(d.base) * dorn / 100.0, self, "zustand")
	if schwer and regel("schwach"): _unterbrich()
	if state != S.STAGGER or _liegt:
		var r := Rules.poise_hit(poise, step.poise * (0.3 if block else 1.0)); poise = r[0]
		if r[1] and state == S.ACT and regel("unaufhaltsam"): r[1] = false; poise = 1.0
		if r[1]:
			_liegt = false; state = S.STAGGER; _t = 2.6 if team == 1 else 0.9
			play("Hit_Knockback" if team == 0 else "Idle_Shield_Break", 1.0 if team == 0 else 0.55, 0.0, 0.06)
			Game.damage_shown.emit(global_position + Vector3.UP * 2.3, 0, "gebrochen"); Sfx.play("bruch", global_position)
			if by.hero: Effects.fire(by, "bruch", tags, self)
		elif schwer and not proc and by.regel("wuchtig") and hero == null and not _liegt and not d.get("boss", false) and icd.get("umgeworfen", 0.0) <= 0.0:
			icd["umgeworfen"] = 6.0; _liegt = true; state = S.STAGGER; _t = 1.1; play("Hit_Knockback", 1.0, 0.0, 0.06)
		else:
			(_bt.get_node("hit_a") as AnimationNodeAnimation).animation = "Hit_Head" if forward().dot(dir) < -0.3 and step.get("heavy", false) else "Hit_Chest"
			_tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	return true

func von_hinten(by: Actor) -> bool: var q := by.global_position - global_position; q.y = 0.0; return forward().dot(q.normalized()) < -0.25
## Bergungsmeister: faengt ein Fuenftel dessen ab, was andere trifft. Ohne jemanden in der Naehe schuetzt er sich selbst
func _dazwischen(v: float) -> float:
	var allein := true
	for f: Actor in friends():
		if f == self or f.flach(global_position) > 12.0: continue
		allein = false
		if f.regel("dazwischen") and not regel("dazwischen") and f.hp > f.max_hp * 0.2: var t := v * 0.2; f.hp = maxf(f.hp - t * 0.6, 1.0); return v - t
	return v * 0.9 if allein and regel("dazwischen") else v

## Haltung sofort brechen (Siegel des Zoellners)
func brich() -> void:
	if is_dead(): return
	_liegt = false; state = S.STAGGER; _t = 3.4; poise = 0.0; play("Idle_Shield_Break", 0.5, 0.0, 0.06); Game.damage_shown.emit(global_position + Vector3.UP * 2.3, 0, "gebrochen"); Sfx.play("bruch", global_position)

func _die(dir: Vector3) -> void:
	if state == S.DEAD: return
	_spaeter.clear()
	state = S.DEAD; wish = Vector3.ZERO; queue.clear(); zust.clear(); buffs.clear(); absorb = 0.0; netted = 0.0
	if dir.length() > 0.1: facing = atan2(-dir.x, -dir.z); model.rotation.y = facing
	collision_layer = 0
	_stride.twist = 0.0; _stride.lean = 0.0; _stride.pitch = 0.0
	play("Death01", 1.25, 0.0, 0.08)
	died.emit(self)
	if team == 1:
		Sfx.play("zerfall", global_position)
		var tw := create_tween(); tw.tween_interval(1.7)
		tw.tween_method(func(v: float) -> void: for m in _meshes: m.set_instance_shader_parameter("dissolve", v), 0.0, 1.0, 1.4)
		tw.tween_callback(queue_free)

func revive(part: float) -> void:
	hp = max_hp * part; poise = d.poise; state = S.FREE; collision_layer = 2
	_to_loco(0.4)

func _animate(delta: float, hv: Vector3) -> void:
	var prev := model.rotation.y
	model.rotation.y = lerp_angle(prev, facing, 1.0 - exp(-22.0 * delta))
	var sp := hv.length() if state == S.FREE else 0.0
	_speed_blend = lerpf(_speed_blend, sp, 1.0 - exp(-12.0 * delta))
	_tree.set("parameters/loco/blend_position", _speed_blend); _lage(delta)
	var rate := 1.0
	if d.has("walk"): rate = maxf(_speed_blend / float(d.walk_speed), 1.0) * 0.85 if _speed_blend > 0.2 else 1.0
	var tw := 0.0; _back = 1.0
	if sp > 0.4:
		var rel := wrapf(atan2(hv.x, hv.z) - facing, -PI, PI)
		if absf(rel) > PI * 0.62: _back = -0.85; rel = wrapf(rel + PI, -PI, PI)
		tw = clampf(rel, -1.35, 1.35)
	_stride.twist = tw
	_stride.lean = clampf(wrapf(model.rotation.y - prev, -PI, PI) / maxf(delta, 0.001) * 0.035, -0.22, 0.22) if sp > 2.0 else 0.0
	_stride.pitch = 0.07 if sp > 3.0 and _back > 0.0 else 0.0
	_tree.set("parameters/loco_ts/scale", rate * _back)
	if sp > 1.0:
		_step_sound -= delta * sp
		if _step_sound <= 0.0: _step_sound = 2.1; Sfx.play("schritt", global_position)

## Wegpunkt-Bewegung fuer KI und Befehle. true = angekommen
func go_to(p: Vector3, stop := 0.4, speed := 1.0) -> bool:
	var to := p - global_position; to.y = 0.0
	if to.length() <= stop: wish = Vector3.ZERO; return true
	if _nav.target_position.distance_to(p) > 0.4: _nav.target_position = p
	var n := _nav.get_next_path_position() - global_position; n.y = 0.0
	if n.length() < 0.05: n = to
	# Sanftes Abstandhalten zu Mitstreitern
	var sep := Vector3.ZERO
	for o: Actor in get_tree().get_nodes_in_group("team%d" % team):
		if o == self or o.is_dead(): continue
		var q := global_position - o.global_position; q.y = 0.0
		if q.length() < 1.15 and q.length() > 0.01: sep += q.normalized() * (1.15 - q.length())
	wish = (n.normalized() + sep * 0.9).limit_length(1.0) * speed * clampf(to.length() / 0.9, 0.35, 1.0)
	return false
