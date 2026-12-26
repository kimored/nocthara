extends Screen
## Progressione permanente nel Rifugio: Benedizioni dell'Ordine e Maestrie delle 5 Discipline.
func _init() -> void:
	modal = true
	width = 1480

func build() -> void:
	var esh := int(Profile.d.get("eclipse_shards", 0))
	body.add_child(UI.label("Benedizioni dell'Ordine & Maestrie", 40, UI.GOLD, true))
	body.add_child(UI.label("Frammenti d'Eclissi permanenti disponibili: %d" % esh, 24, Color("d4a8ff")))

	var bless_d := LivingDB.blessings()
	var owned: Dictionary = Profile.d.get("blessings", {})
	for id in bless_d:
		var b: Dictionary = bless_d[id]
		var lv := int(owned.get(id, 0))
		var cost := int(b.cost) * (lv + 1)
		var row := UI.hbox([], 16)
		row.add_child(UI.img(b.icon, 46, Color(b.color)))
		var info := UI.vbox([
			UI.label("%s  (Grado %d / %d)" % [b.name, lv, int(b.max)], 22, Color(b.color).lightened(0.25), true),
			UI.label(b.desc, 18, UI.TXT),
		], 4)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(info)
		if lv < int(b.max):
			row.add_child(UI.button("Sblocca (%d)" % cost, func():
				if int(Profile.d.get("eclipse_shards", 0)) < cost:
					Game.note("Servono %d Frammenti d'Eclissi" % cost, UI.RED)
					return
				Profile.d["eclipse_shards"] = int(Profile.d.get("eclipse_shards", 0)) - cost
				var bl: Dictionary = Profile.d.get("blessings", {})
				bl[id] = lv + 1
				Profile.d["blessings"] = bl
				Profile.save_game()
				Audio.ui("claim")
				refresh(), 220, 20))
		else:
			row.add_child(UI.label("MASSIMO", 20, UI.GOLD, true))
		body.add_child(UI.panel(row, "tip", 12))

	body.add_child(UI.sep())
	body.add_child(UI.label("Maestria delle Discipline", 26, UI.GOLD, true))
	var m_row := UI.hbox([], 14)
	var mast: Dictionary = Profile.d.get("mastery", {})
	for id in ["pugnali", "katana", "falce", "shuriken", "mago"]:
		var dd := LivingDB.discipline(id)
		var xp := int(mast.get(id, 0))
		var rank := 1 + xp / 120
		var box := UI.vbox([
			UI.label(dd.name, 22, Color(dd.color).lightened(0.3), true),
			UI.label("Grado %d · %d XP" % [rank, xp], 17, UI.TXT),
		], 6)
		box.custom_minimum_size = Vector2(240, 0)
		m_row.add_child(UI.panel(box, "tip", 12))
	body.add_child(m_row)

	var b_cl := UI.button("Torna al Rifugio", close, 280, 24)
	b_cl.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(b_cl)

func refresh() -> void:
	UI.clear(body)
	build()
