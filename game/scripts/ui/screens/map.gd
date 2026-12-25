extends Screen
func _init() -> void:
	key = "map"
	strip = false
func build() -> void:
	var m := MiniMap.new()
	m.big = true
	m.z = 9.0
	m.clip_contents = true
	m.process_mode = PROCESS_MODE_ALWAYS
	m.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & 1: m.drag += e.relative
		elif e is InputEventMouseButton and e.pressed and e.button_index in [4, 5]: m.z = clampf(m.z * (1.12 if e.button_index == 4 else .89), 4, 20))
	body.add_child(UI.grow(m, true, true))
	var h := UI.hbox([], 26)
	for q in [["s_bag", "lg_chest", UI.GOLD], ["s_star", "lg_shrine", Color(.45, .8, 1)], ["s_eye", "lg_ritual", UI.RED], ["s_skull", "lg_boss", Color(1, .35, .35)], ["s_moon", "lg_portal", UI.VIO]]:
		h.add_child(UI.hbox([UI.img(q[0], 26, q[2]), UI.label(DB.u(q[1]), 19)], 8))
	body.add_child(h)
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("map") and Game.is_top(self):
		get_viewport().set_input_as_handled()
		close()
	else:
		super(e)
