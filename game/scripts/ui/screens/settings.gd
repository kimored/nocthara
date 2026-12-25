extends Screen
## Impostazioni: ogni voce è descritta da una riga dati e applicata subito.
const T := ["graphics", "audio", "controls", "access", "data"]
static var tab := "graphics"
var wait := ""  ## azione in attesa di un nuovo tasto
const ROWS := {
	"graphics": [["quality", "opt", ["q_low", "q_mid", "q_high", "q_ultra"]], ["mode", "opt", ["w_win", "w_border", "w_full"], "pc"], ["res", "res", [], "pc"], ["scale", "sl", [.5, 1.0, .05]], ["shadows", "opt", ["off", "q_low", "q_mid", "q_high"]], ["tex", "opt", ["q_low", "q_mid", "q_high"]], ["fx", "opt", ["q_low", "q_mid", "q_high"]], ["outline", "opt", ["o_cheap", "o_char", "o_all"]], ["aa", "opt", ["off", "FXAA", "MSAA 2×", "MSAA 4×"]], ["bloom", "ck"], ["ssao", "ck", [], "pc"], ["vol", "ck", [], "pc"], ["ssr", "ck", [], "pc"], ["mblur", "ck"], ["vsync", "ck", [], "pc"], ["fps", "fps"], ["bright", "sl", [.7, 1.4, .05]]],
	"audio": [["v_master", "sl", [0, 1, .05]], ["v_music", "sl", [0, 1, .05]], ["v_sfx", "sl", [0, 1, .05]], ["v_ui", "sl", [0, 1, .05]], ["mute", "ck"]],
	"controls": [["auto_aim", "ck"], ["vibro", "ck"], ["pad_dead", "sl", [.05, .5, .05]], ["t_size", "sl", [.7, 1.4, .05], "touch"], ["t_alpha", "sl", [.25, 1, .05], "touch"], ["t_float", "ck", [], "touch"]],
	"access": [["lang", "opt", ["Italiano", "English"]], ["text", "sl", [.8, 1.4, .1]], ["ui", "sl", [.8, 1.25, .05]], ["cblind", "opt", ["off", "Deutan", "Protan", "Tritan"]], ["contrast", "ck"], ["flash", "ck"], ["shake", "sl", [0, 1, .1]], ["cam_calm", "ck"], ["dmgnum", "ck"]],
	"data": []}
func _init() -> void:
	key = "m_settings"
	strip = false
func _pick_tab(t: String) -> void:
	tab = t
	_mark()
func _unhandled_input(e: InputEvent) -> void:
	if wait != "":
		return
	super(e)
	_shortcut(T, tab, e, _pick_tab)
func close() -> void:
	Settings.save()
	super()
func build() -> void:
	body.add_child(tabs(T, tab, _pick_tab))
	var v := UI.vbox([], 8)
	for r in ROWS[tab]:
		if r.size() > 3 and ((r[3] == "pc" and Settings.mobile) or (r[3] == "touch" and Hub.dev != "touch" and not Settings.mobile)):
			continue
		v.add_child(_row(r))
	if tab == "controls":
		if Settings.mobile or Hub.dev == "touch":
			v.add_child(UI.button(DB.u("t_edit"), func(): Game.open("touch_edit"), 420))
		if not Settings.mobile:
			v.add_child(UI.label(DB.u("keys"), 28, UI.GOLD, true))
			var g := GridContainer.new()
			g.columns = 2
			for q in ["h_separation", "v_separation"]:
				g.add_theme_constant_override(q, 10)
			for a in Hub.ACTIONS:
				if a.begins_with("zoom"):
					continue
				var b := UI.button("…" if wait == a else _kname(a), func(): wait = a; _mark(), 170, 20)
				g.add_child(UI.grow(UI.hbox([UI.grow(UI.label(DB.u("act_" + a), 20)), b])))
			v.add_child(g)
			v.add_child(UI.button(DB.u("keys_reset"), func(): Settings.v.keys = {}; Hub.ACTIONS.keys().map(Hub.rebuild); Settings.save(); _mark(), 420, 20))
	if tab == "data":
		v.add_child(UI.label(DB.u("data_note"), 20, UI.TXT, false, true))
		v.add_child(UI.button(DB.u("tut_again"), func(): Profile.d.tut = false; Profile.save_game(); Game.note(DB.u("done"), UI.GRN), 420, 21))
		v.add_child(UI.button(DB.u("set_reset"), func(): Game.open("confirm", {"title": DB.u("set_reset"), "cb": func(): Settings.reset()}), 420, 21))
		var b := UI.button(DB.u("wipe"), func(): Game.open("confirm", {"title": DB.u("wipe"), "text": DB.u("wipe_q"), "cb": func(): Game.open("confirm", {"title": DB.u("wipe"), "text": DB.u("wipe_q2"), "yes": DB.u("wipe_yes"), "cb": func(): Profile.reset_all(); Game.to_menu() if Game.run else Game.note(DB.u("done"), UI.GRN)})}), 420, 21)
		b.add_theme_color_override("font_color", UI.RED)
		v.add_child(b)
	body.add_child(UI.scroll(UI.panel(v, "panel_flat", 22)))
