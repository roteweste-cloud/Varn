extends Node
## Globaler Zustand: Eingabe, taktische Pause, Trefferstopp, Ereignisse.
signal tactical_changed(on: bool)
signal message(text: String, color: Color)
signal damage_shown(pos: Vector3, amount: int, kind: String)
signal party_wiped
signal area_cleared
signal leer(slot: String)

const ACTIONS := {
	"move_left": [KEY_A, "LX-"], "move_right": [KEY_D, "LX+"], "move_up": [KEY_W, "LY-"], "move_down": [KEY_S, "LY+"],
	"aim_left": [null, "RX-"], "aim_right": [null, "RX+"], "aim_up": [null, "RY-"], "aim_down": [null, "RY+"],
	"attack": ["M1", JOY_BUTTON_X], "core": ["M2", JOY_BUTTON_Y], "dodge": [KEY_SHIFT, JOY_BUTTON_B], "interact": [KEY_F, JOY_BUTTON_A, KEY_ENTER],
	"skill1": [KEY_1, JOY_BUTTON_RIGHT_SHOULDER], "skill2": [KEY_2, "RT"], "skill3": [KEY_3, "LT"], "ult": [KEY_4], "tactical": [KEY_SPACE, JOY_BUTTON_LEFT_SHOULDER],
	"target_next": [KEY_TAB, JOY_BUTTON_RIGHT_STICK], "member1": [KEY_F1], "member2": [KEY_F2], "member3": [KEY_F3], "member4": [KEY_F4], "member5": [KEY_F5], "member6": [KEY_F6],
	"member_prev": [null, JOY_BUTTON_DPAD_UP], "member_next": [null, JOY_BUTTON_DPAD_DOWN], "trank": [KEY_Q, JOY_BUTTON_DPAD_RIGHT], "formation": [KEY_G, JOY_BUTTON_DPAD_LEFT], "menu": [KEY_ESCAPE, JOY_BUTTON_START],
	"stats": [KEY_F10], "gruppe": [KEY_C, JOY_BUTTON_BACK],
	"tab_l": [KEY_Q, JOY_BUTTON_LEFT_SHOULDER], "tab_r": [KEY_E, JOY_BUTTON_RIGHT_SHOULDER], "fig_l": [KEY_PAGEUP, "LT"], "fig_r": [KEY_PAGEDOWN, "RT"], "m_x": [KEY_X, JOY_BUTTON_X], "m_y": [KEY_V, JOY_BUTTON_Y],
	"ui_l": [KEY_LEFT, JOY_BUTTON_DPAD_LEFT], "ui_r": [KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT], "ui_o": [KEY_UP, JOY_BUTTON_DPAD_UP], "ui_u": [KEY_DOWN, JOY_BUTTON_DPAD_DOWN],
}
var tactical := false:
	set(v):
		if v == tactical: return
		tactical = v
		get_tree().paused = v or menu_open
		tactical_changed.emit(v)
var menu_open := false:
	set(v):
		menu_open = v
		get_tree().paused = v or tactical
## Gespraech laeuft: Welt lebt weiter, niemand handelt.
var talking := false
var using_pad := false
var shake := 0.0
var _stop_until := 0

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in ACTIONS:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, 0.22)
		for b: Variant in ACTIONS[a]:
			var e := _event(b)
			if e: InputMap.action_add_event(a, e)

## 3D-Bild hoechstens mit rund 1,1 Mio. Pixeln rechnen (Deck: 1280x800 = volle Schaerfe), Oberflaeche bleibt scharf.
const PIXEL_BUDGET := 1_100_000.0
static func render_scale(size: Vector2i) -> float:
	return clampf(sqrt(PIXEL_BUDGET / maxf(float(size.x) * size.y, 1.0)), 0.35, 1.0)

