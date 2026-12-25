extends Screen
## Esito della spedizione: vittoria o sconfitta, riepilogo e bottino.
func _init() -> void:
	key = "victory"
	can_back = false
	strip = false
func build() -> void:
	var win: bool = args.win
	var st: Dictionary = args.stat
	var c: Dictionary = args.cfg
	Audio.ui("levelup" if win else "deny")
	(head.get_child(0) as Label).text = DB.u("victory" if win else "defeat")
	(head.get_child(0) as Label).add_theme_font_size_override("font_size", UI.fs(72))
	(head.get_child(0) as Label).add_theme_color_override("font_color", UI.GOLD if win else UI.RED)
	(head.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := UI.label("%s  ·  %s%s" % [DB.tx(DB.dungeons[c.dungeon].n), DB.tx(DB.bal.diff[int(c.diff)].n), ("  ·  %s %d" % [DB.u("floor"), c.floor]) if c.get("endless", false) else ""], 24, UI.TXT, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(sub)
	var q := UI.label(DB.u("win_line" if win else "lose_line"), 21, UI.DIM, false, true)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(q)
	var row := UI.grow(UI.hbox([], 18), true, true)
	body.add_child(row)
	var v := UI.vbox([UI.label(DB.u("summary"), 28, UI.GOLD, true), UI.sep()], 8)
	for r in [["r_time", "%d:%02d" % [int(st.t) / 60, int(st.t) % 60] + ("   ★ " + DB.u("record") if args.get("rec", false) else "")], ["r_kills", DB.num(st.kills)], ["r_elites", str(int(st.elites))], ["r_chests", str(int(st.chests))], ["r_dmg", DB.num(st.dmg)], ["r_xp", DB.num(st.xp)], ["r_level", "%d → %d" % [args.lv0, Profile.d.lv] if args.lv0 != Profile.d.lv else str(int(Profile.d.lv))]]:
		v.add_child(UI.hbox([UI.grow(UI.label(DB.u(r[0]), 22)), UI.label(r[1], 22, UI.GOLD)]))
	row.add_child(UI.grow(UI.panel(v, "panel_flat", 26), true, true, 1))
	var w := UI.vbox([UI.label(DB.u("loot_sum"), 28, UI.GOLD, true), UI.sep()], 10)
	var rr := {"gold": st.gold}
	rr.merge(st.mats)
	w.add_child(UI.reward(rr))
	var g := HFlowContainer.new()
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 7)
	var L: Array = st.loot.duplicate()
	L.sort_custom(func(a, b): return a.rar > b.rar)
	for it in L:
		g.add_child(ItemSlot.new(it, "", 92))
	w.add_child(UI.scroll(g))
	row.add_child(UI.grow(UI.panel(w, "panel_flat", 26), true, true, 1.4))
	var h := UI.hbox([UI.grow(UI.button(DB.u("to_menu"), Game.to_menu, 0, 26)), UI.grow(UI.button(DB.u("m_inventory"), func(): Game.open("inventory"), 0, 26)), UI.grow(UI.button(DB.u("again") if win else DB.u("retry"), func(): Game.new_run(c.dungeon, int(c.diff), c.mods, c.get("endless", false)), 0, 26))], 16)
	body.add_child(h)
func refresh() -> void:
	pass
