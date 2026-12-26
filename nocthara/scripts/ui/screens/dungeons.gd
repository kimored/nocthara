extends Screen
## Scelta del dungeon, difficoltà, modificatori e preparazione della spedizione.
static var sel := "cata"
static var diff := 0
static var mods := []
func _init() -> void:
	key = "expedition"
func build() -> void:
	if sel != "endless" and not Profile.dungeon_open(sel):
		sel = "cata"
	var row := UI.hbox([], 14)
	for id in DB.dungeons.keys() + ["endless"]:
		row.add_child(UI.grow(_card(id)))
	body.add_child(row)
	var low := UI.grow(UI.hbox([], 16), true, true)
	body.add_child(low)
	while diff > 0 and not _open(diff):
		diff -= 1
	# difficoltà e modificatori
	var a := UI.vbox([UI.label(DB.u("difficulty"), 26, UI.GOLD, true)], 9)
	var h := UI.hbox([], 8)
	for i in DB.bal.diff.size():
		var D: Dictionary = DB.bal.diff[i]
		var b := UI.button(DB.tx(D.n), func(): diff = i; _mark(), 0, 23)
		b.toggle_mode = true
		b.button_pressed = i == diff
		b.disabled = not _open(i)
		if b.disabled:
			b.icon = UI.tex("s_lock")
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 20)
		b.add_theme_color_override("font_color", Color(D.col))
		b.add_theme_color_override("font_pressed_color", Color(D.col).lightened(.3))
		h.add_child(UI.grow(b))
	a.add_child(h)
	var d: Dictionary = DB.bal.diff[diff]
	a.add_child(UI.label(DB.u("diff_line") % [d.hp * 100, d.dmg * 100, d.loot * 100, d.gold * 100], 18, UI.DIM, false, true))
	a.add_child(UI.label(DB.u("modifiers"), 26, UI.GOLD, true))
	var g := GridContainer.new()
	g.columns = 2
	for k in DB.bal.modifiers:
		var M: Dictionary = DB.bal.modifiers[k]
		var c := CheckBox.new()
		c.text = "%s  (+%d%% %s)" % [DB.tx(M.n), M.loot * 100, DB.u("loot")]
		c.button_pressed = k in mods
		c.add_theme_font_size_override("font_size", UI.fs(18))
		c.toggled.connect(func(on): Audio.ui("click"); mods = mods.filter(func(x): return x != k) + ([k] if on else []))
		c.custom_minimum_size.y = 40
		g.add_child(UI.grow(c))
	a.add_child(g)
	low.add_child(UI.grow(UI.panel(UI.scroll(a), "panel_flat", 20), true, true, 1.5))
	# preparazione
	var v := UI.vbox([UI.label(DB.u("prep"), 26, UI.GOLD, true)], 10)
	var L := UI.hbox([], 8)
	for id in Profile.d.load + [Profile.d.ult]:
		L.add_child(UI.img("skills/" + id if id != "" else "slot", 58))
	L.add_child(UI.grow(Control.new()))
	for k in ["hp", "en"]:
		L.add_child(UI.img("items/pot_" + k, 46))
		L.add_child(UI.label("%d" % Profile.d.pot[k], 22, UI.GOLD))
	v.add_child(L)
	var ml := _level()
	var ok: bool = Profile.d.lv >= ml
	v.add_child(UI.label("%s %d   ·   %s %d" % [DB.u("mlevel"), maxi(ml, 1), DB.u("yours"), Profile.d.lv], 20, UI.GRN if ok else UI.RED))
	v.add_child(UI.hbox([UI.grow(UI.button(DB.u("m_inventory"), func(): Game.open("inventory"), 0, 19)), UI.grow(UI.button(DB.u("m_tree"), func(): Game.open("tree"), 0, 19)), UI.grow(UI.button(DB.u("m_shop"), func(): Game.open("shop"), 0, 19))], 8))
	var sp := UI.grow(Control.new(), true, true)
	v.add_child(sp)
	var go := UI.button(DB.u("begin"), _go, 0, 32)
	go.custom_minimum_size.y = 74
	go.add_theme_stylebox_override("normal", UI.box("btn_h", 18, 13))
	go.disabled = sel == "endless" and not Profile.endless_open()
	v.add_child(go)
	low.add_child(UI.grow(UI.panel(v, "panel_flat", 20), true, true, 1))
func _level() -> int:
	return int(DB.bal.diff[diff].lv) + (int(DB.dungeons[sel].lv) if sel != "endless" else 1)
func _open(i: int) -> bool:
	if sel == "endless":
		return i == 0 or Profile.d.clears.keys().any(func(k): return k.ends_with("_%d" % (i - 1)))
	return Profile.diff_open(sel, i)
func _go() -> void:
	var f := func():
		Profile.d.run = {}
		Game.new_run(sel if sel != "endless" else "cata", diff, mods.duplicate(), sel == "endless")
	if (Profile.d.run as Dictionary).is_empty():
		f.call()
	else:
		Game.open("confirm", {"title": DB.u("new_exp"), "text": DB.u("new_exp_q"), "cb": f})
func _card(id: String) -> Control:
	var e := id == "endless"
	var op := Profile.endless_open() if e else Profile.dungeon_open(id)
	var b := UI.button("", func(): if op: sel = id; _mark(), 0)
	b.custom_minimum_size = Vector2(0, 268)
	b.disabled = not op
	b.toggle_mode = true
	b.button_pressed = sel == id
	var pic := UI.img("card_" + id, 0)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	pic.modulate = Color(1, 1, 1, .95) if op else Color(.22, .22, .26)
	pic.clip_contents = true
	b.add_child(pic)
	var gr := Gradient.new()
	gr.set_color(0, Color(.01, .005, .02, 0))
	gr.set_color(1, Color(.01, .005, .02, .93))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0, .25)
	gt.fill_to = Vector2(0, .8)
	var sh := TextureRect.new()
	sh.texture = gt
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.mouse_filter = MOUSE_FILTER_IGNORE
	sh.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	b.add_child(sh)
	var v := UI.vbox([], 2)
	v.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, 20)
	v.grow_vertical = GROW_DIRECTION_BEGIN
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(UI.label(DB.u("endless") if e else DB.tx(DB.dungeons[id].n), 27, UI.GOLD if sel == id else UI.TXT, true, true))
	if op:
		v.add_child(UI.label(DB.u("endless_d") if e else DB.tx(DB.dungeons[id].d), 16, UI.TXT, false, true))
		var r = Profile.d.rec.get("endless" if e else "%s_%d" % [id, diff])
		if r:
			v.add_child(UI.label((DB.u("best_floor") % r) if e else (DB.u("best_time") % time(r)), 16, UI.VIO.lightened(.3)))
	else:
		v.add_child(UI.label(DB.u("locked_by") % DB.tx(DB.bosses["boss_king" if e else DB.dungeons[id].req].n), 17, UI.RED, false, true))
	for l in v.get_children():
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	b.add_child(v)
	return b
static func time(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
