extends Node
## Input astratto: tastiera/mouse, gamepad e touch confluiscono qui. Il gameplay legge solo questo nodo.
signal device_changed(dev: String)

var buffer := .13  ## da balance.json, scorre in tempo di gioco non rallentato e si ferma durante gli arresti d'impatto
var _clk := 0.0
const CAM_YAW := PI / 4  ## la visuale è ruotata di 45°: gli input a schermo diventano direzioni nel mondo
const ACTIONS := {
	"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D],
	"attack": [-MOUSE_BUTTON_LEFT, "b2"], "skill1": [-MOUSE_BUTTON_RIGHT, "a5"], "skill2": [KEY_Q, "b3"], "skill3": [KEY_E, "b1"], "ult": [KEY_R, "a4"],
	"dodge": [KEY_SPACE, "b0"], "sprint": [KEY_SHIFT, "b7"], "interact": [KEY_F, "b10"], "potion1": [KEY_1, "b13"], "potion2": [KEY_2, "b14"],
	"inventory": [KEY_I, "b11"], "character": [KEY_C], "tree": [KEY_K, "b12"], "map": [KEY_M, "b4"], "minimap": [KEY_TAB, "b9"], "pause": [KEY_ESCAPE, "b6"],
	"zoom_in": [-MOUSE_BUTTON_WHEEL_UP], "zoom_out": [-MOUSE_BUTTON_WHEEL_DOWN],
}
const COMBAT := ["attack", "skill1", "skill2", "skill3", "ult", "dodge", "interact", "potion1", "potion2"]
var dev := "touch" if Settings.mobile else "kbm"
var pad_ps := false
var enabled := true  ## falso quando un menu è aperto
var t_move := Vector2.ZERO  ## scritto dal joystick virtuale
var t_held := {}
var t_aim := {}  ## azione -> Vector2 (mira manuale touch)
var bot := {}  ## input sintetico per i test automatici
var _buf := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	buffer = DB.bal.combat.buffer
	for a in ACTIONS:
		rebuild(a)
	for q in [["ui_accept", "b0"], ["ui_cancel", "b1"], ["ui_up", "b11"], ["ui_down", "b12"], ["ui_left", "b13"], ["ui_right", "b14"]]:
		var e := make_event(q[1])
		if not InputMap.action_has_event(q[0], e):
			InputMap.action_add_event(q[0], e)
	Input.joy_connection_changed.connect(func(_i, _c): _pad_type())

func rebuild(a: String) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, .4)
	InputMap.action_erase_events(a)
	var binds: Array = ACTIONS[a].duplicate()
	if Settings.v.keys.has(a):
		binds[0] = int(Settings.v.keys[a])
	for b in binds:
		InputMap.action_add_event(a, make_event(b))

static func make_event(b) -> InputEvent:
	if b is String:
		if b[0] == "b":
			var e := InputEventJoypadButton.new()
			e.button_index = int(b.substr(1))
			e.device = -1
			return e
		var m := InputEventJoypadMotion.new()
		m.axis = int(b.substr(1))
		m.axis_value = 1.0
		m.device = -1
		return m
	if b < 0:
		var e := InputEventMouseButton.new()
		e.button_index = -b
		e.device = InputEvent.DEVICE_ID_MOUSE  # solo il mouse vero: sul touch il primo dito genera anche un finto clic sinistro (serve ai menu), che non deve attaccare
		return e
	var k := InputEventKey.new()
	k.physical_keycode = b
	k.device = -1
	return k

func rebind(a: String, code: int) -> void:
	for o in ACTIONS:
		if o != a and key_of(o) == code:
			Settings.v.keys[o] = key_of(a)
			rebuild(o)
	Settings.v.keys[a] = code
	rebuild(a)
	Settings.save()
	Settings.changed.emit()

func key_of(a: String) -> int:
	return int(Settings.v.keys.get(a, ACTIONS[a][0] if ACTIONS[a][0] is int else 0))

