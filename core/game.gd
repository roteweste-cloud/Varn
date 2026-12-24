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
	"m_klick": ["M1"], "zoom": [KEY_Z, JOY_BUTTON_LEFT_STICK], "stats": [KEY_F10], "karte": [KEY_M], "gruppe": [KEY_C, JOY_BUTTON_BACK],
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
var _pad_zeit := -9999
var shake := 0.0
var _stop_until := 0

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lies_tasten(); wende_tasten_an()

## Frei belegbar. ult am Controller bleibt auf beiden Sticks, die Laufrichtung dort auf dem linken Stick.
const BELEGBAR := ["attack", "core", "skill1", "skill2", "skill3", "ult", "dodge", "tactical", "interact", "target_next", "trank", "formation", "zoom", "gruppe", "karte", "menu", "move_up", "move_down", "move_left", "move_right"]
const NUR_TASTATUR := ["ult", "karte", "move_up", "move_down", "move_left", "move_right"]
## Eigene Belegung: Aktion -> [Taste oder null, Knopf oder null]. Nur Abweichungen vom Standard stehen hier.
var eigene := {}
func belegt(a: String, pad: bool) -> Variant:
	var i := 1 if pad else 0; var e: Array = eigene.get(a, [null, null])
	if e[i] != null: return e[i]
	return ACTIONS[a][i] if ACTIONS[a].size() > i else null
func wende_tasten_an() -> void:
	for a: String in ACTIONS:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a, 0.22)
		for b: Variant in [belegt(a, false), belegt(a, true)] + (ACTIONS[a] as Array).slice(2):
			var e := _event(b); if e: InputMap.action_add_event(a, e)
## Neue Belegung. War die Taste schon vergeben, tauschen beide Aktionen. Gibt die getauschte Aktion zurueck.
func belege(a: String, pad: bool, code: Variant) -> String:
	var i := 1 if pad else 0; var alt: Variant = belegt(a, pad); var tausch := ""
	if typeof(alt) == typeof(code) and alt == code: return ""
	for q: String in BELEGBAR:
		if q == a or (pad and q in NUR_TASTATUR): continue
		var v: Variant = belegt(q, pad); if typeof(v) == typeof(code) and v == code: tausch = q
	for q: Array in [[a, code]] + ([[tausch, alt]] if tausch != "" else []):
		var e: Array = eigene.get(q[0], [null, null]).duplicate(); e[i] = q[1]
		if typeof(ACTIONS[q[0]][i]) == typeof(q[1]) and ACTIONS[q[0]][i] == q[1]: e[i] = null
		if e == [null, null]: eigene.erase(q[0])
		else: eigene[q[0]] = e
	wende_tasten_an(); sichere(); return tausch
func tasten_zurueck() -> void: eigene.clear(); wende_tasten_an(); sichere()
## Uebersetzt eine Eingabe in den Code der Belegung, null wenn sie sich nicht eignet
static func code_von(e: InputEvent, pad: bool) -> Variant:
	if pad:
		if e is InputEventJoypadButton and e.pressed: return int(e.button_index)
		if e is InputEventJoypadMotion and e.axis_value > 0.6: return {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}.get(e.axis)
		return null
	if e is InputEventMouseButton and e.pressed: return {MOUSE_BUTTON_LEFT: "M1", MOUSE_BUTTON_RIGHT: "M2", MOUSE_BUTTON_MIDDLE: "M3", MOUSE_BUTTON_XBUTTON1: "M4", MOUSE_BUTTON_XBUTTON2: "M5"}.get(e.button_index)
	if e is InputEventKey and e.pressed and not e.echo: return int(e.physical_keycode) if e.physical_keycode >= KEY_SPACE else null
	return null
static func gueltig(a: String, pad: bool, v: Variant) -> bool:
	if not a in BELEGBAR or (pad and a in NUR_TASTATUR): return false
	return v in ["LT", "RT"] or (v is int and v >= 0 and v < 32) if pad else (v is int and v >= KEY_SPACE) or v in ["M1", "M2", "M3", "M4", "M5"]
func _echt() -> bool: return not "--bot" in OS.get_cmdline_user_args() and Save.ordner == "user://"
func _lies_tasten() -> void:
	var c := ConfigFile.new(); if not _echt() or c.load("user://einstellungen.cfg") != OK or not c.has_section("tasten"): return
	for a: String in c.get_section_keys("tasten"):
		var v: Variant = c.get_value("tasten", a); if not v is Array or (v as Array).size() != 2: continue
		var e := [null, null]; for i in 2: if v[i] != null and gueltig(a, i == 1, v[i]): e[i] = v[i]
		if e != [null, null]: eigene[a] = e

