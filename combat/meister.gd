class_name Meister
extends EnemyBrain
## Boss der Kampagne aus Bausteinen. Plan aus UNITS[..].meister:
##   phasen = [{"bei": Anteil Leben, "kann": {Baustein: Pause in s}, "rufe": [Art, Zahl], "siegel": true, "zorn": {Werte}, "sagt": Text, "ton": Klang}]
##   gibt_auf = Anteil Leben, bei dem der Kampf endet, ohne dass jemand stirbt (sonst faellt er ganz normal)
## Bausteine: ringe (Klangringe), marken (Boden kuendigt sich unter jeder Figur an), schlag (nur in stillen Kreisen sicher), sog (zieht alle heran),
##   nachwuchs (ruft immer wieder), sprung (setzt sich zur entferntesten Figur), schild (Schild, den man brechen muss), blind (Licht aus, alle geschwaecht)
var plan: Dictionary
var stand := 0
var buettel: Array = []
var _uhr := {}
var _bis := -1.0
var orte: Array = []
var _druck := 0
var _siegel := 0.0
const STILL := 2.7
const VORLAUF := 4.2
func _init(p := {}) -> void: plan = p
func setup(a: Actor) -> EnemyBrain: me = a; _naechster_boden(); return self
func druck() -> int: return _druck if plan.phasen.size() > 1 else 0
func _gibt_auf() -> float: return float(plan.get("gibt_auf", 0.0))
## Unter die naechste Schwelle faellt das Leben erst, wenn die Phase begonnen hat
func _naechster_boden() -> void: me.boden = float(plan.phasen[stand].bei) if stand < plan.phasen.size() and float(plan.phasen[stand].bei) < 1.0 else maxf(_gibt_auf() - 0.005, 0.0)

## Nach einer Niederlage der Gruppe beginnt der Kampf von vorn
func neu_anfangen() -> void:
	stand = 0; _uhr = {}; _bis = -1.0; me.buffs.erase("zorn"); me.buffs.erase("siegel"); _naechster_boden()
	for b: Variant in buettel: if is_instance_valid(b) and not (b as Actor).is_dead(): (b as Actor).queue_free()
	buettel.clear()

func think(delta: float) -> void:
	if not me.alert: super(delta); return   # wacht wie jeder andere auf, wenn er jemanden sieht
	if stand < plan.phasen.size() and (float(plan.phasen[stand].bei) >= 1.0 or me.hp <= me.max_hp * (float(plan.phasen[stand].bei) + 0.006)): _phase(plan.phasen[stand])
	if me.buffs.has("siegel"): _siegel += delta   # haengt ein Helfer unerreichbar fest, bricht der Schutz nach einer Weile von selbst
	if me.buffs.has("siegel") and (_siegel > 40.0 or buettel.all(func(b: Variant) -> bool: return not is_instance_valid(b) or (b as Actor).is_dead())): me.buffs.erase("siegel"); me.brich(); Game.message.emit("Der Schutz bricht", Hud.TEAL); _naechster_boden()
	if _gibt_auf() > 0.0 and stand >= plan.phasen.size() and me.hp <= me.max_hp * (_gibt_auf() + 0.004): _ende(); return
	if _bis >= 0.0: _schlag_laeuft(delta); return
	for k: String in _uhr:
		_uhr[k][0] -= delta
		if _uhr[k][0] <= 0.0 and me.state == Actor.S.FREE: _uhr[k][0] = float(_uhr[k][1]) * randf_range(0.9, 1.15) * (0.88 if State.grad > 0 else 1.15); call("_" + k); break
	if _bis < 0.0: super(delta)

func _phase(p: Dictionary) -> void:
	stand += 1; _druck = mini(stand - 1, 2); _uhr = {}; for k: String in p.get("kann", {}): _uhr[k] = [float(p.kann[k]) * 0.6, p.kann[k]]
	if p.has("sagt"): Game.message.emit(p.sagt, Hud.GOLD)
	if p.has("zorn"): me.staerke("zorn", p.zorn, 9999.0)
	if p.has("rufe"): _rufe(p.rufe[0], int(p.rufe[1]))
	if p.has("siegel"): _siegel = 0.0; me.staerke("siegel", {"schutz": 75}, 9999.0)
	else: _naechster_boden()
	if stand > 1: Fx.ring(me.get_parent(), me.global_position, 4.5, plan.get("farbe", Color(1.0, 0.75, 0.35))); Sfx.play(p.get("ton", "glocke"), me.global_position); Game.shake = 0.4
func _rufe(art: String, n: int) -> void:
	var g := me.get_parent() as Gebiet; if g == null: return
	buettel = buettel.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Actor).is_dead()); if buettel.size() >= 6: return
	for i in n:
		var a := TAU * i / n + randf(); var p := g._boden_nahe(me.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.4, 5.2)); p.y = g.hoehe(p.x, p.z) + 0.2
		var b := g._spawn(art, p, true); b.alert = true; b.d = b.d.duplicate(); b.d.xp = 0; buettel.append(b)
func _pose(clip: String, tempo: float, dauer: float) -> void: me.play(clip, tempo, 0.0, 0.15); me.state = Actor.S.ACT; me._act = {"kind": "none", "reach": 0.0}; me._step = {"hits": [99.0], "end": dauer, "speed": 1.0}; me._t = 0.0; me._hit_i = 0

