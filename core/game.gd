extends Node
## Globaler Zustand: Eingabe, taktische Pause, Trefferstopp, Ereignisse.
signal tactical_changed(on: bool)
signal message(text: String, color: Color)
signal damage_shown(pos: Vector3, amount: int, kind: String)
signal party_wiped
signal area_cleared

const ACTIONS := {
	"move_left": [KEY_A, "LX-"], "move_right": [KEY_D, "LX+"], "move_up": [KEY_W, "LY-"], "move_down": [KEY_S, "LY+"],
	"aim_left": [null, "RX-"], "aim_right": [null, "RX+"], "aim_up": [null, "RY-"], "aim_down": [null, "RY+"],
	"attack": ["M1", JOY_BUTTON_X], "core": ["M2", JOY_BUTTON_Y], "dodge": [KEY_SHIFT, JOY_BUTTON_B], "interact": [KEY_F, JOY_BUTTON_A],
	"skill1": [KEY_1, JOY_BUTTON_RIGHT_SHOULDER], "skill2": [KEY_2, "RT"], "tactical": [KEY_SPACE, JOY_BUTTON_LEFT_SHOULDER],
	"target_next": [KEY_TAB, "LT"], "member1": [KEY_F1, JOY_BUTTON_DPAD_UP], "member2": [KEY_F2, JOY_BUTTON_DPAD_RIGHT],
	"member3": [KEY_F3, JOY_BUTTON_DPAD_DOWN], "formation": [KEY_G, JOY_BUTTON_DPAD_LEFT], "menu": [KEY_ESCAPE, JOY_BUTTON_START],
	"stats": [KEY_F10, JOY_BUTTON_BACK],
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

func _ready() -> void:
	var w := get_window()
	var fit := func() -> void:
		var s := render_scale(w.size)
		w.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
		w.scaling_3d_scale = s
	w.size_changed.connect(fit); fit.call()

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
	if b >= KEY_SPACE:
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
	_stop_until = maxi(_stop_until, Time.get_ticks_msec() + ms)
	Engine.time_scale = scale

func _process(_d: float) -> void:
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= _stop_until: Engine.time_scale = 1.0
	shake = move_toward(shake, 0.0, get_process_delta_time() * 1.6)

func _notification(what: int) -> void:
	# Standby auf dem Deck oder Fensterwechsel: Spiel anhalten.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not OS.has_feature("editor") and not "--bot" in OS.get_cmdline_user_args(): tactical = true
