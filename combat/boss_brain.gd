class_name BossBrain
extends EnemyBrain
## Der Zoellner. Phase 1: Hammer und Kette. Bei 66 %: Siegel, das nur bricht, wenn seine Buettel fallen. Bei 33 %: steigende Flut unter den Fuessen.
## Zieht sich der Kampf, kommen Saeumniszuschlaege: Er schlaegt mit jeder Mahnung haerter zu. Kleine Gruppen haben laenger Zeit, auf der leichtesten Stufe gibt es keine.
signal phase(n: int)
var stand := 1
var buettel: Array = []
var _flut := 2.0
var _frist := 80.0
var mahnung := 0
func setup(a: Actor) -> EnemyBrain: me = a; a.boden = 0.66; return self

## Fuer die Musik
func druck() -> int: return [0, 0, 1, 1, 2][stand]
func gesiegelt() -> bool: return stand == 2
func think(delta: float) -> void:
	if not me.alert: return
	if stand == 1 and me.hp <= me.max_hp * 0.665: _phase2()
	elif stand == 2 and buettel.all(func(b: Variant) -> bool: return not is_instance_valid(b) or (b as Actor).is_dead()): _siegel_bricht()
	elif stand == 3 and me.hp <= me.max_hp * 0.34: stand = 4; me.boden = 0.0; me.staerke("zorn", {"angriff_tempo": 22, "tempo": 20}, 9999.0); phase.emit(4)
	if stand == 4: _flut_steigt(delta)
	if State.grad > 0: _saeumnis(delta)
	super(delta)

func _saeumnis(delta: float) -> void:
	_frist -= delta * (1.0 if State.gruppe.size() > 3 else 0.6); if _frist > 0.0: return
	_frist = 20.0; mahnung += 1; me.staerke("saeumnis", {"schaden": 16 * mahnung}, 9999.0); Game.message.emit("Säumniszuschlag: Der Zöllner schlägt härter zu" if mahnung == 1 else "%d. Mahnung" % mahnung, Color(1.0, 0.6, 0.3)); Sfx.play("glocke", me.global_position)

func _phase2() -> void:
	stand = 2; me.staerke("siegel", {"schutz": 75}, 9999.0); Fx.ring(me.get_parent(), me.global_position, 4.0, Color(1.0, 0.75, 0.35)); Sfx.play("glocke", me.global_position); phase.emit(2)
func _siegel_bricht() -> void:
	stand = 3; me.buffs.erase("siegel"); me.boden = 0.33; me.brich(); phase.emit(3)

## Unter jeder Figur kuendigt sich Wasser an und steigt eine Sekunde spaeter.
func _flut_steigt(delta: float) -> void:
	_flut -= delta; if _flut > 0.0 or me.state == Actor.S.STAGGER: return
	_flut = 5.2; var a: Dictionary = Abilities.D.flutmarke
	for f: Actor in me.foes():
		var z := Zone.new(); z.setup(me, a, a.chain[0], f.global_position + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))); me.get_parent().add_child(z)
