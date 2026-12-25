extends Screen
## Menu principale sopra la scena 3D.
func _init() -> void:
	key = ""
	can_back = false
func _frame() -> void:
	var g := TextureRect.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(.01, .006, .02, .92))
	gr.set_color(1, Color(.01, .006, .02, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(1, 0)
	g.texture = gt
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	g.anchor_right = .56
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(g)
	body = Control.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(body)
func refresh() -> void:
	UI.clear(body)
	build()
func build() -> void:
	var s := TouchPad.safe()
	var S := get_viewport_rect().size
	var logo := UI.vbox([UI.label("NOCTHARA", 104, UI.GOLD, true), UI.label(DB.u("subtitle"), 25, UI.VIO.lightened(.25), true)], -14)
	logo.position = Vector2(70 + s.x, 36 + s.y)
	(logo.get_child(0) as Label).add_theme_color_override("font_shadow_color", Color(.35, .1, .8, .55))
	(logo.get_child(0) as Label).add_theme_constant_override("shadow_offset_y", 5)
	body.add_child(logo)
	var v := UI.vbox([], 9)
	v.position = Vector2(74 + s.x, 226 + s.y)
	v.size.x = 620
	var has: bool = not (Profile.d.run as Dictionary).is_empty()
	if has:
		var c := UI.button(DB.u("m_continue") + "  ·  " + DB.tx(DB.dungeons[Profile.d.run.dungeon].n), func(): Game.start(Profile.d.run.duplicate(true)), 0, 28)
		c.add_theme_stylebox_override("normal", UI.box("btn_h", 18, 13))
		v.add_child(c)
	if Orda.attiva():
		var o := UI.button("PROVA ORDA  ·  40, 60, 100 nemici", Orda.avvia, 0, 30)
		o.add_theme_stylebox_override("normal", UI.box("btn_h", 18, 13))
		v.add_child(o)
	var p := UI.button(DB.u("m_play"), func(): Game.open("dungeons"), 0, 34)
	p.custom_minimum_size.y = 72
	if not has:
		p.add_theme_stylebox_override("normal", UI.box("btn_h", 18, 13))
	v.add_child(p)
	var g := GridContainer.new()
	g.columns = 2
	for q in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(q, 9)
	var n := Profile.claimable()
	var nw: int = Profile.d.inv.filter(func(i): return i.new).size()
	for q in [["m_character", "s_hood", func(): Game.open("inventory"), 0], ["m_inventory", "s_bag", func(): Game.open("inventory"), nw], ["m_tree", "s_tree", func(): Game.open("tree"), Profile.d.sp], ["m_forge", "s_hammer", func(): Game.open("forge"), 0], ["m_shop", "s_coin", func(): Game.open("shop"), 0], ["m_quests", "s_scroll", func(): Game.open("quests"), 0], ["m_ach", "s_star", func(): Game.open("quests", {"tab": "ach"}), 0], ["m_rewards", "s_gift", func(): Game.open("quests", {"tab": "rewards"}), n], ["m_settings", "s_gear", func(): Game.open("settings"), 0], ["m_credits", "s_moon", func(): Game.open("credits"), 0]]:
		var b := UI.button(DB.u(q[0]), q[2], 305, 23, q[1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", 14)
		if q[3] > 0:
			var d := UI.label(str(int(q[3])), 17, Color.WHITE)
			d.add_theme_stylebox_override("normal", UI.flat(Color(.5, .2, .95), 12, 7))
			d.position = Vector2(256, 10)
			b.add_child(d)
		g.add_child(b)
	v.add_child(g)
	if not Settings.mobile:
		v.add_child(UI.button(DB.u("m_quit"), func(): Game.open("confirm", {"title": DB.u("m_quit"), "text": DB.u("quit_q"), "cb": Game.quit}), 0, 22))
	body.add_child(v)
	# riquadro del personaggio
	var need := DB.xp_need(int(Profile.d.lv))
	var pb := ProgressBar.new()
	pb.max_value = need
	pb.value = Profile.d.xp
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(330, 10)
	var card := UI.panel(UI.vbox([UI.hbox([UI.grow(UI.label("%s %d" % [DB.u("lv"), Profile.d.lv], 34, UI.GOLD, true)), UI.label("%s %s" % [DB.u("power"), DB.num(Profile.power())], 21, UI.TXT)]), pb, UI.hbox([UI.img("items/gold", 32), UI.label(DB.num(Profile.d.gold), 22, UI.GOLD), UI.img("items/mat_essence", 32), UI.label(str(int(Profile.d.mats.essence)), 22), UI.img("items/mat_heart", 32), UI.label(str(int(Profile.d.mats.heart)), 22)], 8)], 8), "panel_flat", 20)
	body.add_child(card)
	card.reset_size()
	card.position = Vector2(S.x - card.get_combined_minimum_size().x - 50 - s.z, S.y - card.get_combined_minimum_size().y - 44 - s.w)
	var ver := UI.label("v%s" % ProjectSettings.get_setting("application/config/version"), 15, UI.DIM)
	ver.position = Vector2(S.x - 90 - s.z, 14 + s.y)
	body.add_child(ver)
func _notification(w: int) -> void:
	if w == NOTIFICATION_RESIZED and body:
		dirty = true
