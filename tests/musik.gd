extends "res://tests/pruefer.gd"
## Musik beim Boss: Abriss, Schlag, Atemzug, eigenes Stueck, Steigerung, Ruhe, Gebiet. Laeuft ohne Fenster und ohne Kampf, der Boss wird gestellt.
func _ready() -> void: _lauf.call_deferred()
func _s(t: float) -> void: await get_tree().create_timer(t).timeout
func _boss(u: String) -> Actor:
	var a := Actor.gegner(u, 1.0); a.add_to_group("team1"); add_child(a); a.set_physics_process(false); a.set_process(false); a.alert = true; return a
class Hirn extends EnemyBrain:
	var st := 0
	func think(_d: float) -> void: pass
	func druck() -> int: return st
func _lauf() -> void:
	# Dateien: je Paar gleich lang, fuer jeden Boss vorhanden
	for u: String in Abilities.UNITS:
		var d: Dictionary = Abilities.UNITS[u]; ok(d.has("musik") == d.get("boss", false), u + ": Bosse und nur Bosse haben ein Stueck"); if not d.has("musik"): continue
		var x: AudioStreamWAV = load("res://audio/musik/%s.wav" % d.musik); var y: AudioStreamWAV = load("res://audio/musik/%s_mehr.wav" % d.musik); ok(x != null and y != null and absf(x.get_length() - y.get_length()) < 0.001 and x.get_length() > 30.0, u + ": Grund und Steigerung passen aufeinander")
	var z := BossBrain.new(); for q: Array in [[1, 0], [2, 1], [3, 1], [4, 2]]: z.stand = q[0]; ok(z.druck() == q[1], "Zoellner Phase %d" % q[0])
	z.free(); var g := StimmeBrain.new(); for q: Array in [[1, 0], [2, 1], [3, -1], [4, 2], [5, 2], [9, -2]]: g.stand = q[0]; ok(g.druck() == q[1], "Stimmgeberin Phase %d" % q[0])
	g.free(); Musik.spiele("markt"); await _s(1.0); ok(Musik._pl.playing and Musik.boss == "", "Gebiet spielt")
	var a := _boss("zoellner"); var h := Hirn.new(); a.add_child(h); a.brain = h; a.invuln = 9999.0; await _s(0.6); ok(Musik.boss == "", "Vor dem Gespraech bleibt es ruhig")
	a.invuln = 0.0; await _s(0.5); ok(Musik.boss == "boss_zoellner" and Musik._pl == null and Musik._bp == null, "Gebietsmusik reisst ab, Atemzug"); await _s(Musik.ATEM); ok(Musik._bp != null and Musik._bp.playing and Musik.druck == 0 and Musik._mehr <= Musik.STILL, "Eigenes Stueck beginnt ohne Steigerung")
	h.st = 1; await _s(2.2); ok(Musik.druck == 1 and is_equal_approx(Musik._mehr, -9.0), "Erste Steigerung"); h.st = -1; await _s(1.6); ok(Musik._bp.volume_db < -12.0 and Musik.boss != "", "Im Gespraech haelt das Stueck den Atem an")
	h.st = 2; await _s(1.8); ok(Musik.druck == 2 and is_equal_approx(Musik._mehr, 0.0) and Musik._bp.volume_db > -0.5, "Volle Steigerung"); h.st = 1; await _s(0.3); ok(Musik.druck == 2, "Druck laesst nicht nach")
	h.st = -2; await _s(1.2); ok(Musik.boss == "" and Musik._bp == null and Musik._pl == null, "Nach dem Sieg Stille"); a.queue_free(); await _s(Musik.RUHE); ok(Musik._pl != null and Musik._pl.playing and Musik.jetzt == "markt", "Dann wieder das Gebiet")
	# Ein Boss ohne Phasen steigert sich ab halbem Leben. Reisst der Kampf durch einen Gebietswechsel ab, bleibt nichts haengen
	a = _boss("schlickfresser"); a.brain = EnemyBrain.new(); a.add_child(a.brain); await _s(Musik.ATEM + 0.6); ok(Musik.boss == "boss_tier" and Musik.druck == 0, "Tier spielt"); a.hp = a.max_hp * 0.4; await _s(0.3); ok(Musik.druck == 2, "Ab halbem Leben voll")
	Musik.spiele("markt"); ok(Musik.boss == "" and Musik.jetzt == "markt" and Musik._pl != null and Musik._pl.playing, "Neu laden im selben Gebiet beendet das Bossstueck"); a.queue_free(); await _s(1.0); ok(get_node("/root/Musik").get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer and n.playing and n.stream is AudioStreamSynchronized).size() == 1, "Nur ein Stueck laeuft")
	fertig("MUSIK")
