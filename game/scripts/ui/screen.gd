class_name Screen extends Control
## Base delle schermate: sfondo, titolo, valute, chiusura, focus per gamepad, ricostruzione su cambio lingua o dati.
var args := {}
var key := ""  ## chiave del titolo
var body: Control
var head: HBoxContainer
var modal := false  ## finestra piccola centrata invece di schermata piena
var width := 620.0
var can_back := true
var dirty := false
var strip := true
var _foc := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.theme(true)
	process_mode = PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_STOP
	_frame()
	build()
	Profile.updated.connect(_mark)
	focus_first.call_deferred()
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, .16)

func _mark() -> void:
	dirty = true
func _process(_d: float) -> void:
	if dirty:
		dirty = false
		_save_focus()
		refresh()
		_load_focus.call_deferred()

func _frame() -> void:
	var bg := ColorRect.new()
	bg.color = Color(.012, .008, .022, .90 if not modal else .66)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	if modal:
		var c := CenterContainer.new()
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(c)
		body = UI.vbox([], 14)
		body.custom_minimum_size.x = minf(width, get_viewport_rect().size.x - 120)
		if key != "":
			var l := UI.label(DB.u(key), 38, UI.GOLD, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(l)
			body.add_child(UI.sep())
		c.add_child(UI.panel(body, "panel", 38))
		return
	var s := TouchPad.safe()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for q in [["left", maxf(s.x, 0) + 44], ["right", maxf(s.z, 0) + 44], ["top", s.y + 22], ["bottom", s.w + 26]]:
		m.add_theme_constant_override("margin_" + q[0], int(q[1]))
	add_child(m)
	var v := UI.vbox([], 12)
	m.add_child(v)
	head = UI.hbox([], 18)
	v.add_child(head)
	v.add_child(UI.sep())
	body = UI.grow(UI.vbox([], 12), true, true)
	v.add_child(body)
	_head()

func _head() -> void:
	UI.clear(head)
	head.add_child(UI.grow(UI.label(DB.u(key), 44, UI.GOLD, true)))
	if strip:
		for k in [["items/gold", Profile.d.gold]] + DB.bal.mats.keys().map(func(q): return ["items/mat_" + q, Profile.d.mats[q]]):
			var h := UI.hbox([UI.img(k[0], 34), UI.label(DB.num(k[1]), 22, UI.GOLD if k[0] == "items/gold" else UI.TXT)], 5)
			h.tooltip_text = ""
			head.add_child(h)
	if can_back:
		head.add_child(UI.button("", close, 56, 24, "s_x"))

func build() -> void:
	pass
func refresh() -> void:
	if head:
		_head()
	UI.clear(body)
	if modal:
		return
	build()
func close() -> void:
	Game.back()

func _unhandled_input(e: InputEvent) -> void:
	if not Game.is_top(self):
		return
	if can_back and (e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		Audio.ui("back")
		close()
	elif Hub.dev == "pad" and get_viewport().gui_get_focus_owner() == null and e is InputEventJoypadButton and e.pressed:
		focus_first()

func focus_first() -> void:
	if Hub.dev == "touch" or not is_inside_tree():
		return
	if Hub.dev != "pad" and not modal:
		return
	var q := [body]
	while q.size():
		var n: Node = q.pop_front()
		if n is BaseButton and not n.disabled and n.focus_mode == FOCUS_ALL and n.is_visible_in_tree():
			n.grab_focus()
			return
		for i in range(n.get_child_count() - 1, -1, -1):
			q.push_front(n.get_child(i))
func _save_focus() -> void:
	var f := get_viewport().gui_get_focus_owner()
	_foc = str(body.get_path_to(f)) if f and body.is_ancestor_of(f) else ""
func _load_focus() -> void:
	if _foc == "" or not is_inside_tree():
		return
	var n := body.get_node_or_null(_foc)
	if n is Control and n.focus_mode == FOCUS_ALL:
		n.grab_focus()
	elif Hub.dev == "pad":
		focus_first()

## Schede orizzontali
func tabs(names: Array, cur: String, cb: Callable, notif := {}) -> HBoxContainer:
	var h := UI.hbox([], 8)
	for n in names:
		var b := UI.button(DB.u("tab_" + n) + ("  •%d" % notif[n] if notif.get(n, 0) > 0 else ""), func(): cb.call(n), 0, 22)
		b.toggle_mode = true
		b.button_pressed = n == cur
		if n == cur:
			b.add_theme_color_override("font_color", UI.GOLD)
		if notif.get(n, 0) > 0:
			b.add_theme_color_override("font_color", UI.VIO.lightened(.3))
		h.add_child(UI.grow(b))
	return h
func _shortcut(names: Array, cur: String, e: InputEvent, cb: Callable) -> void:
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] and Game.is_top(self):
		cb.call(names[posmod(names.find(cur) + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), names.size())])
