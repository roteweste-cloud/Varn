extends Node
## Mitwachsende Musik: Gebiet und Kampf laufen gleichzeitig und taktgenau, nur ihre Lautstaerke aendert sich.
## Ein Boss reisst das ab: ein Schlag, ein Atemzug Stille, dann sein eigenes Stueck, das mit seinen Phasen waechst. Danach erst Ruhe, dann das Gebiet.
## Beim Gebietswechsel blenden zwei solche Buendel ineinander. In der taktischen Pause klingt alles gedaempft.
const STILL := -60.0
## Stuecke, die es noch nicht gibt, klingen solange nach einem verwandten Ort
const ERSATZ := {"karr": "watt", "treib": "kai", "sirr": "archiv", "umbra": "turm", "salm": "markt", "ansil": "watt", "nacht": "archiv", "schiff": "kai"}
const NUR_ALLEIN := ["titel", "flucht", "abspann"]
var jetzt := ""
var lage := 0   # 0 Erkundung, 1 Kampf, 2 Boss
const ATEM := 1.7        # vom Schlag bis zum ersten Ton des Bosses
const RUHE := 4.5        # Stille nach dem Sieg
const DRUCK := [STILL, -9.0, 0.0]   # Lautstaerke der Steigerung je Druck
var boss := ""           # Stueck, das gerade zu einem Boss gehoert, auch waehrend des Atemzugs davor
var druck := 0
var _wer: Actor
var _bp: AudioStreamPlayer
var _atem := 0.0
var _ruhe := 0.0
var _verloren := 0.0
var _mehr := STILL
var _pl: AudioStreamPlayer
var _alt: Array[AudioStreamPlayer] = []
var _db := [0.0, STILL]
var _nach := 0.0
var _pruef := 0.0
var _filter: AudioEffectLowPassFilter
var _dumpf := 20000.0

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n: String in ["Klang", "Musik"]:
		if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_filter = AudioEffectLowPassFilter.new(); _filter.cutoff_hz = _dumpf; AudioServer.add_bus_effect(AudioServer.get_bus_index("Musik"), _filter)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())   # volle Kaempfe uebersteuern nicht

static func _schicht(n: String) -> AudioStreamWAV:
	var st: AudioStreamWAV = load("res://audio/musik/%s.wav" % n); st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_begin = 0; st.loop_end = roundi(st.get_length() * st.mix_rate); return st

func spiele(n: String) -> void:
	if n == jetzt and boss == "" and _ruhe <= 0.0: return
	_boss_weg(); _ruhe = 0.0; jetzt = n; _beginne()
func _beginne() -> void:
	var n := jetzt if ResourceLoader.exists("res://audio/musik/%s.wav" % jetzt) else str(ERSATZ.get(jetzt, "kai")); lage = 0; _nach = 0.0
	if is_instance_valid(_pl): _alt.append(_pl)
	var b := AudioStreamSynchronized.new(); var li: Array = [n] if n in NUR_ALLEIN else [n, "kampf"]; b.stream_count = li.size()
	for i in li.size(): b.set_sync_stream(i, _schicht(li[i])); b.set_sync_stream_volume(i, 0.0 if i == 0 else STILL)
	_db = [0.0, STILL]; _pl = AudioStreamPlayer.new(); _pl.stream = b; _pl.bus = "Musik"; _pl.volume_db = -30.0; add_child(_pl); _pl.play()

func _lage() -> int:
	var l := 0
	for e: Node in get_tree().get_nodes_in_group("team1"):
		var a := e as Actor; if a == null or a.is_dead() or not a.alert or a.invuln > 100.0: continue
		if a.d.has("musik"): _wer = a; return 2
		l = 1
	return l

# --- Boss ---
func _boss_an(a: Actor) -> void:
	boss = a.d.musik; druck = 0; _atem = ATEM; _verloren = 0.0; _mehr = STILL; lage = 2
	if is_instance_valid(_pl): _pl.stop(); _pl.queue_free(); _pl = null   # kein Ausblenden: Die Musik reisst ab
	for p in _alt: p.queue_free()
	_alt.clear(); var h := AudioStreamPlayer.new(); h.stream = load("res://audio/musik/boss_schlag.wav"); h.bus = "Musik"; h.finished.connect(h.queue_free); add_child(h); h.play()
