extends Screen
func _init() -> void:
	key = "m_credits"
	strip = false
func build() -> void:
	var v := UI.vbox([UI.label("NOCTHARA", 80, UI.GOLD, true), UI.label(DB.u("credits"), 23, UI.TXT, false, true), UI.sep(), UI.label(DB.u("lic"), 18, UI.DIM, false, true), UI.label(Engine.get_license_text(), 13, UI.DIM, false, true)], 18)
	for l in v.get_children():
		if l is Label:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := UI.scroll(v)
	s.focus_mode = FOCUS_ALL
	body.add_child(s)