func _kname(a: String) -> String:
	var d := Hub.dev
	Hub.dev = "kbm"
	var s := Hub.label(a)
	Hub.dev = d
	return s
func _input(e: InputEvent) -> void:
	if wait == "":
		return
	var code := 0
	if e is InputEventKey and e.pressed:
		code = e.physical_keycode
	elif e is InputEventMouseButton and e.pressed:
		code = -e.button_index
	if code == 0:
		return
	get_viewport().set_input_as_handled()
	if code != KEY_ESCAPE or wait == "pause":
		Hub.rebind(wait, code)
	wait = ""
	Audio.ui("equip")
	_mark()
func _row(r: Array) -> Control:
	var k: String = r[0]
	var c: Control
	match r[1]:
		"ck":
			c = CheckButton.new()
			c.button_pressed = Settings.v[k]
			c.toggled.connect(func(on): Audio.ui("click"); Settings.put(k, on))
		"sl":
			var s := HSlider.new()
			s.min_value = r[2][0]
			s.max_value = r[2][1]
			s.step = r[2][2]
			s.value = Settings.v[k]
			s.custom_minimum_size = Vector2(330, 34)
			s.size_flags_vertical = SIZE_SHRINK_CENTER
			var l := UI.label("%d%%" % roundi(s.value * 100), 19, UI.GOLD)
			l.custom_minimum_size.x = 64
			s.value_changed.connect(func(x): l.text = "%d%%" % roundi(x * 100); if k not in ["ui", "text"]: Settings.put(k, x))
			s.drag_ended.connect(func(_c): if k in ["ui", "text"]: Settings.put(k, s.value); Game.open("settings"); Game.stack[-2].queue_free(); Game.stack.remove_at(Game.stack.size() - 2))
			c = UI.hbox([s, l])
		_:
			var o := OptionButton.new()
			o.custom_minimum_size.x = 340
			var vals := []
			if r[1] == "opt":
				for i in r[2].size():
					vals.append([DB.u(r[2][i]), i])
			elif r[1] == "fps":
				vals = [[DB.u("nolimit"), 0], ["30", 30], ["60", 60], ["90", 90], ["120", 120], ["144", 144], ["240", 240]]
			else:
				for i in Settings.RES.size():
					vals.append([DB.u("res_auto") if i == 0 else "%d × %d" % [Settings.RES[i].x, Settings.RES[i].y], i])
			for q in vals:
				o.add_item(q[0])
			for i in vals.size():
				if int(Settings.v[k]) == vals[i][1]:
					o.selected = i
			o.item_selected.connect(func(i):
				Settings.put(k, vals[i][1])
				if k in ["quality", "lang"]: theme = UI.theme(true); _mark())
			c = o
	return UI.hbox([UI.grow(UI.label(DB.u("set_" + k), 22)), c], 16)