# --- Bausteine ---
func _ringe() -> void:
	_pose("Sword_Block", 0.9, 0.9)
	for i in 1 + int(stand > 1) + int(stand > 2 and State.grad > 0): get_tree().create_timer(0.45 + i * 1.1, false).timeout.connect(func() -> void: if is_instance_valid(me) and not me.is_dead() and not Game.talking: me.get_parent().add_child(Klangring.neu(me, 15.0, 6.2, -10.0 if i == 0 else randf() * TAU, plan.get("farbe", Color(0.42, 0.95, 0.88)))))
func _marken() -> void:
	var a: Dictionary = Abilities.D[plan.get("marke", "flutmarke")]
	var schritt: Dictionary = a.chain[0].duplicate(); schritt.dmg = float(schritt.dmg) * 0.7   # Gefaehrten weichen spaet aus
	var da: Array = []   # liegen Marken uebereinander, zaehlt nur eine: Eine dichte Gruppe naehme sonst fuenffachen Schaden
	for f: Actor in me.foes():
		if da.any(func(q: Vector3) -> bool: return f.flach(q) < 2.6): continue
		da.append(f.global_position); var z := Zone.new(); z.setup(me, a, schritt, f.global_position + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))); me.get_parent().add_child(z)
func _sog() -> void:
	_pose("Spell_Simple_Idle", 0.7, 1.1); Sfx.play("sog", me.global_position); Fx.ring(me.get_parent(), me.global_position, 7.0, plan.get("farbe", Color(0.3, 0.7, 0.9)))
	for f: Actor in me.foes(): var q := me.global_position - f.global_position; q.y = 0.0; if q.length() < 11.0 and q.length() > 2.5: f.velocity += q.normalized() * 11.0; f.setze("langsam", 2.0, me)
func _nachwuchs() -> void: _pose("Sword_Block", 0.8, 0.8); _rufe(plan.nachwuchs[0], int(plan.nachwuchs[1]))
func _sprung() -> void:
	var fern: Actor = null; for f: Actor in me.foes(): if fern == null or f.flach(me.global_position) > fern.flach(me.global_position): fern = f
	if fern == null: return
	var g := me.get_parent() as Gebiet; var p := g._boden_nahe(fern.global_position + (me.global_position - fern.global_position).normalized() * 1.7); Fx.dust(g, me.global_position); me.global_position = Vector3(p.x, g.hoehe(p.x, p.z) + 0.15, p.z); me.reset_physics_interpolation(); Fx.dust(g, me.global_position); Sfx.play("schwung_schwer", me.global_position); target = fern; _retarget = 3.0
func _schild() -> void: me.schild_auf(me.max_hp * 0.06); Fx.ring(me.get_parent(), me.global_position, 2.2, plan.get("farbe", Color(0.6, 0.85, 1.0)))
func _blind() -> void:
	_pose("Spell_Simple_Idle", 0.8, 1.0); Sfx.play("ton", me.global_position); for f: Actor in me.foes(): f.setze("schwach", 4.0, me)
	Fx.ring(me.get_parent(), me.global_position, 9.0, Color(0.1, 0.1, 0.16))
func _schlag() -> void:
	var g := me.get_parent() as Gebiet; if g == null: return
	_bis = VORLAUF; orte = []; _pose("Spell_Simple_Idle", 0.7, VORLAUF)
	for i in 3 if State.gruppe.size() > 3 else 2:
		var a := TAU * i / 3.0 + randf() * 1.4; var o := g._boden_nahe(me.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 6.5)); o.y = g.hoehe(o.x, o.z); orte.append(o); Fx.zone(g, o, STILL, Color(1.0, 0.82, 0.45), VORLAUF + 0.2, true)
	CompanionBrain.schutz = orte; Game.message.emit(plan.get("schlagwort", "In die stillen Kreise!"), Hud.GOLD); Sfx.play("ton", me.global_position)
func _schlag_laeuft(delta: float) -> void:
	_bis -= delta; me.wish = Vector3.ZERO; if _bis > 0.0 and me.state != Actor.S.STAGGER: return
	if me.state == Actor.S.STAGGER: Game.message.emit("Der Schlag verklingt", Hud.TEAL)
	else:
		Sfx.play("glocke_gross", me.global_position); Game.shake = 0.9; Fx.ring(me.get_parent(), me.global_position, 13.0, plan.get("farbe", Color(1.0, 0.75, 0.4)))
		for f: Actor in me.foes(): if not orte.any(func(o: Vector3) -> bool: return f.flach(o) < STILL + 0.2): f.leide(f.max_hp * 0.5 * lerpf(State.GRAD_F[State.grad], 1.0, 0.4), me, "zustand")
	_bis = -1.0; orte = []; CompanionBrain.schutz = []

func _exit_tree() -> void: if not orte.is_empty(): CompanionBrain.schutz = []
## Der Kampf ist entschieden, alle lassen die Waffen sinken
var _aus := false
func _ende() -> void:
	me.wish = Vector3.ZERO; if _aus: return
	_aus = true; me.invuln = 9999.0; CompanionBrain.schutz = []; var g: Variant = me.get_parent(); if g is Gebiet and g.has_method("ergibt_sich"): g.ergibt_sich(me)
