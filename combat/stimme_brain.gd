class_name StimmeBrain
extends EnemyBrain
## Die Stimmgeberin. Teil 1: Gabel, Dissonanz, Klangringe, Chor. Bei der Haelfte reisst ihr Ton ab und Maren kommt frei.
## Teil 2: der siebte Schlag. Nur in den stillen Kreisen ist man vor ihm sicher.
signal phase(n: int)
signal schlag(orte: Array)
var stand := 1
var _ring := 5.0
var _schlag := 9.0
var _bis := -1.0
var orte: Array = []
const STILL := 2.7
const VORLAUF := 4.6
func setup(a: Actor) -> EnemyBrain: me = a; a.boden = 0.75; return self

## Fuer die Musik: Waehrend Maren freikommt, haelt sie den Atem an, danach faellt der siebte Ton
func druck() -> int: return {1: 0, 2: 1, 3: -1, 4: 2, 5: 2}.get(stand, -2)

func think(delta: float) -> void:
	if not me.alert: return
	if State.grad > 0 and not me.buffs.has("gewalt"): me.staerke("gewalt", {"schaden": 12, "schutz": 8}, 9999.0)   # ab "Abenteuer" singt sie mit voller Stimme
	if stand == 1 and me.hp <= me.max_hp * 0.755: stand = 2; me.boden = 0.5; phase.emit(2)
	elif stand == 2 and me.hp <= me.max_hp * 0.505: stand = 3; me.invuln = 9999.0; me.wish = Vector3.ZERO; phase.emit(3)
	elif stand == 4 and me.hp <= me.max_hp * 0.255: stand = 5; me.boden = 0.03; phase.emit(5)
	elif stand >= 4 and me.hp <= me.max_hp * 0.032: stand = 9; me.invuln = 9999.0; me.wish = Vector3.ZERO; aufraeumen(); phase.emit(9)
	if stand in [3, 9]: me.wish = Vector3.ZERO; return
	if stand >= 4 and _siebter(delta): return
	_ring -= delta
	if _ring <= 0.0 and me.state == Actor.S.FREE and _bis < 0.0: _ringe()
	super(delta)

func weiter() -> void: stand = 4; me.boden = 0.25; me.invuln = 0.0; me.staerke("zorn", {"angriff_tempo": 15, "tempo": 12}, 9999.0); _ring = 6.0; _schlag = 7.0

func _ringe() -> void:
	_ring = [0.0, 9.0, 8.0, 0.0, 8.5, 7.0][mini(stand, 5)] * randf_range(0.9, 1.15) * (0.85 if State.grad > 0 else 1.0); me.play("Sword_Block", 0.9, 0.0, 0.1); me.state = Actor.S.ACT; me._act = {"kind": "none", "reach": 0.0}; me._step = {"hits": [9.0], "end": 0.9, "speed": 1.0}; me._t = 0.0; me._hit_i = 0
	var n := (1 if stand == 1 else 2) + int(State.grad > 0 and stand > 3)
	for i in n:
		get_tree().create_timer(0.45 + i * 1.1, false).timeout.connect(func() -> void:
			if is_instance_valid(me) and not me.is_dead() and not Game.talking: me.get_parent().add_child(Klangring.neu(me, 15.0, 6.4, -10.0 if i == 0 else randf() * TAU)))

## Der siebte Schlag: Vorlauf mit stillen Kreisen, dann trifft er alle ausserhalb.
func _siebter(delta: float) -> bool:
	if _bis < 0.0:
		_schlag -= delta
		if _schlag <= 0.0 and me.state == Actor.S.FREE:
			_bis = VORLAUF; schlag.emit(orte); me.play("Spell_Simple_Idle", 0.7, 0.0, 0.2); me.state = Actor.S.ACT; me._act = {"kind": "none", "reach": 0.0}; me._step = {"hits": [99.0], "end": VORLAUF, "speed": 1.0}; me._t = 0.0; me._hit_i = 0
		return _bis >= 0.0
	_bis -= delta; me.wish = Vector3.ZERO
	if _bis <= 0.0 or me.state == Actor.S.STAGGER:
		var gebrochen := me.state == Actor.S.STAGGER; _bis = -1.0; _schlag = (19.0 if stand == 4 else 15.0) * (0.9 if State.grad > 0 else 1.0)
		if gebrochen: Game.message.emit("Der Schlag verklingt", Hud.TEAL)
		else:
			Sfx.play("glocke_gross", me.global_position); Game.shake = 0.9; Fx.ring(me.get_parent(), me.global_position, 13.0, Color(1.0, 0.75, 0.4))
			for f: Actor in me.foes():
				if orte.any(func(o: Vector3) -> bool: return f.flach(o) < STILL + 0.2): continue
				f.leide(f.max_hp * 0.55 * lerpf(State.GRAD_F[State.grad], 1.0, 0.4), me, "zustand")
		aufraeumen()
	return true
func aufraeumen() -> void: orte = []; CompanionBrain.schutz = []