## Lautstaerke 0 bis 10 fuer Musik und Klaenge
var laut := {"Musik": 7, "Klang": 8}
func stelle_laut(bus: String, v: int) -> void:
	laut[bus] = clampi(v, 0, 10); _laut_an(); sichere()
func _laut_an() -> void:
	for b: String in laut:
		var i := AudioServer.get_bus_index(b); if i < 0: continue
		AudioServer.set_bus_mute(i, int(laut[b]) == 0); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(laut[b]) / 8.0, 0.01)) * 1.25)

## 3D-Bild hoechstens mit rund 1,1 Mio. Pixeln rechnen (Deck: 1280x800 = volle Schaerfe), Oberflaeche bleibt scharf.
const PIXEL_BUDGET := 1_100_000.0
static func render_scale(size: Vector2i) -> float:
	return clampf(sqrt(PIXEL_BUDGET / maxf(float(size.x) * size.y, 1.0)), 0.35, 1.0)

## Grafik: Scharf rechnet voll, Fluessig mit 85 % und Nachschaerfung, Automatisch senkt nur bei Bedarf.
const GRAFIK := ["Automatisch", "Scharf", "Flüssig"]
const SPAR := 0.85
var grafik := 0
var gesenkt := false
## Zweite Sparstufe: ohne Umgebungsschatten, Lampenschatten und zweite Nebelschicht. Gebiete hoeren auf bild_geaendert.
var schlank := false
signal bild_geaendert
## Abstand der Kamera und Massstab der Minimap (Bildpunkte je Meter). Mausrad stufenlos, Taste in drei Stufen
const NAH := 10.8
const WEIT := 20.0
const KAMERA := [["nah", 10.8], ["mittel", 14.5], ["weit", 20.0]]
const MINIKARTE := [["nah", 8.5], ["mittel", 5.6], ["weit", 3.0]]
signal kamera_geaendert
var kamera := 14.5
var minikarte := 5.6
func stelle_kamera(v: float) -> void:
	kamera = clampf(v, NAH, WEIT); kamera_geaendert.emit(); _spaeter()
func stelle_minikarte(v: float) -> void: minikarte = clampf(v, 2.4, 9.5); _spaeter()
static func stufe_von(li: Array, v: float) -> int:
	var b := 0
	for i in li.size(): if absf(float(li[i][1]) - v) < absf(float(li[b][1]) - v): b = i
	return b
## Beim Drehen am Rad erst sichern, wenn Ruhe ist
var _sichern_in := -1.0
func _spaeter() -> void: _sichern_in = 1.0
## Vollbild ist nur unter Windows waehlbar, auf dem Deck gilt es immer. Umschalten auch mit F11 oder Alt+Eingabe.
var vollbild := true
static func fenster_waehlbar() -> bool: return OS.has_feature("windows")
func stelle_vollbild(an: bool) -> void:
	vollbild = an; _fenster_an(); sichere()
func _fenster_an() -> void:
	if not fenster_waehlbar() or DisplayServer.get_name() == "headless": return
	var w := get_window(); w.min_size = Vector2i(960, 600)
	if vollbild: w.mode = Window.MODE_FULLSCREEN; return
	if w.mode != Window.MODE_FULLSCREEN: return
	w.mode = Window.MODE_WINDOWED; var platz := DisplayServer.screen_get_usable_rect(w.current_screen)
	w.size = Vector2i(Vector2(1280, 800) * minf(1.0, minf(platz.size.x * 0.95 / 1280.0, platz.size.y * 0.9 / 800.0))); w.position = platz.position + (platz.size - w.size) / 2
## Beim Start nach einer neuen Version sehen (core/update.gd)
var update_suchen := true
var _gpu: Array[float] = []
func _ready() -> void:
	var c := ConfigFile.new()
	if c.load("user://einstellungen.cfg") == OK and not "--bot" in OS.get_cmdline_user_args():
		grafik = clampi(int(c.get_value("bild", "grafik", 0)), 0, 2); Engine.max_fps = 40 if int(c.get_value("bild", "fps", 0)) == 40 else 0; zeige_leistung = bool(c.get_value("bild", "anzeige", false)); vollbild = bool(c.get_value("bild", "vollbild", true)); update_suchen = bool(c.get_value("update", "suchen", true)); kamera = clampf(float(c.get_value("bild", "kamera", kamera)), NAH, WEIT); minikarte = clampf(float(c.get_value("bild", "minikarte", minikarte)), 2.4, 9.5)
		for b: String in laut: laut[b] = clampi(int(c.get_value("ton", b, laut[b])), 0, 10)
	if "--zoom" in OS.get_cmdline_user_args(): var a := OS.get_cmdline_user_args(); kamera = float(a[a.find("--zoom") + 1])
	_laut_an.call_deferred()
	if _echt() and OS.has_feature("template"): _fenster_an()
	RenderingServer.viewport_set_measure_render_time(get_window().get_viewport_rid(), true)
	get_window().size_changed.connect(bild_anpassen); bild_anpassen()