func _boss_los() -> void:
	var b := AudioStreamSynchronized.new(); b.stream_count = 2; b.set_sync_stream(0, _schicht(boss)); b.set_sync_stream(1, _schicht(boss + "_mehr")); b.set_sync_stream_volume(1, _mehr)
	_bp = AudioStreamPlayer.new(); _bp.stream = b; _bp.bus = "Musik"; add_child(_bp); _bp.play()
func _boss_weg() -> void:
	if is_instance_valid(_bp): var p := _bp; var tw := create_tween(); tw.tween_property(p, "volume_db", -50.0, 0.7).set_ease(Tween.EASE_IN); tw.tween_callback(p.queue_free)
	_bp = null; _wer = null; boss = ""; druck = 0
## Wie bedraengt der Kampf klingt: 0 bis 2, aus den Phasen des Bosses oder ab halbem Leben. -1: Er schweigt, der Kampf ruht. -2: vorbei
func _druck() -> int:
	if not is_instance_valid(_wer) or _wer.is_dead() or not _wer.is_inside_tree(): return -2
	if _wer.brain != null and _wer.brain.has_method("druck"): return _wer.brain.druck()
	return -2 if _wer.brain == null else (2 if _wer.hp <= _wer.max_hp * 0.5 else 0)
func _boss_laeuft(d: float) -> void:
	var w := _druck(); _verloren = 0.0 if w > -2 and _wer.alert else _verloren + d
	if w == -2 or _verloren > 3.0: _boss_weg(); _ruhe = RUHE; return
	if w >= 0: druck = maxi(druck, w)
	if _atem > 0.0:
		_atem -= d; if _atem <= 0.0: _boss_los()
		return
	var b := _bp.stream as AudioStreamSynchronized; var z: float = DRUCK[druck]; _bp.volume_db = move_toward(_bp.volume_db, -17.0 if w == -1 else 0.0, d * (14.0 if w == -1 else 40.0))
	if _mehr < z: _mehr = minf(maxf(_mehr, -22.0) + d * 9.0, z); b.set_sync_stream_volume(1, _mehr)

func _process(d: float) -> void:
	d = minf(d, 0.1)
	for p in _alt.duplicate():
		p.volume_db -= d * 16.0
		if p.volume_db < -44.0: _alt.erase(p); p.queue_free()
	var dumpf := 900.0 if Game.tactical else (3200.0 if Game.menu_open else 20000.0)
	if not is_equal_approx(_dumpf, dumpf): _dumpf = exp(move_toward(log(_dumpf), log(dumpf), d * 9.0)); _filter.cutoff_hz = _dumpf
	if boss != "": _boss_laeuft(d); return
	if _ruhe > 0.0:
		_ruhe -= d; if _ruhe <= 0.0: _beginne()
		return
	if not is_instance_valid(_pl): return
	_pl.volume_db = move_toward(_pl.volume_db, 0.0, d * 20.0)
	if jetzt in NUR_ALLEIN: return
	_pruef -= d; _nach -= d
	if _pruef <= 0.0:
		_pruef = 0.25; var n := _lage()
		if n == 2: _boss_an(_wer); return
		if n >= lage and n > 0: lage = n; _nach = 3.0    # nach dem Kampf drei Sekunden ausklingen lassen
		elif _nach <= 0.0: lage = n
	var ziel: Array = [[0.0, STILL], [-5.0, 0.0]][lage]; var b := _pl.stream as AudioStreamSynchronized
	for i in 2:
		var z: float = ziel[i]; if is_equal_approx(_db[i], z): continue
		if z > _db[i]: _db[i] = minf(maxf(_db[i], -26.0) + d * 30.0, z)
		else: _db[i] = maxf(_db[i] - d * (9.0 if _db[i] > -24.0 else 40.0), z)
		b.set_sync_stream_volume(i, _db[i])