func label(a: String) -> String:
	if dev == "pad":
		for b in ACTIONS[a]:
			if b is String:
				var X := {"b0": ["A", "✕"], "b1": ["B", "○"], "b2": ["X", "□"], "b3": ["Y", "△"], "b4": ["View", "Share"], "b6": ["Menu", "Opt"], "b7": ["LS", "L3"], "b9": ["LB", "L1"], "b10": ["RB", "R1"], "b11": ["▲", "▲"], "b12": ["▼", "▼"], "b13": ["◀", "◀"], "b14": ["▶", "▶"], "a4": ["LT", "L2"], "a5": ["RT", "R2"]}
				return X[b][1 if pad_ps else 0]
	var k := key_of(a)
	if k < 0:
		return {-1: "LMB", -2: "RMB", -3: "MMB", -4: "Wh+", -5: "Wh-"}.get(k, "M%d" % -k)
	return {KEY_SPACE: DB.u("key_space"), KEY_SHIFT: "Shift", KEY_ESCAPE: "Esc", KEY_TAB: "Tab"}.get(k, OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" else k))

func _pad_type() -> void:
	for i in Input.get_connected_joypads():
		var n := Input.get_joy_name(i).to_lower()
		pad_ps = "ps" in n or "dual" in n or "sony" in n

func set_dev(n: String) -> void:
	if n == dev:
		return
	dev = n
	_pad_type()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if n == "pad" else Input.MOUSE_MODE_VISIBLE
	device_changed.emit(n)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		set_dev("touch")
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .5):
		set_dev("pad")
	elif e is InputEventKey or (e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION) or (e is InputEventMouseMotion and e.relative.length() > 3 and e.device != InputEvent.DEVICE_ID_EMULATION):
		# sul telefono conta solo una tastiera vera: "indietro" e volume arrivano come tasti ma non devono togliere i comandi touch
		if not Settings.mobile or (e is InputEventKey and not e.keycode in [KEY_NONE, KEY_BACK, KEY_MENU, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]):
			set_dev("kbm")

func _unhandled_input(e: InputEvent) -> void:
	if not enabled:
		return
	for a in COMBAT:
		if e.is_action_pressed(a) and not e.is_echo():
			press(a)

func _process(dt: float) -> void:
	if VFX._stop <= 0:
		_clk += dt / maxf(Engine.time_scale, .05)

func press(a: String) -> void:
	_buf[a] = _clk
func peek(a: String) -> bool:
	return enabled and _buf.has(a) and _clk - _buf[a] < buffer
func consume(a: String) -> void:
	_buf.erase(a)
func clear() -> void:
	_buf.clear()
	t_held.clear()
	t_move = Vector2.ZERO
func held(a: String) -> bool:
	return enabled and (t_held.get(a, false) or bot.get(a, false) or (Input.is_action_pressed(a) and (dev != "kbm" or key_of(a) > 0 or get_viewport().gui_get_hovered_control() == null)))

func move() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	if bot.has("move"):
		return bot.move
	return _move().rotated(-CAM_YAW)

func _move() -> Vector2:
	if t_move != Vector2.ZERO:
		return t_move
	var k := Input.get_vector("left", "right", "up", "down")
	if k != Vector2.ZERO:
		return k.limit_length()
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	return j.limit_length() if j.length() > Settings.v.pad_dead else Vector2.ZERO

func stick_aim() -> Vector2:
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	return j.normalized().rotated(-CAM_YAW) if j.length() > maxf(.3, Settings.v.pad_dead) else Vector2.ZERO

func rumble(a: float, t: float) -> void:
	if not Settings.v.vibro:
		return
	if dev == "pad":
		Input.start_joy_vibration(0, a * .5, a, t)
	elif dev == "touch" and Settings.mobile:
		Input.vibrate_handheld(int(t * 1000 * a))