## In gemalten Kulissen kostet die Landschaft fast nichts: Figuren in voller Schaerfe mit Kantenglaettung
var kulisse := false:
	set(v): kulisse = v; _einlauf = 14.0 if v else 0.0; _gpu.clear(); bild_anpassen()
var _einlauf := 0.0   # so lange braucht die Grafikkarte nach dem Laden, bis sie hochtaktet. Vorher taeuscht die Messung
func bild_anpassen() -> void:
	var w := get_window(); var s := render_scale(w.size) * (SPAR if grafik == 2 or (grafik == 0 and gesenkt) else 1.0)
	if kulisse: s = 0.8 if ist_schlank() else 1.0
	w.msaa_3d = Viewport.MSAA_DISABLED if not kulisse else (Viewport.MSAA_2X if grafik == 2 or (grafik == 0 and gesenkt) else Viewport.MSAA_4X)
	w.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if kulisse else Viewport.SCREEN_SPACE_AA_FXAA
	w.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	w.scaling_3d_scale = s; bild_geaendert.emit()
func ist_schlank() -> bool: return grafik == 2 or (grafik == 0 and schlank)

func einstellen(g: int, fps: int, anzeige: bool) -> void:
	grafik = g; Engine.max_fps = fps; zeige_leistung = anzeige; gesenkt = false; schlank = false; _gpu.clear(); bild_anpassen(); sichere()
func sichere() -> void:
	if not _echt(): return   # Tests und Bot lassen die echten Einstellungen in Ruhe
	var c := ConfigFile.new(); c.set_value("bild", "grafik", grafik); c.set_value("bild", "fps", Engine.max_fps); c.set_value("bild", "anzeige", zeige_leistung); c.set_value("bild", "vollbild", vollbild); c.set_value("update", "suchen", update_suchen); c.set_value("bild", "kamera", snappedf(kamera, 0.1)); c.set_value("bild", "minikarte", snappedf(minikarte, 0.1))
	for b: String in laut: c.set_value("ton", b, laut[b])
	for a: String in eigene: c.set_value("tasten", a, eigene[a])
	c.save("user://einstellungen.cfg")

## Braucht die Grafik ueber rund 4 s im Mittel mehr als 16 ms, wird gesenkt: erst die Schaerfe, dann die Schatten. Kein Pendeln zurueck.
func _beobachte() -> void:
	if grafik != 0 or schlank or Engine.max_fps == 40 or talking or menu_open: return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_window().get_viewport_rid()); if g <= 0.0: return
	if _einlauf > 0.0: _einlauf -= get_process_delta_time(); return
	_gpu.append(g)
	if _gpu.size() < 240: return
	_gpu.sort(); var zu_viel := _gpu[120] > 15.5; _gpu.clear()
	if not zu_viel: return
	if gesenkt: schlank = true
	gesenkt = true; bild_anpassen()

func _event(b: Variant) -> InputEvent:
	if b == null: return null
	if b is String:
		if (b as String).begins_with("M"):
			var mb := InputEventMouseButton.new()
			mb.button_index = {"M1": MOUSE_BUTTON_LEFT, "M2": MOUSE_BUTTON_RIGHT, "M3": MOUSE_BUTTON_MIDDLE, "M4": MOUSE_BUTTON_XBUTTON1, "M5": MOUSE_BUTTON_XBUTTON2}[b]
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
	if fenster_waehlbar() and e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		stelle_vollbild(not vollbild); get_viewport().set_input_as_handled(); return
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): using_pad = true; _pad_zeit = Time.get_ticks_msec()
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0 and Time.get_ticks_msec() - _pad_zeit > 1200): using_pad = false   # Trackpad gilt als Maus, aber nicht beim blossen Streifen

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
	if _sichern_in > 0.0: _sichern_in -= get_process_delta_time(); if _sichern_in <= 0.0: sichere()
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