## Grafik: Scharf rechnet voll, Fluessig mit 85 % und Nachschaerfung, Automatisch senkt nur bei Bedarf.
const GRAFIK := ["Automatisch", "Scharf", "Flüssig"]
const SPAR := 0.85
var grafik := 0
var gesenkt := false
var _gpu: Array[float] = []
func _ready() -> void:
	var c := ConfigFile.new()
	if c.load("user://einstellungen.cfg") == OK and not "--bot" in OS.get_cmdline_user_args():
		grafik = clampi(int(c.get_value("bild", "grafik", 0)), 0, 2); Engine.max_fps = 40 if int(c.get_value("bild", "fps", 0)) == 40 else 0; zeige_leistung = bool(c.get_value("bild", "anzeige", false))
	RenderingServer.viewport_set_measure_render_time(get_window().get_viewport_rid(), true)
	get_window().size_changed.connect(bild_anpassen); bild_anpassen()

func bild_anpassen() -> void:
	var w := get_window(); var s := render_scale(w.size) * (SPAR if grafik == 2 or (grafik == 0 and gesenkt) else 1.0)
	w.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	w.scaling_3d_scale = s

func einstellen(g: int, fps: int, anzeige: bool) -> void:
	grafik = g; Engine.max_fps = fps; zeige_leistung = anzeige; gesenkt = false; _gpu.clear(); bild_anpassen()
	if Save.ordner != "user://": return   # Tests und Bot lassen die echten Einstellungen in Ruhe
	var c := ConfigFile.new(); c.set_value("bild", "grafik", g); c.set_value("bild", "fps", fps); c.set_value("bild", "anzeige", anzeige); c.save("user://einstellungen.cfg")

## Braucht die Grafik ueber rund 4 s im Mittel mehr als 16 ms, wird einmal gesenkt. Ein Bildwechsel, kein Pendeln.
func _beobachte() -> void:
	if grafik != 0 or gesenkt or Engine.max_fps == 40 or talking or menu_open: return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_window().get_viewport_rid()); if g <= 0.0: return
	_gpu.append(g)
	if _gpu.size() < 240: return
	_gpu.sort(); gesenkt = _gpu[120] > 16.0; _gpu.clear()
	if gesenkt: bild_anpassen()

func _event(b: Variant) -> InputEvent:
	if b == null: return null
	if b is String:
		if b == "M1" or b == "M2":
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT if b == "M1" else MOUSE_BUTTON_RIGHT
			return mb
		var j := InputEventJoypadMotion.new()
		var axes := {"LX": JOY_AXIS_LEFT_X, "LY": JOY_AXIS_LEFT_Y, "RX": JOY_AXIS_RIGHT_X, "RY": JOY_AXIS_RIGHT_Y, "LT": JOY_AXIS_TRIGGER_LEFT, "RT": JOY_AXIS_TRIGGER_RIGHT}
		j.axis = axes[(b as String).substr(0, 2)]
		j.axis_value = -1.0 if (b as String).ends_with("-") else 1.0
		return j
	if int(b) >= KEY_SPACE:
		var k := InputEventKey.new()
		k.physical_keycode = b
		return k
	var jb := InputEventJoypadButton.new()
	jb.button_index = b
	return jb

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): using_pad = true
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0): using_pad = false

func hit_stop(ms: int, scale := 0.06) -> void:
	if DisplayServer.get_name() == "headless": return
	_stop_until = maxi(_stop_until, Time.get_ticks_msec() + ms)
	Engine.time_scale = scale

var zeige_leistung := false
## Die Welt traegt vorher die Position der Gruppe ein.
var vor_speichern := Callable()
func speichere(p: String) -> bool:
	if vor_speichern.is_valid(): vor_speichern.call()
	return Save.schreiben(p)
var _beide := false
func _process(_d: float) -> void:
	_beobachte()
	# Beide Sticks zugleich gedrueckt = Ultimative
	var b := Input.get_connected_joypads().any(func(j: int) -> bool: return Input.is_joy_button_pressed(j, JOY_BUTTON_LEFT_STICK) and Input.is_joy_button_pressed(j, JOY_BUTTON_RIGHT_STICK))
	if b != _beide:
		_beide = b
		if b: Input.action_press("ult")
		else: Input.action_release("ult")
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= _stop_until: Engine.time_scale = 1.0
	shake = move_toward(shake, 0.0, get_process_delta_time() * 1.6)

func _notification(what: int) -> void:
	# Standby auf dem Deck oder Fensterwechsel: Spiel anhalten.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not OS.has_feature("editor") and not "--bot" in OS.get_cmdline_user_args(): tactical = true
