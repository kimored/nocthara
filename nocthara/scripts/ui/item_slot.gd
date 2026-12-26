class_name ItemSlot extends Button
## Casella oggetto: rarità, livello, blocco, novità; trascinabile su equipaggiamento e inventario.
signal picked(it: Dictionary)
signal quick(it: Dictionary)
var it := {}
var slot := ""
var sel := false
func _init(item := {}, eq_slot := "", size_ := 84.0) -> void:
	it = item
	slot = eq_slot
	custom_minimum_size = Vector2(size_, size_)
	for k in ["normal", "disabled"]:
		add_theme_stylebox_override(k, UI.box("slot", 14, 0))
	for k in ["hover", "pressed"]:
		add_theme_stylebox_override(k, UI.box("slot_h", 14, 0))
	tooltip_text = " " if not it.is_empty() else (DB.tx(DB.items.slots[slot].n) if slot != "" else "")
	pressed.connect(func(): Audio.ui("click", -4); picked.emit(it))
func _gui_input(e: InputEvent) -> void:
	if it.is_empty():
		return
	if (e is InputEventMouseButton and e.pressed and (e.double_click or e.button_index == MOUSE_BUTTON_RIGHT)) or e.is_action_pressed("skill2"):
		quick.emit(it)
		accept_event()
func _make_custom_tooltip(_t: String) -> Object:
	if it.is_empty():
		return null
	var c := UI.item_card(it)
	c.custom_minimum_size.x = 400
	return c
func _draw() -> void:
	var r := Rect2(Vector2(5, 5), size - Vector2(10, 10))
	if it.is_empty():
		if slot != "":
			draw_texture_rect(UI.slot_icon(slot), r.grow(-10), false, Color(.25, .22, .32, .45))
		return
	var c := Items.color(it)
	draw_rect(r, Color(c, .16))
	draw_texture_rect(UI.item_icon(it), r.grow(-3), false)
	draw_rect(r, Color(c, .95 if sel else .65), false, 3.0 if sel else 2.0)
	if it.rar >= 4:
		draw_rect(r.grow(-3), Color(c, .35 + .25 * sin(Time.get_ticks_msec() * .004)), false, 2.0)
	var f := UI.bold()
	draw_string_outline(f, Vector2(10, size.y - 11), str(int(it.lv)), 0, -1, 16, 4, Color.BLACK)
	draw_string(f, Vector2(10, size.y - 11), str(int(it.lv)), 0, -1, 16, Color(.9, .88, .95))
	if it.plus > 0:
		var s := "+%d" % it.plus
		var w := f.get_string_size(s, 0, -1, 17).x
		draw_string_outline(f, Vector2(size.x - 10 - w, size.y - 11), s, 0, -1, 17, 4, Color.BLACK)
		draw_string(f, Vector2(size.x - 10 - w, size.y - 11), s, 0, -1, 17, UI.GOLD)
	if it.lock:
		draw_texture_rect(UI.tex("s_lock"), Rect2(size.x - 28, 9, 18, 18), false, UI.GOLD)
	if it.new and slot == "":
		draw_circle(Vector2(15, 15), 5, UI.VIO)
	if slot == "" and Profile.d.equip.has(it.slot) == false or (slot == "" and Items.power(it) > Items.power(Profile.d.equip[it.slot]) + .5):
		draw_texture_rect(UI.tex("s_up"), Rect2(size.x - 27, size.y * .5 - 9, 18, 18), false, UI.GRN)
func _process(_d: float) -> void:
	if not it.is_empty() and it.rar >= 4:
		queue_redraw()
func _get_drag_data(_p: Vector2) -> Variant:
	if it.is_empty():
		return null
	var c := Control.new()
	var t := UI.img("", 76)
	t.texture = UI.item_icon(it)
	t.position = Vector2(-38, -38)
	t.size = Vector2(76, 76)
	c.add_child(t)
	set_drag_preview(c)
	return {"item": it, "from": slot}
func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	if not (d is Dictionary and d.has("item")):
		return false
	return Items.slot_base(slot) == d.item.slot and d.from == "" if slot != "" else d.from != ""
func _drop_data(_p: Vector2, d: Variant) -> void:
	if slot != "":
		if Profile.equip(d.item, slot):
			Audio.ui("equip")
		else:
			Audio.ui("deny")
	elif Profile.unequip(d.from):
		Audio.ui("equip")
