extends Screen
## Riposizionamento dei comandi touch per trascinamento.
var tp: TouchPad
func _init() -> void:
	key = "t_edit"
	strip = false
func build() -> void:
	tp = TouchPad.new()
	tp.editing = true
	add_child(tp)
	var h := UI.hbox([UI.button(DB.u("keys_reset"), func(): Settings.v.t_pos = {}; tp.place(), 260, 21), UI.button(DB.u("done"), close, 220, 21)])
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(UI.label(DB.u("t_edit_note"), 21, UI.TXT))
	h.position = Vector2(get_viewport_rect().size.x * .5 - 250, 170)
	add_child(h)
func close() -> void:
	Settings.save()
	super()
