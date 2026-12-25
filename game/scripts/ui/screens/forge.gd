extends Screen
## Forgia: potenziamento fino a +10 e creazione di oggetti.
var tab := "upgrade"
var id := ""
var slot := "weapon"
var rar := 1
var made := {}
func _init() -> void:
	key = "forge"
func _pick_tab(t: String) -> void:
	tab = t
	_mark()
func build() -> void:
	if args.has("tab"):
		tab = args.tab
		id = args.get("id", "")
		args = {}
	body.add_child(tabs(["upgrade", "craft"], tab, _pick_tab))
	var row := UI.grow(UI.hbox([], 18), true, true)
	body.add_child(row)
	if tab == "upgrade":
		_upgrade(row)
	else:
		_craft(row)
func _unhandled_input(e: InputEvent) -> void:
	super(e)
	_shortcut(["upgrade", "craft"], tab, e, _pick_tab)
func _all() -> Array:
	return Profile.d.equip.values() + Profile.d.inv
func _upgrade(row: Control) -> void:
	var g := HFlowContainer.new()
	for q in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(q, 8)
	var cur := {}
	for it in _all():
		if id == "":
			id = it.id
		if it.id == id:
			cur = it
		var c := ItemSlot.new(it, "", 92)
		c.sel = it.id == id
		c.picked.connect(func(i): id = i.id; _mark())
		g.add_child(c)
	row.add_child(UI.grow(UI.panel(UI.scroll(g), "panel_flat", 16), true, true, 1.3))
	if cur.is_empty():
		return
	var v := UI.vbox([], 9)
	v.add_child(UI.item_card(cur, false))
	var w := UI.vbox([UI.scroll(v)], 10)
	if cur.plus < DB.bal.upgrade.max:
		var a := Items.stats(cur)
		var b := Items.stats(cur, cur.plus + 1)
		v.add_child(UI.label("+%d  →  +%d" % [cur.plus, cur.plus + 1], 28, UI.GOLD, true))
		for k in a:
			if b[k] - a[k] > .0004:
				v.add_child(UI.rich("%s  %s → [color=#%s]%s[/color]" % [DB.stat_name(k), DB.fmt(k, a[k]), UI.hexc(UI.GRN), DB.fmt(k, b[k])], 20))
		var c := Items.upgrade_cost(cur)
		w.add_child(UI.cost(c))
		var u := UI.button(DB.u("upgrade"), func():
			if Profile.upgrade(cur): Audio.ui("upgrade"); Profile.save_game()
			else: Audio.ui("deny"))
		u.disabled = not Profile.can_pay(c)
		w.add_child(u)
	else:
		w.add_child(UI.label(DB.u("maxed"), 26, UI.GOLD, true))
	row.add_child(UI.grow(UI.panel(w, "panel_flat", 20), true, true, 1))
func _craft(row: Control) -> void:
	var v := UI.vbox([UI.label(DB.u("c_slot"), 24, UI.GOLD, true)], 12)
	var g := HFlowContainer.new()
	for q in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(q, 8)
	for s in DB.items.slots:
		if s == "ring2":
			continue
		var b := UI.button("", func(): slot = s; _mark(), 104)
		b.custom_minimum_size = Vector2(104, 104)
		b.icon = UI.slot_icon(s)
		b.expand_icon = true
		b.tooltip_text = DB.tx(DB.items.slots[s].n)
		b.toggle_mode = true
		b.button_pressed = s == slot
		g.add_child(b)
	v.add_child(g)
	v.add_child(UI.label(DB.u("c_rar"), 24, UI.GOLD, true))
	var h := UI.hbox([], 8)
	for r in 5:
		var b := UI.button(DB.tx(DB.items.rar[r].n), func(): rar = r; _mark(), 0, 20)
		b.add_theme_color_override("font_color", Items.rar_color(r))
		b.toggle_mode = true
		b.button_pressed = r == rar
		b.disabled = [1, 1, 5, 14, 24][r] > Profile.d.lv
		h.add_child(UI.grow(b))
	v.add_child(h)
	v.add_child(UI.label(DB.u("c_note"), 18, UI.DIM, false, true))
	row.add_child(UI.grow(UI.panel(v, "panel_flat", 22), true, true, 1.3))
	var w := UI.vbox([UI.label("%s · %s" % [DB.tx(DB.items.slots[slot].n), DB.tx(DB.items.rar[rar].n)], 30, Items.rar_color(rar), true), UI.label("%s %d" % [DB.u("lv"), Profile.d.lv], 20, UI.DIM)], 12)
	var c := Items.craft_cost(rar, int(Profile.d.lv))
	w.add_child(UI.cost(c))
	var b := UI.button(DB.u("craft"), func():
		if Profile.d.inv.size() >= Profile.INV_MAX: Game.note(DB.u("bag_full"), UI.RED)
		elif Profile.pay(c): made = Items.make(int(Profile.d.lv), rar, slot); Profile.add_item(made); Audio.ui("upgrade"); Profile.save_game(); _mark()
		else: Audio.ui("deny"))
	b.disabled = not Profile.can_pay(c)
	w.add_child(b)
	if not made.is_empty():
		w.add_child(UI.sep())
		w.add_child(UI.scroll(UI.item_card(made)))
	row.add_child(UI.grow(UI.panel(w, "panel_flat", 22), true, true, 1))
