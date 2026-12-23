class_name Sfx
## Spielt selbst erzeugte Klaenge mit leichter Tonhoehenstreuung.
static var _last := {}
static func _stream(n: String) -> AudioStream:
	var p := "res://audio/%s.wav" % n
	return load(p) if ResourceLoader.exists(p) else null

static func play(n: String, at: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -999)) < 45: return
	_last[n] = now
	var s := _stream(n); if s == null: return
	var tree := Engine.get_main_loop() as SceneTree
	if tree.current_scene == null: return
	var pl := AudioStreamPlayer3D.new()
	pl.stream = s; pl.pitch_scale = randf_range(0.92, 1.08); pl.unit_size = 14.0; pl.max_db = 0.0; pl.bus = "Klang"
	pl.volume_db = -16.0 if n == "schritt" else -4.0
	tree.current_scene.add_child(pl); pl.global_position = at; pl.finished.connect(pl.queue_free); pl.play()

static func ui(n: String) -> void:
	var s := _stream("ui_" + n); if s == null: return
	var tree := Engine.get_main_loop() as SceneTree
	var pl := AudioStreamPlayer.new(); pl.stream = s; pl.volume_db = -12.0; pl.bus = "Klang"; pl.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(pl); pl.finished.connect(pl.queue_free); pl.play()
