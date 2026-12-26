extends Screen
## Prima configurazione: lingua, grafica, comodità.
func _init() -> void:
	modal = true
	width = 780
	can_back = false
func refresh() -> void:
	UI.clear(body)
	build()
func build() -> void:
	var t := UI.label(DB.u("welcome"), 40, UI.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)
	body.add_child(UI.sep())
	for q in [["lang", ["Italiano", "English"]], ["quality", [DB.u("q_low"), DB.u("q_mid"), DB.u("q_high"), DB.u("q_ultra")]]]:
		var h := UI.hbox([], 8)
		for i in q[1].size():
			var b := UI.button(q[1][i], func(): Settings.put(q[0], i); refresh(), 0, 22)
			b.toggle_mode = true
			b.button_pressed = int(Settings.v[q[0]]) == i
			h.add_child(UI.grow(b))
		body.add_child(UI.vbox([UI.label(DB.u("set_" + q[0]), 22, UI.DIM), h], 5))
	for k in ["flash", "cam_calm"]:
		var c := CheckBox.new()
		c.text = DB.u("set_" + k)
		c.button_pressed = Settings.v[k]
		c.toggled.connect(func(on): Settings.put(k, on))
		body.add_child(c)
	var d := UI.label(DB.u("setup_note"), 18, UI.DIM, false, true)
	body.add_child(d)
	body.add_child(UI.button(DB.u("enter"), func(): Settings.put("first", false); Game.back(), 0, 28))
