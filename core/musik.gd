extends Node
## Mitwachsende Musik: Gebiet, Kampf und Boss laufen gleichzeitig und taktgenau, nur ihre Lautstaerke aendert sich.
## Beim Gebietswechsel blenden zwei solche Buendel ineinander. In der taktischen Pause klingt alles gedaempft.
const STILL := -60.0
const NUR_ALLEIN := ["titel", "flucht", "abspann"]
var jetzt := ""
var lage := 0   # 0 Erkundung, 1 Kampf, 2 Boss
var _pl: AudioStreamPlayer
var _alt: Array[AudioStreamPlayer] = []
var _db := [0.0, STILL, STILL]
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
	if n == jetzt: return
	jetzt = n; lage = 0; _nach = 0.0
	if is_instance_valid(_pl): _alt.append(_pl)
	var b := AudioStreamSynchronized.new(); var li: Array = [n] if n in NUR_ALLEIN else [n, "kampf", "boss"]; b.stream_count = li.size()
	for i in li.size(): b.set_sync_stream(i, _schicht(li[i])); b.set_sync_stream_volume(i, 0.0 if i == 0 else STILL)
	_db = [0.0, STILL, STILL]; _pl = AudioStreamPlayer.new(); _pl.stream = b; _pl.bus = "Musik"; _pl.volume_db = -30.0; add_child(_pl); _pl.play()

func _lage() -> int:
	var l := 0
	for e: Node in get_tree().get_nodes_in_group("team1"):
		var a := e as Actor; if a == null or a.is_dead() or not a.alert or a.invuln > 100.0: continue
		if a.d.get("boss", false): return 2
		l = 1
	return l

func _process(d: float) -> void:
	d = minf(d, 0.1)
	for p in _alt.duplicate():
		p.volume_db -= d * 16.0
		if p.volume_db < -44.0: _alt.erase(p); p.queue_free()
	if not is_instance_valid(_pl): return
	_pl.volume_db = move_toward(_pl.volume_db, 0.0, d * 20.0)
	var dumpf := 900.0 if Game.tactical else (3200.0 if Game.menu_open else 20000.0)
	if not is_equal_approx(_dumpf, dumpf): _dumpf = exp(move_toward(log(_dumpf), log(dumpf), d * 9.0)); _filter.cutoff_hz = _dumpf
	if jetzt in NUR_ALLEIN: return
	_pruef -= d; _nach -= d
	if _pruef <= 0.0:
		_pruef = 0.25; var n := _lage()
		if n >= lage and n > 0: lage = n; _nach = 3.0    # nach dem Kampf drei Sekunden ausklingen lassen
		elif _nach <= 0.0: lage = n
	var ziel: Array = [[0.0, STILL, STILL], [-5.0, 0.0, STILL], [-14.0, -1.5, 0.0]][lage]; var b := _pl.stream as AudioStreamSynchronized
	for i in 3:
		var z: float = ziel[i]; if is_equal_approx(_db[i], z): continue
		if z > _db[i]: _db[i] = minf(maxf(_db[i], -26.0) + d * 30.0, z)
		else: _db[i] = maxf(_db[i] - d * (9.0 if _db[i] > -24.0 else 40.0), z)
		b.set_sync_stream_volume(i, _db[i])
